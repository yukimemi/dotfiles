#Requires -Version 5.1
[CmdletBinding()]
param(
  [ValidateSet('Start', 'Status', 'Stop')][string]$Action = 'Start',
  [string]$Config = (Join-Path $PSScriptRoot 'pair-paper.toml'),
  [string]$Nagi = (Join-Path $env:USERPROFILE 'scoop\apps\rustup-msvc\current\.cargo\bin\nagi.exe')
)

$ErrorActionPreference = 'Stop'
$Config = (Resolve-Path -LiteralPath $Config).ProviderPath
$Nagi = (Resolve-Path -LiteralPath $Nagi).ProviderPath
if ([IO.Path]::GetFileName($Nagi) -ine 'nagi.exe') { throw '-Nagi must point to nagi.exe' }

# The handoff config has an explicit top-level decimal port. Refuse other
# spellings rather than inferring a port from a nested table or a default.
$ports = @(
  foreach ($line in (Get-Content -LiteralPath $Config -Encoding UTF8)) {
    if ($line -match '^\s*\[') { break }
    if ($line -match '^\s*port\s*=\s*([0-9]{1,5})\s*(?:#.*)?$') { [int]$Matches[1] }
  }
)
if ($ports.Count -ne 1 -or $ports[0] -lt 1 -or $ports[0] -gt 65535 -or $ports[0] -in (8787, 8788, 8791)) {
  throw 'Use one explicit top-level loopback port (decimal, not a reserved nagi port).'
}
$port = $ports[0]
$baseUrl = "http://127.0.0.1:$port"
$cfgDir = Split-Path -LiteralPath $Config
$log = Join-Path $cfgDir ("{0}.log" -f [IO.Path]::GetFileNameWithoutExtension($Config))
$errLog = "$log.err"

if (-not ('PairPaperLauncher' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Threading;

public static class PairPaperLauncher {
  [DllImport("shell32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
  private static extern IntPtr CommandLineToArgvW(string text, out int count);
  [DllImport("kernel32.dll")] private static extern IntPtr LocalFree(IntPtr memory);
  [DllImport("kernel32.dll", SetLastError = true)] private static extern bool FreeConsole();
  [DllImport("kernel32.dll", SetLastError = true)] private static extern bool AttachConsole(uint pid);
  [DllImport("kernel32.dll", SetLastError = true)] private static extern uint GetConsoleProcessList([Out] uint[] ids, uint size);
  private delegate bool ControlHandler(uint signal);
  private static readonly ManualResetEvent BreakReceived = new ManualResetEvent(false);
  private static readonly ControlHandler IgnoreSignal = signal => {
    if (signal != 1) return false;
    BreakReceived.Set();
    return true;
  };
  [DllImport("kernel32.dll", SetLastError = true)] private static extern bool SetConsoleCtrlHandler(ControlHandler handler, bool add);
  [DllImport("kernel32.dll", SetLastError = true)] private static extern bool GenerateConsoleCtrlEvent(uint signal, uint group);

  public static string[] Arguments(string line) {
    int count;
    IntPtr argv = CommandLineToArgvW(line, out count);
    if (argv == IntPtr.Zero) throw new Win32Exception();
    try {
      var result = new string[count];
      for (int i = 0; i < count; i++)
        result[i] = Marshal.PtrToStringUni(Marshal.ReadIntPtr(argv, i * IntPtr.Size));
      return result;
    } finally { LocalFree(argv); }
  }

  public static void Interrupt(uint target, uint self) {
    FreeConsole();
    if (!AttachConsole(target)) throw new Win32Exception();
    try {
      var clients = new uint[3];
      if (GetConsoleProcessList(clients, 3) != 2 ||
          !((clients[0] == target && clients[1] == self) || (clients[1] == target && clients[0] == self)))
        throw new InvalidOperationException("Refusing Ctrl+Break: the target does not have a private console.");
      BreakReceived.Reset();
      if (!SetConsoleCtrlHandler(IgnoreSignal, true) || !GenerateConsoleCtrlEvent(1, 0))
        throw new Win32Exception();
      // The broadcast also reaches this launcher. Keep its handler installed
      // until the asynchronous delivery, or its default handler can terminate it.
      if (!BreakReceived.WaitOne(5000)) throw new TimeoutException("Ctrl+Break was not delivered to the attached console.");
    } finally { FreeConsole(); }
  }
}
'@
}

function Get-PairProcess {
  foreach ($proc in (Get-CimInstance Win32_Process -Filter "Name = 'nagi.exe'" -ErrorAction Stop)) {
    if (-not $proc.CommandLine) {
      # A process can exit between CIM enumeration and reading its attributes.
      $proc = Get-CimInstance Win32_Process -Filter "Name = 'nagi.exe' AND ProcessId = $($proc.ProcessId)" -ErrorAction Stop
      if (-not $proc) { continue }
      if (-not $proc.CommandLine) { throw "Cannot inspect nagi.exe command line for PID $($proc.ProcessId)." }
    }
    $argv = [PairPaperLauncher]::Arguments($proc.CommandLine)
    if ($argv.Count -lt 2 -or $argv[1] -cne 'pair') { continue }
    if ($argv.Count -eq 4 -and $argv[2] -cin @('-c', '--config')) {
      $cfgArg = $argv[3]
    } elseif ($argv.Count -eq 3 -and $argv[2].StartsWith('--config=', [StringComparison]::Ordinal)) {
      $cfgArg = $argv[2].Substring(9)
    } else {
      throw "Cannot identify the pair config for PID $($proc.ProcessId)."
    }
    if ($cfgArg -notmatch '^(?:[A-Za-z]:[\\/]|\\\\)') {
      throw "Cannot verify the relative pair config of PID $($proc.ProcessId); use an absolute -c path."
    }
    if ([IO.Path]::GetFullPath($cfgArg) -ine $Config) { continue }
    if (-not $proc.ExecutablePath -or [IO.Path]::GetFullPath($proc.ExecutablePath) -ine $Nagi) {
      throw "PID $($proc.ProcessId) claims this pair config but does not use the selected nagi.exe."
    }
    $proc
  }
}

function Get-PortOwners {
  # Tailscale Serve listens on the same port on its own addresses, not on loopback.
  Get-NetTCPConnection -ErrorAction Stop | Where-Object {
    $_.State -eq 'Listen' -and $_.LocalPort -eq $port -and
      $_.LocalAddress -in @('127.0.0.1', '0.0.0.0', '::', '::ffff:127.0.0.1')
  } |
    Select-Object -ExpandProperty OwningProcess -Unique
}

function Get-PairHealth {
  $request = [Net.WebRequest]::CreateHttp("$baseUrl/health")
  $request.Proxy = $null
  $request.AllowAutoRedirect = $false
  $request.Timeout = 1500
  $request.ReadWriteTimeout = 1500
  $response = $request.GetResponse()
  try {
    $reader = [IO.StreamReader]::new($response.GetResponseStream())
    try { $health = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
  } finally { $response.Dispose() }
  if ($health.mode -cne 'PAIR PAPER') { throw "Unexpected health response at $baseUrl." }
  $health
}

function Show-PairHealth($health, [int]$processId) {
  $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
  if (-not $health.ready -or $now - [long]$health.finalized -gt 15000) {
    throw "PAIR PAPER PID $processId is starting or has not finalized a snapshot in the last 15 s; inspect $errLog."
  }
  "PAIR PAPER PID $processId · $baseUrl · lag $($health.lag_ms) ms · logs: $log, $errLog"
}

# Serialize scheduler/manual launcher invocations in this session. The Rust
# writer lock and fatal port bind also protect against launches outside it.
$mutex = [Threading.Mutex]::new($false, 'Local\Nagi.PairPaper.Launch')
$locked = $false
try {
  try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked = $true }
  if (-not $locked) { throw 'Another PAIR PAPER launcher is checking this session.' }

  $current = @(Get-PairProcess)
  if ($current.Count -gt 1) { throw "Duplicate PAIR PAPER processes for the exact config: $($current.ProcessId -join ', ')." }
  $owners = @(Get-PortOwners)
  if ($current.Count -eq 1) {
    $processId = [int]$current[0].ProcessId
    if ($owners.Count -ne 1 -or $owners[0] -ne $processId) { throw "Expected PID $processId alone on port $port; found [$($owners -join ', ')]." }
    $health = Get-PairHealth
    if ($Action -ne 'Stop') { Show-PairHealth $health $processId; return }
    # Retain the verified process handle while sending Ctrl+Break and waiting for exit.
    $process = Get-Process -Id $processId
    try {
      if ($process.Handle -eq [IntPtr]::Zero) { throw "Could not hold PID $processId." }
      # CIM rounds to microseconds; compare at its precision.
      $identityDelta = $process.StartTime.ToUniversalTime() - $current[0].CreationDate.ToUniversalTime()
      if ([Math]::Abs($identityDelta.Ticks) -gt 10) { throw "PID $processId changed since verification." }
      [PairPaperLauncher]::Interrupt($processId, $PID)
      if (-not $process.WaitForExit(15000)) { throw "PID $processId did not exit after Ctrl+Break; inspect the logs. No force stop was attempted." }
      if ($process.ExitCode -ne 0) { throw "PID $processId exited with code $($process.ExitCode); inspect $errLog." }
      "PAIR PAPER PID $processId stopped cleanly."
    } finally { $process.Dispose() }
    return
  }
  if ($owners.Count) { throw "Port $port is already occupied by PID(s) $($owners -join ', '); no process started." }
  if ($Action -eq 'Stop') { 'PAIR PAPER is already stopped.'; return }
  if ($Action -eq 'Status') { throw 'PAIR PAPER is not running for the selected config.' }

  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
  foreach ($path in @($log, $errLog)) {
    if (Test-Path -LiteralPath $path) { Move-Item -LiteralPath $path -Destination "$path.$stamp" }
  }
  $child = Start-Process -FilePath $Nagi -ArgumentList "pair -c `"$Config`"" `
    -WorkingDirectory $cfgDir -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError $errLog
  try {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    do {
      if ($child.HasExited) {
        $tail = (Get-Content -LiteralPath $errLog -Tail 5 -Encoding UTF8) -join "`n"
        throw "PAIR PAPER exited during startup ($($child.ExitCode)). $tail"
      }
      $owners = @(Get-PortOwners)
      if ($owners.Count -gt 1 -or ($owners.Count -eq 1 -and $owners[0] -ne $child.Id)) {
        throw "Port $port was taken by PID(s) $($owners -join ', ') during startup."
      }
      if ($owners.Count -eq 1) {
        $health = Get-PairHealth
        if ($health.ready) { Show-PairHealth $health $child.Id; return }
      }
      Start-Sleep -Milliseconds 500
    } while ($timer.Elapsed.TotalSeconds -lt 20)
    throw "PAIR PAPER PID $($child.Id) has not become ready; inspect $errLog. The launcher did not terminate it."
  } finally { $child.Dispose() }
} finally {
  if ($locked) { $mutex.ReleaseMutex() }
  $mutex.Dispose()
}

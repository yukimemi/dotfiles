# yukimemi's dotfiles

[yui]-managed dotfiles repository.

## Layout

```
.
├── config.toml                  # yui mount + hook config
├── home/                        # files mounted at ~ (`home/.zshrc` → ~/.zshrc)
│   ├── .config/
│   │   ├── .yuilink             # parent marker — junction the whole .config dir
│   │   └── <app>/
│   │       └── .yuilink         # per-app marker (Windows extras, OS filters, …)
│   ├── .claude/                 # global Claude Code settings
│   ├── .codex/                  # global Codex settings and custom skills
│   ├── .gemini/                 # global Gemini config
│   ├── .vscode/                 # global VSCode user settings
│   ├── .zshrc / .zshenv / …     # individual top-level dotfiles
│   └── …
└── .yui/
    └── bin/                     # hook scripts
        ├── mac-init.sh          # once / pre  / yui.os == 'macos'
        ├── brew-bundle.sh       # every / post / yui.os == 'macos'
        ├── setup-arch.sh        # onchange / post / installed Arch only
        ├── setup-wsl.sh         # onchange / post / yui.os == 'linux'
        ├── setup-openclaw.sh    # onchange / post / Linux + vars.openclaw
        ├── enable-openclaw.sh   # onchange / post / Linux + vars.openclaw
        └── windows-setup.ps1    # onchange / post / yui.os == 'windows'
```

`home/<X>` files / dirs link to `~/<X>`. Every `[[mount.entry]]` and
`[[hook]]` lives in `config.toml`.

## Initial bootstrap

### 1. Install yui first

No Rust, Homebrew, Scoop, or administrator privileges are needed to
install [yui]. The installers download the latest pre-built release.

**macOS (Apple Silicon) / Linux (x86_64)**

```sh
curl -fsSL https://raw.githubusercontent.com/yukimemi/yui/main/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
yui --version
```

The executable is installed to `~/.local/bin/yui`. The `export` above
applies to the current sh/bash/zsh session; add it to your shell's startup
file if needed. For fish, use `fish_add_path "$HOME/.local/bin"` instead.
Intel Mac is not supported by the installer.

**Windows (x86_64, PowerShell 5.1+)**

```powershell
irm https://raw.githubusercontent.com/yukimemi/yui/main/install.ps1 | iex
yui --version
```

The executable is installed to `%LOCALAPPDATA%\yui\bin\yui.exe`.
The installer updates the current PowerShell session and the user `PATH`;
reopen other terminals to pick up the change. For legacy Windows/.NET
TLS troubleshooting, see [yui's installation instructions](https://github.com/yukimemi/yui#install).

### 2. Get the dotfiles repository

Install Git, then clone this repository. Skip the clone if `~/dotfiles`
already exists. These commands work in sh/bash/zsh and PowerShell:

```sh
git clone https://github.com/yukimemi/dotfiles.git "$HOME/dotfiles"
```

### 3. Restore the existing secrets identity

This repository contains encrypted `*.age` files and uses Bitwarden
(`[secrets.vault]` in `config.toml`). Before the first apply, install the
[Bitwarden CLI](https://bitwarden.com/help/cli/), sign in, unlock the vault,
and set `BW_SESSION` as described in its documentation. Then:

```sh
yui secret unlock --source "$HOME/dotfiles"
```

Alternatively, securely restore the existing age identity to
`~/.config/yui/age.txt`. A new identity generated with `yui secret init`
cannot decrypt the existing secrets.

On Windows, also install PowerShell 7 (`pwsh`) before applying: the
`windows-setup` hook uses it.

## 既存環境: Zellij 設定の廃止（更新前）

旧版を適用済みの場合は、この変更を取り込む前に以下を実施してください。
テンプレートを削除して `yui render` を実行しても、生成済みの `config.kdl`
は消えません。削除される WASM プラグインを参照し続け、除外設定も外れるため、
設定やセッションを誤ってコミットするおそれがあります。

1. Zellij を終了します。旧チェックアウトで `yui list` を実行して配置先の候補を
   確認し、実際にリンクかどうか、どこを指しているかをファイルシステム上で
   確認します。既定は `~/.config/zellij`（`home_root` を変更した場合はその配下の
   `.config/zellij`）、Windows で `production = true` の場合は旧 `.yuilink`
   による `%APPDATA%/zellij` も対象です。
2. 親の `.config` リンク経由で見える旧ソース `home/.config/zellij/` を確認し、
   生成済みの `config/config.kdl` と、`sessions/`・`cache/` などの未追跡の
   ローカルデータ（無視対象も含む）を、チェックアウトおよび管理対象の配置先の
   外へ移します。旧ソース内の追跡ファイルに変更がある場合は、ステージ済みの
   変更も含めて管理外にバックアップし、内容を確認してから、該当ファイルだけを
   旧チェックアウトの `HEAD` の状態に戻します。変更を残したままだと更新時の
   削除が拒否されることがあります。復元したファイルは更新で削除されます。
3. Windows の追加配置先が旧ソースを指すジャンクションだと確認できた場合のみ、
   旧 `.yuilink` とソースが残っているうちに、そのジャンクションだけを解除します。
   親の `.config` リンクや、旧ソースとは独立した通常のディレクトリには触れません。
   退避と必要なリンク解除が済んでから更新してください。

## Apply

Use an explicit source path for the first apply; this works before
the dotfiles have configured your shell:

Review the `[[hook]]` entries in `config.toml` before applying. Hooks can
install software or change system configuration in addition to linking
your dotfiles.

```sh
yui list --source "$HOME/dotfiles"
yui apply --source "$HOME/dotfiles" --dry-run
yui apply --source "$HOME/dotfiles"
```

Once your shell is configured, from this repo:

```sh
yui list                # show every src→dst mapping
yui apply --dry-run     # preview
yui apply               # render templates + link targets + auto-absorb
yui status              # report drift
yui doctor              # environment sanity check
```

Per-machine app choices (`browser`, `editor`, `use_excel`, `openclaw`, `prompt`)
also live in `[vars]`; override them in the untracked `config.local.toml`.

## Arch desktop initialization

`.yui/bin/setup-arch.sh` installs the niri/Noctalia desktop packages, Japanese
input modules, Tailscale (`tailscale`, with `tailscaled.service` enabled for the
next boot but not started; once running, the operator is set to the current user and
niri autostarts `tailscale systray` into Noctalia's tray; authenticate with
`sudo tailscale up`; skipped on
WSL), Brave (`brave-bin`), and PlemolJP (`ttf-plemoljp-bin`). It runs
as the normal user through yay, with a full `-Syu` and normal package/AUR
review prompts. A missing yay is bootstrapped with `makepkg -si` after an
interactive review of the `yay-bin` recipe; an existing sudo-capable account
and working network on installed Arch are required. It does not install Arch
itself, partition disks, change passwords, or reboot. It also sets up the
uinput access key remappers need: a udev rule, loading the `uinput` module at
boot, and (only after you type `yes`) `input` group membership, which takes
effect after you log out and back in. Existing files are never overwritten.

The hook is `post` + `onchange`, gated by Linux and `vars.production`.
Because yui has no distro predicate, the script checks `/etc/os-release`
for exactly `ID=arch` before doing work; other distributions skip it.
The WSL hook separately checks the kernel and skips native Arch/Linux.
On Arch under WSL, the Arch hook preserves WSL-managed login/networking
instead of enabling native desktop system services.
Service inspection, including the chroot check, uses sudo: the latter may need
permission to inspect PID 1's root even though it is read-only.

Initialization is deliberately separate from yui-owned application settings:

- **greetd + tuigreet:** installed/configured only when no other installed,
  enabled or running display manager is found. Existing display-manager
  selections are preserved. A differing `/etc/greetd/config.toml` requires
  an explicit `yes` before a backup and atomic replacement. Changing an
  existing boot default to `graphical.target` needs its own confirmation.
  Login remains password-protected; no autologin is configured.
- **NetworkManager:** installed/enabled only when no enabled/running alternative
  manager/component (`systemd-networkd`, ConnMan, dhcpcd, netctl or iwd) is
  found. Existing networking is never disabled. System services are enabled
  for the next normal boot, never started or restarted by this script.
- **OMP:** when absent, the official `https://omp.sh/install` runs as the
  normal user. Existing working OMP installations are retained, not updated
  merely because this hook changed. Bash/Zsh PATH setup preserves existing
  settings and yui symlinks; edits to existing login files require `yes`
  and a backup. Bash's existing login-file precedence is respected.
- **Fcitx/Mozc:** a missing profile is atomically initialized with `keyboard-jp`
  and Mozc. Any existing profile is preserved, including a per-file symlink;
  concurrent first-run initialization cannot replace it. The mutable profile
  stays out of git. A new screenshot directory is private (0700); existing
  directories keep their permissions.

Normal package upgrade hooks still apply. User application settings remain in
`home/.config` and are not reset by this initializer. New session settings
take effect at the next login; the script does not interrupt the desktop.
Provider credentials are neither copied nor automatically authenticated.
The standalone `arch-niri-setup` installer is not called or required for this
installed-system desktop initialization; it must not overwrite yui's settings.

Run just this hook without applying unrelated hooks or decrypting secrets:

```sh
yui --source "$HOME/dotfiles" hooks run setup-arch
```

An unchanged successful script is skipped on subsequent applies. To deliberately
check for package updates again, use `hooks run setup-arch --force`.

Local preservation/policy regressions require no sudo, downloads or service
starts:

```sh
bash .yui/tests/setup-arch.sh
```

Real initialization smoke checks also exercised a private system root with
the real `install`/`systemctl`, explicit configuration/boot-target consent,
backups and manager conflicts, plus the actual official OMP installer in an
empty temporary HOME. These checks do not replace a new-machine boot,
greetd/PAM login or network-connection test.

On Arch/niri, `Super+B` and the XDG web associations use Brave.
`home/.config/brave-flags.conf` enables Wayland IME/text-input-v3 while keeping
the browser sandbox enabled. Chromium's existing profile and installation
are retained. The separate shun/F11 choice in `vars.browser` is left unchanged;
override it per machine in `config.local.toml` if needed.
Brave's own Sync is not Google Chrome Sync.

`home/.config/BraveSoftware/` contains browser profiles, cookies, passwords,
and Sync keys and is ignored by git. Never commit or copy those credentials
into setup storage; configure Sync yourself in the browser.

## OpenClaw on Linux

The `setup-openclaw` and `enable-openclaw` hooks additionally require
`vars.openclaw`. It defaults to `true` to retain other machines' existing
behavior. On a machine that does not use OpenClaw, set this in the git-ignored
`config.local.toml`:

```toml
[vars]
openclaw = false
```

Both hooks then skip, including with `hooks run --force`; no private checkout,
configuration links or service activation are attempted. This does not stop
or remove an already installed service. Keep the setting machine-local so
other Linux deployments are not disabled.

## Blocking editor callbacks

With `EDITOR=todoke`, supported agent prompt files (Claude Code, Codex, Gemini,
Antigravity, OpenCode, Kimi Code and omp) and Git/SVN/Hg editor callbacks open
in the lightweight `nvim-editor` app. The caller waits until Neovim exits;
ordinary files still use todoke's GUI route.

After `yui apply`, sync the dedicated rvpm profile once:

```powershell
$env:NVIM_APPNAME = "nvim-editor"
rvpm sync
Remove-Item Env:NVIM_APPNAME
```

On POSIX shells, use `NVIM_APPNAME=nvim-editor rvpm sync`. The profile loads
`rvpm.nvim` and `markdown-toggle.nvim`. It reuses the normal profile's
`before.lua`, `after.lua`, and both plugins' `after.lua` hooks via `dofile`.
The rvpm plugin list, plugin caches, and Neovim state stay separate.

## Templates

These files use Tera (`*.tera` → `*.<ext>` rendered as a sibling):

- `home/.config/shun/config.yui.toml.tera` — the per-machine shun apps: the
  F11 browser hotkey from `vars.browser` (edge / brave / chrome / comet),
  Ctrl+F12 from `vars.chat` (teams / discord; default: teams), and the F9
  Excel hotkey when `vars.excel` is true. Teams remains unbound on Linux;
  Discord's shortcut works on all three platforms. shun merges every
  `config.*.toml` after `config.toml`, so `config.toml` itself is a plain
  linked file: `/config` in shun edits the tracked source directly.
- `home/.config/todoke/todoke.yui.toml.tera` — the GUI editor
  (`vars.editor`: neovide / nvim-qt / nvim) as todoke's `vars.gui`.
  `todoke.toml` pulls it in with `include`, so it is a plain linked file and
  every template token in it is todoke's own.

Select the Ctrl+F12 app in the git-ignored `config.local.toml`:

```toml
[vars]
chat = "discord" # or "teams"
```

Run `yui apply` to regenerate the config.

Rendered files are written next to the `.tera` source and added to a
managed section of `.gitignore` automatically.

### Git push hook output

If `yui init --git-hooks` installs a `.git/hooks/pre-push` hook, keep its
render check but send all diagnostics to stderr:

```sh
exec yui render --check >&2
```

This leaves stdout clean for `jj git push` to parse Git's porcelain output.
Without the redirect, yui's render log can cause `Git push output unfamiliar`
even after the remote was updated successfully. Recheck the redirect after
reinstalling the generated hooks; `.git/hooks` is not tracked.

## Magi persona icons

`home/.config/magi/config.toml` sets display-only icons for all eight built-in
personas; their names and voice prompts remain unchanged. The images are
192×192 face crops from Bandai's Niformation Evangelion artwork; sources and
private-use terms are recorded beside the settings.

Only `home/.config/magi/icons/*.png.age` belongs in version control.
`yui apply` decrypts the ignored `.png` siblings, which magi reads from
`~/.config/magi/icons/` on every OS. To replace one, update its PNG and run
`yui secret encrypt --force home/.config/magi/icons/<id>.png`.
Encryption does not grant permission to redistribute the artwork or key.

## Wallpaper-driven desktop colors

Noctalia uses the active wallpaper to generate an **M3 Content** palette in
dark mode. Built-in templates apply it to niri, Alacritty, GTK 3 and GTK 4.
Noctalia and niri reload their colors live, as does Alacritty; GTK applications
may need to be restarted to pick up regenerated CSS. Browser content and
editor colorschemes are not changed. Brave's separate community theme is not
enabled because it requires extension setup and a manual update or restart.

- **Super+Ctrl+W:** open the wallpaper picker.
- **Super+Ctrl+Shift+W:** choose a random wallpaper from the configured folder.
- Put images in `~/Pictures/Wallpapers/noctalia-demo`, or change
  `[wallpaper].directory` in `home/.config/noctalia/config.toml`.
  Random wallpaper rotation runs every 30 minutes. Change
  `[wallpaper.automation].interval_seconds` in the same config to adjust the
  interval (`1800` = 30 minutes); set `enabled = false` there to stop rotation.

You can also select a wallpaper from the terminal:

```sh
noctalia msg wallpaper-set "$HOME/Pictures/Wallpapers/noctalia-demo/01-green-forest-path.jpg"
```

Settings selected in the GUI/IPC override the source config. If a previously
selected fixed palette is still active, switch it back with
`noctalia msg color-scheme-set wallpaper m3-content`.

The generated `niri/noctalia.kdl`, `alacritty/themes/noctalia.toml`, and
`gtk-{3,4}.0/noctalia.css` stay out of git; their imports remain managed here.
The niri include is optional until Noctalia generates its first palette.
Wallpapers are local assets, not committed to this repository. The initial
six-image selection comes from
[KDE's wallpaper collection](https://github.com/KDE/plasma-workspace-wallpapers);
author, license, and source links accompany the downloaded images in
`~/Pictures/Wallpapers/noctalia-demo/SOURCES.txt`.

## Desktop animations

`home/.config/niri/config.kdl` uses underdamped springs for window opening,
movement, resizing, workspace switching and Overview. Windows pop in with a
small overshoot; closing windows tilt, fall and fade over 260 ms. The closing
shader is adapted from
[niri's official falling-window example](https://niri-wm.github.io/niri/examples/close_custom_shader.frag).
Custom shader interfaces are not guaranteed across niri versions.

`home/.config/noctalia/config.toml` keeps shell animations enabled at 1.1×
normal speed. Wallpaper changes randomly use `disc`, `wipe` or `zoom`, each
lasting 1000 ms. Automatic wallpaper rotation uses these same transitions.

Try a new terminal with **Super+T**, close that new terminal with **Super+Q**,
switch workspaces with **Super+PageUp/PageDown**, and toggle Overview with
**Super+O**. **Super+Ctrl+Shift+W** demonstrates a random wallpaper transition.
These settings reload without logging out.

For less bounce, move the niri springs' `damping-ratio` toward `1.0`.
Remove the `window-close` override to restore niri's normal close animation;
set Noctalia's wallpaper `transition = ["fade"]` for a quieter transition.

## Alacritty font

`home/.config/alacritty/alacritty.toml` uses **PlemolJP Console NF**.
Install that font family on each machine separately; on Arch it is included in
the AUR package `ttf-plemoljp-bin`. Font binaries are not stored in this repo.

The legacy YAML was migrated with `alacritty migrate`; the existing 13pt size,
padding, opacity, and cursor settings were retained. Live reload now uses
`[general].live_config_reload`. With the `.config` directory link already
applied, new Alacritty processes read the TOML directly without another
`yui apply`.

## Shikigami AI messages

The PowerShell profile, `home/.zshenv` and Windows setup's user environment all set
`SHIKIGAMI_AI_CMD` to OMP with `anthropic/claude-haiku-5-5` and thinking off.
On macOS/Linux GUI launches (Neovide via shun/todoke) do not run PowerShell and
inherit only launchd's minimal environment, but Neovide starts nvim through a
login zsh that reads `.zshenv`, so the variables are defined there (not in
`.zshrc`). `SHIKIGAMI_DIFF_FILTER` is set the same way.
Shikigami pipes the selected change's diff to stdin; `Ctrl-g` in a description
prompt requests one short English commit summary. Built-in tools, discovered
extensions/rules/skills and session saving are disabled for this command.
The model is explicit: missing Anthropic access fails instead of selecting
another model. Interactive OMP's normal model setting is not changed.

OMP must be on PATH and Anthropic access configured separately on each machine,
for example with `omp login anthropic` or an `ANTHROPIC_API_KEY` supplied by
your credential manager. Claude CLI credentials are not migrated by this
configuration. Never store provider credentials in the repository.

Restart PowerShell and shikigami after applying: shikigami reads the command
once at startup. The Windows setup also updates the persisted user environment;
other existing terminals need to be reopened to see that update.

## PowerShell prompt

The first line shows the current directory (`$HOME` is abbreviated to `~`)
and, in a jj workspace, the change ID and status. PSReadLine fills in the
status when idle, without delaying the prompt. Long paths are shortened on
the left so input stays on the second line, where the hostname replaces
the OS icon. The path is blue, jj status is magenta, and the hostname is
cyan. Pink `➤` means vi insert mode; green `◀◀` means normal mode.

PowerShell no longer uses `vars.prompt`; zsh and nushell still use Starship.

## PowerShell tool auto-install

The lazily loaded PowerShell profile (`LazyProfile.psm1`, active from the first
prompt) registers a command-not-found handler for my own Rust tools (the list
is `$script:YukimemiTools` in that file). Typing one of them at the prompt when it is
missing asks `[Y/n]`, downloads the latest GitHub release binary for the
current platform (Windows x64, Linux x64, macOS arm64) into `~/.local/bin`,
and runs the command. Scripts and `Get-Command` calls from scripts never
trigger it. To install Engawa without starting the chat, type `engawa --version`
and accept the prompt. On platforms without a release binary, install it
with `cargo install engawa-chat`.

PowerShell's fuzzy pickers use `kiri` for file selection (`fe`), directory
history (`j`), directory and repository selection (`jd`, `ghl`, `gsl`),
and trash (`r`), plus Zeno snippets (`Ctrl+s`). Type `kiri --version`
to install it on first use.

Windows setup leaves `renri` and `omp-deck` to this first-use installer. It
uses the same GitHub release installer without prompting for missing
`todoke` (`EDITOR` and Shun), `shikigami` (Neovim), `shoka` (Magi's
auto-clone), and `kagi` (the logon task). Setup adds `~/.local/bin` to the
Windows user `PATH` so these callers can find the binaries without PowerShell.

## Yazi rename shortcuts

`r`, `R`, `I`, `A`, and `C` delegate to Yazi's `rename` action through
`augment-command.augment`. The current pinned plugin no longer ships
`augment-command.rename`. Restart Yazi after changing `keymap.toml`.

## Runtime state

Apps that write into `~/.config/<app>/` write into this repo through
the junction. Per-machine state (atuin db, copyq logs, gh OAuth,
shun history, opencode `node_modules`, …) lives on disk so the apps
keep working, but is excluded from git via `.gitignore` so it never
ends up in commits.

## License

Personal config — no claim to fitness for any purpose. Borrow what's
useful, leave the rest.

[yui]: https://github.com/yukimemi/yui

-- shun の F12 から `nvim -l` で実行する (Windows 専用)。
--   Neovide が未起動      : 起動して :NorenToggle
--   Neovide が非アクティブ: アクティブにして noren を表示 (表示中でも隠さない)
--   Neovide がアクティブ  : :NorenToggle
-- detach 中の persist セッションに再接続するのは :NorenToggle だけ (:Noren は新規作成)。
-- pipe は todoke の group "default" と同じ。
local pipe = [[\\.\pipe\nvim-todoke-default]]

local ffi = require("ffi")
ffi.cdef([[
  typedef int (__stdcall *NorenEnumWindow)(void* hwnd, intptr_t data);
  int EnumWindows(NorenEnumWindow visit, intptr_t data);
  void* GetForegroundWindow(void);
  unsigned long GetWindowThreadProcessId(void* hwnd, unsigned long* pid);
  unsigned long GetCurrentThreadId(void);
  int AttachThreadInput(unsigned long thread, unsigned long target, int attach);
  int BringWindowToTop(void* hwnd);
  int SetForegroundWindow(void* hwnd);
  void* GetWindow(void* hwnd, unsigned int command);
  intptr_t GetWindowLongPtrW(void* hwnd, int index);
  int IsWindowVisible(void* hwnd);
  int IsIconic(void* hwnd);
  int ShowWindow(void* hwnd, int command);
  void* OpenProcess(unsigned long access, int inherit, unsigned long pid);
  int QueryFullProcessImageNameA(void* process, unsigned long flags, char* name, unsigned long* size);
  int CloseHandle(void* handle);
]])

local user32 = ffi.load("user32")
local pid = ffi.new("unsigned long[1]")
local name, size = ffi.new("char[1024]"), ffi.new("unsigned long[1]")

local function is_neovide(hwnd)
  if hwnd == nil or user32.GetWindowThreadProcessId(hwnd, pid) == 0 then
    return false
  end
  local process = ffi.C.OpenProcess(0x1000, 0, pid[0]) -- PROCESS_QUERY_LIMITED_INFORMATION
  if process == nil then
    return false
  end
  size[0] = ffi.sizeof(name)
  local ok = ffi.C.QueryFullProcessImageNameA(process, 0, name, size)
  ffi.C.CloseHandle(process)
  return ok ~= 0 and ffi.string(name, size[0]):lower():match("\\neovide%.exe$") ~= nil
end

local function focus_neovide()
  local GW_OWNER, GWL_EXSTYLE, WS_EX_TOOLWINDOW = 4, -20, 0x80
  local target
  local visit = ffi.cast("NorenEnumWindow", function(hwnd)
    -- Neovide の winit イベント用ウィンドウは前面化の対象外。
    if user32.IsWindowVisible(hwnd) == 0 or user32.GetWindow(hwnd, GW_OWNER) ~= nil
        or bit.band(tonumber(user32.GetWindowLongPtrW(hwnd, GWL_EXSTYLE)), WS_EX_TOOLWINDOW) ~= 0
        or not is_neovide(hwnd) then
      return 1
    end
    if target ~= nil then
      target = nil -- 複数候補がある場合は shun の関連付けに任せる。
      return 0
    end
    target = hwnd
    return 1
  end)
  local found = user32.EnumWindows(visit, 0) ~= 0
  visit:free()
  if not found or target == nil then
    return false
  end

  if user32.IsIconic(target) ~= 0 then
    user32.ShowWindow(target, 9) -- SW_RESTORE
  end
  if user32.GetForegroundWindow() == target or user32.SetForegroundWindow(target) ~= 0 then
    return true
  end

  -- バックグラウンド起動では、前面ウィンドウの入力キュー経由で前面化する。
  local fg = user32.GetForegroundWindow()
  local foreground_thread = fg ~= nil and user32.GetWindowThreadProcessId(fg, nil) or 0
  local current_thread = ffi.C.GetCurrentThreadId()
  if foreground_thread == 0 or foreground_thread == current_thread
      or user32.AttachThreadInput(current_thread, foreground_thread, 1) == 0 then
    return false
  end
  user32.BringWindowToTop(target)
  local focused = user32.SetForegroundWindow(target) ~= 0
  user32.AttachThreadInput(current_thread, foreground_thread, 0)
  return focused
end

-- 表示中の noren があれば :Noren でフォーカス、なければ :NorenToggle
local SHOW = [[
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "noren" then
      return vim.cmd("Noren")
    end
  end
  vim.cmd("NorenToggle")
]]

local connected, chan = pcall(vim.fn.sockconnect, "pipe", pipe, { rpc = true })
if not connected or chan == 0 then
  vim.uv.spawn("neovide", { args = { "--", "--listen", pipe, "-c", "NorenToggle" }, detached = true })
  return
end

if is_neovide(user32.GetForegroundWindow()) then
  vim.fn.rpcrequest(chan, "nvim_command", "NorenToggle")
else
  if not focus_neovide() then
    -- 前面化できなかった場合だけ shun の F10 (Neovide, activate) を使う。
    local shun = vim.fn.exepath("shun")
    if shun == "" then
      shun = vim.env.LOCALAPPDATA .. "/shun/shun.exe"
    end
    vim.system({ shun, "hotkey", "F10" }):wait()
  end
  vim.fn.rpcrequest(chan, "nvim_exec_lua", SHOW, {})
end
vim.fn.chanclose(chan)

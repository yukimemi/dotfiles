-- shun の F12 から `nvim -l` で実行する (Windows 専用)。
--   Neovide が未起動      : 起動して :NorenToggle
--   Neovide が非アクティブ: アクティブにして noren を表示 (表示中でも隠さない)
--   Neovide がアクティブ  : :NorenToggle
-- detach 中の persist セッションに再接続するのは :NorenToggle だけ (:Noren は新規作成)。
-- pipe は todoke の group "default" と同じ。
local pipe = [[\\.\pipe\nvim-todoke-default]]

local ffi = require("ffi")
ffi.cdef([[
  void* GetForegroundWindow(void);
  unsigned long GetWindowThreadProcessId(void* hwnd, unsigned long* pid);
  void* OpenProcess(unsigned long access, int inherit, unsigned long pid);
  int QueryFullProcessImageNameA(void* process, unsigned long flags, char* name, unsigned long* size);
  int CloseHandle(void* handle);
]])

local function neovide_focused()
  local pid = ffi.new("unsigned long[1]")
  local user32 = ffi.load("user32")
  user32.GetWindowThreadProcessId(user32.GetForegroundWindow(), pid)
  local process = ffi.C.OpenProcess(0x1000, 0, pid[0]) -- PROCESS_QUERY_LIMITED_INFORMATION
  if process == nil then
    return false
  end
  local name, size = ffi.new("char[1024]"), ffi.new("unsigned long[1]", 1024)
  local ok = ffi.C.QueryFullProcessImageNameA(process, 0, name, size)
  ffi.C.CloseHandle(process)
  return ok ~= 0 and ffi.string(name, size[0]):lower():match("\\neovide%.exe$") ~= nil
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

if neovide_focused() then
  vim.fn.rpcrequest(chan, "nvim_command", "NorenToggle")
else
  -- 最小化の復元と前面化は shun の F10 (Neovide, activate) に任せる
  vim.system({ "shun", "hotkey", "F10" }):wait()
  vim.fn.rpcrequest(chan, "nvim_exec_lua", SHOW, {})
end
vim.fn.chanclose(chan)

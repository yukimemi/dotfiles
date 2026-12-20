-- =============================================================================
-- File        : after.lua
-- Author      : yukimemi
-- Last Change : 2026/05/31 17:07:56.
-- =============================================================================

-- rvpm: open in terminal buffer, reuse if already running
local rvpm_buf = nil
local function rvpm_open()
  if rvpm_buf and vim.api.nvim_buf_is_valid(rvpm_buf) then
    local chan = vim.bo[rvpm_buf].channel
    local alive = chan and chan > 0 and vim.fn.jobwait({ chan }, 0)[1] == -1
    if alive then
      local wins = vim.fn.win_findbuf(rvpm_buf)
      if #wins > 0 then
        vim.api.nvim_set_current_win(wins[1])
      else
        vim.cmd("enew")
        vim.api.nvim_set_current_buf(rvpm_buf)
      end
      vim.cmd("startinsert")
      return
    end
    pcall(vim.api.nvim_buf_delete, rvpm_buf, { force = true })
    rvpm_buf = nil
  end
  vim.cmd("enew | terminal rvpm list")
  rvpm_buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = rvpm_buf,
    once = true,
    callback = function() rvpm_buf = nil end,
  })
  vim.cmd("startinsert")
end
vim.keymap.set("n", "<space>rp", rvpm_open, { silent = true, noremap = true })

-- Neovide
if vim.g.neovide then
  local font_name = "PlemolJP Console NF"
  vim.g.neovide_opacity = 0.95
  vim.g.neovide_floating_blur_amount_x = 2.0
  vim.g.neovide_floating_blur_amount_y = 2.0
  vim.g.neovide_remember_window_size = true
  vim.g.neovide_profiler = false
  vim.g.neovide_input_use_logo = true
  vim.g.neovide_cursor_vfx_mode = "railgun"
  vim.g.neovide_cursor_animate_in_insert_mode = true
  vim.g.neovide_cursor_animate_command_line = true

  if vim.fn.has("win32") == 1 then
    vim.o.guifont = font_name .. ":h10:#h-none"
    vim.o.guifontwide = font_name .. ":h10:#h-none"
  else
    vim.o.guifont = font_name .. ":h14:#h-none"
    vim.o.guifontwide = font_name .. ":h14:#h-none"
  end
end

-- Neovim-qt
if vim.fn.exists(":GuiFont") == 2 then
  vim.o.guifont = "PlemolJP Console NF:h10"
  vim.cmd("GuiFont! PlemolJP Console NF:h10")
end
if vim.fn.exists(":GuiTabline") == 2 then
  vim.cmd("GuiTabline 0")
end
if vim.fn.exists(":GuiPopupmenu") == 2 then
  vim.cmd("GuiPopupmenu 0")
end
if vim.fn.exists(":GuiScrollBar") == 2 then
  vim.cmd("GuiScrollBar 0")
end
if vim.fn.exists(":GuiWindowOpacity") == 2 then
  vim.cmd("GuiWindowOpacity 0.9")
end
--
-- Fallback colorscheme
vim.o.background = "dark"
vim.cmd("colorscheme habamax")

-- Auto create directory on save
vim.api.nvim_create_autocmd({ "BufWritePre" }, {
  group = vim.api.nvim_create_augroup("auto_create_dir", { clear = true }),
  callback = function(event)
    if event.match:match("^%w+://") then
      return
    end
    local dir = vim.fn.fnamemodify(event.match, ":p:h")
    if vim.fn.isdirectory(dir) == 0 then
      vim.fn.mkdir(dir, "p")
    end
  end,
})

-- Open current directory
local function open_directory()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or file:match("^%w+://") then
    return
  end
  local dir = vim.fn.fnamemodify(file, ":p:h")
  if vim.fn.isdirectory(dir) == 1 then
    vim.ui.open(dir)
  end
end
vim.keymap.set("n", "go", open_directory, { silent = true, noremap = true, desc = "Open current directory" })

local function project_lcd(automatic)
  local file = vim.api.nvim_buf_get_name(0)
  local is_file = vim.bo.buftype == "" and file ~= ""
  if automatic and not is_file then
    return
  end
  local start = is_file and vim.fs.dirname(file) or vim.fn.getcwd()
  local root = vim.fs.root(start, function(name)
    return name == ".jj" or name == ".git"
  end)
  if not root then
    if not automatic then
      vim.notify("No .jj or .git found above " .. start, vim.log.levels.WARN)
    end
    return
  end
  vim.cmd("lcd " .. vim.fn.fnameescape(root))
end

vim.api.nvim_create_user_command("ProjectLcd", function()
  project_lcd(false)
end, { desc = "Change window directory to the nearest jj or Git root" })

vim.api.nvim_create_autocmd("BufEnter", {
  group = vim.api.nvim_create_augroup("ProjectLcd", { clear = true }),
  desc = "Follow the current file's project root when project_lcd_auto is enabled",
  callback = function()
    -- Session files still resolve relative paths after BufEnter.
    if vim.g.project_lcd_auto == true and vim.g.SessionLoad ~= 1 then
      project_lcd(true)
    end
  end,
})

-- Resolve root-anchored ignore entries relative to their .gitignore for gf.
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = vim.api.nvim_create_augroup("gitignore_gf", { clear = true }),
  pattern = ".gitignore",
  callback = function(event)
    vim.keymap.set("n", "gf", function()
      local path = vim.fn.expand("<cfile>")
      if path:sub(1, 1) == "/" then
        local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(0))
        vim.cmd.edit(vim.fn.fnameescape(dir .. path))
      else
        vim.cmd.normal({ "gf", bang = true })
      end
    end, { buffer = event.buf, desc = "Open ignore entry relative to .gitignore" })
  end,
})

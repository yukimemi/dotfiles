-- =============================================================================
-- File        : after.lua
-- Author      : yukimemi
-- Last Change : 2026/05/31 00:00:00.
-- =============================================================================

require("chronicle").setup({
  notify = true,
  -- Keep the existing history location.
  read_path = "~/.cache/chronicle/read",
  write_path = "~/.cache/chronicle/write",
})

local function history(kind)
  local chronicle = require("chronicle")
  require("kiri").pick(chronicle[kind](), function(path)
    vim.cmd.edit({ args = { path } })
  end, { title = "Chronicle " .. kind, sort = "index:asc" })
end

vim.keymap.set("n", "mr", function() history("read") end, { desc = "Chronicle Read" })
vim.keymap.set("n", "mw", function() history("write") end, { desc = "Chronicle Write" })

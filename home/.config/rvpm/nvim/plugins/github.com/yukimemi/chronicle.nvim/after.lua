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

local history = require("kiri_source_chronicle")
vim.keymap.set("n", "mr", history.read, { desc = "Chronicle Read" })
vim.keymap.set("n", "mw", history.write, { desc = "Chronicle Write" })

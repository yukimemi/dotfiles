-- =============================================================================
-- File        : before.lua
-- Author      : yukimemi
-- Last Change : 2026/05/31 12:22:53
-- =============================================================================

vim.keymap.set("n", "<space>co", "<cmd>LumirisChange<cr>", { desc = "lumiris: change colorscheme" })
vim.keymap.set("n", "mL", function()
  vim.cmd.LumirisLike()
  vim.cmd.redrawstatus()
end, { desc = "lumiris: like this colorscheme" })
vim.keymap.set("n", "mh", "<cmd>LumirisHate<cr>", { desc = "lumiris: hate (exclude) this colorscheme" })
vim.keymap.set("n", "<space>Rd", "<cmd>LumirisToggle<cr>", { desc = "lumiris: toggle auto rotation" })

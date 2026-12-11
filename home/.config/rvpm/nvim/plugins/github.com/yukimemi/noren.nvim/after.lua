require("noren").setup({ persist = true })

vim.keymap.set({ "n", "t" }, "<F12>", "<cmd>NorenToggle<cr>", { silent = true, desc = "Toggle Noren" })
vim.keymap.set({ "n", "t" }, "<S-F12>", "<cmd>Noren!<cr>", { silent = true, desc = "Open New Noren Session" })

local history = require("kiri_source_chronicle")
vim.keymap.set("n", "mr", history.read, { desc = "Chronicle Read" })
vim.keymap.set("n", "mw", history.write, { desc = "Chronicle Write" })

local kiri = require("kiri")

kiri.setup({
  prewarm = true,
  ui_select = true,
})

local function files(lhs, cwd, desc)
  vim.keymap.set("n", lhs, function()
    kiri.files({ cwd = cwd and vim.fn.expand(cwd) or nil, hidden = true, respect_ignore = true })
  end, { desc = desc })
end

files("<space>ff", nil, "Kiri Find Files")
files("ms", "~/src", "Find src file")
files("md", "~/dotfiles", "Find dotfiles file")
files("<space>fc", "~/.cache", "Find Cache File")
vim.keymap.set("n", "<space>fr", kiri.resume, { desc = "Kiri Resume" })
files("mM", "~/.memolist", "Find memolist file")
vim.keymap.set("n", "mr", function()
  kiri.source("chronicle_read")
end, { desc = "Chronicle Read" })
vim.keymap.set("n", "mw", function()
  kiri.source("chronicle_write")
end, { desc = "Chronicle Write" })
files("mj", "~/.cache/junkfile", "Find junk file")
vim.keymap.set("n", "mb", function()
  kiri.files({ cwd = vim.fn.fnamemodify(vim.fn.bufname(), ":p:h"), hidden = true, respect_ignore = true })
end, { desc = "Find file on buffer dir" })

for _, lhs in ipairs({ "<space>/", "<space>sg" }) do
  vim.keymap.set("n", lhs, function()
    kiri.grep({ hidden = true, respect_ignore = true })
  end, { desc = "Kiri Grep" })
end

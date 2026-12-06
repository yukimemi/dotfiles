local kiri = require("kiri")

local suffix = vim.fn.has("win32") == 1 and ".exe" or ""
kiri.setup({
  bin = vim.fn.expand("~/src/github.com/yukimemi/kiri/target/debug/kiri" .. suffix),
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
files("mj", "~/.cache/junkfile", "Find junk file")
vim.keymap.set("n", "mb", function()
  kiri.files({ cwd = vim.fn.fnamemodify(vim.fn.bufname(), ":p:h"), hidden = true, respect_ignore = true })
end, { desc = "Find file on buffer dir" })

for _, lhs in ipairs({ "<space>/", "<space>sg" }) do
  vim.keymap.set("n", lhs, function()
    kiri.grep({ hidden = true, respect_ignore = true })
  end, { desc = "Kiri Grep" })
end

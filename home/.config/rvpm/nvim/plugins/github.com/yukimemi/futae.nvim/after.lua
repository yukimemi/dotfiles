local futae = require("futae")

futae.setup()

vim.keymap.set("n", "<up>", futae.toggle, { desc = "File tree of the working directory" })
vim.keymap.set("n", "<s-up>", function()
  futae.toggle({ float = true })
end, { desc = "Floating file tree of the working directory" })
vim.keymap.set("n", "<s-down>", function()
  futae.toggle_panes()
end, { desc = "Two file trees side by side" })
vim.keymap.set("n", "<c-up>", function()
  if vim.bo.filetype == "futae" then
    return futae.close()
  end
  local dir = vim.fn.expand("%:p:h")
  local is_file = vim.bo.buftype == "" and vim.fn.expand("%") ~= "" and vim.fn.isdirectory(dir) == 1
  futae.open({ dir = is_file and dir or nil })
end, { desc = "File tree of the current file's directory" })

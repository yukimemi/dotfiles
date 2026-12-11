if not vim.g.neovide then
  return
end

local saved, disabled

vim.api.nvim_create_user_command("OmpScrollAnimationOff", function()
  if not disabled then
    saved = vim.g.neovide_scroll_animation_length
    disabled = true
  end
  vim.g.neovide_scroll_animation_length = 0
end, { desc = "Disable Neovide scroll animation" })

vim.api.nvim_create_user_command("OmpScrollAnimationRestore", function()
  if disabled then
    vim.g.neovide_scroll_animation_length = saved
    saved, disabled = nil, false
  end
end, { desc = "Restore Neovide scroll animation" })

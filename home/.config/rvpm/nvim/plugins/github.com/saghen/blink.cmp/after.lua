-- =============================================================================
-- File        : after.lua
-- Author      : yukimemi
-- Last Change : 2026/04/20 01:10:06.
-- =============================================================================

require("blink.cmp").setup({
  keymap = {
    ['<C-f>'] = { 'hide', 'fallback' },
    ['<C-e>'] = { 'hide', 'fallback' },
    ['<Tab>'] = { 'select_and_accept', 'fallback' },
    ['<S-Tab>'] = false,
  },
  sources = {
    default = { 'buffer', 'path' },
  },
  completion = {
    list = {
      selection = {
        preselect = false,
        auto_insert = false,
      },
    },
    menu = { border = 'single' },
  },
  cmdline = {
    keymap = {
      ['<C-n>'] = { 'fallback_to_mappings' },
      ['<C-p>'] = { 'fallback_to_mappings' },
    },
    completion = {
      list = {
        selection = {
          preselect = false,
        },
      },
      menu = {
        auto_show = true,
      },
    },
  },
})

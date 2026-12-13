local c = {
  bg = "#191b29", surface = "#2a3044", fg = "#c0caf5",
  muted = "#8993b5", blue = "#7aa2f7", cyan = "#7dcfff",
  purple = "#bb9af7", green = "#9ece6a", orange = "#ff9e64",
  pink = "#f7768e", yellow = "#e0af68",
}

vim.o.termguicolors = true
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.showmode = false
vim.o.ruler = false

local highlights = {}
local function hl(name, fg, bg, bold)
  highlights[name] = { fg = fg, bg = bg, bold = bold }
  return name
end

local function accent(name, fg, bg, bold)
  return hl("IrodoriModern" .. name, fg, bg, bold)
end

local function paint(group, format)
  return "%#" .. group .. "#" .. format .. "%*"
end

local function pill(name, bg, fg)
  local body = accent(name, fg, bg, true)
  local cap = accent(name .. "Cap", bg, c.bg)
  return function(format)
    return {
      format = paint(cap, "") .. paint(body, " " .. format .. " ") .. paint(cap, ""),
    }
  end
end

hl("StatusLine", c.fg, c.bg)
hl("TabLineFill", c.fg, c.bg)
hl("TabLine", c.muted, c.bg)
hl("WinBar", c.fg, c.bg)
hl("WinBarNC", c.muted, c.bg)

local file_icons = {
  lua = "", markdown = "", md = "", python = "", py = "",
  rust = "", rs = "", javascript = "", js = "",
  typescript = "", ts = "", json = "", toml = "",
  yaml = "", yml = "", sh = "",
}

local function file_icon(buf, name)
  local icon = file_icons[vim.bo[buf].filetype]
  if icon then return icon end
  local ext = (name or vim.api.nvim_buf_get_name(buf)):match("%.([^./\\]+)$")
  return file_icons[ext] or ""
end

local modes = {
  n = { " NORMAL", c.blue },
  i = { " INSERT", c.green },
  v = { " VISUAL", c.purple },
  V = { " V-LINE", c.purple },
  ["\22"] = { " V-BLOCK", c.purple },
  s = { " SELECT", c.purple },
  S = { " S-LINE", c.purple },
  ["\19"] = { " S-BLOCK", c.purple },
  R = { " REPLACE", c.pink },
  c = { " COMMAND", c.yellow },
  t = { " TERMINAL", c.green },
  r = { " PROMPT", c.yellow },
  ["!"] = { " SHELL", c.orange },
  other = { " OTHER", c.orange },
}

local mode_blocks = {}
for key, mode in pairs(modes) do
  local name = "Mode" .. mode[1]:gsub("[^%w]", "")
  mode_blocks[key] = pill(name, mode[2], c.bg)(mode[1])
end

local diagnostic_icons = { error = "", warn = "", info = "", hint = "" }
local severity = vim.diagnostic.severity
vim.diagnostic.config({
  signs = { text = {
    [severity.ERROR] = diagnostic_icons.error,
    [severity.WARN] = diagnostic_icons.warn,
    [severity.INFO] = diagnostic_icons.info,
    [severity.HINT] = diagnostic_icons.hint,
  } },
})

local file = pill("File", c.surface, c.cyan)
local path_active = pill("PathActive", c.surface, c.cyan)
local path_inactive = pill("PathInactive", c.surface, c.muted)
local branch = accent("Branch", c.green, c.bg, true)
local muted = accent("Muted", c.muted, c.bg)
local number = accent("Number", c.muted, c.bg)
local current = accent("CurrentNumber", c.bg, c.blue, true)
local search = accent("PromptSearch", c.green, c.surface, true)
local level = vim.log.levels
hl("IrodoriTabActive", c.bg, c.purple, true)

-- Clear a custom group so a previous load cannot mask missing highlights support.
vim.api.nvim_set_hl(0, number, {})
require("irodori").setup({
  highlights = highlights,
  components = {
    buffers = {
      label = function(buf, name)
        return file_icon(buf, name) .. " " .. name
      end,
    },
    diagnostics = {
      labels = {
        error = diagnostic_icons.error .. " ",
        warn = diagnostic_icons.warn .. " ",
        info = diagnostic_icons.info .. " ",
        hint = diagnostic_icons.hint .. " ",
      },
    },
    vcs = {
      prefixes = { git = " ", jj = " jj " },
      hl = branch,
    },
  },
  statusline = {
    left = {
      function()
        return mode_blocks[vim.api.nvim_get_mode().mode:sub(1, 1)] or mode_blocks.other
      end,
      function(ctx) return file(file_icon(ctx.buf) .. " %<%t%m%r") end,
      "vcs",
    },
    center = {
      function(ctx)
        if ctx.width > 96 then
          local buf = vim.bo[ctx.buf]
          local encoding = buf.fileencoding ~= "" and buf.fileencoding or vim.o.encoding
          local bom = buf.bomb and " " or ""
          return { text = " " .. encoding .. bom .. "   " .. buf.fileformat, hl = muted }
        end
      end,
    },
    right = {
      "diagnostics",
      pill("Type", c.surface, c.purple)(" %y"),
      pill("Position", c.purple, c.bg)(" %l:%c"),
      pill("Progress", c.green, c.bg)(" %p%%"),
    },
  },
  tabline = {
    left = { pill("Brand", c.blue, c.bg)(" irodori"), "buffers" },
    right = { "tabs", pill("Session", c.surface, c.cyan)(" %{tabpagenr('$')}") },
  },
  winbar = {
    left = {
      function(ctx)
        local path = ctx.active and path_active or path_inactive
        return path(" %<%f%m%r")
      end,
    },
    right = {
      function(ctx)
        return { text = file_icon(ctx.buf) .. " " .. vim.bo[ctx.buf].filetype, hl = muted }
      end,
    },
  },
  statuscolumn = {
    left = {
      "sign",
      "fold",
      function(ctx)
        local focused = ctx.active and ctx.relnum == 0 and ctx.virtnum == 0
        local value = ctx.virtnum == 0 and (ctx.relnum == 0 and ctx.lnum or ctx.relnum) or ""
        return {
          format = "%=" .. (focused and " " or "") .. value .. " ",
          hl = focused and current or number,
        }
      end,
    },
  },
  cmdline = {
    width = 64,
    row = 0.25,
    border = "rounded",
    normal_hl = accent("PromptBody", c.fg, c.surface),
    icons = { [":"] = "", ["/"] = "", ["?"] = "", ["="] = "", [""] = "" },
    highlights = {
      [":"] = accent("PromptCommand", c.blue, c.surface, true),
      ["/"] = search,
      ["?"] = search,
      ["="] = accent("PromptExpression", c.purple, c.surface, true),
      [""] = accent("PromptInput", c.yellow, c.surface, true),
    },
  },
  notifications = {
    position = "top-right",
    border = "rounded",
    icons = {
      [level.TRACE] = "",
      [level.DEBUG] = "",
      [level.INFO] = diagnostic_icons.info,
      [level.WARN] = diagnostic_icons.warn,
      [level.ERROR] = diagnostic_icons.error,
    },
    highlights = {
      [level.TRACE] = accent("ToastTrace", c.muted),
      [level.DEBUG] = accent("ToastDebug", c.purple),
      [level.INFO] = accent("ToastInfo", c.cyan),
      [level.WARN] = accent("ToastWarn", c.yellow),
      [level.ERROR] = accent("ToastError", c.pink),
    },
  },
})

if not vim.api.nvim_get_hl(0, { name = number, create = false }).fg then
  local function apply_palette()
    for name, spec in pairs(highlights) do
      vim.api.nvim_set_hl(0, name, spec)
    end
  end

  apply_palette()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("IrodoriModernPalette", { clear = true }),
    callback = apply_palette,
  })
end


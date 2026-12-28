-- Written by ThemeSpace's core. See core.txt.
return function(c)
  vim.cmd("highlight clear")
  vim.o.termguicolors = true
  vim.api.nvim_set_hl(0, "Normal", { fg = c.foreground, bg = c.background })
  vim.api.nvim_set_hl(0, "NormalNC", { fg = c.foreground, bg = c.background })
  vim.api.nvim_set_hl(0, "NormalFloat", { fg = c.foreground, bg = c.elevated })
  vim.api.nvim_set_hl(0, "FloatBorder", { fg = c.border, bg = c.elevated })
  vim.api.nvim_set_hl(0, "WinSeparator", { fg = c.border })
  vim.api.nvim_set_hl(0, "SignColumn", { bg = c.background })
  vim.api.nvim_set_hl(0, "LineNr", { fg = c.muted })
  vim.api.nvim_set_hl(0, "CursorLineNr", { fg = c.accent })
  vim.api.nvim_set_hl(0, "CursorLine", { bg = c.hover })
  vim.api.nvim_set_hl(0, "Visual", { bg = c.selection, fg = c.selectionForeground })
  vim.api.nvim_set_hl(0, "Search", { bg = c.accentFill, fg = c.accentForeground })
  vim.api.nvim_set_hl(0, "IncSearch", { bg = c.accentFill, fg = c.accentForeground })
  vim.api.nvim_set_hl(0, "CurSearch", { bg = c.accentFill, fg = c.accentForeground })
  vim.api.nvim_set_hl(0, "StatusLine", { bg = c.surface, fg = c.foreground })
  vim.api.nvim_set_hl(0, "StatusLineNC", { bg = c.surface, fg = c.muted })
  vim.api.nvim_set_hl(0, "TabLine", { bg = c.surface, fg = c.muted })
  vim.api.nvim_set_hl(0, "TabLineSel", { bg = c.background, fg = c.foreground })
  vim.api.nvim_set_hl(0, "TabLineFill", { bg = c.surface })
  vim.api.nvim_set_hl(0, "Pmenu", { bg = c.elevated, fg = c.foreground })
  vim.api.nvim_set_hl(0, "PmenuSel", { bg = c.selection, fg = c.selectionForeground })
  vim.api.nvim_set_hl(0, "Comment", { fg = c.syntaxComment, italic = true })
  vim.api.nvim_set_hl(0, "String", { fg = c.syntaxString })
  vim.api.nvim_set_hl(0, "Number", { fg = c.syntaxNumber })
  vim.api.nvim_set_hl(0, "Constant", { fg = c.syntaxNumber })
  vim.api.nvim_set_hl(0, "Function", { fg = c.syntaxFunction })
  vim.api.nvim_set_hl(0, "Identifier", { fg = c.foreground })
  vim.api.nvim_set_hl(0, "Statement", { fg = c.syntaxKeyword })
  vim.api.nvim_set_hl(0, "Type", { fg = c.syntaxType })
  vim.api.nvim_set_hl(0, "Special", { fg = c.accent })
  vim.api.nvim_set_hl(0, "Error", { fg = c.error })
  vim.api.nvim_set_hl(0, "DiagnosticError", { fg = c.error })
  vim.api.nvim_set_hl(0, "DiagnosticWarn", { fg = c.warning })
  vim.api.nvim_set_hl(0, "DiagnosticInfo", { fg = c.info })
  vim.api.nvim_set_hl(0, "DiagnosticHint", { fg = c.muted })
  vim.api.nvim_set_hl(0, "DiffAdd", { bg = c.surface, fg = c.success })
  vim.api.nvim_set_hl(0, "DiffDelete", { fg = c.error })
  vim.api.nvim_set_hl(0, "DiffChange", { fg = c.warning })
  vim.api.nvim_set_hl(0, "@keyword", { fg = c.syntaxKeyword })
  vim.api.nvim_set_hl(0, "@string", { fg = c.syntaxString })
  vim.api.nvim_set_hl(0, "@number", { fg = c.syntaxNumber })
  vim.api.nvim_set_hl(0, "@function", { fg = c.syntaxFunction })
  vim.api.nvim_set_hl(0, "@type", { fg = c.syntaxType })
  vim.api.nvim_set_hl(0, "@comment", { fg = c.syntaxComment })
  vim.api.nvim_set_hl(0, "@variable", { fg = c.foreground })
  vim.api.nvim_set_hl(0, "@constant", { fg = c.syntaxNumber })
  vim.api.nvim_set_hl(0, "@operator", { fg = c.accent })
  vim.api.nvim_set_hl(0, "@punctuation", { fg = c.muted })
  vim.g.terminal_color_0 = c.ansi0
  vim.g.terminal_color_1 = c.ansi1
  vim.g.terminal_color_2 = c.ansi2
  vim.g.terminal_color_3 = c.ansi3
  vim.g.terminal_color_4 = c.ansi4
  vim.g.terminal_color_5 = c.ansi5
  vim.g.terminal_color_6 = c.ansi6
  vim.g.terminal_color_7 = c.ansi7
  vim.g.terminal_color_8 = c.ansi8
  vim.g.terminal_color_9 = c.ansi9
  vim.g.terminal_color_10 = c.ansi10
  vim.g.terminal_color_11 = c.ansi11
  vim.g.terminal_color_12 = c.ansi12
  vim.g.terminal_color_13 = c.ansi13
  vim.g.terminal_color_14 = c.ansi14
  vim.g.terminal_color_15 = c.ansi15
end

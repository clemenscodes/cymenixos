vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end
vim.o.background = "@mode@"
vim.g.colors_name = "palette"

local highlight = function(group, colors)
  vim.api.nvim_set_hl(0, group, colors)
end

highlight("Normal", { fg = "@foreground@", bg = "@background@" })
highlight("NormalFloat", { fg = "@foreground@", bg = "@surface@" })
highlight("FloatBorder", { fg = "@border@", bg = "@surface@" })
highlight("WinSeparator", { fg = "@border@" })
highlight("Visual", { bg = "@selection@" })
highlight("CursorLine", { bg = "@surface@" })
highlight("CursorLineNr", { fg = "@accent@", bold = true })
highlight("LineNr", { fg = "@subtext@" })
highlight("Comment", { fg = "@subtext@", italic = true })
highlight("Search", { fg = "@background@", bg = "@highlight@" })
highlight("IncSearch", { fg = "@background@", bg = "@accent@" })
highlight("Pmenu", { fg = "@foreground@", bg = "@surface@" })
highlight("PmenuSel", { fg = "@background@", bg = "@accent@" })
highlight("StatusLine", { fg = "@foreground@", bg = "@shadow@" })
highlight("StatusLineNC", { fg = "@subtext@", bg = "@shadow@" })
highlight("Title", { fg = "@accent@", bold = true })
highlight("Directory", { fg = "@accent@" })
highlight("ErrorMsg", { fg = "@error@" })
highlight("WarningMsg", { fg = "@warning@" })
highlight("DiagnosticError", { fg = "@error@" })
highlight("DiagnosticWarn", { fg = "@warning@" })
highlight("DiagnosticOk", { fg = "@success@" })
highlight("DiagnosticInfo", { fg = "@accent@" })
highlight("DiagnosticHint", { fg = "@subtext@" })
highlight("DiffAdd", { fg = "@success@" })
highlight("DiffChange", { fg = "@warning@" })
highlight("DiffDelete", { fg = "@error@" })
highlight("DiffText", { fg = "@background@", bg = "@warning@" })

vim.g.terminal_color_0 = "@regular_black@"
vim.g.terminal_color_1 = "@regular_red@"
vim.g.terminal_color_2 = "@regular_green@"
vim.g.terminal_color_3 = "@regular_yellow@"
vim.g.terminal_color_4 = "@regular_blue@"
vim.g.terminal_color_5 = "@regular_magenta@"
vim.g.terminal_color_6 = "@regular_cyan@"
vim.g.terminal_color_7 = "@regular_white@"
vim.g.terminal_color_8 = "@bright_black@"
vim.g.terminal_color_9 = "@bright_red@"
vim.g.terminal_color_10 = "@bright_green@"
vim.g.terminal_color_11 = "@bright_yellow@"
vim.g.terminal_color_12 = "@bright_blue@"
vim.g.terminal_color_13 = "@bright_magenta@"
vim.g.terminal_color_14 = "@bright_cyan@"
vim.g.terminal_color_15 = "@bright_white@"

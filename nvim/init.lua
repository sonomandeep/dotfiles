vim.g.mapleader = " "

require("options")
require("keymaps")
require("pack")
require("treesitter")
require("formatting")
require("lsp")
require("diagnostics")

vim.cmd.colorscheme("catppuccin")

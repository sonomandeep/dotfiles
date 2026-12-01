vim.opt.number = true
vim.opt.relativenumber = true

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.wrap = false
vim.opt.smartindent = true

vim.opt.splitright = true
vim.opt.splitbelow = true

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.laststatus = 3

vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undofile = true

vim.opt.clipboard:append("unnamedplus")
vim.opt.isfname:append("@-@")
-- vim.opt.guicursor = ""
vim.opt.termguicolors = true
vim.opt.scrolloff = 8

vim.opt.signcolumn = "yes"
-- vim.opt.cmdheight = 0

local indent_group = vim.api.nvim_create_augroup("LanguageIndent", {
       clear = true,
   })

   vim.api.nvim_create_autocmd("FileType", {
       group = indent_group,
       pattern = { "typescript", "typescriptreact", "javascript",
 "javascriptreact" },
       callback = function()
           vim.opt_local.expandtab = true
           vim.opt_local.tabstop = 2
           vim.opt_local.softtabstop = 2
           vim.opt_local.shiftwidth = 2
       end,
   })

   vim.api.nvim_create_autocmd("FileType", {
       group = indent_group,
       pattern = "go",
       callback = function()
           vim.opt_local.expandtab = false
           vim.opt_local.tabstop = 4
           vim.opt_local.softtabstop = 0
           vim.opt_local.shiftwidth = 4
       end,
   })

local yank_group = vim.api.nvim_create_augroup("HighlightYank", {
   clear = true,
})

vim.api.nvim_create_autocmd("TextYankPost", {
   group = yank_group,
   desc = "Highlight when yanking (copying) text",
   callback = function()
       vim.highlight.on_yank()
   end,
})

local function transparent_background()
       local groups = {
           "Normal",
           "NormalNC",
           "NormalFloat",
           "SignColumn",
           "EndOfBuffer",
       }

       for _, group in ipairs(groups) do
           vim.api.nvim_set_hl(0, group, { bg = "none" })
       end
   end

   vim.api.nvim_create_autocmd("ColorScheme", {
       group = vim.api.nvim_create_augroup("TransparentBackground", {
           clear = true,
       }),
       callback = transparent_background,
   })

   transparent_background()

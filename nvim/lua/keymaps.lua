-- replace selected text without yanking
vim.keymap.set("x", "p", [["_dP]], { desc = "Paste over selection without losing yanked text" })

-- delete selected text without saving in register
vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]], { desc = "Delete without yanking" })

vim.keymap.set("i", "jj", "<Esc>", { desc = "Leave insert mode" })
vim.keymap.set("n", "<C-c>", ":nohl<CR>", { desc = "Clear search highlight", silent = true })

vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move lines down in visual selection" })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "move lines up in visual selection" })

vim.keymap.set("v", "<", "<gv", { desc = "Unindent and keep selection" })
vim.keymap.set("v", ">", ">gv", { desc = "Indent and keep selection" })

-- fzf-lua pickers
vim.keymap.set("n", "<leader>?", function()
    require("fzf-lua").keymaps({
        show_desc = true,
        show_details = false,
    })
end, { desc = "Search keymaps" })

vim.keymap.set("n", "<leader>ff", function()
    require("fzf-lua").files()
end, { desc = "Find files in working directory" })

vim.keymap.set("n", "<leader>/", function()
    require("fzf-lua").live_grep()
end, { desc = "Search text in working directory" })

vim.keymap.set("n", "<leader>fb", function()
    require("fzf-lua").buffers()
end, { desc = "Find open buffers" })

-- Formatting
vim.keymap.set("n", "<leader>cf", function()
    require("conform").format({ async = true })
end, { desc = "Format buffer" })

-- Diagnostics
vim.keymap.set("n", "<leader>xx", function()
    require("fzf-lua").diagnostics_document()
end, { desc = "Find document diagnostics" })

vim.keymap.set("n", "<leader>xw", function()
    require("fzf-lua").diagnostics_workspace()
end, { desc = "Find workspace diagnostics" })

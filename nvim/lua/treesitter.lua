local treesitter = require("nvim-treesitter")

-- Install missing parsers asynchronously; already installed parsers are skipped.
treesitter.install({
    "go",
    "gomod",
    "gosum",
    "lua",
    "javascript",
    "typescript",
    "tsx",
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("TreesitterHighlight", { clear = true }),
    pattern = {
        "go", "gomod", "gosum", "lua",
        "javascript", "javascriptreact",
        "typescript", "typescriptreact",
    },
    callback = function(event)
        -- On the first run, the parser may still be downloading.
        pcall(vim.treesitter.start, event.buf)
    end,
})

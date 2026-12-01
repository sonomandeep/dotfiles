vim.diagnostic.config({
    virtual_text = true, -- Show messages beside the code
    signs = true,        -- Show indicators in the sign column
    underline = true,
    update_in_insert = false,
    severity_sort = true,
    float = {
        border = "rounded",
        source = "if_many",
    },
})

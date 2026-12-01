require("conform").setup({
	formatters_by_ft = {
		go = { "gofmt" },
		lua = { "stylua" },
	},
	format_on_save = {
		timeout_ms = 2000,
		lsp_format = "never",
	},
})

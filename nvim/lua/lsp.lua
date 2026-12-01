require("mason").setup()

require("mason-lspconfig").setup({
	ensure_installed = {
		"gopls",
		"lua_ls",
		"tsc",
		"tailwindcss",
		"cssls",
		"jsonls",
		"yamlls",
		"oxlint",
		"dockerls",
		"docker_compose_language_service",
	},
	automatic_enable = true,
})

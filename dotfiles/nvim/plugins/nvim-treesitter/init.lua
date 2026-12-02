-- Smarter syntax highlighting
-- `main` is the rewrite supporting Neovim 0.12+. The frozen `master` branch only
-- supports through 0.11 and breaks on 0.12 (its directives pass capture lists
-- where a single node is expected).
return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false, -- the main branch does not support lazy-loading
	build = ":TSUpdate",
	config = function()
		local treesitter = require("nvim-treesitter")
		treesitter.setup()

		-- Formerly `ensure_installed`. `jsonc` has no parser on the main branch;
		-- it reuses `json` (registered below).
		treesitter.install({
			"json",
			"json5",
			"jsonnet",
			"javascript",
			"typescript",
			"tsx",
			"jsdoc",
			"lua",
			"vim",
			"terraform",
			"regex",
			"nginx",
			"markdown",
			"markdown_inline",
			"git_rebase",
			"gitcommit",
			"dockerfile",
			"csv",
			"c_sharp",
			"bash",
			"astro",
		})

		vim.treesitter.language.register("json", "jsonc")

		-- Formerly the `highlight`/`indent` modules; both are opt-in on `main`.
		vim.api.nvim_create_autocmd("FileType", {
			callback = function(ev)
				local buf = ev.buf
				local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
				if not lang or not pcall(vim.treesitter.start, buf, lang) then
					return
				end
				if vim.treesitter.query.get(lang, "indents") then
					vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end,
		})
	end,
}

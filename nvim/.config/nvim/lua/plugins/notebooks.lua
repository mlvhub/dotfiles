return {
	-- =============================================================================
	-- NOTEBOOKS — molten-nvim (Jupyter kernels, outputs inline) + cell navigation
	-- Add these specs to the lazy.nvim plugin list in init.lua.
	--
	-- Also, at the top of init.lua (after the leader lines):
	--   REMOVE  vim.g.loaded_python3_provider = 0
	--   ADD     vim.g.python3_host_prog = vim.fn.expand("~/.local/share/nvim/venv/bin/python")
	-- =============================================================================

	-- Inline images at the desk (Kitty -> Zellij 0.45+). On the phone this fails
	-- to draw; text output still works.
	{
		"3rd/image.nvim",
		ft = { "python", "ocaml" },
		opts = {
			backend = "kitty",
			processor = "magick_cli", -- ImageMagick CLI, no luarocks needed
			max_width = 100,
			max_height = 30,
			max_height_window_percentage = 40,
			window_overlap_clear_enabled = true,
			integrations = { markdown = { enabled = false } }, -- render-markdown owns .md
		},
	},

	{
		"benlubas/molten-nvim",
		version = "^1",
		dependencies = { "3rd/image.nvim" },
		build = ":UpdateRemotePlugins",
		ft = { "python", "ocaml" },
		init = function()
			vim.g.molten_image_provider = "image.nvim"
			vim.g.molten_output_win_max_height = 20
			vim.g.molten_auto_open_output = false -- outputs as virtual text; ,no opens the window
			vim.g.molten_virt_text_output = true
			vim.g.molten_virt_lines_off_by_1 = true
			vim.g.molten_wrap_output = true
		end,
		keys = {
			{
				"}c",
				function()
					require("notebook-navigator").move_cell("d")
				end,
				desc = "Next cell",
			},
			{
				"{c",
				function()
					require("notebook-navigator").move_cell("u")
				end,
				desc = "Previous cell",
			},
			{ "<leader>ni", "<cmd>MoltenInit<cr>", desc = "Init kernel (pick)" },
			{ "<leader>nl", "<cmd>MoltenEvaluateLine<cr>", desc = "Run line" },
			{ "<leader>nv", ":<C-u>MoltenEvaluateVisual<cr>gv", mode = "v", desc = "Run selection" },
			{ "<leader>no", "<cmd>noautocmd MoltenEnterOutput<cr>", desc = "Enter output window" },
			{ "<leader>nh", "<cmd>MoltenHideOutput<cr>", desc = "Hide output" },
			{ "<leader>nd", "<cmd>MoltenDelete<cr>", desc = "Delete cell output" },
			{ "<leader>nx", "<cmd>MoltenInterrupt<cr>", desc = "Interrupt kernel" },
			{ "<leader>nX", "<cmd>MoltenRestart!<cr>", desc = "Restart kernel" },
			{ "<leader>ns", "<cmd>MoltenSave<cr>", desc = "Save outputs" },
			{
				"<leader>na",
				function()
					require("notebook_cells").add_cell("code", "below")
				end,
				desc = "Code cell below",
			},
			{
				"<leader>nA",
				function()
					require("notebook_cells").add_cell("code", "above")
				end,
				desc = "Code cell above",
			},
			{
				"<leader>nm",
				function()
					require("notebook_cells").add_cell("md", "below")
				end,
				desc = "Markdown cell below",
			},
			{
				"<leader>nM",
				function()
					require("notebook_cells").add_cell("md", "above")
				end,
				desc = "Markdown cell above",
			},
			{
				"<leader>ni",
				function()
					require("notebook_kernel").init()
				end,
				desc = "Init kernel (auto-detect .venv / _opam)",
			},
			{
				"<leader>nn",
				function()
					require("notebook_cells").run_and_next()
				end,
				desc = "Run cell, move to next",
			},
			{
				"<leader>nB",
				function()
					require("notebook_cells").run_all()
				end,
				desc = "Run all cells",
			},
		},
	},

	-- Cells by jupytext percent markers:   # %%  (python)    (* %% *)  (ocaml)
	{
		"GCBallesteros/NotebookNavigator.nvim",
		dependencies = { "echasnovski/mini.ai", "benlubas/molten-nvim" },
		ft = { "python", "ocaml" },
		keys = {
			{
				"<leader>nr",
				function()
					require("notebook-navigator").run_cell()
				end,
				desc = "Run cell",
			},
			{
				"]c",
				function()
					require("notebook-navigator").move_cell("d")
				end,
				desc = "Next cell",
			},
			{
				"[c",
				function()
					require("notebook-navigator").move_cell("u")
				end,
				desc = "Previous cell",
			},
			{
				"<leader>na",
				function()
					require("notebook-navigator").add_cell_below()
				end,
				desc = "Add cell below",
			},
			{
				"<leader>nA",
				function()
					require("notebook-navigator").add_cell_above()
				end,
				desc = "Add cell above",
			},
		},
		config = function()
			local nn = require("notebook-navigator")
			nn.setup({
				cell_markers = { python = "# %%", ocaml = "(* %% *)" },
				repl_provider = "molten",
				syntax_highlight = true,
			})
			-- `ih` / `ah` text objects: inside / around a cell
			require("mini.ai").setup({ custom_textobjects = { h = nn.miniai_spec } })
		end,
	},

	-- .ipynb files open as a percent script and save back as .ipynb
	{
		"GCBallesteros/jupytext.nvim",
		lazy = false,
		opts = {
			style = "percent",
			output_extension = "auto",
			force_ft = nil,
		},
	},

	-- Add to the which-key `spec`:
	--   { "<leader>n", group = "notebook" },
	--
	-- `]c` / `[c` are free: diagnostics use ]d / [d, hunks use ]h / [h.
}

return {
	"mfussenegger/nvim-dap",
	dependencies = {
		"leoluz/nvim-dap-go",
		"mfussenegger/nvim-dap-python",
		"rcarriga/nvim-dap-ui",
		"nvim-neotest/nvim-nio",
		"tpope/vim-fugitive",
	},
	config = function()
		require("dapui").setup()
		require("dap-go").setup()

		-- debugpy lives in the virtualenv Mason builds for it; fall back to the
		-- system interpreter (macOS has no bare `python`).
		local debugpy_python = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
		if not vim.uv.fs_stat(debugpy_python) then
			debugpy_python = vim.fn.exepath("python3") ~= "" and "python3" or "python"
		end
		require("dap-python").setup(debugpy_python)

		local dap, dapui = require("dap"), require("dapui")

		dap.listeners.before.attach.dapui_config = function()
			dapui.open()
		end
		dap.listeners.before.launch.dapui_config = function()
			dapui.open()
		end
		dap.listeners.before.event_terminated.dapui_config = function()
			dapui.close()
		end
		dap.listeners.before.event_exited.dapui_config = function()
			dapui.close()
		end

		vim.keymap.set("n", "<Leader>dt", ":DapToggleBreakpoint<CR>", { desc = "Debug: toggle breakpoint" })
		vim.keymap.set("n", "<Leader>dc", ":DapContinue<CR>", { desc = "Debug: start / continue" })
		vim.keymap.set("n", "<Leader>dx", ":DapTerminate<CR>", { desc = "Debug: terminate session" })
		vim.keymap.set("n", "<Leader>do", ":DapStepOver<CR>", { desc = "Debug: step over" })
		vim.keymap.set("n", "<Leader>di", ":DapStepInto<CR>", { desc = "Debug: step into" })
		vim.keymap.set("n", "<Leader>dO", ":DapStepOut<CR>", { desc = "Debug: step out" })
	end,
}

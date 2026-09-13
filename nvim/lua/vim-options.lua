-- basic settings
vim.cmd("set expandtab")

-- Diagnostic display configuration
vim.diagnostic.config({
	virtual_text = true,
	signs = true,
	underline = true,
	update_in_insert = false,
	severity_sort = true,
})
vim.cmd("set tabstop=2")
vim.cmd("set softtabstop=2")
vim.cmd("set shiftwidth=2")
vim.cmd("set relativenumber")
vim.cmd("set clipboard=unnamedplus")
vim.g.mapleader = "å"
vim.api.nvim_set_keymap('i', '<C-l>', '<Esc>la', { noremap = true, silent = true, desc = "Insert: move cursor one char right" })



-- Copilot mapping
vim.api.nvim_set_keymap('i', '<Leader><Tab>', 'copilot#Accept("<CR>")', { expr = true, silent = true, desc = "Copilot: accept inline suggestion" })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR><Esc>", { desc = "Search: clear highlight" })


vim.keymap.set("n", "<leader>gp", function()
  vim.cmd("silent !prettier --write " .. vim.fn.expand("%"))
  vim.cmd("edit!") -- reload the file after formatting
end, { desc = "Format: run Prettier on this file" })

-- Keybinds for Copilot chat
vim.keymap.set("n", "<leader>cc", "<cmd>CopilotChatOpen<CR>", { desc = "Copilot: open chat window" })
-- Copilot chat prompts:CopilotChatPrompts
vim.keymap.set("n", "<leader>cp", "<cmd>Copilot chat prompts<CR>", { desc = "Copilot: open chat prompt library" })


-- Set additional filetypes
vim.filetype.add({
  extension = {
    tfvars = "terraform-vars",
  }
})

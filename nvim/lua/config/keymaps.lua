-- Keymaps that do not belong to a plugin. Plugin keymaps live in their spec.
vim.keymap.set("i", "<C-l>", "<Esc>la", { silent = true, desc = "Insert: move cursor one char right" })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR><Esc>", { desc = "Search: clear highlight" })

return {
  {
    "nvim-telescope/telescope.nvim",
    tag = "0.1.5",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-telescope/telescope-ui-select.nvim",
      "rafi/telescope-thesaurus.nvim",
    },
    config = function()
      require("telescope").setup({
        extensions = {
          ["ui-select"] = {
            require("telescope.themes").get_dropdown({}),
          },
          thesaurus = {
            provider = "datamuse",
          },
        },
      })
      require("telescope").load_extension("ui-select")
      local builtin = require("telescope.builtin")
      vim.keymap.set("n", "<C-p>", builtin.find_files, { desc = "Find: files by name in cwd" })
      vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Find: grep text across project" })
      vim.keymap.set("n", "<leader>fk", builtin.keymaps, { desc = "Find: keybindings (this list)" })
      vim.keymap.set("n", "<leader>ft", "<cmd>Telescope thesaurus lookup<CR>", { desc = "Find: thesaurus for word under cursor" })
      vim.keymap.set("n", "<leader>fT", function()
        vim.ui.input({ prompt = "Thesaurus: " }, function(word)
          if word and word ~= "" then
            vim.cmd("Telescope thesaurus query word=" .. word)
          end
        end)
      end, { desc = "Find: thesaurus, prompt for a word" })
    end
  },
}


-- Telescope confs C = ctrl, leader = space

return {
  {
    "potamides/pantran.nvim",
    keys = {
      { "<leader>tr", mode = { "n", "x" }, desc = "Translate: operator over motion / visual selection" },
      { "<leader>trr", mode = "n", desc = "Translate: current line (accepts count)" },
      { "<leader>tt", "<cmd>Pantran<CR>", mode = "n", desc = "Translate: open interactive Pantran window" },
    },
    config = function()
      require("pantran").setup({
        -- Google's free fallback endpoint works without an API key (rate-limited)
        default_engine = "google",
        engines = {
          google = {
            -- keyless use goes through the fallback engine, which reads
            -- its defaults from this nested table
            fallback = {
              default_source = "auto",
              default_target = "fi",
            },
          },
        },
      })
      -- Google rate-limits translate.googleapis.com on shared/university
      -- IPs (HTTP 429), which makes the UI hang on silent retries. Use only
      -- the clients5 endpoint, which is not throttled the same way.
      local gfallback = require("pantran.engines.fallback.google")
      gfallback.urls = { "https://clients5.google.com/translate_a/t?client=dict-chrome-ex" }
      gfallback.setup()

      local pantran = require("pantran")
      local opts = { noremap = true, silent = true, expr = true }
      -- Operator: <leader>tr + motion (e.g. <leader>tris = translate sentence)
      vim.keymap.set("n", "<leader>tr", pantran.motion_translate, vim.tbl_extend("force", opts, { desc = "Translate: operator over motion" }))
      -- Translate current line (accepts a count: 3<leader>trr)
      vim.keymap.set("n", "<leader>trr", function()
        return pantran.motion_translate() .. "_"
      end, vim.tbl_extend("force", opts, { desc = "Translate: current line (accepts count)" }))
      -- Translate visual selection
      vim.keymap.set("x", "<leader>tr", pantran.motion_translate, vim.tbl_extend("force", opts, { desc = "Translate: visual selection" }))
    end,
  },
}

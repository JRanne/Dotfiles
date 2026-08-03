return {
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    config = function()
      local config = require("nvim-treesitter.configs")
      config.setup({
        ensure_installed = { "c", "lua", "vim", "vimdoc", "query", "markdown", "terraform", "go", "html", "css", "javascript", "typescript", "tsx", "python", "yaml", "json", "bash" },
        auto_install = true,
        highlight = {
          enable = true,
          disable = { "latex" },
        },
        indent = { enable = true },
      })
    end
  }
}


-- Treesitter is used for syntax support

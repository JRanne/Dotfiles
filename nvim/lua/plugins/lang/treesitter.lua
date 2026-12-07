-- Treesitter is used for syntax support.
-- The main branch is required for Neovim 0.12; the archived master branch
-- crashes on markdown injections there.
return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      -- Parsers are compiled locally: without the tree-sitter CLI and a C
      -- compiler the install fails, so skip it (see :checkhealth config).
      if vim.fn.executable("tree-sitter") == 1 and vim.fn.executable("cc") == 1 then
        require("nvim-treesitter").install({
          "c", "lua", "vim", "vimdoc", "query", "markdown", "markdown_inline",
          "terraform", "go", "html", "css", "javascript", "typescript", "tsx",
          "python", "yaml", "json", "bash",
        })
      end
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          if vim.bo[ev.buf].filetype ~= "tex" then
            pcall(vim.treesitter.start, ev.buf)
          end
          vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end,
      })
    end,
  },
}

-- Language servers and the external tools (formatters, debug adapters) that
-- Mason installs, so every machine gets the same set without a package manager.
local platform = require("config.platform")

-- Each server is installed by Mason and enabled, unless the runtime Mason
-- needs to install it (`requires`) is missing on this machine.
local servers = {
  { "lua_ls" },
  { "marksman" },
  { "texlab" },
  { "terraformls" },
  { "tflint" },
  { "rust_analyzer" },
  { "gopls", requires = "go" },
  { "bashls", requires = "npm" },
  { "pyright", requires = "npm" },
  { "jsonls", requires = "npm" },
  { "html", requires = "npm" },
  { "cssls", requires = "npm" },
  { "ts_ls", requires = "npm" },
  { "yamlls", requires = "npm" },
  { "tailwindcss", requires = "npm" },
}

-- Formatters for conform and adapters for nvim-dap (Mason package names).
local tools = {
  { "stylua" },
  { "prettier", requires = "npm" },
  { "black", requires = "python3" },
  { "isort", requires = "python3" },
  { "debugpy", requires = "python3" },
  { "goimports", requires = "go" },
  { "delve", requires = "go" },
}

local function available(list)
  local names = {}
  for _, item in ipairs(list) do
    if not item.requires or platform.has(item.requires) then
      names[#names + 1] = item[1]
    end
  end
  return names
end

-- Settings that differ from the defaults shipped by nvim-lspconfig.
local overrides = {
  terraformls = {
    filetypes = { "terraform", "terraform-vars" },
  },
  tflint = {
    filetypes = { "terraform", "terraform-vars" },
  },
  texlab = {
    settings = {
      texlab = {
        diagnostics = {
          -- Underfull boxes flood the buffer and hide real errors
          ignoredPatterns = { "^Underfull" },
        },
      },
    },
  },
  gopls = {
    cmd = { "gopls" },
    filetypes = { "go", "gomod", "gowork", "gotmpl" },
    root_markers = { "go.work", "go.mod", ".git" },
    settings = {
      gopls = {
        completeUnimported = true,
        usePlaceholders = true,
        staticcheck = true,
        analyses = {
          unusedparams = true,
          shadow = true,
          nilness = true,
          unusedwrite = true,
          useany = true,
        },
        hints = {
          assignVariableTypes = true,
          compositeLiteralFields = true,
          constantValues = true,
          functionTypeParameters = true,
          parameterNames = true,
          rangeVariableTypes = true,
        },
      },
    },
  },
  yamlls = {
    filetypes = { "yaml", "yml" },
    root_markers = { ".git" },
    settings = {
      yaml = {
        schemas = {
          ["https://json.schemastore.org/github-workflow.json"] = "/.github/workflows/*",
          ["https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/v1.30.0-standalone-strict/all.json"] = {
            "k8s/**/*.yaml",
            "k8s/**/*.yml",
            "kubernetes/**/*.yaml",
            "kubernetes/**/*.yml",
            "**/deployment*.yaml",
            "**/deployment*.yml",
            "**/service*.yaml",
            "**/service*.yml",
            "**/configmap*.yaml",
            "**/configmap*.yml",
          },
        },
        validate = true,
        completion = true,
        hover = true,
      },
    },
  },
}

return {
  {
    "neovim/nvim-lspconfig",
    lazy = false,
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      local capabilities = vim.lsp.protocol.make_client_capabilities()
      capabilities.textDocument.foldingRange = {
        dynamicRegistration = false,
        lineFoldingOnly = true,
      }
      capabilities = require("cmp_nvim_lsp").default_capabilities(capabilities)

      vim.lsp.config("*", { capabilities = capabilities })
      for name, config in pairs(overrides) do
        vim.lsp.config(name, config)
      end

      vim.keymap.set("n", "K", vim.lsp.buf.hover, { desc = "LSP: hover documentation" })
      vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "LSP: go to definition" })
      vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "LSP: code action" })
      vim.keymap.set("n", "<leader>r", vim.lsp.buf.rename, { desc = "LSP: rename symbol" })
    end,
  },
  {
    "williamboman/mason.nvim",
    lazy = false,
    opts = {},
  },
  {
    -- Installs the servers and enables every installed one (automatic_enable).
    "williamboman/mason-lspconfig.nvim",
    lazy = false,
    dependencies = { "williamboman/mason.nvim", "neovim/nvim-lspconfig" },
    opts = function()
      return { ensure_installed = available(servers) }
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    lazy = false,
    dependencies = { "williamboman/mason.nvim" },
    opts = function()
      return { ensure_installed = available(tools) }
    end,
  },
}

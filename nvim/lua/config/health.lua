-- :checkhealth config
local platform = require("config.platform")
local M = {}

-- { executable, what breaks without it, required? }
local tools = {
  { "git", "plugin installation", true },
  { "cc", "treesitter parser compilation", true },
  { "tree-sitter", "treesitter parser compilation", true },
  { "rg", "Telescope live grep", true },
  { "fd", "faster Telescope file search", false },
  { "npm", "markdown preview and the JS/TS, Python, Bash, HTML, CSS, JSON, YAML language servers", false },
  { "python3", "Python formatters and debugger (Mason builds them in a venv)", false },
  { "go", "gopls, goimports and the Go debugger", false },
  { "latexmk", "LaTeX compilation (vimtex)", false },
  { "biber", "LaTeX bibliographies", false },
  { "terraform", "Terraform formatting", false },
  { "claude", "the Claude Code terminal (sidekick)", false },
}

function M.check()
  local health = vim.health
  health.start("Platform")
  health.info(vim.uv.os_uname().sysname .. (platform.is_ssh and " (over SSH)" or ""))

  if vim.fn.has("nvim-0.12") == 1 then
    health.ok("Neovim " .. tostring(vim.version()))
  else
    health.error("Neovim 0.12 or newer is required, found " .. tostring(vim.version()))
  end

  health.start("External tools")
  for _, tool in ipairs(tools) do
    local exe, purpose, required = tool[1], tool[2], tool[3]
    if platform.has(exe) then
      health.ok(exe)
    elseif required then
      health.error(exe .. " not found: needed for " .. purpose)
    else
      health.warn(exe .. " not found: needed for " .. purpose)
    end
  end

  health.start("PDF viewer")
  local viewer = platform.pdf_viewer()
  if viewer == "general" then
    health.warn(
      (platform.is_mac and "Skim" or "zathura")
        .. " not found: PDFs open in the system default viewer, without SyncTeX"
    )
  else
    health.ok(viewer)
  end

  health.start("Clipboard")
  if vim.g.clipboard and vim.g.clipboard.name then
    health.info("provider: " .. vim.g.clipboard.name)
  else
    health.info("provider: Neovim default (see :checkhealth vim.provider)")
  end
end

return M

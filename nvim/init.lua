-- Entry point. Everything else lives in lua/config and lua/plugins.
if vim.fn.has("nvim-0.12") == 0 then
  vim.api.nvim_echo({
    {
      "This config needs Neovim 0.12 or newer (found " .. tostring(vim.version()) .. "). Nothing was loaded.",
      "ErrorMsg",
    },
  }, true, {})
  return
end

require("config.options")

-- Optional per-machine overrides in lua/local.lua (not in git). It runs before
-- the plugins load, so it can change the leader key or set vim.g flags.
local ok, err = pcall(require, "local")
if not ok and not tostring(err):find("module 'local' not found", 1, true) then
  vim.notify("lua/local.lua failed: " .. tostring(err), vim.log.levels.ERROR)
end

require("config.keymaps")
require("config.clipboard").setup()
require("config.lazy")

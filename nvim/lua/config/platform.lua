-- One place for every "which machine am I on" question.
local M = {}

local sysname = vim.uv.os_uname().sysname

M.is_mac = sysname == "Darwin"
M.is_linux = sysname == "Linux"
M.is_ssh = vim.env.SSH_TTY ~= nil or vim.env.SSH_CONNECTION ~= nil
M.is_wayland = vim.env.WAYLAND_DISPLAY ~= nil
M.is_headless = #vim.api.nvim_list_uis() == 0

---@param exe string
---@return boolean
function M.has(exe)
  return vim.fn.executable(exe) == 1
end

--- vimtex viewer: Skim on macOS, zathura on Linux, else the system opener.
---@return string
function M.pdf_viewer()
  if M.is_mac then
    if vim.uv.fs_stat("/Applications/Skim.app") then
      return "skim"
    end
  elseif M.has("zathura") then
    return "zathura"
  end
  return "general"
end

return M

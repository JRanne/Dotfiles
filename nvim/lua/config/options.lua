-- Leaders must be set before lazy.nvim reads any plugin spec.
vim.g.mapleader = "å"
vim.g.maplocalleader = ","

vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.relativenumber = true
vim.opt.clipboard = "unnamedplus"

vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  underline = true,
  update_in_insert = false,
  severity_sort = true,
})

vim.filetype.add({
  extension = {
    tfvars = "terraform-vars",
  },
})

-- Transparent background, reapplied whenever a colorscheme loads.
local function transparent()
  -- :highlight only changes the background; nvim_set_hl would drop the rest.
  vim.cmd("highlight Normal guibg=none ctermbg=none")
  vim.cmd("highlight NonText guibg=none ctermbg=none")
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("transparent_background", { clear = true }),
  callback = transparent,
  desc = "Keep the background transparent",
})

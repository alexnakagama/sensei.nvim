-- Minimal init for headless tests: this plugin + mini.nvim only.
vim.opt.rtp:append(".")
vim.opt.rtp:append("deps/mini.nvim")

if #vim.api.nvim_list_uis() == 0 then
  require("mini.test").setup()
end

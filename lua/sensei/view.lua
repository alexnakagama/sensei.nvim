---A read-only scratch split.

local M = {}

---Show `lines` in a scratch split; `q` closes it.
---@param lines string[]
function M.open(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].modifiable = false
  vim.keymap.set("n", "q", "<cmd>bwipeout<CR>", { buffer = buf, nowait = true })
  vim.cmd("split")
  vim.api.nvim_win_set_buf(0, buf)
end

return M

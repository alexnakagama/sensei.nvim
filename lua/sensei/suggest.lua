local config = require("sensei.config")
local stats = require("sensei.stats")

local M = {}

---@type table<string, number>
local last = {}

---Current time in ms. Replaceable in tests.
---@return number
function M._now()
  return vim.uv.hrtime() / 1e6
end

function M.reset()
  last = {}
end

---Show a hint, at most once per cooldown per rule.
---@param rule_id string
---@param msg string
---@return boolean emitted
function M.emit(rule_id, msg)
  local now = M._now()
  local prev = last[rule_id]
  if prev and now - prev < config.options.cooldown_ms then
    return false
  end
  last[rule_id] = now
  if config.options.stats then
    stats.hint(rule_id)
  end
  vim.schedule(function()
    vim.notify("[sensei] " .. msg, vim.log.levels.INFO)
  end)
  return true
end

return M

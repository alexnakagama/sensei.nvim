local config = require("sensei.config")
local stats = require("sensei.stats")

local M = {}

---@type table<string, number>
local last = {}
---@type number? time of the last hint of any rule
local last_any
---@type { id: string, text: string }? the last hint shown, kept in memory only
local shown

---Current time in ms. Replaceable in tests.
---@return number
function M._now()
  return vim.uv.hrtime() / 1e6
end

function M.reset()
  last, last_any, shown = {}, nil, nil
end

---@return { id: string, text: string }?
function M.last_hint()
  return shown
end

---Show a hint, at most once per cooldown per rule and once per gap overall.
---@param rule_id string
---@param msg string|fun(): string a function is only called for a shown hint
---@param scale? integer cooldown multiplier
---@param before? fun() run at once, only for a shown hint
---@return boolean emitted
function M.emit(rule_id, msg, scale, before)
  local now = M._now()
  local prev = last[rule_id]
  if prev and now - prev < config.options.cooldown_ms * (scale or 1) then
    return false
  end
  -- A hint dropped by the gap does not start its own cooldown.
  if last_any and now - last_any < config.options.gap_ms then
    return false
  end
  last[rule_id], last_any = now, now
  if config.options.stats then
    stats.hint(rule_id)
  end
  if before then
    before()
  end
  vim.schedule(function()
    local text = type(msg) == "function" and msg() or msg
    shown = { id = rule_id, text = text }
    vim.notify("[sensei] " .. text, vim.log.levels.INFO)
  end)
  return true
end

return M

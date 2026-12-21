local M = {}

---@class sensei.RepeatState
---@field key string|nil   key of the current run ("j" or "k")
---@field len integer      length of the current run
---@field last_ms number   timestamp of the last key in the run
---@field counted boolean  a count digit was typed, so the next j/k is not part of a run

---@class sensei.RepeatResult
---@field key string
---@field count integer

---@return sensei.RepeatState
function M.new_state()
  return { key = nil, len = 0, last_ms = 0, counted = false }
end

local DEFAULTS = { threshold = 4, idle_ms = 1000 }

---Take the finished run out of the state, if it reaches the threshold.
local function finish(state, threshold)
  local result
  if state.key and state.len >= threshold then
    result = { key = state.key, count = state.len }
  end
  state.key, state.len = nil, 0
  return result
end

---Feed one typed key. Returns a result when a run >= threshold ends.
---@param state sensei.RepeatState
---@param key string
---@param now_ms number
---@param opts? {threshold?: integer, idle_ms?: integer}
---@return sensei.RepeatResult|nil
function M.feed(state, key, now_ms, opts)
  local threshold = opts and opts.threshold or DEFAULTS.threshold
  local idle_ms = opts and opts.idle_ms or DEFAULTS.idle_ms

  local result
  -- An idle gap ends the run before this key is considered.
  if state.key and now_ms - state.last_ms > idle_ms then
    result = finish(state, threshold)
    state.counted = false
  end

  if key == "j" or key == "k" then
    if state.counted then
      -- This j/k consumes a count (`5j`): it never starts or extends a run.
      state.counted = false
    elseif state.key == key then
      state.len = state.len + 1
      state.last_ms = now_ms
    else
      result = finish(state, threshold) or result
      state.key, state.len, state.last_ms = key, 1, now_ms
    end
  elseif key:match("^%d$") then
    -- A count digit ends any run, and the next j/k carries that count.
    result = finish(state, threshold) or result
    state.counted = true
  else
    result = finish(state, threshold) or result
    state.counted = false
  end
  return result
end

return M

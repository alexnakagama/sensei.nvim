local M = {}

---@class sensei.RepeatState
---@field key string|nil   key of the current run
---@field len integer      length of the current run
---@field last_ms number   timestamp of the last key in the run
---@field counted boolean  a count digit was typed, so the next run key is not part of a run
---@field digits boolean   the previous key was a count digit (so `0` extends the count)

---@class sensei.RepeatResult
---@field key string
---@field count integer

---@class sensei.Rule
---@field id string
---@field new_state fun(): table
---@field reset fun(state: table)
---@field feed fun(state: table, key: string, now_ms: number, opts?: table): table|nil
---@field format fun(result: table): string
---@field hint_id fun(result: table): string  cooldown and stats id of a result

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

---@param id string
---@param keys string[]  keys whose repetition this rule watches
---@param format fun(result: sensei.RepeatResult): string
---@return sensei.Rule
function M.new(id, keys, format)
  local watched = {}
  for _, k in ipairs(keys) do
    watched[k] = true
  end

  local rule = { id = id, format = format }

  function rule.hint_id(result)
    return "repeat_" .. result.key
  end

  function rule.new_state()
    return { key = nil, len = 0, last_ms = 0, counted = false, digits = false }
  end

  function rule.reset(state)
    state.key, state.len, state.last_ms = nil, 0, 0
    state.counted, state.digits = false, false
  end

  ---Feed one typed key. Returns a result when a run >= threshold ends.
  function rule.feed(state, key, now_ms, opts)
    local threshold = opts and opts.threshold or DEFAULTS.threshold
    local idle_ms = opts and opts.idle_ms or DEFAULTS.idle_ms

    local result
    -- An idle gap ends the run before this key is considered.
    if state.key and now_ms - state.last_ms > idle_ms then
      result = finish(state, threshold)
      state.counted, state.digits = false, false
    end

    if watched[key] then
      state.digits = false
      if state.counted then
        -- This key consumes a count (`5j`): it never starts or extends a run.
        state.counted = false
      elseif state.key == key then
        state.len = state.len + 1
        state.last_ms = now_ms
      else
        result = finish(state, threshold) or result
        state.key, state.len, state.last_ms = key, 1, now_ms
      end
    elseif key:match("^%d$") and (key ~= "0" or state.digits) then
      -- A count digit ends any run; `0` only counts after another digit.
      result = finish(state, threshold) or result
      state.counted, state.digits = true, true
    else
      result = finish(state, threshold) or result
      state.counted, state.digits = false, false
    end
    return result
  end

  return rule
end

return M

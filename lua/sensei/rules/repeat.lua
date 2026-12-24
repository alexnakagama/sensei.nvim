local M = {}

---@class sensei.RepeatState
---@field key string|nil  command id of the current run
---@field arg string|nil  argument shared by the run
---@field len integer     length of the current run
---@field last_ms number  timestamp of the last command in the run

---@class sensei.RepeatResult
---@field key string      command id that was repeated
---@field count integer
---@field arg string|nil

---@class sensei.Rule
---@field id string
---@field new_state fun(): table
---@field reset fun(state: table)
---@field feed fun(state: table, cmd: sensei.Command, now_ms: number, opts?: table): table|nil  copy, don't keep `cmd`
---@field format fun(result: table, jump?: string, target?: string): string  `jump` names a jump plugin, `target` a motion
---@field jump? boolean  the hint can name a jump plugin
---@field context? boolean  the hint can name a motion to the spot the run reached
---@field insert? boolean  fed Insert-mode keys
---@field visual? boolean  fed Visual-mode commands
---@field hint_id fun(result: table): string  cooldown and stats id of a result

local DEFAULTS = { threshold = 4, idle_ms = 1000 }

---Take the finished run out of the state, if it reaches the threshold.
local function finish(state, threshold)
  local result
  if state.key and state.len >= threshold then
    result = { key = state.key, count = state.len, arg = state.arg }
  end
  state.key, state.arg, state.len = nil, nil, 0
  return result
end

---@param id string
---@param watch string[]|fun(cmd: sensei.Command): boolean  commands whose repetition this rule watches
---@param format fun(result: sensei.RepeatResult, jump?: string, target?: string): string
---@param threshold_key? string  option holding the minimum run length, `threshold` by default
---@return sensei.Rule
function M.new(id, watch, format, threshold_key)
  threshold_key = threshold_key or "threshold"
  if type(watch) ~= "function" then
    local ids = {}
    for _, k in ipairs(watch) do
      ids[k] = true
    end
    watch = function(cmd)
      return ids[cmd.id] == true
    end
  end

  local rule = { id = id, format = format }

  function rule.hint_id(result)
    return "repeat_" .. result.key
  end

  function rule.new_state()
    return { key = nil, arg = nil, len = 0, last_ms = 0 }
  end

  function rule.reset(state)
    state.key, state.arg, state.len, state.last_ms = nil, nil, 0, 0
  end

  ---Feed one command. Returns a result when a run >= threshold ends.
  function rule.feed(state, cmd, now_ms, opts)
    local threshold = opts and opts[threshold_key] or DEFAULTS.threshold
    local idle_ms = opts and opts.idle_ms or DEFAULTS.idle_ms

    local result
    -- An idle gap ends the run before this command is considered.
    if state.key and now_ms - state.last_ms > idle_ms then
      result = finish(state, threshold)
    end

    -- A counted command (`5j`) ends any run and never starts one.
    if cmd.counted or not watch(cmd) then
      result = finish(state, threshold) or result
    elseif state.key == cmd.id and state.arg == cmd.arg then
      state.len = state.len + 1
      state.last_ms = now_ms
    else
      result = finish(state, threshold) or result
      state.key, state.arg, state.len, state.last_ms = cmd.id, cmd.arg, 1, now_ms
    end
    return result
  end

  return rule
end

return M

---Tracks one quick Visual selection (`viwd`, `Vjjd`) and names the direct Normal
---form. Any key outside that grammar drops the selection until the next `v`/`V`.

---@class sensei.VisualCommand: sensei.Command
---@field keys string   what was typed (`viwd`)
---@field better string the Normal form (`diw`)

---@class sensei.VisualState
---@field start string|nil  "v" or "V" while a selection is tracked
---@field last number       time of the latest key, in milliseconds
---@field around string|nil "i" or "a"
---@field object string|nil
---@field motion string|nil "j" or "k"
---@field lines number      lines the motion moved
---@field count number|nil  count typed before the motion

local M = {}

-- The inner block objects are absent: on a multi-line block `vi(c` joins the
-- lines and `ci(` does not.
M.INNER_OBJECTS = { "w", "W", "p", "t", '"', "'", "`" }
M.AROUND_OBJECTS = { "w", "W", "p", "(", ")", "b", "[", "]", "<", ">", "t", '"', "'", "`" }
M.OBJECT_OPERATORS = { "d", "c", "y" }
M.LINE_OPERATORS = { "d", "c", "y", ">", "<", "=" }

local function set(list)
  local out = {}
  for _, k in ipairs(list) do
    out[k] = k
  end
  return out
end

local OBJECTS = { i = set(M.INNER_OBJECTS), a = set(M.AROUND_OBJECTS) }

-- Typed operator to the one in the Normal form.
local OBJECT_OPERATORS = set(M.OBJECT_OPERATORS)
local LINE_OPERATORS = set(M.LINE_OPERATORS)
OBJECT_OPERATORS.x, LINE_OPERATORS.x = "d", "d"

local MODES = { v = true, V = true }

---Whether a key typed in `mode` can belong to a tracked selection.
---@param mode string as in `nvim_get_mode()`, before the key is processed
---@return boolean
function M.accepts(mode)
  return MODES[mode] == true
end

---Forget the selection.
function M.reset(state)
  state.start, state.last, state.lines = nil, 0, 0
  state.around, state.object = nil, nil
  state.motion, state.count = nil, nil
end

---@return sensei.VisualState
function M.new_state()
  local state = {}
  M.reset(state)
  return state
end

---Begin a selection if `cmd` is an uncounted `v` or `V`, else forget it.
---@param cmd sensei.Command a finished Normal-mode command
---@param now_ms number
function M.start(state, cmd, now_ms)
  M.reset(state)
  if MODES[cmd.id] and not cmd.counted then
    state.start, state.last = cmd.id, now_ms
  end
end

local function emit(state, id, keys, better)
  M.reset(state)
  return { id = id, keys = keys, better = better, counted = false }
end

local function charwise(state, key)
  if not state.around then
    if OBJECTS[key] then
      state.around = key
      return
    end
  elseif not state.object then
    if OBJECTS[state.around][key] then
      state.object = key
      return
    end
  elseif OBJECT_OPERATORS[key] then
    local object = state.around .. state.object
    return emit(state, "visual_object", "v" .. object .. key, OBJECT_OPERATORS[key] .. object)
  end
  M.reset(state)
end

local function linewise(state, key)
  local op, motion, count = LINE_OPERATORS[key], state.motion, state.count
  if op then
    if motion then
      local typed = count and count .. motion or motion:rep(state.lines)
      local better = op .. (state.lines > 1 and state.lines or "") .. motion
      return emit(state, "visual_lines", "V" .. typed .. key, better)
    elseif not count then
      return emit(state, "visual_line", "V" .. key, op .. op)
    end
  elseif key == "j" or key == "k" then
    if not motion then
      state.motion, state.lines = key, count or 1
      return
    elseif motion == key and not count then
      state.lines = state.lines + 1
      return
    end
  elseif not motion and key:find("^%d$") and (count or key ~= "0") then
    state.count = (count or 0) * 10 + tonumber(key)
    return
  end
  M.reset(state)
end

---Feed one key typed in a Visual mode.
---@param key string
---@param now_ms number
---@param idle_ms number a longer pause drops the selection
---@return sensei.VisualCommand|nil cmd set when `key` applies a tracked operator
function M.feed(state, key, now_ms, idle_ms)
  if not state.start then
    return
  end
  if now_ms - state.last > idle_ms then
    M.reset(state)
    return
  end
  state.last = now_ms
  if state.start == "v" then
    return charwise(state, key)
  end
  return linewise(state, key)
end

return M

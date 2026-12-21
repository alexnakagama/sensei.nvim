---Two-key combos that have a one-key equivalent (`$a` is `A`).

---@class sensei.SequenceState
---@field prev string|nil  previous key, if it may start a pair
---@field last string|nil  previous key, to spot repeats
---@field last_ms number   timestamp of the previous key
---@field skip boolean     the next key is an argument, not a command
---@field counted boolean  a count was typed, so the next key cannot start a pair
---@field digits boolean   the previous key was a count digit (so `0` extends the count)
---@field tallies table<sensei.SequenceResult, integer> uses of each pair since its last hint

---@class sensei.SequenceResult
---@field keys string
---@field better string

local MIN_USES = 3
local DEFAULT_IDLE_MS = 1000

-- Prebuilt so that feeding a key never allocates a result.
local PAIRS = {
  ["$"] = { a = { keys = "$a", better = "A" } },
  ["^"] = { i = { keys = "^i", better = "I" } },
  x = { i = { keys = "xi", better = "s" } },
  h = { x = { keys = "hx", better = "X" } },
}

-- Keys after which Neovim reads an argument while still reporting mode `n`.
local TAKES_ARGUMENT = {}
for _, k in ipairs({ "f", "F", "t", "T", "r", '"', "m", "'", "`", "@", "q", "g", "z", "Z", "[", "]" }) do
  TAKES_ARGUMENT[k] = true
end
TAKES_ARGUMENT[vim.keycode("<C-w>")] = true

---@type sensei.Rule
local M = { id = "sequences" }

function M.new_state()
  return {
    prev = nil,
    last = nil,
    last_ms = 0,
    skip = false,
    counted = false,
    digits = false,
    tallies = {},
  }
end

---Forget the keys typed so far. Tallies survive: most pairs end in Insert mode.
function M.reset(state)
  state.prev, state.last, state.last_ms = nil, nil, 0
  state.skip, state.counted, state.digits = false, false, false
end

---Feed one typed key. Returns a result on every MIN_USES-th use of a pair.
function M.feed(state, key, now_ms, opts)
  local idle_ms = opts and opts.idle_ms or DEFAULT_IDLE_MS
  if now_ms - state.last_ms > idle_ms then
    state.prev, state.last = nil, nil
  end
  state.last_ms = now_ms

  if state.skip then
    state.skip = false
    state.prev, state.last = nil, nil
    return
  end

  if key:match("^%d$") and (key ~= "0" or state.digits) then
    state.counted, state.digits = true, true
    state.prev, state.last = nil, nil
    return
  end

  local followers = state.prev and PAIRS[state.prev]
  local result = followers and followers[key]

  -- A counted or repeated key is not the start of a habit (`3$a`, `hhhx`).
  state.prev = (not state.counted and state.last ~= key) and key or nil
  state.last = key
  state.counted, state.digits = false, false
  state.skip = TAKES_ARGUMENT[key] == true

  if result then
    local uses = (state.tallies[result] or 0) + 1
    if uses >= MIN_USES then
      state.tallies[result] = 0
      return result
    end
    state.tallies[result] = uses
  end
end

function M.format(result)
  return "try " .. result.better .. " instead of " .. result.keys
end

function M.hint_id(result)
  return "seq_" .. result.keys
end

return M

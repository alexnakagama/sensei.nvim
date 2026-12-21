---Two-key combos that have a one-key equivalent (`$a` is `A`).

---@class sensei.SequenceState
---@field prev string|nil  previous command id, if it may start a pair
---@field last string|nil  previous command id, to spot repeats
---@field last_ms number   timestamp of the previous command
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

---@type sensei.Rule
local M = { id = "sequences", MIN_USES = MIN_USES }

function M.new_state()
  return { prev = nil, last = nil, last_ms = 0, tallies = {} }
end

---Forget the commands typed so far. Tallies survive: most pairs end in Insert mode.
function M.reset(state)
  state.prev, state.last, state.last_ms = nil, nil, 0
end

---Feed one command. Returns a result on every MIN_USES-th use of a pair.
function M.feed(state, cmd, now_ms, opts)
  local idle_ms = opts and opts.idle_ms or DEFAULT_IDLE_MS
  if now_ms - state.last_ms > idle_ms then
    state.prev, state.last = nil, nil
  end
  state.last_ms = now_ms

  local id = cmd.id
  local followers = not cmd.counted and state.prev and PAIRS[state.prev]
  local result = followers and followers[id]

  -- A counted or repeated command is not the start of a habit (`3$a`, `hhhx`).
  state.prev = (not cmd.counted and state.last ~= id) and id or nil
  state.last = id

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

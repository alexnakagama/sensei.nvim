---A Visual selection plus operator that has a direct Normal form (`viwd` is `diw`).

local MIN_USES = require("sensei.rules.sequences").MIN_USES

---@type sensei.Rule
local M = { id = "visual_ops", visual = true }

function M.new_state()
  return { tallies = {} }
end

---Nothing to forget: the selection is tracked by `sensei.visual`, and tallies survive.
function M.reset() end

---Returns a result on every MIN_USES-th use of each habit.
function M.feed(state, cmd)
  if not cmd.better then
    return
  end
  local uses = (state.tallies[cmd.id] or 0) + 1
  if uses < MIN_USES then
    state.tallies[cmd.id] = uses
    return
  end
  state.tallies[cmd.id] = 0
  return { id = cmd.id, keys = cmd.keys, better = cmd.better }
end

function M.format(result)
  return "try " .. result.better .. " instead of " .. result.keys
end

function M.hint_id(result)
  return result.id
end

return M

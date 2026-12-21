local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local rule = require("sensei.rules.visual_ops")

local function cmd(id, keys, better)
  return { id = id, keys = keys, better = better, counted = false }
end

local VIWD = cmd("visual_object", "viwd", "diw")
local VD = cmd("visual_line", "Vd", "dd")

local function feed(state, command, times)
  local out = {}
  for _ = 1, times do
    out[#out + 1] = rule.feed(state, command, 0)
  end
  return out
end

local T = new_set()

T["is a Visual rule"] = function()
  eq({ rule.id, rule.visual }, { "visual_ops", true })
end

T["fires on every 3rd use"] = function()
  local state = rule.new_state()
  eq(feed(state, VIWD, 2), {})
  eq(feed(state, VIWD, 1), { { id = "visual_object", keys = "viwd", better = "diw" } })
  eq(#feed(state, VIWD, 3), 1)
end

T["tallies each habit apart"] = function()
  local state = rule.new_state()
  feed(state, VIWD, 2)
  eq(feed(state, VD, 2), {})
  eq(#feed(state, VD, 1), 1)
end

T["ignores commands without a better form"] = function()
  local state = rule.new_state()
  eq(feed(state, { id = "j", counted = false }, 5), {})
  eq(state.tallies, {})
end

T["reset keeps the tallies"] = function()
  local state = rule.new_state()
  feed(state, VIWD, 2)
  rule.reset(state)
  eq(#feed(state, VIWD, 1), 1)
end

T["format and hint id"] = function()
  local result = { id = "visual_object", keys = "viwd", better = "diw" }
  eq(rule.format(result), "try diw instead of viwd")
  eq(rule.hint_id(result), "visual_object")
end

return T

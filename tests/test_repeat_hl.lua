local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local rule = require("sensei.rules.repeat_hl")
local opts = { threshold = 4, idle_ms = 1000 }
local parser = require("sensei.parser")
local keys_state = parser.new_state()

-- Feed one Normal-mode key to the rule, once it completes a command.
local function press(state, key, now_ms)
  local cmd = parser.feed(keys_state, key, "n", false)
  if cmd then
    return rule.feed(state, cmd, now_ms, opts)
  end
end

local function run(keys)
  local state, out, t = rule.new_state(), {}, 0
  for i = 1, #keys do
    t = t + 10
    local r = press(state, keys:sub(i, i), t)
    if r then
      table.insert(out, r)
    end
  end
  return out
end

local T = new_set()

T["llllll fires"] = function()
  eq(run("llllllx"), { { key = "l", count = 6 } })
end

T["hhhhh fires"] = function()
  eq(run("hhhhhx"), { { key = "h", count = 5 } })
end

T["5l does not fire"] = function()
  eq(run("5lx"), {})
end

T["lllllh ends the l run"] = function()
  eq(run("lllllhx"), { { key = "l", count = 5 } })
end

T["format"] = function()
  eq(rule.format({ key = "l", count = 6 }), "try w/e or f{char} instead of llllll")
  eq(rule.format({ key = "h", count = 5 }), "try b or F{char} instead of hhhhh")
end

T["format names a target"] = function()
  local result = { key = "l", count = 5 }
  eq(rule.context, true)
  eq(rule.format(result, nil, "f,"), "try f, instead of lllll")
  eq(rule.format(result, "leap", "w"), "try w or leap instead of lllll")
end

T["format names a jump plugin"] = function()
  eq(rule.format({ key = "l", count = 8 }, "leap"), "try w/e or f{char} or leap instead of llllllll")
end

T["hint id is per key"] = function()
  eq(rule.hint_id({ key = "l", count = 6 }), "repeat_l")
end

return T

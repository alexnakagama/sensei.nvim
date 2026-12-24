local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local rule = require("sensei.rules.repeat_jk")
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

-- Feed a string of keys, 10ms apart, and collect all results.
local function run(keys, start_ms, state)
  state = state or rule.new_state()
  local out, t = {}, start_ms or 0
  for i = 1, #keys do
    t = t + 10
    local r = press(state, keys:sub(i, i), t)
    if r then
      table.insert(out, r)
    end
  end
  return out, state, t
end

local T = new_set()

T["fires for a run of 5 j when it ends"] = function()
  eq(run("jjjjjl"), { { key = "j", count = 5 } })
end

T["does not fire for a run of 3"] = function()
  eq(run("jjjl"), {})
end

T["does not fire before the run ends"] = function()
  eq(run("jjjjj"), {})
end

T["count prefix does not count"] = function()
  eq(run("5jl"), {})
  -- only the j after the digit is consumed; the next four are a real run
  eq(run("5jjjjjl"), { { key = "j", count = 4 } })
  eq(run("12jjl"), {})
end

T["jjjjjkkk fires once for j"] = function()
  eq(run("jjjjjkkkl"), { { key = "j", count = 5 } })
end

T["kkkkk fires for k"] = function()
  eq(run("kkkkkx"), { { key = "k", count = 5 } })
end

T["idle gap ends the run"] = function()
  local out, state, t = run("jjjjj")
  eq(out, {})
  local r = press(state, "j", t + 5000)
  eq(r, { key = "j", count = 5 })
  -- the new j starts a fresh run of 1
  eq(state.len, 1)
end

T["idle gap splits runs below threshold"] = function()
  local _, state, t = run("jjj")
  eq(press(state, "j", t + 5000), nil)
  eq(run("jj", t + 5000, state), {})
end

T["0 alone is a motion, not a count"] = function()
  eq(run("0jjjjl"), { { key = "j", count = 4 } })
end

T["0 after a digit extends the count"] = function()
  eq(run("10jjl"), {})
end

T["format"] = function()
  eq(rule.format({ key = "j", count = 5 }), "try 5j instead of jjjjj")
end

T["format names a target"] = function()
  local result = { key = "j", count = 9 }
  eq(rule.context, true)
  eq(rule.format(result, nil, "}"), "try } instead of jjjjjjjjj")
  eq(rule.format(result, "flash (s)", "}"), "try } or flash (s) instead of jjjjjjjjj")
end

T["format names a jump plugin"] = function()
  eq(rule.format({ key = "j", count = 9 }, "flash (s)"), "try 9j or flash (s) instead of jjjjjjjjj")
end

return T

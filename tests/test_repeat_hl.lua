local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local rule = require("sensei.rules.repeat_hl")
local opts = { threshold = 4, idle_ms = 1000 }

local function run(keys)
  local state, out, t = rule.new_state(), {}, 0
  for i = 1, #keys do
    t = t + 10
    local r = rule.feed(state, keys:sub(i, i), t, opts)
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

T["hint id is per key"] = function()
  eq(rule.hint_id({ key = "l", count = 6 }), "repeat_l")
end

return T

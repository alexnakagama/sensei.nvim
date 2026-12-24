local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local trends = require("sensei.trends")

local T = new_set()

local function at(year, month, day, hour)
  return os.time({ year = year, month = month, day = day, hour = hour or 12 })
end

local NOW = at(2026, 12, 23) -- a Wednesday; its week starts 2026-12-21

local function week(keys, counted, hints)
  return { keys = keys or {}, counted = counted or {}, hints = hints or {} }
end

local function data(weeks, keys)
  return { version = 1, since = 0, keys = keys or {}, counted = {}, hints = {}, scores = {}, weeks = weeks }
end

T["week is the local Monday"] = function()
  eq(trends.week(at(2026, 12, 21, 0)), "2026-12-21")
  eq(trends.week(at(2026, 12, 27, 23)), "2026-12-21")
  eq(trends.week(at(2026, 12, 28, 0)), "2026-12-28")
end

T["week crosses a year boundary"] = function()
  eq(trends.week(at(2027, 1, 1)), "2026-12-28")
end

T["lines compares rates and lists new commands"] = function()
  local d = data({
    ["2026-12-14"] = week({ j = 100, x = 100 }, { j = 12 }, { a = 3, b = 1 }),
    ["2026-12-21"] = week({ j = 100, ['ci"'] = 4, ["}"] = 3, ["\4"] = 5 }, { j = 31 }, { a = 1 }),
  }, { j = 200, x = 100, ['ci"'] = 4, ["}"] = 3, ["\4"] = 5 })
  eq(trends.lines(d, NOW), {
    "This week vs week of 2026-12-14",
    "  j with a count  12% -> 31%",
    "  hints per 1000 commands  20 -> 9",
    '  new commands  <C-D>  ci"  }',
  })
end

T["lines skips a week without enough data"] = function()
  local d = data({
    ["2026-11-30"] = week({ j = 100 }),
    ["2026-12-14"] = week({ j = 99 }),
    ["2026-12-21"] = week({ j = 100 }),
  }, { j = 299 })
  eq(trends.lines(d, NOW), { "This week vs week of 2026-11-30", "  j with a count  0% -> 0%" })
end

T["lines is nil without two usable weeks"] = function()
  local full = week({ j = 100 })
  local thin = week({ j = 99 })
  eq(trends.lines(data({}), NOW), nil)
  eq(trends.lines(data({ ["2026-12-21"] = full }), NOW), nil)
  eq(trends.lines(data({ ["2026-12-14"] = full }), NOW), nil)
  eq(trends.lines(data({ ["2026-12-14"] = thin, ["2026-12-21"] = full }), NOW), nil)
  eq(trends.lines(data({ ["2026-12-14"] = full, ["2026-12-21"] = thin }), NOW), nil)
end

T["lines needs 20 uses of a key in both weeks"] = function()
  local d = data({
    ["2026-12-14"] = week({ j = 19, k = 20, x = 100 }),
    ["2026-12-21"] = week({ j = 100, k = 20 }),
  }, { j = 119, k = 40, x = 100 })
  eq(trends.lines(d, NOW), { "This week vs week of 2026-12-14", "  k with a count  0% -> 0%" })
end

T["lines caps new commands and ignores rare or older ones"] = function()
  local keys = { a = 9, b = 8, c = 7, d = 6, e = 5, f = 4, rare = 2, old = 50, pad = 100 }
  local all = vim.tbl_extend("force", keys, { old = 51, pad = 200 })
  local d = data({ ["2026-12-14"] = week({ pad = 100 }), ["2026-12-21"] = week(keys) }, all)
  eq(trends.lines(d, NOW), { "This week vs week of 2026-12-14", "  new commands  a  b  c  d  e" })
end

T["lines is nil when no row has data"] = function()
  local d = data({ ["2026-12-14"] = week({ x = 100 }), ["2026-12-21"] = week({ x = 100 }) }, { x = 200 })
  eq(trends.lines(d, NOW), nil)
end

return T

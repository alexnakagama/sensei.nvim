local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local stats = require("sensei.stats")

local T = new_set({
  hooks = {
    pre_case = function()
      stats.reset()
    end,
  },
})

T["starts empty and clean"] = function()
  local s = stats.snapshot()
  eq(s.version, 1)
  eq(s.keys, {})
  eq(s.counted, {})
  eq(s.hints, {})
  eq(s.scores, {})
  eq(stats.is_dirty(), false)
end

T["record counts keys and counted bucket"] = function()
  stats.record("j", false)
  stats.record("j", true)
  stats.record("x", false)
  local s = stats.snapshot()
  eq(s.keys, { j = 2, x = 1 })
  eq(s.counted, { j = 1 })
  eq(stats.is_dirty(), true)
end

T["hint counts per id"] = function()
  stats.hint("repeat_j")
  stats.hint("repeat_j")
  eq(stats.snapshot().hints, { repeat_j = 2 })
  eq(stats.is_dirty(), true)
end

T["set_score stores the value and marks dirty"] = function()
  eq(stats.score("a"), nil)
  stats.set_score("a", 0.2)
  stats.set_score("a", 0.4)
  eq(stats.score("a"), 0.4)
  eq(stats.snapshot().scores, { a = 0.4 })
  eq(stats.is_dirty(), true)
end

T["snapshot is a copy"] = function()
  stats.record("j", false)
  local s = stats.snapshot()
  s.keys.j = 99
  eq(stats.snapshot().keys.j, 1)
end

T["reset clears everything"] = function()
  stats.record("j", true)
  stats.hint("a")
  stats.set_score("a", 0.5)
  stats.reset()
  local s = stats.snapshot()
  eq(s.keys, {})
  eq(s.counted, {})
  eq(s.hints, {})
  eq(s.scores, {})
  eq(stats.is_dirty(), false)
end

local function tmp()
  return vim.fn.tempname() .. "/sub/stats.json"
end

T["flush overwrites changed scores and keeps the rest"] = function()
  local f = tmp()
  stats.load(f)
  stats.set_score("a", 0.5)
  stats.set_score("b", 0.25)
  stats.flush(f)
  eq(stats.score("a"), 0.5)
  stats.set_score("a", 0.75)
  stats.flush(f)
  stats.reset()
  stats.load(f)
  eq(stats.snapshot().scores, { a = 0.75, b = 0.25 })
end

T["a file without scores loads as empty"] = function()
  local f = tmp()
  vim.fn.mkdir(vim.fs.dirname(f), "p")
  local fd = io.open(f, "w")
  fd:write(vim.json.encode({ version = 1, since = 5, keys = { j = 1 }, counted = {}, hints = {} }))
  fd:close()
  stats.load(f)
  eq(stats.snapshot().scores, {})
  eq(stats.snapshot().keys, { j = 1 })
  stats.set_score("a", 0.5)
  stats.flush(f)
  stats.reset()
  stats.load(f)
  eq(stats.score("a"), 0.5)
end

T["two instances flushing to one file sum"] = function()
  local f = tmp()
  stats.load(f)
  stats.record("j", false)
  stats.hint("a")
  stats.flush(f)
  stats.reset()
  stats.load(f)
  stats.record("j", true)
  stats.flush(f)
  stats.reset()
  stats.load(f)
  local s = stats.snapshot()
  eq(s.keys, { j = 2 })
  eq(s.counted, { j = 1 })
  eq(s.hints, { a = 1 })
end

T["interleaved instances do not overwrite each other"] = function()
  local f = tmp()
  stats.load(f)
  stats.record("j", false)
  stats.flush(f)
  -- simulate a second instance having written meanwhile
  local fd = io.open(f, "w")
  fd:write(vim.json.encode({ version = 1, since = 5, keys = { j = 10, k = 1 }, counted = {}, hints = {} }))
  fd:close()
  stats.record("j", false)
  stats.flush(f)
  stats.reset()
  stats.load(f)
  eq(stats.snapshot().keys, { j = 11, k = 1 })
end

local MONDAY = os.time({ year = 2026, month = 12, day = 21, hour = 12 })
local DAY = 24 * 60 * 60

T["a file without weeks loads as empty and drops malformed buckets"] = function()
  local f = tmp()
  vim.fn.mkdir(vim.fs.dirname(f), "p")
  vim.fn.writefile({ vim.json.encode({ version = 1, keys = { j = 1 } }) }, f)
  stats.load(f)
  eq(stats.snapshot().weeks, {})

  local good = { keys = { j = 1 }, counted = {}, hints = {} }
  local weeks = {
    ["2026-12-21"] = good,
    ["2026-12-14"] = { keys = { j = "1" }, counted = {}, hints = {} },
    ["2026-12-07"] = { keys = {} },
    ["2026-11-30"] = 3,
    junk = good,
  }
  vim.fn.writefile({ vim.json.encode({ version = 1, keys = {}, weeks = weeks }) }, f)
  stats.load(f)
  eq(vim.tbl_keys(stats.snapshot().weeks), { "2026-12-21" })
end

T["two instances sum in one week"] = function()
  local f = tmp()
  stats.load(f)
  stats.record("j", false)
  stats.hint("a")
  stats.set_score("a", 0.5)
  stats.flush(f, MONDAY)
  stats.reset()
  stats.load(f)
  stats.record("j", true)
  stats.flush(f, MONDAY + 6 * DAY)
  stats.reset()
  stats.load(f)
  eq(stats.snapshot().weeks, {
    ["2026-12-21"] = { keys = { j = 2 }, counted = { j = 1 }, hints = { a = 1 } },
  })
end

T["a score-only flush adds no week"] = function()
  local f = tmp()
  stats.load(f)
  stats.set_score("a", 0.5)
  stats.flush(f, MONDAY)
  eq(stats.snapshot(MONDAY).weeks, {})
end

T["a ninth week prunes the oldest"] = function()
  local f = tmp()
  stats.load(f)
  for i = 0, 8 do
    stats.record("j", false)
    stats.flush(f, MONDAY + i * 7 * DAY)
  end
  stats.reset()
  stats.load(f)
  local dates = vim.tbl_keys(stats.snapshot().weeks)
  table.sort(dates)
  eq(#dates, 8)
  eq(dates[1], "2026-12-28")
end

T["snapshot adds unsaved counts to the week and copies it"] = function()
  local f = tmp()
  stats.load(f)
  stats.record("j", false)
  stats.flush(f, MONDAY)
  stats.record("j", true)
  local s = stats.snapshot(MONDAY)
  eq(s.weeks["2026-12-21"], { keys = { j = 2 }, counted = { j = 1 }, hints = {} })
  s.weeks["2026-12-21"].keys.j = 99
  eq(stats.snapshot(MONDAY).weeks["2026-12-21"].keys.j, 2)
end

T["flush is a no-op unless dirty"] = function()
  local f = tmp()
  stats.load(f)
  stats.flush(f)
  eq(vim.uv.fs_stat(f), nil)
end

T["missing file loads empty"] = function()
  stats.load(tmp())
  eq(stats.snapshot().keys, {})
end

T["corrupt file warns once and starts empty"] = function()
  local f = tmp()
  vim.fn.mkdir(vim.fs.dirname(f), "p")
  local fd = io.open(f, "w")
  fd:write("{not json")
  fd:close()
  local warns, orig = 0, vim.notify
  vim.notify = function(_, level)
    if level == vim.log.levels.WARN then
      warns = warns + 1
    end
  end
  stats.load(f)
  vim.notify = orig
  eq(warns, 1)
  eq(stats.snapshot().keys, {})
  stats.record("x", false)
  stats.flush(f)
  stats.reset()
  stats.load(f)
  eq(stats.snapshot().keys, { x = 1 })
end

T["check_file reports the file state without notifying"] = function()
  local f = tmp()
  local notes, orig = 0, vim.notify
  vim.notify = function()
    notes = notes + 1
  end
  local missing = stats.check_file(f)
  vim.fn.mkdir(vim.fs.dirname(f), "p")
  vim.fn.writefile({ "{not json" }, f)
  local corrupt = stats.check_file(f)
  vim.fn.writefile({ vim.json.encode({ version = 1, keys = { j = 1 } }) }, f)
  local ok = stats.check_file(f)
  vim.notify = orig
  eq({ missing, corrupt, ok }, { "missing", "corrupt", "ok" })
  eq(notes, 0)
  eq(stats.snapshot().keys, {})
end

T["delete removes file and resets"] = function()
  local f = tmp()
  stats.load(f)
  stats.record("j", false)
  stats.flush(f)
  stats.delete(f)
  eq(vim.uv.fs_stat(f), nil)
  eq(stats.snapshot().keys, {})
end

T["render lists top keys, hints and count usage"] = function()
  local since = os.time({ year = 2026, month = 3, day = 5, hour = 12 })
  local data = {
    version = 1,
    since = since,
    keys = { j = 8, x = 2, ["\27"] = 1 },
    counted = { j = 2 },
    hints = { repeat_j = 3 },
  }
  eq(stats.render(data), {
    "sensei stats since 2026-03-05",
    "",
    "Top commands",
    "  j  8",
    "  x  2",
    "  <Esc>  1",
    "",
    "Hints shown",
    "  repeat_j  3",
    "",
    "Count usage",
    "  j  25%",
  })
end

T["render appends progress and the next habit"] = function()
  local data = { version = 1, since = 0, keys = { j = 1 }, counted = {}, hints = {}, scores = {} }
  local report = {
    { label = "$a -> A", percent = 59, mastered = false },
    { label = "j -> {n}j", percent = 90, mastered = true },
  }
  local lines = stats.render(data, report, "$a -> A")
  eq(vim.list_slice(lines, #lines - 5), {
    "",
    "Progress",
    "  $a -> A  59%",
    "  j -> {n}j  90%  mastered",
    "",
    "Work on next: $a -> A",
  })
  eq(vim.tbl_contains(stats.render(data, {}), "Progress"), false)
end

T["render adds the lesson line only when given one"] = function()
  local data = { version = 1, since = 0, keys = { j = 1 }, counted = {}, hints = {}, scores = {} }
  local lines = stats.render(data, {}, nil, { label = "zz" })
  eq(vim.list_slice(lines, #lines - 1), { "", "New to you: zz  (:Sensei learn)" })
  eq(table.concat(stats.render(data), "\n"):find("New to you"), nil)
end

T["render keeps only the top 15 keys"] = function()
  local keys = {}
  for i = 1, 20 do
    keys[string.char(string.byte("a") + i - 1)] = 100 - i
  end
  local lines = stats.render({ version = 1, since = 0, keys = keys, counted = {}, hints = {} })
  eq(vim.tbl_contains(lines, "  o  85"), true)
  eq(vim.tbl_contains(lines, "  p  84"), false)
end

T["render puts the trend after count usage"] = function()
  local data = { version = 1, since = 0, keys = { j = 1 }, counted = {}, hints = {}, scores = {} }
  local trend = { "This week vs week of 2026-12-14", "  hints per 1000 commands  18 -> 9" }
  local lines = stats.render(data, {}, nil, nil, trend)
  eq(vim.list_slice(lines, #lines - 4), { "Count usage", "  j  0%", "", trend[1], trend[2] })
  eq(stats.render(data, {}, nil, nil, nil), vim.list_slice(lines, 1, #lines - 3))
end

T["render on empty data says no data yet"] = function()
  local lines = stats.render(stats.snapshot())
  eq(vim.list_slice(lines, 2), { "", "no data yet" })
end

local child = MiniTest.new_child_neovim()

local function start_child(interval)
  local dir = vim.fn.tempname()
  child.restart({ "-u", "tests/minimal_init.lua" })
  child.lua(
    [[
    vim.env.XDG_DATA_HOME = ...
    local stats = require("sensei.stats")
    if select(2, ...) then stats._interval_ms = select(2, ...) end
    require("sensei").setup()
  ]],
    { dir, interval }
  )
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d" })
  return dir .. "/nvim/sensei/stats.json"
end

local function read(file)
  local fd = io.open(file, "r")
  if not fd then
    return nil
  end
  local data = vim.json.decode(fd:read("*a"))
  fd:close()
  return data
end

T["VimLeavePre flushes counts to file"] = function()
  local file = start_child()
  child.type_keys("jjj")
  child.cmd("doautocmd VimLeavePre")
  eq(read(file).keys.j, 3)
  child.stop()
end

T["timer flushes without exit"] = function()
  local file = start_child(50)
  child.type_keys("jj")
  child.lua("vim.wait(300, function() return false end)")
  eq(read(file).keys.j, 2)
  child.stop()
end

T["start and stop are idempotent"] = function()
  start_child()
  child.lua("local s = require('sensei.stats'); s.start(); s.start(); s.stop(); s.stop()")
  eq(child.lua_get("(pcall(vim.api.nvim_get_autocmds, { group = 'sensei_stats' }))"), false)
  child.stop()
end

T["stats() opens a scratch split that q closes"] = function()
  start_child()
  child.type_keys("jj")
  child.lua("require('sensei').stats()")
  eq(child.lua_get("vim.bo.buftype"), "nofile")
  eq(child.lua_get("vim.bo.modifiable"), false)
  eq(child.lua_get("vim.api.nvim_buf_get_lines(0, 3, 4, false)[1]"), "  j  2")
  child.type_keys("q")
  eq(child.lua_get("#vim.api.nvim_list_wins()"), 1)
  child.stop()
end

T["stats() shows the weekly trend"] = function()
  start_child()
  child.lua([[
    local stats = require("sensei.stats")
    local file = vim.fn.tempname()
    local now = os.time()
    for _, time in ipairs({ now - 7 * 24 * 60 * 60, now }) do
      for _ = 1, 100 do
        stats.record("j", false)
      end
      stats.flush(file, time)
    end
    require("sensei").stats()
  ]])
  local lines = child.lua_get("vim.api.nvim_buf_get_lines(0, 0, -1, false)")
  eq(vim.tbl_contains(lines, "  j with a count  0% -> 0%"), true)
  child.stop()
end

T["stats() names the habit to work on next"] = function()
  start_child()
  child.lua([[
    local stats = require("sensei.stats")
    stats.hint("repeat_j")
    stats.set_score("repeat_j", 0.2)
    require("sensei").stats()
  ]])
  local lines = child.lua_get("vim.api.nvim_buf_get_lines(0, 0, -1, false)")
  eq(vim.tbl_contains(lines, "Work on next: j -> {n}j"), true)
  child.stop()
end

T["reset_stats() clears memory and file"] = function()
  local file = start_child()
  child.type_keys("jj")
  child.cmd("doautocmd VimLeavePre")
  child.lua("require('sensei').reset_stats()")
  eq(read(file), nil)
  eq(child.lua_get("vim.tbl_count(require('sensei.stats').snapshot().keys)"), 0)
  child.stop()
end

T["enable after disable saves counts again"] = function()
  local file = start_child()
  child.lua("require('sensei').disable(); require('sensei').enable()")
  child.type_keys("jj")
  child.cmd("doautocmd VimLeavePre")
  eq(read(file).keys.j, 2)
  child.stop()
end

T[":Sensei stats and :Sensei reset"] = function()
  local file = start_child()
  child.cmd("runtime plugin/sensei.lua")
  child.type_keys("jj")
  child.cmd("doautocmd VimLeavePre")
  child.cmd("Sensei stats")
  eq(child.lua_get("vim.bo.buftype"), "nofile")
  local first = child.lua_get("vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]")
  eq(first:match("^sensei stats since %d%d%d%d%-%d%d%-%d%d$") ~= nil, true)
  child.cmd("Sensei reset")
  eq(read(file), nil)
  eq(child.lua_get("vim.tbl_count(require('sensei.stats').snapshot().keys)"), 0)
  child.stop()
end

return T

local trends = require("sensei.trends")

local M = {}

---@class sensei.StatsData
---@field version integer
---@field since integer
---@field keys table<string, integer>
---@field counted table<string, integer>
---@field hints table<string, integer>
---@field scores table<string, number>
---@field weeks table<string, sensei.WeekCounts> keyed by the local Monday

local COUNT_FIELDS = { "keys", "counted", "hints" }
local MAX_WEEKS = 8

local function empty()
  return { version = 1, since = os.time(), keys = {}, counted = {}, hints = {}, scores = {}, weeks = {} }
end

---@type sensei.StatsData
local totals = empty()
---Unsaved changes: counts are increments, scores are new values.
local function empty_delta()
  return { keys = {}, counted = {}, hints = {}, scores = {} }
end

local delta = empty_delta()
local dirty = false

---Record one typed Normal-mode key. Hot path: table increments only.
---@param key string
---@param counted boolean
function M.record(key, counted)
  local keys = delta.keys
  keys[key] = (keys[key] or 0) + 1
  if counted then
    local c = delta.counted
    c[key] = (c[key] or 0) + 1
  end
  dirty = true
end

---@param id string
function M.hint(id)
  delta.hints[id] = (delta.hints[id] or 0) + 1
  dirty = true
end

---@param id string
---@return number?
function M.score(id)
  return delta.scores[id] or totals.scores[id]
end

---@param id string
---@param value number
function M.set_score(id, value)
  delta.scores[id] = value
  dirty = true
end

---@param dst table<string, integer>
---@param src table<string, integer>
local function add_into(dst, src)
  for k, v in pairs(src) do
    dst[k] = (dst[k] or 0) + v
  end
end

---Scores are not counts: a newer value replaces the old one.
---@param dst table<string, number>
---@param src table<string, number>
local function overwrite_into(dst, src)
  for k, v in pairs(src) do
    dst[k] = v
  end
end

---Add the count fields of `src` to the bucket of one week.
---@param weeks table<string, sensei.WeekCounts>
---@param date string
---@param src sensei.WeekCounts
local function add_week(weeks, date, src)
  local week = weeks[date] or { keys = {}, counted = {}, hints = {} }
  for _, field in ipairs(COUNT_FIELDS) do
    add_into(week[field], src[field])
  end
  weeks[date] = week
end

---@param weeks table<string, sensei.WeekCounts>
local function prune(weeks)
  local dates = vim.tbl_keys(weeks)
  table.sort(dates)
  for i = 1, #dates - MAX_WEEKS do
    weeks[dates[i]] = nil
  end
end

---@param now? integer
---@return sensei.StatsData
function M.snapshot(now)
  local snap = {
    version = totals.version,
    since = totals.since,
    keys = {},
    counted = {},
    hints = {},
    scores = {},
    weeks = vim.deepcopy(totals.weeks),
  }
  for _, field in ipairs(COUNT_FIELDS) do
    add_into(snap[field], totals[field])
    add_into(snap[field], delta[field])
  end
  overwrite_into(snap.scores, totals.scores)
  overwrite_into(snap.scores, delta.scores)
  if next(delta.keys) or next(delta.hints) then
    add_week(snap.weeks, trends.week(now or os.time()), delta)
  end
  return snap
end

function M.reset()
  totals = empty()
  delta = empty_delta()
  dirty = false
end

---@return boolean
function M.is_dirty()
  return dirty
end

---@return string
function M.path()
  return vim.fs.joinpath(vim.fn.stdpath("data"), "sensei", "stats.json")
end

---Keep only well-formed weekly buckets.
---@param weeks any
---@return table<string, sensei.WeekCounts>
local function valid_weeks(weeks)
  local valid = {}
  if type(weeks) ~= "table" then
    return valid
  end
  local function is_counts(t)
    if type(t) ~= "table" then
      return false
    end
    for k, v in pairs(t) do
      if type(k) ~= "string" or type(v) ~= "number" then
        return false
      end
    end
    return true
  end
  for date, week in pairs(weeks) do
    if
      type(date) == "string"
      and date:match("^%d%d%d%d%-%d%d%-%d%d$")
      and type(week) == "table"
      and is_counts(week.keys)
      and is_counts(week.counted)
      and is_counts(week.hints)
    then
      valid[date] = week
    end
  end
  return valid
end

---Read and validate a stats file, without notifying.
---@param file string
---@return sensei.StatsData?
---@return "missing"|"ok"|"corrupt"
local function decode(file)
  local fd = io.open(file, "r")
  if not fd then
    return nil, "missing"
  end
  local raw = fd:read("*a")
  fd:close()
  local ok, data = pcall(vim.json.decode, raw)
  if not ok or type(data) ~= "table" or data.version ~= 1 or type(data.keys) ~= "table" then
    return nil, "corrupt"
  end
  data.counted = type(data.counted) == "table" and data.counted or {}
  data.hints = type(data.hints) == "table" and data.hints or {}
  data.scores = type(data.scores) == "table" and data.scores or {}
  data.since = tonumber(data.since) or os.time()
  data.weeks = valid_weeks(data.weeks)
  return data, "ok"
end

---Missing file -> nil; bad content -> nil + warn.
---@param file string
---@return sensei.StatsData?
local function read_file(file)
  local data, status = decode(file)
  if status == "corrupt" then
    vim.notify("[sensei] stats file is corrupt or has an unknown version; starting empty", vim.log.levels.WARN)
  end
  return data
end

---The state of the stats file; loads nothing.
---@param file? string
---@return "missing"|"ok"|"corrupt"
function M.check_file(file)
  local _, status = decode(file or M.path())
  return status
end

---Load the stats file into totals.
---@param file? string
function M.load(file)
  totals = read_file(file or M.path()) or empty()
end

---Merge the session delta into the file and fold it into totals.
---@param file? string
---@param now? integer decides which week the delta belongs to
function M.flush(file, now)
  if not dirty then
    return
  end
  file = file or M.path()
  local disk = read_file(file) or empty()
  for _, field in ipairs(COUNT_FIELDS) do
    add_into(disk[field], delta[field])
  end
  overwrite_into(disk.scores, delta.scores)
  -- A score-only change must not create an empty week.
  if next(delta.keys) or next(delta.hints) then
    add_week(disk.weeks, trends.week(now or os.time()), delta)
  end
  prune(disk.weeks)
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  local fd = io.open(file, "w")
  if not fd then
    return
  end
  fd:write(vim.json.encode(disk))
  fd:close()
  totals = disk
  delta = empty_delta()
  dirty = false
end

---Remove the file and clear memory.
---@param file? string
function M.delete(file)
  os.remove(file or M.path())
  M.reset()
end

M._interval_ms = 60000

---@type uv.uv_timer_t?
local timer
local loaded = false
local GROUP = "sensei_stats"

---Read the stats file into totals, once per session.
local function ensure_loaded()
  if not loaded then
    M.load()
    loaded = true
  end
end

---The totals, loaded from disk if this session has not read them yet.
---@return sensei.StatsData
function M.data()
  ensure_loaded()
  return M.snapshot()
end

---Load once, start the periodic flush timer and the exit flush. Idempotent.
function M.start()
  ensure_loaded()
  if timer then
    return
  end
  timer = vim.uv.new_timer()
  timer:start(
    M._interval_ms,
    M._interval_ms,
    vim.schedule_wrap(function()
      M.flush()
    end)
  )
  local group = vim.api.nvim_create_augroup(GROUP, { clear = true })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      M.flush()
    end,
  })
end

---Flush, stop the timer and clear the autocmd. Idempotent.
function M.stop()
  if not timer then
    return
  end
  M.flush()
  timer:stop()
  timer:close()
  timer = nil
  pcall(vim.api.nvim_del_augroup_by_name, GROUP)
end

local TOP_KEYS = 15

---Entries of a count table, highest first (ties by name).
---@param counts table<string, integer>
---@return { [1]: string, [2]: integer }[]
local function sorted(counts)
  local list = {}
  for k, v in pairs(counts) do
    list[#list + 1] = { k, v }
  end
  table.sort(list, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end
    return a[1] < b[1]
  end)
  return list
end

---Format stats as buffer lines. Pure.
---@param data sensei.StatsData
---@param report? sensei.ProgressEntry[]
---@param next_label? string
---@param lesson? sensei.Lesson
---@param trend? string[]
---@return string[]
function M.render(data, report, next_label, lesson, trend)
  local lines = { "sensei stats since " .. os.date("%Y-%m-%d", data.since) }
  if next(data.keys) == nil and next(data.hints) == nil then
    vim.list_extend(lines, { "", "no data yet" })
    return lines
  end

  vim.list_extend(lines, { "", "Top commands" })
  for i, entry in ipairs(sorted(data.keys)) do
    if i > TOP_KEYS then
      break
    end
    lines[#lines + 1] = ("  %s  %d"):format(vim.fn.keytrans(entry[1]), entry[2])
  end

  vim.list_extend(lines, { "", "Hints shown" })
  for _, entry in ipairs(sorted(data.hints)) do
    lines[#lines + 1] = ("  %s  %d"):format(entry[1], entry[2])
  end

  vim.list_extend(lines, { "", "Count usage" })
  for _, key in ipairs({ "j", "k", "h", "l" }) do
    local total = data.keys[key] or 0
    if total > 0 then
      local percent = math.floor((data.counted[key] or 0) * 100 / total + 0.5)
      lines[#lines + 1] = ("  %s  %d%%"):format(key, percent)
    end
  end

  if trend then
    lines[#lines + 1] = ""
    vim.list_extend(lines, trend)
  end

  if report and #report > 0 then
    vim.list_extend(lines, { "", "Progress" })
    for _, entry in ipairs(report) do
      local suffix = entry.mastered and "  mastered" or ""
      lines[#lines + 1] = ("  %s  %d%%%s"):format(entry.label, entry.percent, suffix)
    end
    if next_label then
      vim.list_extend(lines, { "", "Work on next: " .. next_label })
    end
  end

  if lesson then
    vim.list_extend(lines, { "", ("New to you: %s  (:Sensei learn)"):format(lesson.label) })
  end
  return lines
end

---Show the stats in a scratch split; `q` closes it.
function M.open()
  -- Required here: progress requires stats, and only this view needs them.
  local learn = require("sensei.learn")
  local progress = require("sensei.progress")
  local data = M.data()
  local report, next_label = progress.report(data)
  local lesson = learn.pick(data)
  local trend = trends.lines(data, os.time())
  require("sensei.view").open(M.render(data, report, next_label, lesson, trend))
end

return M

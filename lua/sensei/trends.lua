---Compare this week's habits with an earlier week. Pure: no I/O, no state.
local M = {}

---@class sensei.WeekCounts
---@field keys table<string, integer>
---@field counted table<string, integer>
---@field hints table<string, integer>

local MIN_COMMANDS = 100
local MIN_KEY_USES = 20
local MIN_NEW_USES = 3
local MAX_NEW = 5

---The local Monday of the week containing `now`, as `YYYY-MM-DD`.
---@param now integer
---@return string
function M.week(now)
  local d = os.date("*t", now)
  -- wday is 1 for Sunday. Noon keeps DST shifts from changing the day.
  local monday = os.time({ year = d.year, month = d.month, day = d.day - (d.wday + 5) % 7, hour = 12 })
  return os.date("%Y-%m-%d", monday) --[[@as string]]
end

---@param counts table<string, integer>
---@return integer
local function sum(counts)
  local total = 0
  for _, v in pairs(counts) do
    total = total + v
  end
  return total
end

---The newest week before `current` with enough data.
---@param weeks table<string, sensei.WeekCounts>
---@param current string
---@return string?
local function previous(weeks, current)
  local best
  for date, week in pairs(weeks) do
    if date < current and (not best or date > best) and sum(week.keys) >= MIN_COMMANDS then
      best = date
    end
  end
  return best
end

---@param week sensei.WeekCounts
---@param key string
---@return integer
local function count_percent(week, key)
  return math.floor((week.counted[key] or 0) * 100 / week.keys[key] + 0.5)
end

---@param week sensei.WeekCounts
---@return integer
local function hint_rate(week)
  return math.floor(sum(week.hints) * 1000 / sum(week.keys) + 0.5)
end

---Commands whose every recorded use is in this week, most used first.
---@param all table<string, integer>
---@param week table<string, integer>
---@return string[]
local function new_commands(all, week)
  local ids = {}
  for id, uses in pairs(week) do
    if uses >= MIN_NEW_USES and (all[id] or 0) - uses == 0 then
      ids[#ids + 1] = id
    end
  end
  table.sort(ids, function(a, b)
    if week[a] ~= week[b] then
      return week[a] > week[b]
    end
    return a < b
  end)
  local names = {}
  for i = 1, math.min(#ids, MAX_NEW) do
    names[i] = vim.fn.keytrans(ids[i])
  end
  return names
end

---The trend section of the stats view, or nil when there is nothing to compare.
---@param data sensei.StatsData
---@param now integer
---@return string[]?
function M.lines(data, now)
  local weeks = data.weeks or {}
  local current = M.week(now)
  local this = weeks[current]
  if not this or sum(this.keys) < MIN_COMMANDS then
    return nil
  end
  local date = previous(weeks, current)
  if not date then
    return nil
  end
  local last = weeks[date]

  local lines = { "This week vs week of " .. date }
  for _, key in ipairs({ "j", "k", "h", "l" }) do
    if (this.keys[key] or 0) >= MIN_KEY_USES and (last.keys[key] or 0) >= MIN_KEY_USES then
      lines[#lines + 1] = ("  %s with a count  %d%% -> %d%%"):format(
        key,
        count_percent(last, key),
        count_percent(this, key)
      )
    end
  end
  if next(this.hints) or next(last.hints) then
    lines[#lines + 1] = ("  hints per 1000 commands  %d -> %d"):format(hint_rate(last), hint_rate(this))
  end
  local names = new_commands(data.keys, this.keys)
  if #names > 0 then
    lines[#lines + 1] = "  new commands  " .. table.concat(names, "  ")
  end

  if #lines == 1 then
    return nil
  end
  return lines
end

return M

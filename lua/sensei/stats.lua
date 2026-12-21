local M = {}

---@class sensei.StatsData
---@field version integer
---@field since integer
---@field keys table<string, integer>
---@field counted table<string, integer>
---@field hints table<string, integer>

local function empty()
  return { version = 1, since = os.time(), keys = {}, counted = {}, hints = {} }
end

---@type sensei.StatsData
local totals = empty()
---@type { keys: table<string, integer>, counted: table<string, integer>, hints: table<string, integer> }
local delta = { keys = {}, counted = {}, hints = {} }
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

---@param dst table<string, integer>
---@param src table<string, integer>
local function add_into(dst, src)
  for k, v in pairs(src) do
    dst[k] = (dst[k] or 0) + v
  end
end

---@return sensei.StatsData
function M.snapshot()
  local snap = { version = totals.version, since = totals.since, keys = {}, counted = {}, hints = {} }
  for _, field in ipairs({ "keys", "counted", "hints" }) do
    add_into(snap[field], totals[field])
    add_into(snap[field], delta[field])
  end
  return snap
end

function M.reset()
  totals = empty()
  delta = { keys = {}, counted = {}, hints = {} }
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

---Read and validate a stats file. Missing file -> nil; bad content -> nil + warn.
---@param file string
---@return sensei.StatsData?
local function read_file(file)
  local fd = io.open(file, "r")
  if not fd then
    return nil
  end
  local raw = fd:read("*a")
  fd:close()
  local ok, data = pcall(vim.json.decode, raw)
  if not ok or type(data) ~= "table" or data.version ~= 1 or type(data.keys) ~= "table" then
    vim.notify("[sensei] stats file is corrupt or has an unknown version; starting empty", vim.log.levels.WARN)
    return nil
  end
  data.counted = type(data.counted) == "table" and data.counted or {}
  data.hints = type(data.hints) == "table" and data.hints or {}
  data.since = tonumber(data.since) or os.time()
  return data
end

---Load the stats file into totals.
---@param file? string
function M.load(file)
  totals = read_file(file or M.path()) or empty()
end

---Merge the session delta into the file and fold it into totals.
---@param file? string
function M.flush(file)
  if not dirty then
    return
  end
  file = file or M.path()
  local disk = read_file(file) or empty()
  for _, field in ipairs({ "keys", "counted", "hints" }) do
    add_into(disk[field], delta[field])
  end
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  local fd = io.open(file, "w")
  if not fd then
    return
  end
  fd:write(vim.json.encode(disk))
  fd:close()
  totals = disk
  delta = { keys = {}, counted = {}, hints = {} }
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
---@return string[]
function M.render(data)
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
  return lines
end

---Show the stats in a scratch split; `q` closes it.
function M.open()
  ensure_loaded()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, M.render(M.snapshot()))
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].modifiable = false
  vim.keymap.set("n", "q", "<cmd>bwipeout<CR>", { buffer = buf, nowait = true })
  vim.cmd("split")
  vim.api.nvim_win_set_buf(0, buf)
end

return M

--- The practice round: one exercise at a time in a scratch buffer.

local capture = require("sensei.capture")
local exercises = require("sensei.exercises")
local progress = require("sensei.progress")
local stats = require("sensei.stats")

local M = {}

local ROUND_SIZE = 5
local CONTROLS = "<CR> restart  <Tab> skip  q quit"

local ns = vim.api.nvim_create_namespace("sensei_practice")

---@class sensei.PracticeSession
---@field buf integer
---@field list sensei.Exercise[]
---@field results { retries: integer, skipped: boolean }[]
---@field index integer
---@field keys string[] the keys typed in the current exercise
---@field done boolean

---@type sensei.PracticeSession?
local session

local function keytrans(keys)
  return vim.fn.keytrans(keys)
end

local function set_lines(buf, lines)
  -- Without undo history, `u` cannot bring the previous exercise back.
  local levels = vim.bo[buf].undolevels
  vim.bo[buf].undolevels = -1
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].undolevels = levels
end

local function set_winbar(text)
  vim.wo[vim.api.nvim_get_current_win()][0].winbar = text:gsub("%%", "%%%%")
end

local function summary(s)
  local lines = {}
  for i, exercise in ipairs(s.list) do
    local result = s.results[i]
    local state = "solved"
    if result.skipped then
      state = "skipped"
    elseif result.retries > 0 then
      local noun = result.retries == 1 and "retry" or "retries"
      state = ("solved after %d %s"):format(result.retries, noun)
    end
    lines[i] = ("%s: %s  (%s)"):format(exercise.goal, state, exercise.answer)
  end
  return lines
end

local function finish(s)
  s.done = true
  vim.keymap.del("n", "<CR>", { buffer = s.buf })
  vim.keymap.del("n", "<Tab>", { buffer = s.buf })
  set_lines(s.buf, summary(s))
  vim.bo[s.buf].modifiable = false
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  set_winbar("Practice done  q quit")
end

---Show the current exercise from its start state.
---@param s sensei.PracticeSession
---@param notice? string shown before the goal
local function load(s, notice)
  s.keys = {}
  local exercise = s.list[s.index]
  if not exercise then
    return finish(s)
  end
  set_lines(s.buf, exercise.lines)
  vim.api.nvim_win_set_cursor(0, exercise.cursor)
  local text = ("%d/%d  %s  (max %d %s)  %s"):format(
    s.index,
    #s.list,
    exercise.goal,
    exercise.max_keys,
    exercise.max_keys == 1 and "key" or "keys",
    CONTROLS
  )
  set_winbar(notice and (notice .. "  " .. text) or text)
end

local function reached(s, exercise)
  local lines = vim.api.nvim_buf_get_lines(s.buf, 0, -1, false)
  if not vim.deep_equal(lines, exercise.want_lines or exercise.lines) then
    return false
  end
  local want = exercise.want_cursor
  return not want or vim.deep_equal(vim.api.nvim_win_get_cursor(0), want)
end

local function check(s)
  if session ~= s or s.done or vim.api.nvim_get_current_buf() ~= s.buf then
    return
  end
  if vim.api.nvim_get_mode().mode ~= "n" then
    return
  end
  local exercise = s.list[s.index]
  if not reached(s, exercise) then
    return
  end
  local slow = vim.api.nvim_replace_termcodes(exercise.slow, true, true, true)
  if #s.keys > exercise.max_keys or keytrans(table.concat(s.keys)) == keytrans(slow) then
    local result = s.results[s.index]
    result.retries = result.retries + 1
    return load(s, ("Solved in %d keys, try %s."):format(#s.keys, exercise.answer))
  end
  s.index = s.index + 1
  load(s)
end

local function close()
  if session and vim.api.nvim_buf_is_valid(session.buf) then
    vim.api.nvim_buf_delete(session.buf, { force = true })
  end
end

local function observe(s)
  local group = vim.api.nvim_create_augroup("sensei_practice", { clear = true })
  local function schedule_check()
    vim.schedule(function()
      check(s)
    end)
  end
  vim.api.nvim_create_autocmd({ "TextChanged", "CursorMoved" }, {
    group = group,
    buffer = s.buf,
    callback = schedule_check,
  })
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = group,
    pattern = "*:n",
    callback = function()
      if vim.api.nvim_get_current_buf() == s.buf then
        schedule_check()
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = s.buf,
    callback = function()
      session = nil
      capture.ignore(nil)
      vim.on_key(nil, ns)
      vim.api.nvim_del_augroup_by_id(group)
    end,
  })
  vim.on_key(function(_, typed)
    if typed and typed ~= "" and vim.api.nvim_get_current_buf() == s.buf then
      s.keys[#s.keys + 1] = typed
    end
  end, ns)
end

---Start a practice round in a new tab, closing any open one.
---@param list? sensei.Exercise[] default: picked for the weakest habits
function M.open(list)
  close()
  if not list then
    local entries = progress.report(stats.data())
    list = exercises.pick(entries, ROUND_SIZE)
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.cmd("tab split")
  vim.api.nvim_win_set_buf(0, buf)

  local s = { buf = buf, list = list, results = {}, index = 1, keys = {}, done = false }
  for i = 1, #list do
    s.results[i] = { retries = 0, skipped = false }
  end
  session = s
  capture.ignore(buf)
  observe(s)

  local function map(lhs, rhs)
    vim.keymap.set("n", lhs, rhs, { buffer = buf, nowait = true })
  end
  map("q", close)
  map("<CR>", function()
    load(s)
  end)
  map("<Tab>", function()
    s.results[s.index].skipped = true
    s.index = s.index + 1
    load(s)
  end)
  load(s)
end

return M

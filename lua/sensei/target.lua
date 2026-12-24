---Find a single motion that reaches the spot where a `h`/`j`/`k`/`l` run ended.

local M = {}

local MAX_PARAGRAPHS = 3
local MAX_WORDS = 3
-- Longer lines keep the plain hint.
local MAX_LINE = 10000

-- How `f` and `F` show a character that would be invisible in a hint.
local NAMED = { [" "] = "<Space>", ["\t"] = "<Tab>" }

---@class sensei.Target
---@field keys string  keys to show (`2}`, `f,`)
---@field id string    command id as the parser reports it (`}`, `f`)

local function add(out, id, count, arg)
  local keys = (count and count > 1 and count or "") .. id .. (arg or "")
  out[#out + 1] = { keys = keys, id = id }
end

---Where `}` and `{` stop. Nroff macros are ignored.
local function boundary(text)
  return text == "" or text:byte(1) == 12
end

---Smallest count of `}` (`{` when going up) that ends on line `to`.
local function paragraphs(from, to, last, lines)
  local low = math.min(from, to)
  local dir = to > from and 1 or -1
  local count = 0
  local skipped = lines[from - low + 1] ~= ""
  local stopped = false
  for lnum = from + dir, to, dir do
    local text = lines[lnum - low + 1]
    skipped = skipped or text ~= ""
    stopped = skipped and boundary(text)
    if stopped then
      count = count + 1
      skipped = text ~= ""
    end
  end
  if stopped then
    return count
  end
  -- The end of the buffer stops the motion too.
  if to == (dir == 1 and last or 1) then
    return count + 1
  end
end

---@param from integer 1-based line where the run started
---@param to integer 1-based line where it ended
---@param last integer number of lines in the buffer
---@param lines string[] text of the lines from `from` to `to`, top to bottom
---@return sensei.Target[] targets best first
function M.vertical(from, to, last, lines)
  local out = {}
  if from == to then
    return out
  end
  if to == 1 then
    add(out, "gg")
  end
  if to == last then
    add(out, "G")
  end
  local count = paragraphs(from, to, last, lines)
  if count and count <= MAX_PARAGRAPHS then
    add(out, to > from and "}" or "{", count)
  end
  return out
end

---Split `line` into characters as the cursor sees them.
---@return string[] chars
---@return integer[] cols 0-based byte column of each character
---@return table<integer, integer> index character index of each column
local function split(line)
  local chars = vim.fn.split(line, "\\zs")
  local cols, index, col = {}, {}, 0
  for i, char in ipairs(chars) do
    cols[i], index[col] = col, i
    col = col + #char
  end
  return chars, cols, index
end

-- Each motion returns the index it lands on, or nil if it leaves the line.
local function word_forward(classes, i)
  local class = classes[i]
  if class ~= 0 then
    while classes[i] == class do
      i = i + 1
    end
  end
  while classes[i] == 0 do
    i = i + 1
  end
  return classes[i] and i
end

local function word_end(classes, i)
  i = i + 1
  while classes[i] == 0 do
    i = i + 1
  end
  local class = classes[i]
  if not class then
    return nil
  end
  while classes[i + 1] == class do
    i = i + 1
  end
  return i
end

local function word_back(classes, i)
  i = i - 1
  while classes[i] == 0 do
    i = i - 1
  end
  local class = classes[i]
  if not class then
    return nil
  end
  while classes[i - 1] == class do
    i = i - 1
  end
  return i
end

local FORWARD = { { id = "w", move = word_forward }, { id = "e", move = word_end } }
local BACKWARD = { { id = "b", move = word_back } }

---The `f` or `F` that lands on `goal`, if it is the first such character.
local function find_char(out, chars, start, goal)
  local char = chars[goal]
  -- A character with composing marks cannot be typed as one argument.
  if vim.fn.strchars(char) ~= 1 or (not NAMED[char] and char:find("^%c")) then
    return
  end
  local dir = goal > start and 1 or -1
  for i = start + dir, goal - dir, dir do
    if vim.startswith(chars[i], char) then
      return
    end
  end
  add(out, dir == 1 and "f" or "F", nil, NAMED[char] or char)
end

---Word motions use the current buffer's `iskeyword`.
---@param line string
---@param from integer 0-based byte column where the run started
---@param to integer 0-based byte column where it ended
---@return sensei.Target[] targets best first
function M.horizontal(line, from, to)
  local out = {}
  local chars, cols, index = split(line)
  local start, goal = index[from], index[to]
  if not start or not goal or start == goal then
    return out
  end

  if goal == 1 then
    add(out, "0")
  end
  local indent = line:find("[^ \t]")
  if indent and to == indent - 1 then
    add(out, "^")
  end
  if to == cols[#cols] then
    add(out, "$")
  end

  local classes = {}
  for i, char in ipairs(chars) do
    classes[i] = vim.fn.charclass(char)
  end
  local motions = goal > start and FORWARD or BACKWARD
  local landed = {}
  local function words(count)
    for m, motion in ipairs(motions) do
      -- false once the motion has left the line.
      local i = landed[m]
      if i == nil then
        i = start
      end
      landed[m] = i and motion.move(classes, i) or false
      if landed[m] == goal then
        add(out, motion.id, count)
      end
    end
  end

  words(1)
  find_char(out, chars, start, goal)
  for count = 2, MAX_WORDS do
    words(count)
  end
  return out
end

---@class sensei.Mark
---@field buf? integer
---@field win? integer
---@field tick? integer
---@field lnum? integer 1-based
---@field col? integer 0-based byte column

---Remember where the cursor is, in a table that is reused.
---@param slot sensei.Mark
function M.mark(slot)
  local cursor = vim.api.nvim_win_get_cursor(0)
  slot.buf = vim.api.nvim_get_current_buf()
  slot.win = vim.api.nvim_get_current_win()
  slot.tick = vim.api.nvim_buf_get_changedtick(slot.buf)
  slot.lnum, slot.col = cursor[1], cursor[2]
end

-- The direction each key moves in.
local STEP = { j = 1, k = -1, l = 1, h = -1 }

local function candidates(slot, result)
  local key, step = result.key, STEP[result.key]
  if
    not step
    or slot.buf ~= vim.api.nvim_get_current_buf()
    or slot.win ~= vim.api.nvim_get_current_win()
    or slot.tick ~= vim.api.nvim_buf_get_changedtick(slot.buf)
  then
    return {}
  end
  local lnum, col = unpack(vim.api.nvim_win_get_cursor(0))
  local distance = result.count * step

  if key == "j" or key == "k" then
    if lnum - slot.lnum ~= distance then
      return {}
    end
    local low, high = math.min(slot.lnum, lnum), math.max(slot.lnum, lnum)
    local lines = vim.api.nvim_buf_get_lines(0, low - 1, high, false)
    return M.vertical(slot.lnum, lnum, vim.api.nvim_buf_line_count(0), lines)
  end

  if lnum ~= slot.lnum then
    return {}
  end
  local line = vim.api.nvim_get_current_line()
  if #line > MAX_LINE then
    return {}
  end
  local _, _, index = split(line)
  local start, goal = index[slot.col], index[col]
  if not start or not goal or goal - start ~= distance then
    return {}
  end
  return M.horizontal(line, slot.col, col)
end

local function first_unmapped(slot, result)
  for _, found in ipairs(candidates(slot, result)) do
    -- A mapped key may not do the built-in motion.
    if vim.fn.maparg(found.id, "n") == "" then
      return found
    end
  end
end

---The motion that goes from the mark to the cursor, for a finished run.
---@param slot sensei.Mark where the run started
---@param result sensei.RepeatResult
---@return sensei.Target?
function M.find(slot, result)
  local ok, found = pcall(first_unmapped, slot, result)
  if ok then
    return found
  end
end

return M

---Picks one command the user hardly ever uses, based on what they already do.

local M = {}

---@class sensei.Lesson
---@field id string
---@field ids string[] parser command ids that count as using it
---@field label string the keys to try
---@field tip string what they do
---@field when string[] parser command ids that show it would help

local MIN_DATA = 300
local MIN_RELATED = 20
local LEARNED = 5

---Every `{operator}{i|a}{target}` text object command.
---@param targets string one character per target
local function objects(targets)
  local ids = {}
  for _, op in ipairs({ "c", "d", "y" }) do
    for _, kind in ipairs({ "i", "a" }) do
      for target in targets:gmatch(".") do
        ids[#ids + 1] = op .. kind .. target
      end
    end
  end
  return ids
end

local CTRL_A = vim.keycode("<C-a>")
local CTRL_D = vim.keycode("<C-d>")
local CTRL_O = vim.keycode("<C-o>")
local CTRL_U = vim.keycode("<C-u>")
local CTRL_X = vim.keycode("<C-x>")

-- stylua: ignore
---@type sensei.Lesson[]
M.list = {
  { id = "quote_objects", ids = objects("\"'`"), label = 'ci"',
    tip = "Change the text inside quotes from anywhere on the line. Also di\", ya\" and ci'.",
    when = { "cw", "ciw", "dw" } },
  { id = "bracket_objects", ids = objects("()b[]{}B<>"), label = "ci(",
    tip = "Change everything inside brackets. Also di{, ya[ and ci<.",
    when = { "cw", "ciw", "dw" } },
  { id = "till", ids = { "t", "T", "dt", "dT", "ct", "cT", "yt", "yT" }, label = "t{char}",
    tip = "Move to just before a character; dt) deletes up to the parenthesis.",
    when = { "f", "df", "dw" } },
  { id = "dot", ids = { "." }, label = ".",
    tip = "Repeat the last change at the cursor.",
    when = { "x", "dd", "dw", "cw" } },
  { id = "paragraph", ids = { "}", "{", "d}", "d{", "c}", "c{", "y}", "y{" }, label = "} / {",
    tip = "Jump to the next or previous blank line.",
    when = { "j", "k" } },
  { id = "half_page", ids = { CTRL_D, CTRL_U }, label = "<C-d> / <C-u>",
    tip = "Scroll half a screen down or up.",
    when = { "j", "k" } },
  { id = "match_pair", ids = { "%", "d%", "c%", "y%" }, label = "%",
    tip = "Jump to the matching bracket.",
    when = { "j", "k" } },
  { id = "center", ids = { "zz", "z." }, label = "zz",
    tip = "Put the cursor line in the middle of the window.",
    when = { CTRL_D, CTRL_U, "G" } },
  { id = "star", ids = { "*", "#" }, label = "*",
    tip = "Search for the word under the cursor; # searches backward.",
    when = { "/", "n" } },
  { id = "jump_back", ids = { CTRL_O }, label = "<C-o>",
    tip = "Go back to where you were before the last jump.",
    when = { "gg", "G", "/" } },
  { id = "open_line", ids = { "o", "O" }, label = "o / O",
    tip = "Open a new line below or above and start inserting.",
    when = { "A", "$" } },
  { id = "paragraph_objects", ids = objects("p"), label = "dap / yap",
    tip = "Delete or yank a whole paragraph, wherever the cursor is in it.",
    when = { "dd", "yy" } },
  { id = "increment", ids = { CTRL_A, CTRL_X }, label = "<C-a>",
    tip = "Add one to the number at or after the cursor; <C-x> subtracts.",
    when = { "r" } },
  { id = "swap_case", ids = { "~" }, label = "~",
    tip = "Switch the case of the character under the cursor.",
    when = { "r" } },
}

---@param keys table<string, integer>
---@param ids string[]
---@return integer
local function uses(keys, ids)
  local total = 0
  for _, id in ipairs(ids) do
    total = total + (keys[id] or 0)
  end
  return total
end

---The lesson to show: a started one first, then catalog order. Pure.
---@param data sensei.StatsData
---@return sensei.Lesson? lesson
---@return integer|"few_data"|"done" info how often it was used, or why there is no lesson
function M.pick(data)
  local recorded = 0
  for _, count in pairs(data.keys) do
    recorded = recorded + count
  end
  if recorded < MIN_DATA then
    return nil, "few_data"
  end

  local unused
  for _, lesson in ipairs(M.list) do
    local used = uses(data.keys, lesson.ids)
    if used < LEARNED and uses(data.keys, lesson.when) >= MIN_RELATED then
      if used > 0 then
        return lesson, used
      end
      unused = unused or lesson
    end
  end
  if unused then
    return unused, 0
  end
  return nil, "done"
end

local NO_LESSON = {
  few_data = {
    "Not enough data yet.",
    ("sensei needs %d recorded commands; stats must be on."):format(MIN_DATA),
  },
  done = { "Nothing new to suggest right now." },
}

---Format the lesson as buffer lines. Pure.
---@param data sensei.StatsData
---@return string[]
function M.render(data)
  local lesson, info = M.pick(data)
  if not lesson then
    return vim.list_extend({ "sensei learn", "" }, NO_LESSON[info])
  end
  local why = {}
  for _, id in ipairs(lesson.when) do
    local count = data.keys[id]
    if count then
      why[#why + 1] = ("%s (%d)"):format(vim.fn.keytrans(id), count)
    end
  end
  return {
    "sensei learn",
    "",
    "Try: " .. lesson.label,
    lesson.tip,
    "",
    "Picked because you use " .. table.concat(why, ", ") .. ".",
    ("You have used %s %d of %d times."):format(lesson.label, info, LEARNED),
  }
end

---Show the current lesson in a scratch split.
function M.open()
  local data = require("sensei.stats").data()
  require("sensei.view").open(M.render(data))
end

return M

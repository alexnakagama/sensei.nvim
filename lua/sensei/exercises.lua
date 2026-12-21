---One fixed practice exercise per tracked habit. Data and ordering only.

local M = {}

---@class sensei.Exercise
---@field id string the hint id of the habit
---@field goal string what to do, without saying how
---@field lines string[]
---@field cursor { [1]: integer, [2]: integer } start position, {row1, col0}
---@field want_lines? string[] the goal text, for editing exercises
---@field want_cursor? { [1]: integer, [2]: integer } the goal position, for motions
---@field max_keys integer
---@field answer string the better keys
---@field slow string the habit's keys, which never solve

local NUMBERED = { "line 1", "line 2", "line 3", "line 4", "line 5", "line 6", "line 7" }

-- stylua: ignore
---@type sensei.Exercise[]
M.list = {
  { id = "repeat_j", goal = "Go to line 6",
    lines = NUMBERED, cursor = { 1, 0 }, want_cursor = { 6, 0 },
    max_keys = 3, answer = "5j", slow = "jjjjj" },
  { id = "repeat_k", goal = "Go to line 2",
    lines = NUMBERED, cursor = { 7, 0 }, want_cursor = { 2, 0 },
    max_keys = 3, answer = "5k", slow = "kkkkk" },
  { id = "repeat_x", goal = 'Delete "abcd"',
    lines = { "abcdef" }, cursor = { 1, 0 }, want_lines = { "ef" },
    max_keys = 2, answer = "4x", slow = "xxxx" },
  { id = "repeat_dd", goal = 'Delete every line above "e"',
    lines = { "a", "b", "c", "d", "e" }, cursor = { 1, 0 }, want_lines = { "e" },
    max_keys = 3, answer = "4dd", slow = "dddddddd" },
  { id = "repeat_i_<BS>", goal = 'Fix the typo to get "hello world"',
    lines = { "hello wrold" }, cursor = { 1, 0 }, want_lines = { "hello world" },
    max_keys = 8, answer = "A<C-w>world<Esc>", slow = "A<BS><BS><BS><BS><BS>world<Esc>" },
  { id = "seq_$a", goal = "Add a semicolon at the end of the line",
    lines = { "foo()" }, cursor = { 1, 0 }, want_lines = { "foo();" },
    max_keys = 3, answer = "A;<Esc>", slow = "$a;<Esc>" },
  { id = "seq_^i", goal = 'Add a "-" before the first word',
    lines = { "  foo" }, cursor = { 1, 4 }, want_lines = { "  -foo" },
    max_keys = 3, answer = "I-<Esc>", slow = "^i-<Esc>" },
  { id = "seq_xi", goal = 'Change "cat" to "bat"',
    lines = { "cat" }, cursor = { 1, 0 }, want_lines = { "bat" },
    max_keys = 3, answer = "sb<Esc>", slow = "xib<Esc>" },
  { id = "seq_hx", goal = 'Delete the "x" before the cursor',
    lines = { "abxc" }, cursor = { 1, 3 }, want_lines = { "abc" },
    max_keys = 1, answer = "X", slow = "hx" },
  { id = "seq_d$", goal = 'Delete everything after "keep"',
    lines = { "keep drop it" }, cursor = { 1, 4 }, want_lines = { "keep" },
    max_keys = 1, answer = "D", slow = "d$" },
  { id = "seq_c$", goal = 'Replace "old one" with "1"',
    lines = { "x = old one" }, cursor = { 1, 4 }, want_lines = { "x = 1" },
    max_keys = 3, answer = "C1<Esc>", slow = "c$1<Esc>" },
  { id = "seq_y$", goal = 'Double the text to get "abab"',
    lines = { "ab" }, cursor = { 1, 0 }, want_lines = { "abab" },
    max_keys = 3, answer = "Y$p", slow = "y$$p" },
  { id = "seq_bdw", goal = 'Delete the word "extra"',
    lines = { "one extra two" }, cursor = { 1, 6 }, want_lines = { "one two" },
    max_keys = 3, answer = "daw", slow = "bdw" },
  { id = "seq_bde", goal = "Delete the word inside the parentheses",
    lines = { "(word)" }, cursor = { 1, 3 }, want_lines = { "()" },
    max_keys = 3, answer = "diw", slow = "bde" },
  { id = "seq_bcw", goal = 'Change the word inside the parentheses to "a"',
    lines = { "(word)" }, cursor = { 1, 3 }, want_lines = { "(a)" },
    max_keys = 5, answer = "ciwa<Esc>", slow = "bcwa<Esc>" },
  { id = "visual_object", goal = "Empty the parentheses",
    lines = { "(word)" }, cursor = { 1, 3 }, want_lines = { "()" },
    max_keys = 3, answer = "diw", slow = "viwd" },
  { id = "visual_line", goal = 'Delete the line "a"',
    lines = { "a", "b" }, cursor = { 1, 0 }, want_lines = { "b" },
    max_keys = 2, answer = "dd", slow = "Vd" },
  { id = "visual_lines", goal = 'Delete the lines "a" and "b"',
    lines = { "a", "b", "c" }, cursor = { 1, 0 }, want_lines = { "c" },
    max_keys = 2, answer = "dj", slow = "Vjd" },
}

local BY_ID = {}
for _, exercise in ipairs(M.list) do
  BY_ID[exercise.id] = exercise
end

---The exercises for one round: unmastered habits (in `entries` order), then
---habits without a score (table order), then mastered ones.
---@param entries sensei.ProgressEntry[] lowest score first
---@param n integer
---@return sensei.Exercise[]
function M.pick(entries, n)
  local picked, seen = {}, {}

  local function add(exercise)
    if exercise and not seen[exercise.id] and #picked < n then
      seen[exercise.id] = true
      picked[#picked + 1] = exercise
    end
  end

  local scored = {}
  for _, entry in ipairs(entries) do
    scored[entry.id] = true
    if not entry.mastered then
      add(BY_ID[entry.id])
    end
  end
  for _, exercise in ipairs(M.list) do
    if not scored[exercise.id] then
      add(exercise)
    end
  end
  for _, entry in ipairs(entries) do
    add(BY_ID[entry.id])
  end
  return picked
end

return M

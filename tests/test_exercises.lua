local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local exercises = require("sensei.exercises")

local T = new_set()

local function ids(list)
  return vim.tbl_map(function(exercise)
    return exercise.id
  end, list)
end

local function entry(id, mastered)
  return { id = id, mastered = mastered or false }
end

T["every exercise is complete and has a unique id"] = function()
  local seen = {}
  eq(#exercises.list, 18)
  for _, e in ipairs(exercises.list) do
    eq(seen[e.id], nil)
    seen[e.id] = true
    eq(#e.goal > 0 and #e.lines > 0, true)
    eq(e.want_lines ~= nil or e.want_cursor ~= nil, true)
    eq(e.answer ~= e.slow, true)
    local answer = vim.api.nvim_replace_termcodes(e.answer, true, true, true)
    eq(#vim.fn.keytrans(answer) > 0, true)
  end
end

T["without scores the table order is used"] = function()
  eq(ids(exercises.pick({}, 3)), { "repeat_j", "repeat_k", "repeat_x" })
end

T["unmastered first, then unscored, then mastered"] = function()
  local entries = { entry("seq_xi"), entry("repeat_k"), entry("repeat_j", true) }
  eq(ids(exercises.pick(entries, 5)), { "seq_xi", "repeat_k", "repeat_x", "repeat_dd", "repeat_i_<BS>" })
  local all = ids(exercises.pick(entries, 100))
  eq(#all, 18)
  eq(all[18], "repeat_j")
end

T["mastered habits fill the round when nothing else is left"] = function()
  local entries = {}
  for i, e in ipairs(exercises.list) do
    entries[i] = entry(e.id, true)
  end
  eq(ids(exercises.pick(entries, 2)), { "repeat_j", "repeat_k" })
end

T["unknown and duplicate ids are skipped"] = function()
  local entries = { entry("nope"), entry("seq_hx"), entry("seq_hx") }
  eq(ids(exercises.pick(entries, 2)), { "seq_hx", "repeat_j" })
end

return T

local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local progress = require("sensei.progress")
local stats = require("sensei.stats")

local T = new_set({
  hooks = {
    pre_case = function()
      stats.reset()
    end,
  },
})

local function cmd(id, counted)
  return { id = id, counted = counted or false }
end

local function hits(n, id, counted)
  for _ = 1, n do
    progress.hit(cmd(id, counted))
  end
end

T["hits without a score are ignored"] = function()
  hits(3, "j", true)
  hits(3, "A")
  eq(stats.snapshot().scores, {})
  eq(stats.is_dirty(), false)
end

T["first miss starts at zero and speaks"] = function()
  eq(progress.miss("repeat_j"), 1)
  eq(stats.score("repeat_j"), 0)
end

T["untracked ids always speak and store nothing"] = function()
  eq(progress.miss("repeat_l"), 1)
  eq(stats.snapshot().scores, {})
end

T["4 hits slow the hint down, 8 retire it"] = function()
  progress.miss("repeat_j")
  hits(4, "j", true)
  eq(progress.miss("repeat_j"), 6)

  stats.reset()
  progress.miss("repeat_j")
  hits(8, "j", true)
  eq(progress.miss("repeat_j"), nil)
end

T["one slip is forgiven, a relapse speaks again"] = function()
  progress.miss("repeat_j")
  hits(12, "j", true)
  eq(progress.miss("repeat_j"), nil)
  -- Repeating the old habit brings the hint back, slowed first, then in full.
  eq(progress.miss("repeat_j"), 6)
  eq(progress.miss("repeat_j"), 6)
  eq(progress.miss("repeat_j"), 1)
end

T["plain j is not a hit, a counted better command is not one either"] = function()
  progress.miss("repeat_j")
  progress.miss("seq_$a")
  hits(5, "j", false)
  hits(5, "A", true)
  eq(stats.snapshot().scores, { repeat_j = 0, ["seq_$a"] = 0 })
end

T["a better command raises the operator shortcut scores"] = function()
  progress.miss("seq_d$")
  progress.miss("seq_bdw")
  hits(1, "D")
  hits(1, "daw")
  eq(stats.snapshot().scores, { ["seq_d$"] = 0.2, seq_bdw = 0.2 })
end

T["one better command raises several scores"] = function()
  progress.miss("seq_bde")
  progress.miss("visual_object")
  hits(1, "diw")
  eq(stats.snapshot().scores, { seq_bde = 0.2, visual_object = 0.2 })
end

T["dj, with or without a count, raises visual_lines"] = function()
  progress.miss("visual_lines")
  hits(1, "dj")
  hits(1, "dj", true)
  eq(math.abs(stats.score("visual_lines") - 0.36) < 1e-9, true)
end

T["dd raises visual_line, and a counted dd also repeat_dd"] = function()
  progress.miss("visual_line")
  progress.miss("repeat_dd")
  hits(1, "dd", true)
  eq(stats.snapshot().scores, { visual_line = 0.2, repeat_dd = 0.2 })
end

T["<C-w> and <C-u> raise the <BS> score"] = function()
  progress.miss("repeat_i_<BS>")
  hits(1, "i_<C-w>")
  hits(1, "i_<C-u>")
  eq(math.abs(stats.score("repeat_i_<BS>") - 0.36) < 1e-9, true)
end

T["a sequence result counts as three misses"] = function()
  stats.set_score("seq_xi", 1)
  eq(progress.miss("seq_xi"), nil)
  eq(math.abs(stats.score("seq_xi") - 0.8 ^ 3) < 1e-9, true)
end

T["report sorts by score and picks the most hinted unmastered habit"] = function()
  local data = {
    scores = { repeat_j = 0.9, ["seq_$a"] = 0.592, repeat_dd = 0.2, unknown = 0.1 },
    hints = { repeat_j = 50, ["seq_$a"] = 7, repeat_dd = 2, repeat_l = 90 },
  }
  local entries, next_label = progress.report(data)
  eq(entries, {
    { id = "repeat_dd", label = "dd -> {n}dd", percent = 20, mastered = false },
    { id = "seq_$a", label = "$a -> A", percent = 59, mastered = false },
    { id = "repeat_j", label = "j -> {n}j", percent = 90, mastered = true },
  })
  eq(next_label, "$a -> A")
end

local function near(id, score)
  eq(math.abs(stats.score(id) - score) < 1e-9, true)
end

T["a suggested motion is credited once"] = function()
  progress.miss("repeat_j")
  progress.suggested("repeat_j", "}")
  hits(2, "}")
  near("repeat_j", 0.2)
end

T["a counted use of a suggested motion is credited"] = function()
  progress.miss("repeat_k")
  progress.suggested("repeat_k", "{")
  hits(1, "{", true)
  near("repeat_k", 0.2)
end

T["one use credits every hint that suggested it"] = function()
  progress.miss("repeat_j")
  progress.miss("repeat_k")
  progress.suggested("repeat_j", "G")
  progress.suggested("repeat_k", "G")
  hits(1, "G")
  near("repeat_j", 0.2)
  near("repeat_k", 0.2)
end

T["a command credits a score only once"] = function()
  progress.miss("seq_$a")
  progress.suggested("seq_$a", "A")
  hits(1, "A")
  near("seq_$a", 0.2)
end

T["suggestions for untracked hints are ignored"] = function()
  progress.suggested("repeat_l", "w")
  progress.suggested("repeat_h", "b")
  hits(1, "w")
  hits(1, "b")
  eq(stats.snapshot().scores, {})
end

T["report is empty without scores"] = function()
  local entries, next_label = progress.report({ scores = {}, hints = {} })
  eq(entries, {})
  eq(next_label, nil)
end

return T

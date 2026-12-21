local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local insert = require("sensei.insert")
local rule = require("sensei.rules.repeat_insert")
local opts = { threshold = 4, insert_threshold = 6, idle_ms = 1000 }

-- Feed `n` presses of `key`, then a letter to end the run.
local function run(key, n)
  local state, out, t = rule.new_state(), {}, 0
  local typed = vim.keycode(key)
  for i = 1, n + 1 do
    t = t + 10
    local r = rule.feed(state, insert.command(i <= n and typed or "x"), t, opts)
    if r then
      table.insert(out, r)
    end
  end
  return out
end

local T = new_set()

T["it is fed Insert-mode keys"] = function()
  eq(rule.insert, true)
end

T["fires at insert_threshold, not at threshold"] = function()
  eq(run("<BS>", 5), {})
  eq(run("<BS>", 6), { { key = "i_<BS>", count = 6 } })
end

T["untracked and replacement keys never fire"] = function()
  eq(run("a", 8), {})
  eq(run("<C-w>", 8), {})
  eq(run("<C-u>", 8), {})
end

T["format"] = new_set({
  parametrize = {
    { "i_<BS>", "try <C-w> (word) or <C-u> (line) instead of 7 <BS>" },
    { "i_<Del>", "try <Esc> then dw or D instead of 7 <Del>" },
    { "i_<Left>", "try <S-Left> to move by word, or <Esc> then a motion, instead of 7 <Left>" },
    { "i_<Right>", "try <S-Right> to move by word, or <Esc> then a motion, instead of 7 <Right>" },
    { "i_<Up>", "try <Esc> then 7k instead of 7 <Up>" },
    { "i_<Down>", "try <Esc> then 7j instead of 7 <Down>" },
  },
})

T["format"]["names a better key"] = function(key, message)
  eq(rule.format({ key = key, count = 7 }), message)
end

T["hint id is per key"] = function()
  eq(rule.hint_id({ key = "i_<BS>", count = 6 }), "repeat_i_<BS>")
end

return T

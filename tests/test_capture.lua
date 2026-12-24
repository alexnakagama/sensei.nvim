local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

local function msgs()
  return child.lua_get("_G.msgs")
end

local T = new_set({
  hooks = {
    pre_case = function()
      child.restart({ "-u", "tests/minimal_init.lua" })
      child.lua(
        [[
        vim.env.XDG_DATA_HOME = ...
        _G.msgs = {}
        vim.notify = function(m) table.insert(_G.msgs, m) end
        require("sensei").setup()
      ]],
        { vim.fn.tempname() }
      )
      child.api.nvim_buf_set_lines(0, 0, -1, false, vim.split(string.rep("x", 20), ""))
    end,
    post_case = function()
      child.stop()
    end,
  },
})

T["jjjjjl gives exactly one hint"] = function()
  child.type_keys("jjjjjl")
  vim.loop.sleep(50)
  child.lua("vim.wait(100)")
  local m = msgs()
  eq(#m, 1)
  eq(m[1]:find("try 5j", 1, true) ~= nil, true)
end

T["an ignored buffer gives no hint and no counts"] = function()
  child.lua("require('sensei.capture').ignore(vim.api.nvim_get_current_buf())")
  child.type_keys("jjjjjl")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
  eq(child.lua_get("require('sensei.stats').snapshot().keys"), {})

  child.lua("require('sensei.capture').ignore(nil)")
  child.type_keys("gg", "jjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
end

T["5j does not fire"] = function()
  child.type_keys("5jl")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

T["djjj does not fire"] = function()
  child.type_keys("djjjl")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

T["visual jjjjj does not fire"] = function()
  child.type_keys("vjjjjj", "<Esc>")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

T["same run again within cooldown is silent"] = function()
  child.type_keys("jjjjjl")
  child.type_keys("gg", "jjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
end

T["remapped j (gj) still counts"] = function()
  child.lua("vim.keymap.set('n', 'j', 'gj')")
  child.type_keys("jjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
end

T["llllllj on a long line gives one hint"] = function()
  child.api.nvim_buf_set_lines(0, 0, -1, false, { string.rep("a", 40), "b" })
  child.type_keys("llllllj")
  child.lua("vim.wait(100)")
  local m = msgs()
  eq(#m, 1)
  eq(m[1]:find("try w/e or f{char} instead of llllll", 1, true) ~= nil, true)
end

T["disabled rule stays silent"] = function()
  child.lua("require('sensei').setup({ rules = { repeat_hl = false } })")
  child.api.nvim_buf_set_lines(0, 0, -1, false, { string.rep("a", 40), "b" })
  child.type_keys("llllllj")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

local function snap()
  return child.lua_get("require('sensei.stats').snapshot()")
end

T["dwdwdwdw gives one hint"] = function()
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "one two three four five six" })
  child.type_keys("dwdwdwdwl")
  child.lua("vim.wait(100)")
  local m = msgs()
  eq(#m, 1)
  eq(m[1]:find("try 4dw, or dw then . to repeat", 1, true) ~= nil, true)
end

T["the argument of f is not a motion"] = function()
  child.type_keys("fjjjjl")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
  eq(snap().keys.j, 3)
end

T["rx does not break the next run"] = function()
  child.type_keys("rxjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
  eq(snap().hints, { repeat_j = 1 })
end

T["dw is counted as one command"] = function()
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "one two three" })
  child.type_keys("dw")
  local s = snap()
  eq(s.keys.dw, 1)
  eq(s.keys.d, nil)
  eq(s.keys.w, nil)
end

T["q that stops a recording takes no argument"] = function()
  child.type_keys("qaq", "jjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
  eq(snap().keys.q, 2)
end

T["stats count keys and count-prefixed keys"] = function()
  child.type_keys("jj5jx")
  local s = snap()
  eq(s.keys.j, 3)
  eq(s.counted.j, 1)
  eq(s.keys["5"], nil)
  eq(s.keys.x, 1)
end

T["stats = false records nothing"] = function()
  child.lua("require('sensei').setup({ stats = false })")
  child.type_keys("jj5jx")
  local s = snap()
  eq(s.keys, {})
  eq(s.hints, {})
end

T["insert-mode text is not counted"] = function()
  child.type_keys("iabc<Esc>")
  local s = snap()
  eq(s.keys.a, nil)
  eq(s.keys.i, 1)
end

T["shown hint is counted"] = function()
  child.type_keys("jjjjjl")
  eq(snap().hints, { repeat_j = 1 })
end

local function use_three_times(keys)
  child.api.nvim_buf_set_lines(0, 0, -1, false, { string.rep("ax", 10) })
  for _ = 1, 3 do
    child.type_keys("0", keys, "<Esc>")
  end
  child.lua("vim.wait(100)")
end

T["$a three times gives one hint"] = function()
  use_three_times("$a")
  local m = msgs()
  eq(#m, 1)
  eq(m[1]:find("try A instead of $a", 1, true) ~= nil, true)
  eq(snap().hints["seq_$a"], 1)
end

T["c$ three times gives one hint"] = function()
  use_three_times("c$")
  local m = msgs()
  eq(#m, 1)
  eq(m[1]:find("try C instead of c$", 1, true) ~= nil, true)
  eq(snap().hints["seq_c$"], 1)
end

T["fxi three times is silent"] = function()
  use_three_times("fxi")
  eq(msgs(), {})
end

T["disabled sequences rule stays silent"] = function()
  child.lua("require('sensei').setup({ rules = { sequences = false } })")
  use_three_times("$a")
  eq(msgs(), {})
end

local function score(id)
  return child.lua_get("require('sensei.stats').score(...)", { id })
end

local function master_j()
  child.lua("require('sensei.stats').set_score('repeat_j', 0.9)")
end

T["a mastered hint is silent"] = function()
  master_j()
  child.type_keys("jjjjjl")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

T["adaptive = false still hints"] = function()
  child.lua("require('sensei').setup({ adaptive = false })")
  master_j()
  child.type_keys("jjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
  eq(score("repeat_j"), 0.9)
end

T["stats = false still hints"] = function()
  master_j()
  child.lua("require('sensei').setup({ stats = false })")
  child.type_keys("jjjjjl")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
end

T["a counted j after a hint raises the score"] = function()
  child.type_keys("jjjjjl")
  eq(score("repeat_j"), 0)
  child.type_keys("gg", "5j")
  eq(score("repeat_j"), 0.2)
end

T["the stats view shows progress"] = function()
  child.type_keys("jjjjjl")
  child.lua("require('sensei.stats').open()")
  local lines = child.api.nvim_buf_get_lines(0, 0, -1, false)
  local text = table.concat(lines, "\n")
  eq(text:find("Progress\n  j -> {n}j  0%\n\nWork on next: j -> {n}j", 1, true) ~= nil, true)
end

local function fake_flash()
  child.lua([[
    package.loaded.flash = {}
    vim.keymap.set("n", "s", function() end, { desc = "Flash" })
  ]])
end

local function run_j(count)
  child.type_keys(string.rep("j", count), "l")
  child.lua("vim.wait(100)")
  local m = msgs()
  eq(#m, 1)
  return m[1]
end

T["a long run names the jump plugin"] = function()
  fake_flash()
  eq(run_j(9):find("try 9j or flash (s) instead of", 1, true) ~= nil, true)
end

T["a short run does not name the jump plugin"] = function()
  fake_flash()
  eq(run_j(5):find("flash", 1, true), nil)
end

T["without a jump plugin the hint is unchanged"] = function()
  eq(run_j(9), "[sensei] try 9j instead of jjjjjjjjj")
end

T["jump = false leaves the hint unchanged"] = function()
  child.lua("require('sensei').setup({ jump = false })")
  fake_flash()
  eq(run_j(9), "[sensei] try 9j instead of jjjjjjjjj")
end

local function insert_keys(...)
  child.type_keys("i", ...)
  child.lua("vim.wait(100)")
end

local BS_HINT = "[sensei] try <C-w> (word) or <C-u> (line) instead of 6 <BS>"

T["six <BS> then a letter gives one hint"] = function()
  insert_keys("abcdefgh", string.rep("<BS>", 6), "x")
  eq(msgs(), { BS_HINT })
end

T["five <BS> is silent"] = function()
  insert_keys("abcdefgh", string.rep("<BS>", 5), "x")
  eq(msgs(), {})
end

T["disabled repeat_insert rule stays silent"] = function()
  child.lua("require('sensei').setup({ rules = { repeat_insert = false } })")
  insert_keys("abcdefgh", string.rep("<BS>", 6), "x")
  eq(msgs(), {})
end

T["six <Down> in Insert mode hints"] = function()
  insert_keys(string.rep("<Down>", 6), "x")
  eq(#msgs(), 1)
end

T["<Down> in a popup menu does not hint"] = function()
  child.lua([[vim.keymap.set("i", "<F2>", function()
    vim.fn.complete(vim.fn.col("."), { "aa", "bb", "cc" })
  end)]])
  insert_keys("<F2>", string.rep("<Down>", 6))
  eq(child.fn.pumvisible(), 1)
  eq(msgs(), {})
end

T["mapped <Down> does not hint"] = function()
  child.lua("vim.keymap.set('i', '<Down>', '<Down>')")
  insert_keys(string.rep("<Down>", 6), "x")
  eq(msgs(), {})
end

T["<BS> outside a normal buffer does not hint"] = function()
  child.lua("vim.bo.buftype = 'nofile'")
  insert_keys("abcdefgh", string.rep("<BS>", 6), "x")
  eq(msgs(), {})
end

T["Insert mode ends a Normal-mode run"] = function()
  child.type_keys("jj", "i<Esc>", "jj", "l")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

T["stats hold no Insert keys or typed text"] = function()
  insert_keys("qzv", string.rep("<BS>", 6), "<Left><C-w><C-u><Esc>")
  for id in pairs(snap().keys) do
    eq(id:find("i_", 1, true), nil)
  end
  eq(snap().keys.q, nil)
  eq(snap().keys.z, nil)
  eq(snap().keys.v, nil)
  eq(snap().hints, { ["repeat_i_<BS>"] = 1 })
end

T["<C-w> after a <BS> hint raises the score"] = function()
  insert_keys("abcdefgh", string.rep("<BS>", 6), "x")
  eq(score("repeat_i_<BS>"), 0)
  child.type_keys("<C-w>")
  eq(score("repeat_i_<BS>"), 0.2)
end

local VIWD_HINT = "[sensei] try diw instead of viwd"

local function visual_keys(times, ...)
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "one two three four five six seven", "b" })
  for _ = 1, times do
    child.type_keys("0", ...)
  end
  child.lua("vim.wait(100)")
end

T["viwd three times gives one hint"] = function()
  visual_keys(3, "viwd")
  eq(msgs(), { VIWD_HINT })
  eq(snap().hints, { visual_object = 1 })
end

T["viwd twice is silent"] = function()
  visual_keys(2, "viwd")
  eq(msgs(), {})
end

T["disabled visual_ops rule stays silent"] = function()
  child.lua("require('sensei').setup({ rules = { visual_ops = false } })")
  visual_keys(3, "viwd")
  eq(msgs(), {})
end

T["a mapped Visual operator does not hint"] = function()
  child.lua("vim.keymap.set('x', '>', '>gv')")
  visual_keys(3, "V>", "<Esc>")
  eq(msgs(), {})
end

T["a selection restored by gv does not hint"] = function()
  visual_keys(3, "viw<Esc>", "gv", "d")
  eq(msgs(), {})
end

T["diw after a Visual hint raises the score"] = function()
  visual_keys(3, "viwd")
  eq(score("visual_object"), 0)
  child.type_keys("diw")
  eq(score("visual_object"), 0.2)
end

T["stats hold no Visual operator"] = function()
  visual_keys(3, "viwd")
  eq(snap().keys.v, 3)
  eq(snap().keys.d, nil)
  eq(snap().keys.i, nil)
  eq(snap().keys.w, nil)
end

-- Line 7 is empty, so `}` from line 1 goes there.
local PARAGRAPH = { "a", "b", "c", "d", "e", "f", "", "g", "h", "i" }
local PLAIN = "[sensei] try 6j instead of jjjjjj"
local TARGET = "[sensei] try } instead of jjjjjj"

local function run_paragraph(ending)
  child.api.nvim_buf_set_lines(0, 0, -1, false, PARAGRAPH)
  child.type_keys("jjjjjj", ending or "l")
  child.lua("vim.wait(100)")
end

T["a run to the end of a paragraph names }"] = function()
  run_paragraph()
  eq(msgs(), { TARGET })
end

T["a run ended by an edit still gets its target"] = function()
  run_paragraph("dd")
  eq(msgs(), { TARGET })
end

T["a run across a closed fold gets the plain hint"] = function()
  child.api.nvim_buf_set_lines(0, 0, -1, false, PARAGRAPH)
  child.cmd("2,4fold")
  child.type_keys("jjjjjj", "l")
  child.lua("vim.wait(100)")
  eq(msgs(), { PLAIN })
end

T["a mapped } gets the plain hint"] = function()
  child.lua("vim.keymap.set('n', '}', '<Nop>')")
  run_paragraph()
  eq(msgs(), { PLAIN })
end

T["context = false gives the plain hint"] = function()
  child.lua("require('sensei').setup({ context = false })")
  run_paragraph()
  eq(msgs(), { PLAIN })
end

T["the key that ends a run marks the next one"] = function()
  child.lua("require('sensei').setup({ gap_ms = 0 })")
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d", "", "e" })
  child.type_keys("jjjj", "kkkk", "l")
  child.lua("vim.wait(100)")
  eq(msgs(), { "[sensei] try } instead of jjjj", "[sensei] try gg instead of kkkk" })
end

T["a silent run still marks the next one"] = function()
  child.lua("require('sensei').setup({ gap_ms = 0 })")
  master_j()
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d", "", "e" })
  child.type_keys("jjjj", "kkkk", "l")
  child.lua("vim.wait(100)")
  eq(msgs(), { "[sensei] try gg instead of kkkk" })
end

T["the suggested motion raises the score once"] = function()
  run_paragraph()
  eq(score("repeat_j"), 0)
  child.type_keys("gg", "}")
  eq(score("repeat_j"), 0.2)
  child.type_keys("gg", "}")
  eq(score("repeat_j"), 0.2)
end

T["adaptive = false does not credit the suggested motion"] = function()
  child.lua("require('sensei').setup({ adaptive = false })")
  run_paragraph()
  child.lua("require('sensei').setup()")
  child.type_keys("gg", "}")
  eq(score("repeat_j"), vim.NIL)
end

T["last_error keeps a handler failure until the next attach"] = function()
  local function last_error()
    return child.lua_get("require('sensei.capture').last_error()")
  end
  child.type_keys("jl")
  eq(last_error(), vim.NIL)

  child.lua("require('sensei.stats').record = function() error('boom') end")
  child.type_keys("j")
  eq(last_error():find("boom", 1, true) ~= nil, true)

  child.lua("require('sensei.capture').detach()")
  child.lua("require('sensei.capture').attach()")
  eq(last_error(), vim.NIL)
end

T["a muted hint is silent and keeps its score and count"] = function()
  child.lua("require('sensei.mute').set('seq_xi', true)")
  child.lua("require('sensei.stats').set_score('seq_xi', 0.9)")
  child.lua("require('sensei').setup()")
  use_three_times("xi<Esc>")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
  eq(score("seq_xi"), 0.9)
  eq(snap().hints["seq_xi"], nil)

  use_three_times("$a<Esc>")
  child.lua("vim.wait(100)")
  eq(#msgs(), 1)
  eq(msgs()[1]:find("try A instead of $a", 1, true) ~= nil, true)
end

T["a mute works with stats = false and is loaded by enable()"] = function()
  child.lua("require('sensei').setup({ enabled = false, stats = false })")
  -- Written as another instance would, behind this one's back.
  child.lua([[
    local file = require("sensei.mute").path()
    vim.fn.mkdir(vim.fs.dirname(file), "p")
    vim.fn.writefile({ vim.json.encode({ version = 1, muted = { repeat_j = true } }) }, file)
  ]])
  child.lua("require('sensei').enable()")
  child.type_keys("jjjjjl")
  child.lua("vim.wait(100)")
  eq(msgs(), {})
end

return T

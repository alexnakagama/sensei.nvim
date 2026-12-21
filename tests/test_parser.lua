local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local parser = require("sensei.parser")

---Feed `{ key, mode }` pairs, collecting copies of the commands. Keys the mode rejects reset the state.
local function feed(steps, recording)
  local state, out = parser.new_state(), {}
  for _, step in ipairs(steps) do
    local key, mode = vim.keycode(step[1]), step[2] or "n"
    if not parser.accepts(state, mode) then
      parser.reset(state)
    else
      local cmd = parser.feed(state, key, mode, recording or false)
      if cmd then
        table.insert(out, { vim.fn.keytrans(cmd.id), cmd.arg, cmd.counted })
      end
    end
  end
  return out
end

---Feed single-character keys, all in mode `n` unless an operator makes Neovim report `no`.
local function run(keys, recording)
  local steps = {}
  for _, k in ipairs(vim.fn.split(keys, "\\zs")) do
    table.insert(steps, { k })
  end
  return feed(steps, recording)
end

local function cmd(id, arg, counted)
  return { id, arg, counted or false }
end

local T = new_set()

T["probed"] = new_set({
  parametrize = {
    { { { "d" }, { "f", "no" }, { "x", "no" } }, { cmd("df", "x") } },
    { { { "g" }, { "U" }, { "i", "no" }, { "w", "no" } }, { cmd("gUiw") } },
    { { { "g" }, { "~" }, { "~", "no" } }, { cmd("g~~") } },
    { { { "d" }, { "v", "no" }, { "j", "nov" } }, { cmd("dj") } },
    { { { "f" }, { "x" } }, { cmd("f", "x") } },
    { { { "r" }, { "x", "R" } }, { cmd("r", "x") } },
    { { { "d" }, { "/", "no" }, { "x", "c" } }, {} },
    { { { "d", "niI" }, { "w", "no" } }, {} },
    { { { "gcc" } }, { cmd("gcc") } },
    { { { "d" }, { "g", "no" }, { "g", "no" } }, { cmd("dgg") } },
    { { { "d" }, { "g", "no" }, { "'", "no" }, { "a", "no" } }, { cmd("dg'", "a") } },
    { { { "d" }, { "]", "no" }, { "]", "no" } }, { cmd("d]]") } },
    { { { "z" }, { "f" }, { "j", "no" } }, { cmd("zfj") } },
    { { { "d" }, { "<Esc>", "no" }, { "j" } }, { cmd("j") } },
  },
})

T["probed"]["parses"] = function(steps, expected)
  eq(feed(steps), expected)
end

---Like `run`, but reports mode `no` for the keys after `op_len`.
local function operate(keys, op_len)
  local steps = {}
  for i, k in ipairs(vim.fn.split(keys, "\\zs")) do
    table.insert(steps, { k, i > op_len and "no" or "n" })
  end
  return feed(steps)
end

T["operators"] = new_set({
  parametrize = {
    { "dd", 1, cmd("dd") },
    { "3dw", 2, cmd("dw", nil, true) },
    { "d2w", 1, cmd("dw", nil, true) },
    { "d10j", 1, cmd("dj", nil, true) },
    { "d0", 1, cmd("d0") },
    { "2d0", 2, cmd("d0", nil, true) },
    { "diw", 1, cmd("diw") },
    { 'ya"', 1, cmd('ya"') },
    { ">>", 1, cmd(">>") },
    { '"add', 3, cmd("dd") },
    { '"a3dfx', 4, cmd("df", "x", true) },
    { "gUU", 2, cmd("gUU") },
    { "gUgU", 2, cmd("gUgU") },
    { "guu", 2, cmd("guu") },
    { "dfi", 1, cmd("df", "i") },
  },
})

T["operators"]["parses"] = function(keys, op_len, expected)
  eq(operate(keys, op_len), { expected })
end

T["commands"] = new_set({
  parametrize = {
    { "gg", { cmd("gg") } },
    { "zz", { cmd("zz") } },
    { "ZZ", { cmd("ZZ") } },
    { "[[", { cmd("[[") } },
    { "g'a", { cmd("g'", "a") } },
    { "g`a", { cmd("g`", "a") } },
    { "grx", { cmd("gr", "x") } },
    { "maq", { cmd("m", "a") } },
    { "'a@@", { cmd("'", "a"), cmd("@", "@") } },
    { "qajj", { cmd("q", "a"), cmd("j"), cmd("j") } },
    { "0w", { cmd("0"), cmd("w") } },
    { "10j0", { cmd("j", nil, true), cmd("0") } },
    { "féw", { cmd("f", "é"), cmd("w") } },
    { "é", { cmd("é") } },
  },
})

T["commands"]["parses"] = function(keys, expected)
  eq(run(keys), expected)
end

T["q takes no argument while recording"] = function()
  eq(run("qj", true), { cmd("q"), cmd("j") })
end

T["<C-w> keeps its second key in the id"] = function()
  eq(feed({ { "<C-w>" }, { "v" } }), { cmd("<C-W>v") })
  eq(feed({ { "<C-w>" }, { "g" }, { "f" }, { "j" } }), { cmd("<C-W>gf"), cmd("j") })
end

T["special and modified keys are single keys"] = function()
  eq(feed({ { "<Up>" }, { "<C-d>" }, { "<M-C-Up>" } }), { cmd("<Up>"), cmd("<C-D>"), cmd("<M-C-Up>") })
  eq(feed({ { "d" }, { "<Down>", "no" } }), { cmd("d<Down>") })
end

T["<Esc> alone is a command"] = function()
  eq(feed({ { "<Esc>" } }), { cmd("<Esc>") })
end

for _, keys in ipairs({ "3", '"', '"a', "f", "g", "d" }) do
  T["<Esc> cancels " .. keys] = function()
    local state = parser.new_state()
    for k in keys:gmatch(".") do
      eq(parser.feed(state, k, "n", false), nil)
    end
    eq(parser.feed(state, vim.keycode("<Esc>"), keys == "d" and "no" or "n", false), nil)
    eq(parser.feed(state, "j", "n", false).id, "j")
  end
end

T["mode n drops a cancelled operator"] = function()
  eq(run("dw"), { cmd("w") })
end

T["accepts"] = function()
  local state = parser.new_state()
  eq(parser.accepts(state, "n"), true)
  eq(parser.accepts(state, "no"), false)
  eq(parser.accepts(state, "R"), false)
  eq(parser.accepts(state, "i"), false)
  eq(parser.accepts(state, "niI"), false)
  parser.feed(state, "d", "n", false)
  eq(parser.accepts(state, "nov"), true)
  parser.reset(state)
  parser.feed(state, "r", "n", false)
  eq(parser.accepts(state, "R"), true)
end

return T

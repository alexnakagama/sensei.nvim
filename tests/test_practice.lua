local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local exercises = require("sensei.exercises")

local child = MiniTest.new_child_neovim()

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
    end,
    post_case = function()
      child.stop()
    end,
  },
})

---Type key by key, as a user would, so checks run between keys.
local function type_each(keys)
  local i = 1
  while i <= #keys do
    local key = keys:match("^<[%a%-]+>", i) or keys:sub(i, i)
    child.type_keys(key)
    i = i + #key
  end
  child.lua("vim.wait(20)")
end

local function open(...)
  child.lua(
    [[
    local ids, list = { ... }, {}
    for _, id in ipairs(ids) do
      for _, exercise in ipairs(require("sensei.exercises").list) do
        if exercise.id == id then list[#list + 1] = exercise end
      end
    end
    require("sensei.practice").open(list)
  ]],
    { ... }
  )
end

local function winbar()
  return child.lua_get("vim.wo.winbar")
end

local function lines()
  return child.lua_get("vim.api.nvim_buf_get_lines(0, 0, -1, false)")
end

for _, exercise in ipairs(exercises.list) do
  T[exercise.id .. ": the answer solves"] = function()
    open(exercise.id)
    type_each(exercise.answer)
    eq(lines(), { ("%s: solved  (%s)"):format(exercise.goal, exercise.answer) })
  end

  T[exercise.id .. ": the slow way does not solve"] = function()
    open(exercise.id)
    type_each(exercise.slow)
    eq(lines(), exercise.lines)
    eq(child.api.nvim_win_get_cursor(0), exercise.cursor)
    eq(winbar():find("^Solved in %d+ keys, try ") ~= nil, true)

    type_each(exercise.answer)
    eq(lines(), { ("%s: solved after 1 retry  (%s)"):format(exercise.goal, exercise.answer) })
  end
end

T["default round has 5 exercises in a new tab"] = function()
  child.lua("require('sensei.practice').open()")
  eq(child.lua_get("#vim.api.nvim_list_tabpages()"), 2)
  eq(winbar():find("1/5  Go to line 6  (max 3 keys)", 1, true), 1)
  eq(child.lua_get("vim.bo.buftype"), "nofile")
  eq(child.lua_get("vim.bo.swapfile"), false)
end

T["opening again closes the previous round"] = function()
  open("repeat_j")
  open("repeat_k")
  eq(child.lua_get("#vim.api.nvim_list_tabpages()"), 2)
  type_each("5k")
  eq(lines(), { "Go to line 2: solved  (5k)" })
end

T["undo does not bring back the previous exercise"] = function()
  open("repeat_x", "repeat_j")
  type_each("4x")
  type_each("u")
  eq(lines()[1], "line 1")
  eq(#lines(), 7)
end

T["<Tab> skips and <CR> restarts"] = function()
  open("repeat_j", "repeat_x")
  type_each("<Tab>")
  eq(winbar():find("2/2", 1, true), 1)

  type_each("x<CR>")
  eq(lines(), { "abcdef" })
  type_each("4x")
  eq(lines(), { "Go to line 6: skipped  (5j)", 'Delete "abcd": solved  (4x)' })
  eq(child.lua_get("vim.bo.modifiable"), false)
  eq(child.lua_get("vim.fn.maparg('<Tab>', 'n')"), "")
  eq(child.lua_get("vim.fn.maparg('<CR>', 'n')"), "")
end

T["q returns to one tab and stops observing"] = function()
  open("repeat_j")
  type_each("q")
  eq(child.lua_get("#vim.api.nvim_list_tabpages()"), 1)
  eq(winbar(), "")
  eq(child.lua_get("(pcall(vim.api.nvim_get_autocmds, { group = 'sensei_practice' }))"), false)
  eq(child.lua_get("vim.on_key()"), 1)
end

T["a round leaves stats counts and scores unchanged"] = function()
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d", "e", "f", "g" })
  type_each("jjjjjl")
  local before = child.lua_get("require('sensei.stats').snapshot()")
  local msgs = child.lua_get("_G.msgs")

  open("repeat_j", "repeat_x")
  type_each("jjjjj")
  type_each("5j")
  type_each("xxxx")
  type_each("4x")
  type_each("q")

  eq(child.lua_get("require('sensei.stats').snapshot()"), before)
  eq(child.lua_get("_G.msgs"), msgs)
end

T[":Sensei practice works without setup() and with stats = false"] = function()
  for _, setup in ipairs({ "", "require('sensei').setup({ stats = false })" }) do
    child.restart({ "-u", "tests/minimal_init.lua" })
    child.lua("vim.env.XDG_DATA_HOME = ...", { vim.fn.tempname() })
    child.lua(setup)
    child.cmd("runtime plugin/sensei.lua")
    child.cmd("Sensei practice")
    eq(winbar():find("1/5", 1, true), 1)
    type_each("5j")
    eq(winbar():find("2/5", 1, true), 1)
  end
end

return T

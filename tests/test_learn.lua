local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local learn = require("sensei.learn")
local parser = require("sensei.parser")

---The id the parser reports when `id` is typed, with an argument if it asks for one.
local function parsed(id)
  local state = parser.new_state()
  local keys = vim.fn.split(id, "\\zs")
  keys[#keys + 1] = "x"
  for _, key in ipairs(keys) do
    local cmd = parser.feed(state, key, state.op and "no" or "n", false)
    if cmd then
      return cmd.id
    end
  end
end

local function data(keys)
  return { version = 1, since = 0, keys = keys, counted = {}, hints = {}, scores = {} }
end

local function picked(keys)
  local lesson, info = learn.pick(data(keys))
  return { lesson and lesson.id or "none", info }
end

local T = new_set()

T["every catalog id is one the parser reports"] = function()
  for _, lesson in ipairs(learn.list) do
    for _, list in ipairs({ lesson.ids, lesson.when }) do
      for _, id in ipairs(list) do
        eq(parsed(id), id)
      end
    end
  end
end

T["empty or small data is too little"] = function()
  eq(picked({}), { "none", "few_data" })
  eq(picked({ j = 299 }), { "none", "few_data" })
end

T["needs 20 related uses"] = function()
  eq(picked({ l = 281, j = 19 }), { "none", "done" })
  eq(picked({ l = 280, j = 10, k = 10 }), { "paragraph", 0 })
end

T["a lesson stays until 5 uses"] = function()
  eq(picked({ j = 300, ["}"] = 2, ["{"] = 2 }), { "paragraph", 4 })
  eq(picked({ j = 300, ["}"] = 3, ["{"] = 2 }), { "half_page", 0 })
end

T["started lessons come before catalog order"] = function()
  eq(picked({ j = 300 }), { "paragraph", 0 })
  eq(picked({ j = 300, ["%"] = 1 }), { "match_pair", 1 })
  eq(picked({ j = 300, ["%"] = 1, [vim.keycode("<C-d>")] = 1 }), { "half_page", 1 })
end

T["nothing left to suggest"] = function()
  eq(picked({ j = 300, ["}"] = 5, [vim.keycode("<C-d>")] = 5, ["%"] = 5 }), { "none", "done" })
end

T["render shows the lesson, why and progress"] = function()
  local lines = learn.render(data({ j = 290, k = 10, ["}"] = 2 }))
  eq(lines[3], "Try: } / {")
  eq(lines[4], "Jump to the next or previous blank line.")
  eq(lines[6], "Picked because you use j (290), k (10).")
  eq(lines[7], "You have used } / { 2 of 5 times.")
end

T["render explains why there is no lesson"] = function()
  eq(learn.render(data({}))[3], "Not enough data yet.")
  eq(learn.render(data({ l = 300 }))[3], "Nothing new to suggest right now.")
end

T["open() shows the lesson in a scratch split"] = function()
  local child = MiniTest.new_child_neovim()
  child.restart({ "-u", "tests/minimal_init.lua" })
  child.lua("vim.env.XDG_DATA_HOME = vim.fn.tempname(); require('sensei.learn').open()")
  eq(child.lua_get("vim.bo.buftype"), "nofile")
  eq(child.lua_get("vim.api.nvim_buf_get_lines(0, 2, 3, false)[1]"), "Not enough data yet.")
  child.stop()
end

return T

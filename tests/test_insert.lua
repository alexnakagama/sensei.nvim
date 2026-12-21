local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local insert = require("sensei.insert")

local T = new_set()

T["accepts()"] = new_set({
  parametrize = {
    { "i", true },
    { "ic", true },
    { "ix", true },
    { "n", false },
    { "niI", false },
    { "R", false },
    { "Rc", false },
    { "v", false },
    { "c", false },
    { "t", false },
  },
})

T["accepts()"]["only Insert modes"] = function(mode, expected)
  eq(insert.accepts(mode), expected)
end

T["command()"] = new_set({
  parametrize = {
    { vim.keycode("<BS>"), "i_<BS>" },
    { vim.keycode("<C-h>"), "i_<BS>" },
    { vim.keycode("<Del>"), "i_<Del>" },
    { vim.keycode("<Left>"), "i_<Left>" },
    { vim.keycode("<Right>"), "i_<Right>" },
    { vim.keycode("<Up>"), "i_<Up>" },
    { vim.keycode("<Down>"), "i_<Down>" },
    { "\23", "i_<C-w>" },
    { "\128\252\4W", "i_<C-w>" },
    { "\21", "i_<C-u>" },
    { "\128\252\4U", "i_<C-u>" },
  },
})

T["command()"]["names tracked keys"] = function(typed, id)
  local cmd = insert.command(typed)
  eq({ cmd.id, cmd.counted }, { id, false })
  eq(rawequal(cmd, insert.command(typed)), true)
end

T["other keys share one command"] = function()
  eq(insert.OTHER, { id = "", counted = false })
  for _, typed in ipairs({ "a", "5", " ", "é", "secret", "", vim.keycode("<Esc>"), vim.keycode("<S-Left>") }) do
    eq(rawequal(insert.command(typed), insert.OTHER), true)
  end
end

return T

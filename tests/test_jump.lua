local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

local T = new_set({
  hooks = {
    pre_case = function()
      child.restart({ "-u", "tests/minimal_init.lua" })
      child.lua([[jump = require("sensei.jump")]])
    end,
    post_once = child.stop,
  },
})

local function detect()
  return child.lua_get("jump.detect()")
end

local function phrase(count, opts)
  opts = vim.tbl_extend("force", { jump = true, jump_threshold = 8 }, opts or {})
  return child.lua_get("jump.phrase(...)", { count, opts })
end

local function map(lhs, desc, rhs)
  child.lua(
    ("vim.keymap.set('n', %q, %q, { desc = %s })"):format(lhs, rhs or "<Nop>", desc and ("%q"):format(desc) or "nil")
  )
end

T["finds nothing without a plugin"] = function()
  map("s", "Flash")
  eq(detect(), vim.NIL)
  eq(phrase(20), vim.NIL)
end

T["finds a loaded module"] = function()
  child.lua("package.loaded.leap = {}")
  eq(detect(), { name = "leap" })
  eq(phrase(8), "leap")
end

T["finds a lazy.nvim plugin without loading it"] = function()
  child.lua([[package.loaded["lazy.core.config"] = { plugins = { ["hop.nvim"] = {} } }]])
  map("f", nil, "<cmd>HopWord<CR>")
  eq(detect(), { name = "hop", key = "f" })
  eq(child.lua_get("package.loaded.hop == nil"), true)
end

T["finds a module on the runtimepath without loading it"] = function()
  child.lua([[
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/lua/flash", "p")
    vim.fn.writefile({ "return {}" }, dir .. "/lua/flash/init.lua")
    vim.opt.rtp:append(dir)
  ]])
  eq(detect(), { name = "flash" })
  eq(child.lua_get("package.loaded.flash == nil"), true)
end

T["ignores a mini.jump2d file that is not set up"] = function()
  eq(child.lua_get([[#vim.api.nvim_get_runtime_file("lua/mini/jump2d.lua", false) > 0]]), true)
  eq(detect(), vim.NIL)
end

T["finds mini.jump2d once set up"] = function()
  child.lua("require('mini.jump2d').setup()")
  eq(detect(), { name = "mini.jump2d", key = "<CR>" })
end

T["picks the shortest matching text"] = function()
  child.lua("package.loaded.flash = {}")
  map("S", "Flash Treesitter")
  map("s", "Flash")
  eq(phrase(9), "flash (s)")
end

T["shows special keys readably"] = function()
  child.lua("package.loaded.flash = {}")
  map("<Space>j", "Flash")
  eq(detect().key, "<Space>j")
end

T["caches the result until reset"] = function()
  eq(detect(), vim.NIL)
  child.lua("package.loaded.flash = {}")
  eq(detect(), vim.NIL)
  child.lua("jump.reset()")
  eq(detect(), { name = "flash" })
end

T["respects the threshold and the off switch"] = function()
  child.lua("package.loaded.flash = {}")
  eq(phrase(7), vim.NIL)
  eq(phrase(8), "flash")
  eq(phrase(8, { jump = false }), vim.NIL)
end

T["gives no phrase when the lookup errors"] = function()
  child.lua("jump.detect = function() error('boom') end")
  eq(phrase(9), vim.NIL)
end

return T

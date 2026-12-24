local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local mute

---A fresh module stands for another Neovim instance.
local function instance()
  package.loaded["sensei.mute"] = nil
  return require("sensei.mute")
end

local T = new_set({
  hooks = {
    pre_case = function()
      mute = instance()
    end,
  },
})

local function tmp()
  return vim.fn.tempname() .. "/sub/mutes.json"
end

T["a mute survives a reload"] = function()
  local f = tmp()
  eq(mute.set("seq_xi", true, f), true)
  eq(mute.is_muted("seq_xi"), true)
  mute = instance()
  eq(mute.is_muted("seq_xi"), false)
  mute.load(f)
  eq(mute.is_muted("seq_xi"), true)
  eq(mute.list(), { "seq_xi" })
end

T["unmute removes the id"] = function()
  local f = tmp()
  mute.set("b", true, f)
  mute.set("a", true, f)
  eq(mute.list(), { "a", "b" })
  eq(mute.set("a", false, f), true)
  eq(mute.set("b", false, f), true)
  eq(vim.fn.readfile(f)[1]:find('"muted":{}', 1, true) ~= nil, true)
  mute.load(f)
  eq(mute.list(), {})
end

T["two instances muting different ids keep both"] = function()
  local f = tmp()
  local first = mute
  first.load(f)
  local second = instance()
  second.load(f)
  first.set("a", true, f)
  second.set("b", true, f)
  eq(second.list(), { "a", "b" })
end

T["a missing file is an empty set"] = function()
  local f = tmp()
  mute.load(f)
  eq(mute.list(), {})
  eq(vim.uv.fs_stat(f), nil)
end

T["a corrupt file warns and is kept"] = function()
  local f = tmp()
  vim.fn.mkdir(vim.fs.dirname(f), "p")
  vim.fn.writefile({ "{not json" }, f)
  local warns, orig = 0, vim.notify
  vim.notify = function(_, level)
    if level == vim.log.levels.WARN then
      warns = warns + 1
    end
  end
  mute.load(f)
  local ok = mute.set("a", true, f)
  vim.notify = orig
  eq(warns, 2)
  eq(ok, false)
  eq(mute.is_muted("a"), false)
  eq(vim.fn.readfile(f), { "{not json" })
end

T["an unwritable file returns false"] = function()
  local parent = vim.fn.tempname()
  vim.fn.writefile({ "" }, parent)
  eq(mute.set("a", true, parent .. "/mutes.json"), false)
  eq(mute.is_muted("a"), false)
end

local child = MiniTest.new_child_neovim()

T["commands"] = new_set({
  hooks = {
    pre_case = function()
      child.restart({ "-u", "tests/minimal_init.lua" })
      child.lua("vim.env.XDG_DATA_HOME = ...", { vim.fn.tempname() })
      child.lua([[
        _G.notes = {}
        vim.notify = function(msg) table.insert(_G.notes, msg) end
        vim.cmd("runtime plugin/sensei.lua")
      ]])
    end,
    post_once = child.stop,
  },
})

local function last_note()
  return child.lua_get("_G.notes[#_G.notes]")
end

local function muted()
  return child.lua_get("require('sensei.mute').list()")
end

T["commands"]["mute and unmute an id"] = function()
  child.cmd("Sensei mute seq_$a")
  eq(last_note(), "[sensei] muted seq_$a; undo with :Sensei unmute seq_$a")
  child.cmd("Sensei mute repeat_i_<BS>")
  eq(muted(), { "repeat_i_<BS>", "seq_$a" })
  child.cmd("Sensei unmute")
  eq(last_note(), "[sensei] muted: repeat_i_<BS>, seq_$a")
  child.cmd("Sensei unmute seq_$a")
  eq(muted(), { "repeat_i_<BS>" })
end

T["commands"]["mute defaults to the last hint"] = function()
  child.cmd("Sensei mute")
  eq(last_note(), "[sensei] no hint yet; give an id: :Sensei mute {id}")
  child.lua("require('sensei.suggest').last_hint = function() return { id = 'seq_xi', text = '' } end")
  child.cmd("Sensei mute")
  eq(muted(), { "seq_xi" })
end

T["commands"]["reject unknown ids and extra arguments"] = function()
  child.cmd("Sensei mute nonsense")
  eq(last_note(), "[sensei] unknown hint id: nonsense")
  for _, cmd in ipairs({ "Sensei mute seq_xi seq_hx", "Sensei disable now" }) do
    child.cmd(cmd)
    eq(last_note():find("usage:", 1, true) ~= nil, true)
  end
  eq(muted(), {})
end

T["commands"]["complete ids"] = function()
  local function complete(line)
    return child.fn.getcompletion(line, "cmdline")
  end
  eq(complete("Sensei mu"), { "mute" })
  eq(complete("Sensei mute seq_x"), { "seq_xi" })
  eq(complete("Sensei unmute "), {})
  child.cmd("Sensei mute seq_hx")
  eq(complete("Sensei unmute "), { "seq_hx" })
  eq(complete("Sensei stats "), {})
end

return T

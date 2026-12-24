local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

local T = new_set({
  hooks = {
    pre_case = function()
      child.restart({ "-u", "tests/minimal_init.lua" })
      child.lua("vim.env.XDG_DATA_HOME = ...; vim.notify = function() end", { vim.fn.tempname() })
    end,
    post_once = child.stop,
  },
})

---Run the check and collect what it reports, as `level: message` lines.
local function report()
  return child.lua([[
    local lines = {}
    for _, level in ipairs({ "start", "ok", "info", "warn", "error" }) do
      vim.health[level] = function(msg)
        lines[#lines + 1] = level .. ": " .. msg
      end
    end
    require("sensei.health").check()
    return lines
  ]])
end

local function has(lines, level, text)
  for _, line in ipairs(lines) do
    if vim.startswith(line, level .. ": ") and line:find(text, 1, true) then
      return true
    end
  end
  return false
end

local function problems(lines)
  return vim.tbl_filter(function(line)
    return vim.startswith(line, "warn: ") or vim.startswith(line, "error: ")
  end, lines)
end

T["reports a working setup"] = function()
  child.lua("require('sensei').setup()")
  local lines = report()
  eq(problems(lines), {})
  eq(has(lines, "ok", "Neovim "), true)
  eq(has(lines, "ok", "key capture is on"), true)
  eq(has(lines, "ok", "config is valid"), true)
  eq(has(lines, "ok", "all rules are enabled"), true)
  eq(has(lines, "info", "no stats file yet"), true)
  eq(has(lines, "info", "no jump plugin"), true)
end

T["only reads state"] = function()
  local lines = report()
  eq(has(lines, "info", "key capture is off"), true)
  eq(child.lua_get("require('sensei.capture').is_attached()"), false)
  eq(child.lua_get("vim.uv.fs_stat(require('sensei.stats').path()) == nil"), true)
end

T["warns about a bad config, also after :Sensei enable"] = function()
  child.lua("require('sensei').setup({ threshold = 0 })")
  child.cmd("Sensei enable")
  eq(has(report(), "warn", "using defaults: threshold"), true)
end

T["lists disabled rules and turned off features"] = function()
  child.lua("require('sensei').setup({ rules = { repeat_hl = false }, stats = false, jump = false })")
  local lines = report()
  eq(has(lines, "info", "disabled rules: repeat_hl"), true)
  eq(has(lines, "info", "stats are turned off"), true)
  eq(has(lines, "info", "jump plugin hints are turned off"), true)
end

T["lists muted hints"] = function()
  child.lua("require('sensei.mute').set('seq_xi', true); require('sensei.mute').set('seq_hx', true)")
  eq(has(report(), "info", "muted hints: seq_hx, seq_xi"), true)
end

T["warns about a capture error"] = function()
  child.lua("require('sensei.capture').last_error = function() return 'boom' end")
  eq(has(report(), "warn", "key capture failed: boom"), true)
end

T["warns about a corrupt stats file without touching it"] = function()
  child.lua([[
    local path = require("sensei.stats").path()
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile({ "{not json" }, path)
  ]])
  eq(has(report(), "warn", "stats file is corrupt"), true)
  eq(child.lua_get("vim.fn.readfile(require('sensei.stats').path())"), { "{not json" })
end

T["names the jump plugin without loading it"] = function()
  child.lua([[
    package.loaded["lazy.core.config"] = { plugins = { ["flash.nvim"] = {} } }
    vim.keymap.set("n", "s", "<Nop>", { desc = "Flash" })
  ]])
  eq(has(report(), "ok", "jump plugin: flash (s)"), true)
  eq(child.lua_get("package.loaded.flash == nil"), true)
end

T["errors below Neovim 0.10"] = function()
  child.lua("vim.fn.has = function() return 0 end")
  local lines = report()
  eq(has(lines, "error", "is too old"), true)
  eq(#lines, 2)
end

T[":checkhealth sensei runs"] = function()
  child.cmd("checkhealth sensei")
  local text = table.concat(child.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  eq(text:find("key capture is off", 1, true) ~= nil, true)
  eq(text:find("Failed to run", 1, true), nil)
end

return T

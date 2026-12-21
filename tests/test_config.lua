local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local config
local notes
local orig_notify

local T = new_set({
  hooks = {
    pre_case = function()
      package.loaded["sensei.config"] = nil
      config = require("sensei.config")
      notes = {}
      orig_notify = vim.notify
      vim.notify = function(msg, level)
        table.insert(notes, { msg = msg, level = level })
      end
    end,
    post_case = function()
      vim.notify = orig_notify
    end,
  },
})

T["defaults when no opts"] = function()
  eq(config.setup(), config.defaults)
  eq(config.options, config.defaults)
  eq(#notes, 0)
end

T["merges user opts over defaults"] = function()
  local o = config.setup({ threshold = 6 })
  eq(o.threshold, 6)
  eq(o.idle_ms, config.defaults.idle_ms)
  eq(config.defaults.threshold, 4)
  eq(#notes, 0)
end

T["bad value warns once and falls back to defaults"] = function()
  local o = config.setup({ threshold = "x", idle_ms = 5 })
  eq(o, config.defaults)
  eq(#notes, 1)
  eq(notes[1].level, vim.log.levels.WARN)
end

T["rejects out-of-range numbers"] = function()
  eq(config.setup({ threshold = 0 }), config.defaults)
  eq(config.setup({ cooldown_ms = -1 }), config.defaults)
  eq(#notes, 2)
end

return T

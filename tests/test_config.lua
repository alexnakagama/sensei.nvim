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

T["insert_threshold has a default and can be set"] = function()
  eq(config.setup({}).insert_threshold, 6)
  eq(config.setup({ insert_threshold = 9 }).insert_threshold, 9)
  eq(#notes, 0)
end

T["bad insert_threshold warns and falls back"] = function()
  eq(config.setup({ insert_threshold = 0 }), config.defaults)
  eq(config.setup({ insert_threshold = 1.5 }), config.defaults)
  eq(config.setup({ insert_threshold = "x" }), config.defaults)
  eq(#notes, 3)
end

T["rules default to enabled and can be toggled off"] = function()
  local all =
    { repeat_jk = true, repeat_hl = true, sequences = true, repeat_cmd = true, repeat_insert = true, visual_ops = true }
  eq(config.defaults.rules, all)
  local o = config.setup({ rules = { repeat_hl = false } })
  eq(o.rules, vim.tbl_extend("force", all, { repeat_hl = false }))
  eq(#notes, 0)
end

T["unknown rule name warns and falls back"] = function()
  eq(config.setup({ rules = { nope = true } }), config.defaults)
  eq(#notes, 1)
  eq(notes[1].level, vim.log.levels.WARN)
end

T["non-boolean rule value warns and falls back"] = function()
  eq(config.setup({ rules = { repeat_hl = 1 } }), config.defaults)
  eq(#notes, 1)
end

T["context defaults to true and can be turned off"] = function()
  eq(config.setup({}).context, true)
  eq(config.setup({ context = false }).context, false)
  eq(#notes, 0)
end

T["non-boolean context warns and falls back"] = function()
  eq(config.setup({ context = "yes" }), config.defaults)
  eq(#notes, 1)
end

T["stats defaults to true"] = function()
  eq(config.setup({}).stats, true)
  eq(config.setup({ stats = false }).stats, false)
  eq(#notes, 0)
end

T["non-boolean stats warns and falls back"] = function()
  eq(config.setup({ stats = "yes" }), config.defaults)
  eq(#notes, 1)
  eq(notes[1].level, vim.log.levels.WARN)
end

T["adaptive and gap_ms have defaults and can be set"] = function()
  local o = config.setup({})
  eq({ o.adaptive, o.gap_ms }, { true, 5000 })
  o = config.setup({ adaptive = false, gap_ms = 0 })
  eq({ o.adaptive, o.gap_ms }, { false, 0 })
  eq(#notes, 0)
end

T["bad adaptive or gap_ms warns and falls back"] = function()
  eq(config.setup({ adaptive = "yes" }), config.defaults)
  eq(config.setup({ gap_ms = -1 }), config.defaults)
  eq(config.setup({ gap_ms = 1.5 }), config.defaults)
  eq(#notes, 3)
end

T["jump options have defaults and can be set"] = function()
  local o = config.setup({})
  eq({ o.jump, o.jump_threshold }, { true, 8 })
  o = config.setup({ jump = false, jump_threshold = 12 })
  eq({ o.jump, o.jump_threshold }, { false, 12 })
  eq(#notes, 0)
end

T["bad jump options warn and fall back"] = function()
  eq(config.setup({ jump = "yes" }), config.defaults)
  eq(config.setup({ jump_threshold = -1 }), config.defaults)
  eq(config.setup({ jump_threshold = 1.5 }), config.defaults)
  eq(#notes, 3)
end

T["error keeps the reason until a valid setup"] = function()
  eq(config.error, nil)
  config.setup({ threshold = 0 })
  eq(config.error:find("threshold", 1, true) ~= nil, true)
  config.setup()
  eq(config.error, nil)
end

return T

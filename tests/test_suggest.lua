local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local config = require("sensei.config")
local suggest = require("sensei.suggest")

local notes, orig_notify, orig_now, now

local T = new_set({
  hooks = {
    pre_case = function()
      notes, now = {}, 1000
      orig_notify, orig_now = vim.notify, suggest._now
      vim.notify = function(msg, level)
        table.insert(notes, { msg = msg, level = level })
      end
      suggest._now = function()
        return now
      end
      config.setup({ cooldown_ms = 10000 })
      suggest.reset()
    end,
    post_case = function()
      vim.notify, suggest._now = orig_notify, orig_now
    end,
  },
})

T["emits a prefixed INFO message"] = function()
  eq(suggest.emit("jk", "try 5j"), true)
  vim.wait(100, function()
    return #notes > 0
  end)
  eq(notes, { { msg = "[sensei] try 5j", level = vim.log.levels.INFO } })
end

T["calls a message function only for a shown hint, after emit returns"] = function()
  local calls = 0
  local function msg()
    calls = calls + 1
    return "try 9j"
  end
  eq(suggest.emit("jk", msg), true)
  eq(calls, 0)
  eq(suggest.emit("jk", msg), false)
  vim.wait(100, function()
    return #notes > 0
  end)
  eq(calls, 1)
  eq(notes, { { msg = "[sensei] try 9j", level = vim.log.levels.INFO } })
end

T["runs before() at once, only for a shown hint"] = function()
  local calls = 0
  local function before()
    calls = calls + 1
  end
  eq(suggest.emit("jk", "a", 1, before), true)
  eq(calls, 1)
  eq(suggest.emit("jk", "b", 1, before), false)
  eq(suggest.emit("other", "c", 1, before), false)
  eq(calls, 1)
end

T["drops a second message inside the cooldown"] = function()
  eq(suggest.emit("jk", "a"), true)
  now = now + 5000
  eq(suggest.emit("jk", "b"), false)
  vim.wait(50)
  eq(#notes, 1)
end

T["emits again after the cooldown"] = function()
  suggest.emit("jk", "a")
  now = now + 10000
  eq(suggest.emit("jk", "b"), true)
  vim.wait(100, function()
    return #notes == 2
  end)
  eq(#notes, 2)
end

T["cooldown is per rule"] = function()
  config.setup({ cooldown_ms = 10000, gap_ms = 0 })
  suggest.emit("jk", "a")
  eq(suggest.emit("other", "b"), true)
end

T["reset clears cooldowns"] = function()
  suggest.emit("jk", "a")
  suggest.reset()
  eq(suggest.emit("jk", "b"), true)
end

T["scale stretches the cooldown"] = function()
  suggest.emit("jk", "a", 6)
  now = now + 59999
  eq(suggest.emit("jk", "b", 6), false)
  now = now + 1
  eq(suggest.emit("jk", "c", 6), true)
end

T["the gap spaces hints of different rules"] = function()
  eq(suggest.emit("jk", "a"), true)
  now = now + 4999
  eq(suggest.emit("other", "b"), false)
  now = now + 1
  -- The dropped hint did not start its own cooldown.
  eq(suggest.emit("other", "c"), true)
end

T["reset clears the gap"] = function()
  suggest.emit("jk", "a")
  suggest.reset()
  eq(suggest.emit("other", "b"), true)
end

T["remembers the last shown hint without the prefix"] = function()
  eq(suggest.last_hint(), nil)
  suggest.emit("jk", function()
    return "try 5j"
  end)
  vim.wait(100, function()
    return #notes > 0
  end)
  eq(suggest.last_hint(), { id = "jk", text = "try 5j" })

  eq(suggest.emit("jk", "again"), false)
  vim.wait(20)
  eq(suggest.last_hint(), { id = "jk", text = "try 5j" })

  suggest.reset()
  eq(suggest.last_hint(), nil)
end

return T

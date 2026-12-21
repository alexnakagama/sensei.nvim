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
  suggest.emit("jk", "a")
  eq(suggest.emit("other", "b"), true)
end

T["reset clears cooldowns"] = function()
  suggest.emit("jk", "a")
  suggest.reset()
  eq(suggest.emit("jk", "b"), true)
end

return T

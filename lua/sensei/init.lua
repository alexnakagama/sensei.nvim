local config = require("sensei.config")
local capture = require("sensei.capture")
local jump = require("sensei.jump")
local stats = require("sensei.stats")

local M = {}

---Configure sensei and start observing keys (unless `enabled = false`).
---@param opts? table
function M.setup(opts)
  config.setup(opts)
  jump.reset()
  if config.options.enabled then
    capture.attach()
    if config.options.stats then
      stats.start()
    else
      stats.stop()
    end
  else
    capture.detach()
    stats.stop()
  end
end

function M.enable()
  capture.attach()
  if config.options.stats then
    stats.start()
  end
end

function M.disable()
  capture.detach()
  stats.stop()
end

---Open the usage stats view.
function M.stats()
  stats.open()
end

---Clear the usage stats, in memory and on disk.
function M.reset_stats()
  stats.delete()
end

---Start a practice round on your weakest habits.
function M.practice()
  require("sensei.practice").open()
end

---Show one command you hardly ever use.
function M.learn()
  require("sensei.learn").open()
end

return M

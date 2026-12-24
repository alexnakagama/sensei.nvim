local config = require("sensei.config")
local capture = require("sensei.capture")
local jump = require("sensei.jump")
local mute = require("sensei.mute")
local stats = require("sensei.stats")

local M = {}

---Configure sensei and start observing keys (unless `enabled = false`).
---@param opts? table
function M.setup(opts)
  config.setup(opts)
  jump.reset()
  if config.options.enabled then
    mute.load()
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
  mute.load()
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

---Explain the last hint shown.
function M.why()
  require("sensei.why").open()
end

---Silence one hint for good, by default the last one shown.
---@param id? string
function M.mute(id)
  if not id then
    local hint = require("sensei.suggest").last_hint()
    if not hint then
      vim.notify("[sensei] no hint yet; give an id: :Sensei mute {id}")
      return
    end
    id = hint.id
  end
  if not require("sensei.why").known(id) then
    vim.notify("[sensei] unknown hint id: " .. id, vim.log.levels.WARN)
    return
  end
  if not mute.set(id, true) then
    vim.notify("[sensei] could not save the mute", vim.log.levels.WARN)
    return
  end
  vim.notify(("[sensei] muted %s; undo with :Sensei unmute %s"):format(id, id))
end

---Show a muted hint again. Without an id, list the muted ones.
---@param id? string
function M.unmute(id)
  if not id then
    local ids = mute.list()
    vim.notify("[sensei] " .. (#ids > 0 and "muted: " .. table.concat(ids, ", ") or "no muted hints"))
    return
  end
  if not mute.set(id, false) then
    vim.notify("[sensei] could not save the mute", vim.log.levels.WARN)
    return
  end
  vim.notify("[sensei] unmuted " .. id)
end

return M

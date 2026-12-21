local config = require("sensei.config")
local capture = require("sensei.capture")

local M = {}

---Configure sensei and start observing keys (unless `enabled = false`).
---@param opts? table
function M.setup(opts)
  config.setup(opts)
  if config.options.enabled then
    capture.attach()
  else
    capture.detach()
  end
end

function M.enable()
  capture.attach()
end

function M.disable()
  capture.detach()
end

return M

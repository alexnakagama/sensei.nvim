local config = require("sensei.config")
local repeat_jk = require("sensei.rules.repeat_jk")
local suggest = require("sensei.suggest")

local M = {}

local MAX_ERRORS = 3

local ns = vim.api.nvim_create_namespace("sensei_capture")
local attached = false
local errors = 0
local state = repeat_jk.new_state()

local function now_ms()
  return vim.uv.hrtime() / 1e6
end

local function handle(typed)
  -- Keys produced by mappings or feedkeys have an empty `typed`.
  if typed == nil or typed == "" then
    return
  end
  if vim.api.nvim_get_mode().mode ~= "n" then
    state = repeat_jk.new_state()
    return
  end
  local opts = config.options
  local result = repeat_jk.feed(state, typed, now_ms(), opts)
  if result then
    suggest.emit(
      "repeat_" .. result.key,
      ("try %d%s instead of %s"):format(result.count, result.key, result.key:rep(result.count))
    )
  end
end

function M.attach()
  if attached then
    return
  end
  attached = true
  errors = 0
  state = repeat_jk.new_state()
  vim.on_key(function(_, typed)
    local ok = pcall(handle, typed)
    if not ok then
      errors = errors + 1
      if errors >= MAX_ERRORS then
        -- Detach outside the handler, never from inside on_key.
        vim.schedule(function()
          if attached then
            M.detach()
            vim.notify("[sensei] key capture disabled after repeated errors", vim.log.levels.WARN)
          end
        end)
      end
    end
  end, ns)
end

function M.detach()
  if not attached then
    return
  end
  attached = false
  vim.on_key(nil, ns)
end

---@return boolean
function M.is_attached()
  return attached
end

return M

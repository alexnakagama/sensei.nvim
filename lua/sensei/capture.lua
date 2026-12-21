local config = require("sensei.config")
local rules = require("sensei.rules")
local stats = require("sensei.stats")
local suggest = require("sensei.suggest")

local M = {}

local MAX_ERRORS = 3

local ns = vim.api.nvim_create_namespace("sensei_capture")
local attached = false
local errors = 0
local states = {}
-- True while count digits were typed and no command key has consumed them yet.
local pending_count = false

local function build_states()
  states = {}
  for i, rule in ipairs(rules) do
    states[i] = rule.new_state()
  end
end

build_states()

local function now_ms()
  return vim.uv.hrtime() / 1e6
end

local function handle(typed)
  -- Keys produced by mappings or feedkeys have an empty `typed`.
  if typed == nil or typed == "" then
    return
  end
  if vim.api.nvim_get_mode().mode ~= "n" then
    pending_count = false
    for i, rule in ipairs(rules) do
      rule.reset(states[i])
    end
    return
  end
  local opts = config.options
  if opts.stats then
    if typed:match("^%d$") and (typed ~= "0" or pending_count) then
      pending_count = true
    else
      stats.record(typed, pending_count)
      pending_count = false
    end
  end
  local now = now_ms()
  for i, rule in ipairs(rules) do
    if opts.rules[rule.id] ~= false then
      local result = rule.feed(states[i], typed, now, opts)
      if result then
        suggest.emit("repeat_" .. result.key, rule.format(result))
      end
    end
  end
end

function M.attach()
  if attached then
    return
  end
  attached = true
  errors = 0
  pending_count = false
  build_states()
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

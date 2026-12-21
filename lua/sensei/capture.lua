local config = require("sensei.config")
local jump = require("sensei.jump")
local parser = require("sensei.parser")
local progress = require("sensei.progress")
local rules = require("sensei.rules")
local stats = require("sensei.stats")
local suggest = require("sensei.suggest")

local M = {}

local MAX_ERRORS = 3

local ns = vim.api.nvim_create_namespace("sensei_capture")
local attached = false
local errors = 0
local states = {}
local parser_state = parser.new_state()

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

---A rule that can name a jump plugin gets a function, so the lookup runs only
---for a shown hint and outside the key path.
local function message(rule, result, opts)
  if not rule.jump then
    return rule.format(result)
  end
  return function()
    return rule.format(result, jump.phrase(result.count, opts))
  end
end

local function handle(typed)
  -- Keys produced by mappings or feedkeys have an empty `typed`.
  if typed == nil or typed == "" then
    return
  end
  local mode = vim.api.nvim_get_mode().mode
  if not parser.accepts(parser_state, mode) then
    parser.reset(parser_state)
    for i, rule in ipairs(rules) do
      rule.reset(states[i])
    end
    return
  end
  -- Only `q` depends on whether a macro is being recorded.
  local recording = typed == "q" and vim.fn.reg_recording() ~= ""
  local cmd = parser.feed(parser_state, typed, mode, recording)
  if not cmd then
    return
  end
  local opts = config.options
  if opts.stats then
    stats.record(cmd.id, cmd.counted)
  end
  local adaptive = opts.stats and opts.adaptive
  if adaptive then
    progress.hit(cmd)
  end
  local now = now_ms()
  for i, rule in ipairs(rules) do
    if opts.rules[rule.id] ~= false then
      local result = rule.feed(states[i], cmd, now, opts)
      if result then
        local id = rule.hint_id(result)
        local scale = 1
        if adaptive then
          scale = progress.miss(id)
        end
        if scale then
          suggest.emit(id, message(rule, result, opts), scale)
        end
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
  parser.reset(parser_state)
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

local config = require("sensei.config")
local insert = require("sensei.insert")
local jump = require("sensei.jump")
local mute = require("sensei.mute")
local parser = require("sensei.parser")
local progress = require("sensei.progress")
local rules = require("sensei.rules")
local stats = require("sensei.stats")
local suggest = require("sensei.suggest")
local target = require("sensei.target")
local visual = require("sensei.visual")

local M = {}

local MAX_ERRORS = 3

local ns = vim.api.nvim_create_namespace("sensei_capture")
local attached = false
local errors = 0
---@type string?
local last_error
local states = {}
---Where each rule's run started, for rules with `context`.
---@type sensei.Mark[]
local marks = {}
local parser_state = parser.new_state()
local visual_state = visual.new_state()
---@type integer?
local ignored

local function build_states()
  states, marks = {}, {}
  for i, rule in ipairs(rules) do
    states[i] = rule.new_state()
    marks[i] = {}
  end
end

build_states()

local function now_ms()
  return vim.uv.hrtime() / 1e6
end

---Show the hint for a finished run. A rule that can name a jump plugin or a
---motion gets a function, so the jump lookup runs outside the key path. The
---motion is looked up at once, before the key that ended the run acts.
local function hint(rule, result, mark, opts, adaptive)
  local id = rule.hint_id(result)
  -- Before progress, so a muted hint keeps its score.
  if mute.is_muted(id) then
    return
  end
  local scale = 1
  if adaptive then
    scale = progress.miss(id)
  end
  if not scale then
    return
  end
  if not rule.jump then
    return suggest.emit(id, rule.format(result), scale)
  end
  local found, before
  if rule.context and opts.context then
    before = function()
      found = target.find(mark, result)
      if found and adaptive then
        progress.suggested(id, found.id)
      end
    end
  end
  suggest.emit(id, function()
    return rule.format(result, jump.phrase(result.count, opts), found and found.keys)
  end, scale, before)
end

local function feed_rule(i, rule, cmd, now, opts, adaptive)
  if opts.rules[rule.id] == false then
    return
  end
  local result = rule.feed(states[i], cmd, now, opts)
  -- The finished run needs the old mark, so it goes first.
  if result then
    hint(rule, result, marks[i], opts, adaptive)
  end
  if rule.context and opts.context and states[i].len == 1 then
    target.mark(marks[i])
  end
end

---In prompts and terminals no key is text editing. With a popup menu or an
---Insert-mode mapping, Up and Down navigate a menu instead of the text.
local function insert_command(typed)
  local cmd = insert.command(typed)
  local id = cmd.id
  if id == "" then
    return cmd
  end
  if vim.bo.buftype ~= "" then
    return insert.OTHER
  end
  if id == "i_<Up>" or id == "i_<Down>" then
    if vim.fn.pumvisible() == 1 or vim.fn.maparg(id:sub(3), "i") ~= "" then
      return insert.OTHER
    end
  end
  return cmd
end

---Insert-mode keys reach only the rules that opted in, and are never counted
---in the stats.
local function handle_insert(typed)
  parser.reset(parser_state)
  visual.reset(visual_state)
  local cmd = insert_command(typed)
  local opts = config.options
  local adaptive = opts.stats and opts.adaptive
  if adaptive then
    progress.hit(cmd)
  end
  local now = now_ms()
  for i, rule in ipairs(rules) do
    if rule.insert then
      feed_rule(i, rule, cmd, now, opts, adaptive)
    else
      rule.reset(states[i])
    end
  end
end

---Visual-mode keys reach the rules that opted in only when they apply a tracked
---operator, and are never counted in the stats.
local function handle_visual(typed)
  parser.reset(parser_state)
  local opts = config.options
  local now = now_ms()
  local cmd = visual.feed(visual_state, typed, now, opts.idle_ms)
  -- A mapped operator is not the built-in one, e.g. `>` to `>gv`.
  if cmd and vim.fn.maparg(typed, "x") ~= "" then
    cmd = nil
  end
  local adaptive = opts.stats and opts.adaptive
  for i, rule in ipairs(rules) do
    if not rule.visual then
      rule.reset(states[i])
    elseif cmd then
      feed_rule(i, rule, cmd, now, opts, adaptive)
    end
  end
end

---Forget any partly typed command and every rule's run.
local function reset_states()
  parser.reset(parser_state)
  visual.reset(visual_state)
  for i, rule in ipairs(rules) do
    rule.reset(states[i])
  end
end

local function handle(typed)
  -- Keys produced by mappings or feedkeys have an empty `typed`.
  if typed == nil or typed == "" then
    return
  end
  if ignored and vim.api.nvim_get_current_buf() == ignored then
    return reset_states()
  end
  local mode = vim.api.nvim_get_mode().mode
  if insert.accepts(mode) then
    return handle_insert(typed)
  end
  if visual.accepts(mode) then
    return handle_visual(typed)
  end
  if not parser.accepts(parser_state, mode) then
    return reset_states()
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
    feed_rule(i, rule, cmd, now, opts, adaptive)
  end
  visual.start(visual_state, cmd, now)
end

function M.attach()
  if attached then
    return
  end
  attached = true
  errors = 0
  last_error = nil
  parser.reset(parser_state)
  visual.reset(visual_state)
  build_states()
  vim.on_key(function(_, typed)
    local ok, err = pcall(handle, typed)
    if not ok then
      last_error = tostring(err)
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

---Observe nothing typed in `buf`; nil clears it.
---@param buf integer?
function M.ignore(buf)
  ignored = buf
end

---The last failure of the key handler since `attach()`.
---@return string?
function M.last_error()
  return last_error
end

---@return boolean
function M.is_attached()
  return attached
end

return M

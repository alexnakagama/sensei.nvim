---Turns typed keys into whole Normal-mode commands (`3dw`, `fx`, `diw`).

---@class sensei.Command
---@field id string       the command without register, count or argument (`df`)
---@field arg string|nil  the character the command read (`x` in `dfx`)
---@field counted boolean a count was typed

---@class sensei.ParserState
---@field counted boolean     a count was typed
---@field digits boolean      the previous key was a count digit (so `0` extends the count)
---@field register boolean    a register was named
---@field op string|nil       operator waiting for its motion
---@field pending string|nil  what the next key is: "register", "second", "argument" or "object"
---@field head string|nil     keys of the unfinished motion or command
---@field cmd sensei.Command  reused for every result: copy its fields, never keep it

local ESC = vim.keycode("<Esc>")
local CTRL_V = vim.keycode("<C-v>")
local CTRL_W = vim.keycode("<C-w>")
-- First byte of Neovim's internal codes for special and modified keys.
local K_SPECIAL = 0x80
local MODIFIER = 0xfc

local function set(list)
  local out = {}
  for _, k in ipairs(list) do
    out[k] = true
  end
  return out
end

local OPERATORS = set({ "d", "c", "y", "<", ">", "=", "!" })
-- Operators that are complete only after their second key.
local LONG_OPERATORS = set({ "g~", "gu", "gU", "g?", "gq", "gw", "g@", "zf" })
local PREFIXES = set({ "g", "[", "]", "z", "Z", CTRL_W })
local ARGUMENT = set({ "f", "F", "t", "T", "r", "m", "'", "`", "@", "q" })
-- Two-key commands that also read an argument.
local LONG_ARGUMENT = set({ "g'", "g`", "gr" })
-- What may follow an operator.
local MOTION_PREFIXES = set({ "g", "[", "]" })
local MOTION_ARGUMENT = set({ "f", "F", "t", "T", "'", "`" })
local VISUAL = set({ "v", "V", CTRL_V })
-- An operator followed by a search or command line is not tracked.
local CMDLINE = set({ "/", "?", ":" })

local M = {}

---Forget the unfinished command.
function M.reset(state)
  state.counted, state.digits, state.register = false, false, false
  state.op, state.pending, state.head = nil, nil, nil
end

---@return sensei.ParserState
function M.new_state()
  local state = { cmd = { id = "", arg = nil, counted = false } }
  M.reset(state)
  return state
end

---Whether a key typed in `mode` can be part of a Normal-mode command.
---@param mode string as in `nvim_get_mode()`, before the key is processed
---@return boolean
function M.accepts(state, mode)
  if mode == "n" then
    return true
  end
  if mode:sub(1, 2) == "no" then
    return state.op ~= nil
  end
  return mode == "R" and state.pending == "argument" and state.head == "r"
end

---Whether `typed` is one key. Mappings arrive as their whole left-hand side.
local function is_single(typed)
  local len = #typed
  if len == 1 then
    return true
  end
  local lead, at = typed:byte(1), 1
  if lead == K_SPECIAL then
    if typed:byte(2) ~= MODIFIER then
      return len == 3
    end
    -- A modifier is three bytes, followed by the key it modifies.
    at = 4
    lead = typed:byte(at)
    if lead == K_SPECIAL then
      return len == at + 2
    end
  end
  if not lead then
    return false
  end
  local width = lead < 0xc0 and 1 or lead < 0xe0 and 2 or lead < 0xf0 and 3 or 4
  return len == at + width - 1
end

local function emit(state, id, arg)
  local cmd = state.cmd
  cmd.id, cmd.arg, cmd.counted = id, arg, state.counted
  if state.op then
    cmd.id = state.op .. id
  end
  M.reset(state)
  return cmd
end

---The key after `g`, `[`, `]`, `z`, `Z` or `<C-w>`.
local function second(state, key)
  local head = state.head .. key
  if LONG_ARGUMENT[head] and (not state.op or head ~= "gr") then
    state.pending, state.head = "argument", head
  elseif not state.op and LONG_OPERATORS[head] then
    state.op, state.pending, state.head = head, nil, nil
    state.digits = false
  elseif head == CTRL_W .. "g" then
    state.head = head
  else
    return emit(state, head)
  end
end

---Feed one typed key.
---@param mode string mode before the key is processed; see `accepts`
---@param recording boolean a macro is being recorded, so `q` stops it
---@return sensei.Command|nil cmd set when `key` completes a command
function M.feed(state, key, mode, recording)
  -- Neovim left operator-pending mode without us: the operator was cancelled.
  if state.op and mode == "n" then
    M.reset(state)
  end

  if key == ESC then
    if state.counted or state.register or state.op or state.pending then
      M.reset(state)
      return
    end
    return emit(state, key)
  end

  local pending = state.pending
  if pending == "register" then
    state.pending = nil
    return
  elseif pending == "argument" then
    return emit(state, state.head, key)
  elseif pending == "object" then
    return emit(state, state.head .. key)
  elseif pending == "second" then
    return second(state, key)
  end

  if not is_single(key) then
    return emit(state, key)
  end

  if key:find("^%d") and (key ~= "0" or state.digits) then
    state.counted, state.digits = true, true
    return
  end
  state.digits = false

  local op = state.op
  if op then
    if CMDLINE[key] then
      M.reset(state)
      return
    elseif VISUAL[key] then
      return
    elseif key == "i" or key == "a" then
      state.pending, state.head = "object", key
    elseif MOTION_PREFIXES[key] then
      state.pending, state.head = "second", key
    elseif MOTION_ARGUMENT[key] then
      state.pending, state.head = "argument", key
    else
      return emit(state, key)
    end
  elseif key == '"' then
    state.register, state.pending = true, "register"
  elseif OPERATORS[key] then
    state.op = key
  elseif PREFIXES[key] then
    state.pending, state.head = "second", key
  elseif ARGUMENT[key] and not (key == "q" and recording) then
    state.pending, state.head = "argument", key
  else
    return emit(state, key)
  end
end

return M

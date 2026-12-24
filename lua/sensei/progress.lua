---Tracks whether a suggested command replaced the old habit: one score per hint id.

local sequences = require("sensei.rules.sequences")
local visual = require("sensei.visual")
local stats = require("sensei.stats")

local M = {}

local RATE = 0.2
local SLOW_AT, MASTERED_AT = 0.5, 0.8
local SLOW_SCALE = 6

-- Hint id to the better command (`counted`: the same command with a count) and its label.
-- `also` is a second better command; `any` are better commands with or without a count.
local TRACKED = {
  repeat_j = { counted = "j", label = "j -> {n}j" },
  repeat_k = { counted = "k", label = "k -> {n}k" },
  repeat_x = { counted = "x", label = "x -> {n}x" },
  repeat_dd = { counted = "dd", label = "dd -> {n}dd" },
  ["repeat_i_<BS>"] = { better = "i_<C-w>", also = "i_<C-u>", label = "<BS> -> <C-w>" },
  ["seq_$a"] = { better = "A", label = "$a -> A", weight = sequences.MIN_USES },
  ["seq_^i"] = { better = "I", label = "^i -> I", weight = sequences.MIN_USES },
  seq_xi = { better = "s", label = "xi -> s", weight = sequences.MIN_USES },
  seq_hx = { better = "X", label = "hx -> X", weight = sequences.MIN_USES },
  ["seq_d$"] = { better = "D", label = "d$ -> D", weight = sequences.MIN_USES },
  ["seq_c$"] = { better = "C", label = "c$ -> C", weight = sequences.MIN_USES },
  ["seq_y$"] = { better = "Y", label = "y$ -> Y", weight = sequences.MIN_USES },
  seq_bdw = { better = "daw", label = "bdw -> daw", weight = sequences.MIN_USES },
  seq_bde = { better = "diw", label = "bde -> diw", weight = sequences.MIN_USES },
  seq_bcw = { better = "ciw", label = "bcw -> ciw", weight = sequences.MIN_USES },
  visual_object = { any = {}, label = "viwd -> diw", weight = sequences.MIN_USES },
  visual_line = { any = {}, label = "Vd -> dd", weight = sequences.MIN_USES },
  visual_lines = { any = {}, label = "Vjd -> dj", weight = sequences.MIN_USES },
}

for _, op in ipairs(visual.OBJECT_OPERATORS) do
  for prefix, objects in pairs({ i = visual.INNER_OBJECTS, a = visual.AROUND_OBJECTS }) do
    for _, object in ipairs(objects) do
      table.insert(TRACKED.visual_object.any, op .. prefix .. object)
    end
  end
end
for _, op in ipairs(visual.LINE_OPERATORS) do
  table.insert(TRACKED.visual_line.any, op .. op)
  table.insert(TRACKED.visual_lines.any, op .. "j")
  table.insert(TRACKED.visual_lines.any, op .. "k")
end

-- Reverse lookups, prebuilt so that a hit never allocates.
local BY_COUNTED, BY_BETTER = {}, {}

local function index(lookup, command, id)
  lookup[command] = lookup[command] or {}
  table.insert(lookup[command], id)
end

for id, entry in pairs(TRACKED) do
  if entry.counted then
    index(BY_COUNTED, entry.counted, id)
  end
  if entry.better then
    index(BY_BETTER, entry.better, id)
  end
  if entry.also then
    index(BY_BETTER, entry.also, id)
  end
  for _, command in ipairs(entry.any or {}) do
    index(BY_COUNTED, command, id)
    index(BY_BETTER, command, id)
  end
end

---Move a score towards `x` (1 for a hit, 0 for a miss).
local function toward(score, x)
  return score + RATE * (x - score)
end

-- Suggested command id to the set of hint ids waiting for its next use.
local pending = {}

local function credit(id)
  local score = stats.score(id)
  if score then
    stats.set_score(id, toward(score, 1))
  end
end

---Give one credit to `hint_id` on the next use of the motion it suggested.
---@param hint_id string
---@param command_id string
function M.suggested(hint_id, command_id)
  if not TRACKED[hint_id] then
    return
  end
  pending[command_id] = pending[command_id] or {}
  pending[command_id][hint_id] = true
end

---Record a command. Hot path. Commands without a score are ignored.
---@param cmd sensei.Command
function M.hit(cmd)
  local lookup = cmd.counted and BY_COUNTED or BY_BETTER
  local ids = lookup[cmd.id]
  if ids then
    for i = 1, #ids do
      credit(ids[i])
    end
  end

  local waiting = pending[cmd.id]
  if not waiting then
    return
  end
  for hint_id in pairs(waiting) do
    waiting[hint_id] = nil
    -- One command never credits the same score twice.
    local done = false
    for i = 1, ids and #ids or 0 do
      done = done or ids[i] == hint_id
    end
    if not done then
      credit(hint_id)
    end
  end
end

---Record a rule result and tell how to hint it.
---@param hint_id string
---@return integer? scale cooldown multiplier, nil when mastered
function M.miss(hint_id)
  local entry = TRACKED[hint_id]
  if not entry then
    return 1
  end
  local score = stats.score(hint_id) or 0
  local after = score
  for _ = 1, entry.weight or 1 do
    after = toward(after, 0)
  end
  stats.set_score(hint_id, after)
  -- The tier comes from the score before the miss, so one slip is forgiven.
  if score >= MASTERED_AT then
    return nil
  end
  return score >= SLOW_AT and SLOW_SCALE or 1
end

---@class sensei.ProgressEntry
---@field id string the hint id
---@field label string
---@field percent integer
---@field mastered boolean

---@param data sensei.StatsData
---@return sensei.ProgressEntry[] entries lowest score first
---@return string? next_label the unmastered habit hinted most often
function M.report(data)
  local ids = {}
  for id in pairs(data.scores) do
    if TRACKED[id] then
      ids[#ids + 1] = id
    end
  end
  table.sort(ids, function(a, b)
    if data.scores[a] ~= data.scores[b] then
      return data.scores[a] < data.scores[b]
    end
    return a < b
  end)

  local entries, next_label, most = {}, nil, 0
  for i, id in ipairs(ids) do
    local score = data.scores[id]
    local mastered = score >= MASTERED_AT
    local percent = math.floor(score * 100 + 0.5)
    entries[i] = { id = id, label = TRACKED[id].label, percent = percent, mastered = mastered }
    local hints = data.hints[id] or 0
    if not mastered and hints > most then
      next_label, most = TRACKED[id].label, hints
    end
  end
  return entries, next_label
end

return M

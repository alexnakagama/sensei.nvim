---Tracks whether a suggested command replaced the old habit: one score per hint id.

local sequences = require("sensei.rules.sequences")
local stats = require("sensei.stats")

local M = {}

local RATE = 0.2
local SLOW_AT, MASTERED_AT = 0.5, 0.8
local SLOW_SCALE = 6

-- Hint id to the better command (`counted`: the same command with a count) and its label.
-- `also` is a second better command.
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
}

-- Reverse lookups, prebuilt so that a hit never allocates.
local BY_COUNTED, BY_BETTER = {}, {}
for id, entry in pairs(TRACKED) do
  if entry.counted then
    BY_COUNTED[entry.counted] = id
  else
    BY_BETTER[entry.better] = id
  end
  if entry.also then
    BY_BETTER[entry.also] = id
  end
end

---Move a score towards `x` (1 for a hit, 0 for a miss).
local function toward(score, x)
  return score + RATE * (x - score)
end

---Record a command. Hot path. Commands without a score are ignored.
---@param cmd sensei.Command
function M.hit(cmd)
  local lookup = cmd.counted and BY_COUNTED or BY_BETTER
  local id = lookup[cmd.id]
  if not id then
    return
  end
  local score = stats.score(id)
  if score then
    stats.set_score(id, toward(score, 1))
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
    entries[i] = { label = TRACKED[id].label, percent = math.floor(score * 100 + 0.5), mastered = mastered }
    local hints = data.hints[id] or 0
    if not mastered and hints > most then
      next_label, most = TRACKED[id].label, hints
    end
  end
  return entries, next_label
end

return M

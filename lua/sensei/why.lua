---`:Sensei why`: the last hint shown and the reason behind it.

local M = {}

local VISUAL_OBJECT = "An operator takes a text object itself, so there is no need to select it first."
local VISUAL_LINE = "A doubled operator acts on the current line without selecting it first."

local REASONS = {
  repeat_j = "A count such as 5j moves there at once, and relative line numbers tell you the count.",
  repeat_k = "A count such as 5k moves there at once, and relative line numbers tell you the count.",
  repeat_l = "Word motions and f{char} cover the distance in far fewer keys than single steps.",
  repeat_h = "Word motions and F{char} cover the distance in far fewer keys than single steps.",
  repeat_x = "A count or a word operator deletes it all in one change, which one u undoes.",
  repeat_dd = "A count deletes all the lines in one change, so one u or . acts on all of them.",
  repeat_w = "f{char} or /{text} jumps to what you see instead of counting words.",
  repeat_e = "f{char} or /{text} jumps to what you see instead of counting words.",
  repeat_W = "f{char} or /{text} jumps to what you see instead of counting words.",
  repeat_E = "f{char} or /{text} jumps to what you see instead of counting words.",
  repeat_b = "F{char} or ?{text} jumps back to what you see instead of counting words.",
  repeat_B = "F{char} or ?{text} jumps back to what you see instead of counting words.",
  repeat_f = "; repeats the last f without typing the character again.",
  repeat_F = "; repeats the last F without typing the character again.",
  ["repeat_i_<BS>"] = "<C-w> deletes a word and <C-u> the line typed so far, without leaving Insert mode.",
  ["repeat_i_<Del>"] = "In Normal mode one operator such as dw or D removes the whole stretch.",
  ["repeat_i_<Left>"] = "<S-Left> moves a word at a time, and Normal mode motions go further.",
  ["repeat_i_<Right>"] = "<S-Right> moves a word at a time, and Normal mode motions go further.",
  ["repeat_i_<Up>"] = "Normal mode takes a count, so one motion covers all the lines.",
  ["repeat_i_<Down>"] = "Normal mode takes a count, so one motion covers all the lines.",
  ["seq_$a"] = "A appends at the end of the line in one key.",
  ["seq_^i"] = "I inserts before the first non-blank character in one key.",
  seq_xi = "s deletes the character and starts inserting, so . repeats both.",
  seq_hx = "X deletes the character before the cursor in one key.",
  ["seq_d$"] = "D deletes to the end of the line in one key.",
  ["seq_c$"] = "C changes to the end of the line in one key.",
  ["seq_y$"] = "Y yanks to the end of the line in one key.",
  seq_bdw = "daw works from anywhere in the word, and . repeats it on the next one.",
  seq_bde = "diw works from anywhere in the word, and . repeats it on the next one.",
  seq_bcw = "ciw works from anywhere in the word, and . repeats it on the next one.",
  visual_object = VISUAL_OBJECT,
  visual_line = VISUAL_LINE,
  visual_lines = "An operator takes a motion such as j or k, so there is no need to select the lines.",
}

-- Ids built from what was typed (`repeat_dw`, `repeat_>>`).
local DYNAMIC = { "repeat_d", "repeat_>", "repeat_<" }
local FALLBACK = "Do the edit once, then . repeats it, or give the command a count."

---@return string[] ids the static hint ids, sorted
function M.ids()
  local ids = vim.tbl_keys(REASONS)
  table.sort(ids)
  return ids
end

---@param id string
---@return boolean
function M.known(id)
  if REASONS[id] then
    return true
  end
  for _, prefix in ipairs(DYNAMIC) do
    if vim.startswith(id, prefix) then
      return true
    end
  end
  return false
end

---@param id string
---@return string
function M.reason(id)
  return REASONS[id] or FALLBACK
end

---Format the explanation as buffer lines. Pure.
---@param hint { id: string, text: string }
---@param score? number adoption score, 0 to 1
---@return string[]
function M.render(hint, score)
  local lines = { "sensei why", "", hint.text, M.reason(hint.id), "" }
  if score then
    lines[#lines + 1] = ("Adoption: %d%%"):format(math.floor(score * 100 + 0.5))
  end
  lines[#lines + 1] = "Hint id: " .. hint.id
  lines[#lines + 1] = "Silence it for good with :Sensei mute " .. hint.id
  return lines
end

---Explain the last hint in a scratch split.
function M.open()
  local hint = require("sensei.suggest").last_hint()
  if not hint then
    vim.notify("[sensei] no hint yet")
    return
  end
  local options = require("sensei.config").options
  local score
  if options.stats and options.adaptive then
    score = require("sensei.stats").score(hint.id)
  end
  require("sensei.view").open(M.render(hint, score))
end

return M

local HINTS = {
  ["i_<BS>"] = "try <C-w> (word) or <C-u> (line) instead of %d <BS>",
  ["i_<Del>"] = "try <Esc> then dw or D instead of %d <Del>",
  ["i_<Left>"] = "try <S-Left> to move by word, or <Esc> then a motion, instead of %d <Left>",
  ["i_<Right>"] = "try <S-Right> to move by word, or <Esc> then a motion, instead of %d <Right>",
  ["i_<Up>"] = "try <Esc> then %dk instead of %d <Up>",
  ["i_<Down>"] = "try <Esc> then %dj instead of %d <Down>",
}

local rule = require("sensei.rules.repeat").new("repeat_insert", vim.tbl_keys(HINTS), function(r)
  -- Only the Up and Down hints use the second count.
  return HINTS[r.key]:format(r.count, r.count)
end, "insert_threshold")
rule.insert = true

return rule

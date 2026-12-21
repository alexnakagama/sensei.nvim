---Static, ordered list of built-in rules.
---@type sensei.Rule[]
return {
  require("sensei.rules.repeat_jk"),
  require("sensei.rules.repeat_hl"),
  require("sensei.rules.sequences"),
  require("sensei.rules.repeat_cmd"),
  require("sensei.rules.repeat_insert"),
  require("sensei.rules.visual_ops"),
}

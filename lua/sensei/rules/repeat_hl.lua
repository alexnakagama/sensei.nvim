local HINTS = {
  l = "try w/e or f{char}%s instead of %s",
  h = "try b or F{char}%s instead of %s",
}

local rule = require("sensei.rules.repeat").new("repeat_hl", { "l", "h" }, function(r, jump)
  local alt = jump and (" or " .. jump) or ""
  return HINTS[r.key]:format(alt, r.key:rep(r.count))
end)
rule.jump = true

return rule

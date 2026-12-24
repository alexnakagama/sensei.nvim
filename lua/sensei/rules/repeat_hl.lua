local HINTS = {
  l = "try w/e or f{char}%s instead of %s",
  h = "try b or F{char}%s instead of %s",
}

local rule = require("sensei.rules.repeat").new("repeat_hl", { "l", "h" }, function(r, jump, target)
  local alt = jump and (" or " .. jump) or ""
  local keys = r.key:rep(r.count)
  if target then
    return ("try %s%s instead of %s"):format(target, alt, keys)
  end
  return HINTS[r.key]:format(alt, keys)
end)
rule.jump = true
rule.context = true

return rule

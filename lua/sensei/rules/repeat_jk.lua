local rule = require("sensei.rules.repeat").new("repeat_jk", { "j", "k" }, function(r, jump, target)
  local alt = jump and (" or " .. jump) or ""
  local better = target or (r.count .. r.key)
  return ("try %s%s instead of %s"):format(better, alt, r.key:rep(r.count))
end)
rule.jump = true
rule.context = true

return rule

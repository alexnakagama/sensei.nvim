local rule = require("sensei.rules.repeat").new("repeat_jk", { "j", "k" }, function(r, jump)
  local alt = jump and (" or " .. jump) or ""
  return ("try %d%s%s instead of %s"):format(r.count, r.key, alt, r.key:rep(r.count))
end)
rule.jump = true

return rule

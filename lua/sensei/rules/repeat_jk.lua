return require("sensei.rules.repeat").new("repeat_jk", { "j", "k" }, function(r)
  return ("try %d%s instead of %s"):format(r.count, r.key, r.key:rep(r.count))
end)

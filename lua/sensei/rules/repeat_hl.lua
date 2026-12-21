local HINTS = {
  l = "try w/e or f{char} instead of %s",
  h = "try b or F{char} instead of %s",
}

return require("sensei.rules.repeat").new("repeat_hl", { "l", "h" }, function(r)
  return HINTS[r.key]:format(r.key:rep(r.count))
end)

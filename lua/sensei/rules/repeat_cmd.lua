---Repeated commands that a count, `.`, `;` or a jump does better (`dwdwdwdw` is `4dw`).

local X = "try %dx or dw instead of repeating x"
local LINES = "try %ddd instead of repeating dd"
local DELETE_WORDS = "try %d%s, or %s then . to repeat"
local DOT = "try %s once, then . to repeat"
local FORWARD = "try f{char} or /{text} instead of %s"
local BACKWARD = "try F{char} or ?{text} instead of %s"
local SEMICOLON = "try %s once, then ; to repeat"

local MOTIONS = { w = FORWARD, e = FORWARD, W = FORWARD, E = FORWARD, b = BACKWARD, B = BACKWARD }
-- `y`, `=` and `c` are left out: a count or `.` doesn't help there.
local OPERATORS = { d = true, [">"] = true, ["<"] = true }

local function watch(cmd)
  local id = cmd.id
  return id == "x" or id == "f" or id == "F" or MOTIONS[id] ~= nil or OPERATORS[id:sub(1, 1)] == true
end

return require("sensei.rules.repeat").new("repeat_cmd", watch, function(r)
  local id, count = r.key, r.count
  if id == "x" then
    return X:format(count)
  elseif id == "dd" then
    return LINES:format(count)
  elseif MOTIONS[id] then
    return MOTIONS[id]:format(id:rep(count))
  elseif id == "f" or id == "F" then
    return SEMICOLON:format(id .. r.arg)
  elseif id:sub(1, 1) == "d" and MOTIONS[id:sub(2)] then
    return DELETE_WORDS:format(count, id, id)
  end
  return DOT:format(id .. (r.arg or ""))
end)

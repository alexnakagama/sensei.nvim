local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local rule = require("sensei.rules.repeat_cmd")
local parser = require("sensei.parser")
local opts = { threshold = 4, idle_ms = 1000 }

---Type `keys` 10ms apart, then `l` to end the run, and return the hint messages.
local function run(keys)
  local keys_state, state = parser.new_state(), rule.new_state()
  local out, mode, t = {}, "n", 0
  keys = keys .. "l"
  for i = 1, #keys do
    t = t + 10
    local cmd = parser.feed(keys_state, keys:sub(i, i), mode, false)
    -- Neovim reports operator-pending mode until the motion is typed.
    mode = keys_state.op and "no" or "n"
    local r = cmd and rule.feed(state, cmd, t, opts)
    if r then
      table.insert(out, { rule.hint_id(r), rule.format(r) })
    end
  end
  return out
end

local T = new_set()

local HINTS = {
  { "xxxxx", "repeat_x", "try 5x or dw instead of repeating x" },
  { "dddddddddd", "repeat_dd", "try 5dd instead of repeating dd" },
  { "dwdwdwdwdw", "repeat_dw", "try 5dw, or dw then . to repeat" },
  { "dBdBdBdB", "repeat_dB", "try 4dB, or dB then . to repeat" },
  { "diwdiwdiwdiw", "repeat_diw", "try diw once, then . to repeat" },
  { "dfxdfxdfxdfx", "repeat_df", "try dfx once, then . to repeat" },
  { ">>>>>>>>", "repeat_>>", "try >> once, then . to repeat" },
  { "<<<<<<<<", "repeat_<<", "try << once, then . to repeat" },
  { "wwwww", "repeat_w", "try f{char} or /{text} instead of wwwww" },
  { "EEEE", "repeat_E", "try f{char} or /{text} instead of EEEE" },
  { "bbbbb", "repeat_b", "try F{char} or ?{text} instead of bbbbb" },
  { "fxfxfxfx", "repeat_f", "try fx once, then ; to repeat" },
  { "FxFxFxFx", "repeat_F", "try Fx once, then ; to repeat" },
}

for _, case in ipairs(HINTS) do
  local keys, id, message = unpack(case)
  T[keys .. " hints"] = function()
    eq(run(keys), { { id, message } })
  end
end

for _, keys in ipairs({ "4dd", "yyyyyyyy", "fafbfcfd", "dwdwdd", "cwcwcwcw", "========" }) do
  T[keys .. " is silent"] = function()
    eq(run(keys), {})
  end
end

return T

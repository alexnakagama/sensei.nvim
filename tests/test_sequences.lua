local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local rule = require("sensei.rules.sequences")
local opts = { idle_ms = 1000 }
local parser = require("sensei.parser")
local keys_state = parser.new_state()

-- Feed one Normal-mode key to the rule, once it completes a command.
local function press(state, key, now_ms)
  local cmd = parser.feed(keys_state, key, keys_state.op and "no" or "n", false)
  if cmd then
    return rule.feed(state, cmd, now_ms, opts)
  end
end

---Feed `keys` into `state`, 10ms apart, collecting the results.
local function feed(state, keys, out)
  out = out or {}
  for i = 1, #keys do
    local r = press(state, keys:sub(i, i), state.last_ms + 10)
    if r then
      table.insert(out, r.keys)
    end
  end
  return out
end

local function run(keys)
  return feed(rule.new_state(), keys)
end

local T = new_set()

for _, pair in ipairs({ "$a", "^i", "xi", "hx", "d$", "c$", "y$", "bdw", "bde", "bcw" }) do
  T[pair .. " fires on the 3rd use"] = function()
    local state = rule.new_state()
    eq(feed(state, pair:rep(2)), {})
    eq(feed(state, pair), { pair })
  end
end

T["fires again on the 6th use"] = function()
  eq(run(("$a"):rep(5)), { "$a" })
  eq(run(("$a"):rep(6)), { "$a", "$a" })
end

T["tally is kept across reset"] = function()
  local state, out = rule.new_state(), {}
  for _ = 1, 3 do
    feed(state, "$a", out)
    rule.reset(state)
  end
  eq(out, { "$a" })
end

for _, keys in ipairs({
  "fxi",
  '"xi',
  "3$a",
  "$3a",
  "10$a",
  "hhhx",
  vim.keycode("<C-w>") .. "hx",
  "3d$",
  "d3$",
  "3bdw",
  "b3dw",
  "bbdw",
}) do
  T[vim.fn.keytrans(keys) .. " is silent"] = function()
    eq(run(keys:rep(3)), {})
  end
end

T["0 alone is not a count"] = function()
  eq(run(("0$a"):rep(3)), { "$a" })
end

T["keys further apart than idle_ms are silent"] = function()
  local state = rule.new_state()
  for i = 1, 3 do
    eq(press(state, "$", i * 5000), nil)
    eq(press(state, "a", i * 5000 + 1001), nil)
  end
end

T["reset between the keys is silent"] = function()
  local state, out = rule.new_state(), {}
  for _ = 1, 3 do
    feed(state, "$", out)
    rule.reset(state)
    feed(state, "a", out)
  end
  eq(out, {})
end

T["format and hint id"] = function()
  local result = { keys = "$a", better = "A" }
  eq(rule.format(result), "try A instead of $a")
  eq(rule.hint_id(result), "seq_$a")
end

T["format with a note"] = function()
  local result = { keys = "bdw", better = "daw", note = "inside a word" }
  eq(rule.format(result), "try daw instead of bdw (inside a word)")
  eq(rule.hint_id(result), "seq_bdw")
end

return T

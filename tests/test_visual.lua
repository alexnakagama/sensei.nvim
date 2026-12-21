local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local visual = require("sensei.visual")

local IDLE = 1000

local function started(id, counted)
  local state = visual.new_state()
  visual.start(state, { id = id, counted = counted == true }, 0)
  return state
end

-- Feeds the keys after the first one, which starts the selection.
local function type_keys(keys, step_ms)
  local state = started(keys:sub(1, 1))
  local out, now = {}, 0
  for key in keys:sub(2):gmatch(".") do
    now = now + (step_ms or 100)
    out[#out + 1] = visual.feed(state, key, now, IDLE)
  end
  return out
end

local T = new_set()

T["accepts()"] = new_set({
  parametrize = {
    { "v", true },
    { "V", true },
    { "\22", false },
    { "s", false },
    { "S", false },
    { "n", false },
    { "no", false },
    { "i", false },
  },
})

T["accepts()"]["only charwise and linewise Visual"] = function(mode, expected)
  eq(visual.accepts(mode), expected)
end

T["matches"] = new_set({
  parametrize = {
    { "viwd", "visual_object", "diw" },
    { "viwx", "visual_object", "diw" },
    { "vawc", "visual_object", "caw" },
    { "viWy", "visual_object", "yiW" },
    { "vipd", "visual_object", "dip" },
    { "va(d", "visual_object", "da(" },
    { "vabc", "visual_object", "cab" },
    { "va]y", "visual_object", "ya]" },
    { "va<d", "visual_object", "da<" },
    { "vitc", "visual_object", "cit" },
    { 'vi"d', "visual_object", 'di"' },
    { "va'y", "visual_object", "ya'" },
    { "vi`c", "visual_object", "ci`" },
    { "Vd", "visual_line", "dd" },
    { "Vx", "visual_line", "dd" },
    { "Vc", "visual_line", "cc" },
    { "Vy", "visual_line", "yy" },
    { "V>", "visual_line", ">>" },
    { "V<", "visual_line", "<<" },
    { "V=", "visual_line", "==" },
    { "Vjd", "visual_lines", "dj" },
    { "Vjjd", "visual_lines", "d2j" },
    { "Vkkky", "visual_lines", "y3k" },
    { "V1jd", "visual_lines", "dj" },
    { "V2jx", "visual_lines", "d2j" },
    { "V10k>", "visual_lines", ">10k" },
  },
})

T["matches"]["names the Normal form"] = function(keys, id, better)
  eq(type_keys(keys), { { id = id, keys = keys, better = better, counted = false } })
end

T["silent"] = new_set({
  parametrize = {
    { "v$d" },
    { "vd" },
    { "viwiwd" },
    { 'viw"ad' },
    { "vi{d" },
    { "va{d" },
    { "vi(c" },
    { "vi)d" },
    { "vibd" },
    { "vi[c" },
    { "vi<c" },
    { "vasd" },
    { "vwd" },
    { "viw>" },
    { "Vjkd" },
    { "V2jjd" },
    { "Vj2jd" },
    { "V2d" },
    { "V0jd" },
    { "Vwd" },
    { "Vod" },
    { "V\27d" },
  },
})

T["silent"]["keys outside the grammar"] = function(keys)
  eq(type_keys(keys), {})
end

T["start()"] = new_set({
  parametrize = {
    { "v", false, "v" },
    { "V", false, "V" },
    { "v", true },
    { "V", true },
    { "gv", false },
    { "\22", false },
    { "j", false },
  },
})

T["start()"]["takes only an uncounted v or V"] = function(id, counted, expected)
  eq(started(id, counted).start, expected)
end

T["start()"]["other commands drop the selection"] = function()
  local state = started("V")
  visual.start(state, { id = "j", counted = false }, 0)
  eq(visual.feed(state, "d", 100, IDLE), nil)
end

T["pauses"] = new_set()

T["pauses"]["a long one cancels"] = function()
  eq(type_keys("viwd", IDLE + 1), {})
  local state = started("V")
  eq(visual.feed(state, "d", IDLE + 1, IDLE), nil)
  eq(visual.feed(state, "d", IDLE + 2, IDLE), nil)
end

T["pauses"]["are measured between keys"] = function()
  eq(#type_keys("viwd", IDLE), 1)
end

T["one selection gives one command"] = function()
  eq(#type_keys("Vdd"), 1)
end

return T

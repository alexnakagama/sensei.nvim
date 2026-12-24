local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

-- Fetched per case: other test files reload sensei modules.
local config, stats, suggest, why

local orig_notify, orig_last, orig_score, orig_open
local notes, opened

local T = new_set({
  hooks = {
    pre_case = function()
      notes, opened = {}, nil
      config, stats = require("sensei.config"), require("sensei.stats")
      suggest, why = require("sensei.suggest"), require("sensei.why")
      local view = require("sensei.view")
      orig_notify, orig_last, orig_score, orig_open = vim.notify, suggest.last_hint, stats.score, view.open
      vim.notify = function(msg)
        table.insert(notes, msg)
      end
      view.open = function(lines)
        opened = lines
      end
      stats.score = function()
        return 0.42
      end
      config.setup()
    end,
    post_case = function()
      vim.notify, suggest.last_hint, stats.score = orig_notify, orig_last, orig_score
      require("sensei.view").open = orig_open
      config.setup()
    end,
  },
})

local function shown()
  suggest.last_hint = function()
    return { id = "seq_xi", text = "try s instead of xi" }
  end
end

local function has_score()
  return vim.tbl_contains(opened, "Adoption: 42%")
end

---Every id has its own reason, not the fallback.
local function without_reason(ids)
  local ids_set = {}
  for _, id in ipairs(why.ids()) do
    ids_set[id] = true
  end
  return vim.tbl_filter(function(id)
    return not ids_set[id]
  end, ids)
end

T["every sequence has a static reason"] = function()
  local pairs_and_singles = { "$a", "^i", "xi", "hx", "d$", "c$", "y$", "bdw", "bde", "bcw" }
  eq(
    without_reason(vim.tbl_map(function(keys)
      return "seq_" .. keys
    end, pairs_and_singles)),
    {}
  )
end

T["every exercise has a static reason"] = function()
  local ids = vim.tbl_map(function(exercise)
    return exercise.id
  end, require("sensei.exercises").list)
  eq(without_reason(ids), {})
end

T["ids are sorted"] = function()
  local ids = why.ids()
  local sorted = vim.deepcopy(ids)
  table.sort(sorted)
  eq(ids, sorted)
end

T["dynamic ids are known and use the fallback"] = function()
  for _, id in ipairs({ "repeat_dw", "repeat_>>", "repeat_<<" }) do
    eq(why.known(id), true)
    eq(why.reason(id), why.reason("repeat_dfoo"))
  end
  eq(why.known("repeat_j"), true)
  eq(why.known("nonsense"), false)
  eq(why.known("repeat_z"), false)
end

T["renders the hint, reason, score, id and mute command"] = function()
  eq(why.render({ id = "seq_xi", text = "try s instead of xi" }, 0.42), {
    "sensei why",
    "",
    "try s instead of xi",
    why.reason("seq_xi"),
    "",
    "Adoption: 42%",
    "Hint id: seq_xi",
    "Silence it for good with :Sensei mute seq_xi",
  })
end

T["open shows the score"] = function()
  shown()
  why.open()
  eq(has_score(), true)
end

T["open leaves the score out without stats or adaptive"] = function()
  shown()
  for _, opts in ipairs({ { stats = false }, { adaptive = false } }) do
    config.setup(opts)
    why.open()
    eq(has_score(), false)
  end
end

T["open without a hint notifies"] = function()
  suggest.last_hint = function() end
  why.open()
  eq(notes, { "[sensei] no hint yet" })
  eq(opened, nil)
end

return T

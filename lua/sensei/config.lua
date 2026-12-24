local M = {}

---@class sensei.Config
---@field enabled boolean
---@field threshold integer  minimum run length that triggers a hint
---@field insert_threshold integer  `threshold` for Insert-mode runs
---@field idle_ms integer    a run ends after this much idle time
---@field cooldown_ms integer minimum time between hints of the same rule
---@field stats boolean     count keys and hints, persisted across sessions
---@field adaptive boolean  show a hint less as its better command is adopted
---@field gap_ms integer    minimum time between any two hints
---@field rules table<string, boolean> enable/disable built-in rules by id
---@field jump boolean      name an installed jump plugin in long `jjjj`-style hints
---@field jump_threshold integer minimum run length that names it
---@field context boolean   name a motion to the spot a `h`/`j`/`k`/`l` run reached

---@type sensei.Config
M.defaults = {
  enabled = true,
  threshold = 4,
  insert_threshold = 6,
  idle_ms = 1000,
  cooldown_ms = 10000,
  stats = true,
  adaptive = true,
  gap_ms = 5000,
  jump = true,
  jump_threshold = 8,
  context = true,
  rules = {
    repeat_jk = true,
    repeat_hl = true,
    sequences = true,
    repeat_cmd = true,
    repeat_insert = true,
    visual_ops = true,
  },
}

---@type sensei.Config
M.options = vim.deepcopy(M.defaults)

---Why the last `setup()` fell back to the defaults.
---@type string?
M.error = nil

local function validate(name, value, expected)
  if vim.fn.has("nvim-0.11") == 1 then
    vim.validate(name, value, expected)
  else
    vim.validate({ [name] = { value, expected } })
  end
end

---@param opts table
local function check(opts)
  validate("enabled", opts.enabled, "boolean")
  validate("stats", opts.stats, "boolean")
  validate("adaptive", opts.adaptive, "boolean")
  for _, key in ipairs({ "threshold", "insert_threshold", "idle_ms", "cooldown_ms", "gap_ms", "jump_threshold" }) do
    validate(key, opts[key], "number")
    if opts[key] < 0 or opts[key] ~= math.floor(opts[key]) then
      error(key .. ": expected a non-negative integer, got " .. tostring(opts[key]), 0)
    end
  end
  validate("jump", opts.jump, "boolean")
  validate("context", opts.context, "boolean")
  validate("rules", opts.rules, "table")
  local known = {}
  for _, rule in ipairs(require("sensei.rules")) do
    known[rule.id] = true
  end
  for name, value in pairs(opts.rules) do
    if not known[name] then
      error("rules: unknown rule '" .. tostring(name) .. "'", 0)
    end
    if type(value) ~= "boolean" then
      error("rules." .. name .. ": expected boolean, got " .. type(value), 0)
    end
  end
  for _, key in ipairs({ "threshold", "insert_threshold" }) do
    if opts[key] < 1 then
      error(key .. ": expected an integer >= 1, got " .. tostring(opts[key]), 0)
    end
  end
end

---@param opts? table
---@return sensei.Config
function M.setup(opts)
  local merged = vim.tbl_deep_extend("force", M.defaults, opts or {})
  local ok, err = pcall(check, merged)
  M.error = nil
  if not ok then
    M.error = tostring(err)
    vim.notify("[sensei] invalid config, using defaults: " .. tostring(err), vim.log.levels.WARN)
    merged = vim.deepcopy(M.defaults)
  end
  M.options = merged
  return M.options
end

return M

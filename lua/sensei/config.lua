local M = {}

---@class sensei.Config
---@field enabled boolean
---@field threshold integer  minimum run length that triggers a hint
---@field idle_ms integer    a run ends after this much idle time
---@field cooldown_ms integer minimum time between hints of the same rule

---@type sensei.Config
M.defaults = {
  enabled = true,
  threshold = 4,
  idle_ms = 1000,
  cooldown_ms = 10000,
}

---@type sensei.Config
M.options = vim.deepcopy(M.defaults)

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
  for _, key in ipairs({ "threshold", "idle_ms", "cooldown_ms" }) do
    validate(key, opts[key], "number")
    if opts[key] < 0 or opts[key] ~= math.floor(opts[key]) then
      error(key .. ": expected a non-negative integer, got " .. tostring(opts[key]), 0)
    end
  end
  if opts.threshold < 1 then
    error("threshold: expected an integer >= 1, got " .. tostring(opts.threshold), 0)
  end
end

---@param opts? table
---@return sensei.Config
function M.setup(opts)
  local merged = vim.tbl_deep_extend("force", M.defaults, opts or {})
  local ok, err = pcall(check, merged)
  if not ok then
    vim.notify("[sensei] invalid config, using defaults: " .. tostring(err), vim.log.levels.WARN)
    merged = vim.deepcopy(M.defaults)
  end
  M.options = merged
  return M.options
end

return M

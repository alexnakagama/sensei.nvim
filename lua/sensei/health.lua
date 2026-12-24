---`:checkhealth sensei`. Only reads state: it never attaches capture, writes
---stats or loads a jump plugin.

local M = {}

local function check_version()
  local version = tostring(vim.version())
  if vim.fn.has("nvim-0.10") == 1 then
    vim.health.ok("Neovim " .. version)
    return true
  end
  vim.health.error("Neovim " .. version .. " is too old", "Upgrade to Neovim 0.10 or newer")
  return false
end

local function check_capture()
  local capture = require("sensei.capture")
  if capture.is_attached() then
    vim.health.ok("key capture is on")
  else
    vim.health.info("key capture is off; call require('sensei').setup() or run :Sensei enable")
  end
  local err = capture.last_error()
  if err then
    vim.health.warn("key capture failed: " .. err, "Please report this error")
  end
end

local function check_config()
  local config = require("sensei.config")
  if config.error then
    vim.health.warn("invalid config, using defaults: " .. config.error, "Fix the options passed to setup()")
  else
    vim.health.ok("config is valid")
  end
  local disabled = {}
  for _, rule in ipairs(require("sensei.rules")) do
    if config.options.rules[rule.id] == false then
      disabled[#disabled + 1] = rule.id
    end
  end
  if #disabled > 0 then
    vim.health.info("disabled rules: " .. table.concat(disabled, ", "))
  else
    vim.health.ok("all rules are enabled")
  end
end

local function check_stats()
  if not require("sensei.config").options.stats then
    vim.health.info("stats are turned off")
    return
  end
  local stats = require("sensei.stats")
  local path = stats.path()
  local status = stats.check_file(path)
  if status == "ok" then
    vim.health.ok("stats file: " .. path)
  elseif status == "missing" then
    vim.health.info("no stats file yet: " .. path)
  else
    vim.health.warn(
      "stats file is corrupt or has an unknown version: " .. path,
      "Move it away to keep a copy, or run :Sensei reset to delete it"
    )
  end
end

local function check_jump()
  if not require("sensei.config").options.jump then
    vim.health.info("jump plugin hints are turned off")
    return
  end
  local found = require("sensei.jump").detect()
  if not found then
    vim.health.info("no jump plugin found (flash, leap, hop or mini.jump2d)")
  elseif found.key then
    vim.health.ok(("jump plugin: %s (%s)"):format(found.name, found.key))
  else
    vim.health.ok("jump plugin: " .. found.name .. " (no Normal mode mapping found)")
  end
end

local function check_mutes()
  local ids = require("sensei.mute").list()
  if #ids > 0 then
    vim.health.info("muted hints: " .. table.concat(ids, ", "))
  end
end

function M.check()
  vim.health.start("sensei")
  if not check_version() then
    return
  end
  check_capture()
  check_config()
  check_stats()
  check_mutes()
  check_jump()
end

return M

---Find an installed jump plugin, without ever loading it.

local M = {}

---@class sensei.JumpPlugin
---@field name string
---@field key string|nil  the user's Normal mode mapping for it

local function loaded(mod)
  return package.loaded[mod] ~= nil
end

local function on_rtp(mod)
  local files = { "lua/" .. mod .. ".lua", "lua/" .. mod .. "/init.lua" }
  for _, file in ipairs(files) do
    if #vim.api.nvim_get_runtime_file(file, false) > 0 then
      return true
    end
  end
  return false
end

---Whether lazy.nvim knows the plugin, loaded or not.
local function in_lazy(name)
  local lazy = package.loaded["lazy.core.config"]
  return lazy ~= nil and lazy.plugins ~= nil and lazy.plugins[name] ~= nil
end

local function module(mod, lazy_name)
  return function()
    return loaded(mod) or on_rtp(mod) or in_lazy(lazy_name)
  end
end

-- First found wins. `patterns` are matched against lowercased mapping text.
local PLUGINS = {
  { name = "flash", present = module("flash", "flash.nvim"), patterns = { "%f[%a]flash" } },
  { name = "leap", present = module("leap", "leap.nvim"), patterns = { "%f[%a]leap" } },
  { name = "hop", present = module("hop", "hop.nvim"), patterns = { "%f[%a]hop" } },
  {
    name = "mini.jump2d",
    -- mini.nvim ships the file even when the module is unused.
    present = function()
      -- selene: allow(global_usage)
      return _G.MiniJump2d ~= nil or in_lazy("mini.jump2d")
    end,
    -- No frontier on `jump2d`: it has to match `MiniJump2d`.
    patterns = { "jump2d", "%f[%w]2d jumping" },
  },
}

---The mapping whose `desc` or `rhs` names the plugin. The shortest matching
---text wins (`Flash` over `Flash Treesitter`), then the shortest lhs.
local function find_key(patterns)
  local best, best_len, best_lhs
  for _, map in ipairs(vim.api.nvim_get_keymap("n")) do
    -- A `<Plug>` mapping is not something the user can type.
    if not vim.startswith(map.lhs, "<Plug>") then
      for _, field in ipairs({ "desc", "rhs" }) do
        local text = map[field]
        for _, pattern in ipairs(text and patterns or {}) do
          if text:lower():find(pattern) then
            local lhs = vim.fn.keytrans(map.lhsraw)
            if not best or #text < best_len or (#text == best_len and #lhs < #best_lhs) then
              best, best_len, best_lhs = map, #text, lhs
            end
          end
        end
      end
    end
  end
  return best_lhs
end

-- nil: not looked up yet; false: looked up, nothing found.
local cache

---@return sensei.JumpPlugin|nil
function M.detect()
  if cache == nil then
    cache = false
    for _, plugin in ipairs(PLUGINS) do
      if plugin.present() then
        cache = { name = plugin.name, key = find_key(plugin.patterns) }
        break
      end
    end
  end
  return cache or nil
end

---Text naming the jump plugin for a run of `count` keys, e.g. `flash (s)`.
---@param count integer
---@param opts sensei.Config
---@return string|nil
function M.phrase(count, opts)
  if not opts.jump or count < opts.jump_threshold then
    return nil
  end
  local ok, found = pcall(M.detect)
  if not ok or not found then
    return nil
  end
  return found.key and ("%s (%s)"):format(found.name, found.key) or found.name
end

function M.reset()
  cache = nil
end

return M

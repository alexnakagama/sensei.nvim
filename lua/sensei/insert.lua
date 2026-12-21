---Turns typed Insert-mode keys into commands. Only the keys listed here are
---told apart: everything else is `OTHER`, so typed text never leaves this module.

local M = {}

local function command(id)
  return { id = id, counted = false }
end

---Shared result for every key that is not tracked.
M.OTHER = command("")

local MODES = { i = true, ic = true, ix = true }

-- With the CTRL modifier, as Neovim 0.12 reports these to `on_key`.
local CTRL = "\128\252\4"

-- Command name to the byte forms it can arrive as.
local KEYS = {
  ["<BS>"] = { vim.keycode("<BS>"), vim.keycode("<C-h>") },
  ["<Del>"] = { vim.keycode("<Del>") },
  ["<Left>"] = { vim.keycode("<Left>") },
  ["<Right>"] = { vim.keycode("<Right>") },
  ["<Up>"] = { vim.keycode("<Up>") },
  ["<Down>"] = { vim.keycode("<Down>") },
  ["<C-w>"] = { "\23", CTRL .. "W" },
  ["<C-u>"] = { "\21", CTRL .. "U" },
}

-- Built once, so that a key costs one lookup.
local COMMANDS = {}
for name, forms in pairs(KEYS) do
  local cmd = command("i_" .. name)
  for _, typed in ipairs(forms) do
    COMMANDS[typed] = cmd
  end
end

---Whether a key typed in `mode` is Insert-mode editing.
---@param mode string as in `nvim_get_mode()`, before the key is processed
---@return boolean
function M.accepts(mode)
  return MODES[mode] == true
end

---The command for one typed key. The result is shared: never modify it.
---@param typed string
---@return sensei.Command
function M.command(typed)
  return COMMANDS[typed] or M.OTHER
end

return M

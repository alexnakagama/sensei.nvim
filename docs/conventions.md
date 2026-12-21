# Conventions

## Code
- Modules: `local M = {} ... return M`; file names `snake_case.lua` under `lua/sensei/`.
- No globals. Private helpers are `local function`.
- Public API lives only in `lua/sensei/init.lua`; other modules are internal.
- Neovim 0.10+ APIs: `vim.uv`, `vim.keycode`, `vim.on_key`, `vim.api.nvim_create_*`.
  Guard anything newer with `vim.fn.has("nvim-0.11") == 1`.
- Annotate public functions and the config table with LuaLS `---@` annotations.

## Config
- Defaults in `config.lua`; merge with `vim.tbl_deep_extend("force", defaults, opts or {})`.
- Validate with `vim.validate`; bad options → one `vim.notify(..., vim.log.levels.WARN)`, fall back to defaults.

## Errors and messages
- User-facing messages go through one helper that prefixes `[sensei]`.
- Never `error()` in the key handler; wrap risky work in `pcall` and disable the plugin on repeated failure.

## Testing (mini.test)
- Files: `tests/test_<module>.lua`, returning a `MiniTest.new_set()`.
- Pure logic (detect, rules, stats) is tested directly with key sequences as input.
- Behavior needing a real editor uses `MiniTest.new_child_neovim()` and `child.type_keys(...)`.
- Each new rule gets at least one "fires" and one "does not fire" test.

## Formatting
- stylua (`.stylua.toml`): 2-space indent, 120 cols. Run `make fmt`.

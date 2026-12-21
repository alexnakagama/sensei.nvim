Status: done 2026-12-21
# Jump-plugin hints
**Goal:** when a `j`/`k`/`h`/`l` run of 8+ ends and a jump plugin is installed, the hint also names it: `try 12j or flash (s) instead of jjjj…`. Without a plugin, hints stay byte-identical.   **ADR:** 0008 (written last)
## Decisions
- Append to the existing hint, same `hint_id` — cooldown, stats and adoption scores are untouched.
- New options `jump = true` (off switch) and `jump_threshold = 8`.
- Plugins, first found wins: flash, leap, hop, mini.jump2d, in one table in `lua/sensei/jump.lua`.
- Never `require` the plugin — that would load a lazy one. This replaces the `pcall(require, "flash")` idea in `docs/architecture.md:32`.
- Presence = `package.loaded[mod]`, or a runtime file, or a name in `package.loaded["lazy.core.config"].plugins`. The lazy check is required: an unloaded lazy.nvim plugin has no runtime file (checked with flash.nvim).
- mini.jump2d counts only via `_G.MiniJump2d` or the lazy name `mini.jump2d` — mini.nvim ships the file even when unused, and `deps/mini.nvim` is on the test rtp.
- Key = global Normal mapping whose `desc` or `rhs` names the plugin; shortest matching text wins, so `Flash` (`s`) beats `Flash Treesitter` (`S`).
- `suggest.emit` accepts a function and calls it inside its `vim.schedule` — lookup stays out of the key path and runs only for hints actually shown.
- Lookup result (including "none") is cached until the next `setup()`.
## Assumptions
- ⚠ Using the jump plugin does not raise the adoption score; only today's better commands do.
- `repeat_cmd` runs (`w`, `x`, `dd`…) get no jump text.
- Buffer-local mappings are ignored.
## Touches
- `lua/sensei/jump.lua` (new), `tests/test_jump.lua` (new)
- `lua/sensei/{config,suggest,capture,init}.lua`, `lua/sensei/rules/{repeat,repeat_jk,repeat_hl}.lua` (modify)
- `tests/test_{config,suggest,repeat_jk,repeat_hl,capture}.lua` (modify)
## Risks
- Opt packages not yet loaded by a manager other than lazy.nvim are not detected; the hint just falls back to today's text.
- A mapping without a telling `desc`/`rhs` shows the plugin name with no key.

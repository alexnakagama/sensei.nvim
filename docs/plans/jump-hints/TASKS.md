# Tasks: jump-plugin hints
Status: not started

- [ ] 1. Add the `jump` and `jump_threshold` options
  - edit: `lua/sensei/config.lua`, `tests/test_config.lua` | read: `lua/sensei/config.lua:3-63`, `tests/test_config.lua:82-95`
  - contract: `jump: boolean = true`; `jump_threshold: integer = 8`, checked in the existing number loop (non-negative integer)
  - done: `make test-file FILE=tests/test_config.lua`
- [ ] 2. Create the detection module
  - edit: `lua/sensei/jump.lua` (new), `tests/test_jump.lua` (new) | read: `tests/test_suggest.lua:1-27`
  - contract: `M.detect(): { name: string, key: string|nil }|nil` — cached, including nil; no `require` of the plugin
  - contract: `M.phrase(count: integer, opts: sensei.Config): string|nil` — `"flash (s)"` or `"flash"`; nil if `jump` is off, `count < jump_threshold`, none found, or lookup errors (pcall)
  - contract: `M.reset()` clears the cache
  - presence: modules `flash`/`leap`/`hop` (`lua/X.lua` or `lua/X/init.lua` via `nvim_get_runtime_file`), lazy names `flash.nvim`/`leap.nvim`/`hop.nvim`; mini per PLAN.md
  - key: `nvim_get_keymap("n")`, lowercase match with a word-start frontier (`%f[%a]hop`; mini: `jump2d` or `2d jumping`); ties go to the shorter lhs; display `vim.fn.keytrans(m.lhsraw)`
  - tests: loaded, lazy-only (fake `package.loaded["lazy.core.config"]`), none, mini file on rtp but not set up, `s`/`S` pick, `<Space>` lhs, caching, threshold, `jump = false`
  - done: `make test-file FILE=tests/test_jump.lua`
- [ ] 3. Let `suggest.emit` take a lazy message
  - edit: `lua/sensei/suggest.lua`, `tests/test_suggest.lua` | read: `lua/sensei/suggest.lua:21-44`, `tests/test_suggest.lua:29-43`
  - contract: `M.emit(rule_id: string, msg: string|fun(): string, scale?: integer): boolean` — function called only inside `vim.schedule`, never for a dropped hint
  - done: `make test-file FILE=tests/test_suggest.lua`
- [ ] 4. Give the `jk` and `hl` rules a jump slot
  - edit: `lua/sensei/rules/repeat.lua`, `lua/sensei/rules/repeat_jk.lua`, `lua/sensei/rules/repeat_hl.lua` | read: `lua/sensei/rules/repeat.lua:9-53`
  - contract: `format(result, jump?: string): string` — `" or " .. jump` goes before `" instead of"`; nil gives today's text
  - contract: `sensei.Rule.jump?: boolean`, set to true on these two rules only
  - tests: add a jump case next to `tests/test_repeat_jk.lua:83-85` and `tests/test_repeat_hl.lua:47-50`
  - done: `make test-file FILE=tests/test_repeat_jk.lua && make test-file FILE=tests/test_repeat_hl.lua`

--- session cut: modules -> integration ---

- [ ] 5. Wire detection into capture and setup (after: 1-4)
  - edit: `lua/sensei/capture.lua`, `lua/sensei/init.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:58-73`, `lua/sensei/init.lua:9-22`, `tests/test_capture.lua:10-38`
  - contract: at `capture.lua:69`, rules with `rule.jump` pass a function calling `rule.format(result, jump.phrase(result.count, opts))`; others still pass a string
  - contract: `setup()` calls `jump.reset()` and never `detect()`
  - tests (child, `package.loaded.flash = {}` plus an `s` mapping with desc `Flash`): 9 `j` then `l` contains `try 9j or flash (s)`; 5 `j` has no `flash`; no plugin gives today's text; `jump = false` gives today's text
  - done: `make test-file FILE=tests/test_capture.lua`

## Fresh session
- [ ] 6. Write `docs/decisions/0008-jump-hints.md` from `git diff` + `PLAN.md`, and update `docs/architecture.md`
  - read: `docs/decisions/0007-adoption-tracking.md` (format), `docs/architecture.md:1-32`
  - contract: add `jump.lua` to the module table; replace line 32 with "Decided in ADR 0008"
  - done: `make verify` passes; the ADR records shipped behavior and deviations from `PLAN.md`

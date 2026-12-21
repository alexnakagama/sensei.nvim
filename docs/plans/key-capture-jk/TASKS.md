# Tasks: key capture + repeated j/k detection
Status: not started

- [ ] 1. Config defaults, merging and validation
  - edit: `lua/sensei/config.lua` (new), `tests/test_config.lua` (new)
  - contract: `M.defaults`, `M.options`, `M.setup(opts?) -> table`. Uses `vim.tbl_deep_extend("force", ...)` and `vim.validate`; a bad value gives one WARN and falls back to defaults.
  - done: `make test-file FILE=tests/test_config.lua`

- [ ] 2. Pure repeat-j/k rule
  - edit: `lua/sensei/rules/repeat_jk.lua` (new), `tests/test_repeat_jk.lua` (new)
  - contract: `M.new_state() -> state`; `M.feed(state, key, now_ms, opts) -> {key=string, count=integer}|nil`. Returns a result when a run ≥ threshold ends; a digit, another key or an idle gap resets it.
  - done: `make test-file FILE=tests/test_repeat_jk.lua` (cases: 5 fires, 3 doesn't, `5j` doesn't, `jjjjjkkk` fires once for j, idle gap)

- [ ] 3. Suggestion delivery with cooldown
  - edit: `lua/sensei/suggest.lua` (new), `tests/test_suggest.lua` (new)
  - contract: `M.emit(rule_id, msg)` → `vim.schedule(vim.notify("[sensei] "..msg, INFO))`, dropped if `now - last[rule_id] < cooldown_ms`; `M._now` can be replaced in tests; `M.reset()`.
  - done: `make test-file FILE=tests/test_suggest.lua`

- [ ] 4. Key capture
  - edit: `lua/sensei/capture.lua` (new)
  - contract: `M.attach()`, `M.detach()`, `M.is_attached() -> boolean`; namespace `sensei_capture`. The handler skips empty `typed` and resets state when mode ≠ `"n"`; on a result it emits `"try {count}{key} instead of {key×count}"`. The body is wrapped in `pcall`, and after 3 errors it detaches with one WARN.
  - done: `nvim --headless -u tests/minimal_init.lua -c "lua require('sensei.capture').attach(); assert(require('sensei.capture').is_attached())" -c q`

- [ ] 5. Public API + user command
  - edit: `lua/sensei/init.lua` (new), `plugin/sensei.lua` (new)
  - contract: `require("sensei").setup(opts?)`, `.enable()`, `.disable()`; `:Sensei enable|disable` with completion; `plugin/` is guarded by `vim.g.loaded_sensei` and only defines the command.
  - done: `nvim --headless -u tests/minimal_init.lua -c "runtime plugin/sensei.lua" -c "Sensei disable" -c q`

- [ ] 6. End-to-end test in a child Neovim (after: 4, 5)
  - edit: `tests/test_capture.lua` (new)
  - contract: the child calls `setup()` and stubs `vim.notify` into `_G.msgs`. Typing `jjjjjl` gives exactly one message containing `try 5j`; `5j`, `djjj` and `vjjjjj<Esc>` give none; typing it again within the cooldown gives none.
  - done: `make test-file FILE=tests/test_capture.lua`, then `make test`

## Fresh session
- [ ] 7. Write `docs/decisions/0002-key-capture.md` from `git diff` + `PLAN.md`, and update `docs/architecture.md` (drop TODO(verify) where it's built)
  - done: records shipped behavior and any departures from `PLAN.md`; `make verify` passes (once stylua and selene are installed)

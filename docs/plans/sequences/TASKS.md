# Tasks: Sequence rule
Status: not started

- [ ] 1. Let rules supply their own hint id
  - edit: `lua/sensei/rules/repeat.lua`, `lua/sensei/capture.lua`, `tests/test_repeat_hl.lua` | read: `lua/sensei/rules/repeat.lua:10-45`, `lua/sensei/capture.lua:50-60`
  - contract: `rule.hint_id(result): string`, added to `sensei.Rule`; the repeat factory returns `"repeat_" .. result.key`; capture calls `suggest.emit(rule.hint_id(result), rule.format(result))`
  - done: `make test-file FILE=tests/test_repeat_hl.lua && make test-file FILE=tests/test_capture.lua`
- [ ] 2. Add the sequence rule with pure tests
  - edit: `lua/sensei/rules/sequences.lua` (new), `tests/test_sequences.lua` (new) | read: `lua/sensei/rules/repeat.lua:10-92`, `tests/test_repeat_hl.lua:1-42`
  - contract: a `sensei.Rule` with `id = "sequences"`; `feed` returns `{ keys = "$a", better = "A" }` on every 3rd use, on the pair's second key
  - contract: `format` → `try A instead of $a`; `hint_id` → `seq_$a`
  - contract: `reset` clears previous key, count and skip flags, but keeps tallies
  - contract: skip the key after any of ``f F t T r " m ' ` @ q g z Z [ ]`` and `<C-w>`; `0` is a count digit only after another digit
  - tests, fires: each pair on its 3rd use; again on the 6th; tally kept across `reset`
  - tests, silent: 2 uses; `fxi`, `"xi`, `3$a`, `hhhx` (3 times each); gap > `idle_ms`; `$` + `reset` + `a`
  - done: `make test-file FILE=tests/test_sequences.lua`
- [ ] 3. Register the rule and enable it by default
  - edit: `lua/sensei/rules/init.lua`, `lua/sensei/config.lua`, `tests/test_config.lua` | read: `lua/sensei/config.lua:12-19`, `tests/test_config.lua:52-57`
  - contract: appended last in the registry; `defaults.rules.sequences = true`
  - done: `make test-file FILE=tests/test_config.lua`
- [ ] 4. Cover the rule end to end in a child Neovim (after: 3)
  - edit: `tests/test_capture.lua` | read: `tests/test_capture.lua:1-40`, `tests/test_capture.lua:78-122`
  - contract: `$a<Esc>` three times gives one hint and `hints["seq_$a"] == 1`; `fxi<Esc>` three times is silent; `rules = { sequences = false }` is silent
  - done: `make test-file FILE=tests/test_capture.lua && make verify`

## Fresh session
- [ ] 5. Write `docs/decisions/0005-sequence-rule.md` from `git diff` + `PLAN.md`; update `docs/architecture.md`; condense the plan into `docs/plans/archive/sequences.md`
  - done: records shipped behavior and deviations from `PLAN.md`

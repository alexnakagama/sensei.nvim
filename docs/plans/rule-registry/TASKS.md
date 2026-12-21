# Tasks: rule registry + repeat_hl
Status: not started

- [ ] 1. Extract the run logic into a factory and rebuild `repeat_jk` on it
  - edit: `lua/sensei/rules/repeat.lua` (new), `lua/sensei/rules/repeat_jk.lua`, `tests/test_repeat_jk.lua` | read: `lua/sensei/rules/repeat_jk.lua:1-69`
  - contract: `repeat.new(id: string, keys: string[], format: fun(r): string) -> sensei.Rule`; rule exposes `id, new_state, reset, feed, format`; `feed` keeps today's semantics except `0` alone is not a count
  - done: `make test-file FILE=tests/test_repeat_jk.lua` (existing cases unchanged; `0jjjjl` fires with count 4; `10j` does not fire; `format` gives `try 5j instead of jjjjj`)

- [ ] 2. Add the `repeat_hl` rule
  - edit: `lua/sensei/rules/repeat_hl.lua` (new), `tests/test_repeat_hl.lua` (new) | read: `tests/test_repeat_jk.lua:1-25`
  - contract: id `repeat_hl`, keys `{ "l", "h" }`; format `l` → `try w/e or f{char} instead of llllll`, `h` → `try b or F{char} instead of hhhhh`
  - done: `make test-file FILE=tests/test_repeat_hl.lua` (`llllll` fires, `5l` doesn't, `lllllh` ends the `l` run)

- [ ] 3. Add the registry and the `rules` config option
  - edit: `lua/sensei/rules/init.lua` (new), `lua/sensei/config.lua`, `tests/test_config.lua` | read: `lua/sensei/config.lua:1-55`
  - contract: `require("sensei.rules")` returns `sensei.Rule[]` in order `{ repeat_jk, repeat_hl }`; `config.defaults.rules = { repeat_jk = true, repeat_hl = true }`; `check` rejects non-boolean values and names not in the registry
  - done: `make test-file FILE=tests/test_config.lua` (toggle off works; `rules = { nope = true }` and `rules = { repeat_hl = 1 }` → WARN + defaults)

- [ ] 4. Feed all enabled rules from capture
  - edit: `lua/sensei/capture.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:1-60`
  - contract: `attach()` builds `states[i] = rules[i].new_state()`; `handle` loops rules, skips `config.options.rules[id] == false`, calls `suggest.emit("repeat_" .. r.key, rule.format(r))`; non-Normal mode calls `rule.reset(states[i])` (no new tables per key)
  - done: `make test-file FILE=tests/test_capture.lua` (existing cases + `llllllj` on a long line gives one hint; `setup({ rules = { repeat_hl = false } })` stays silent)

- [ ] 5. Full check
  - done: `make verify`

## Fresh session
- [ ] 6. Write `docs/decisions/0003-rule-registry.md` from `git diff` + `PLAN.md`; update the module table and status line in `docs/architecture.md`
  - done: ADR records shipped behavior and deviations from `PLAN.md`

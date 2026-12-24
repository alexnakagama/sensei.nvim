# Tasks: context-aware hints
Status: not started

- [ ] 1. Add the pure target finders
  - edit: `lua/sensei/target.lua` (new), `tests/test_target.lua` (new) | read: `tests/test_repeat_jk.lua:1-30`
  - contract: `---@class sensei.Target { keys: string, id: string }` — `keys` shown (`2}`, `f,`), `id` is the parser id (`}`, `f`)
  - contract: `M.vertical(from, to, last, lines) -> sensei.Target[]` — 1-based line numbers; `lines` is the text of min..max(from, to)
  - contract: `M.horizontal(line, from, to) -> sensei.Target[]` — 0-based byte columns; candidates in PLAN order, `{}` if none
  - cases: `}` starting on an empty line, whitespace-only line is not empty, punctuation vs word, repeated `f` char, multibyte, `$` on last char
  - done: `make test-file FILE=tests/test_target.lua`
- [ ] 2. Add the cursor mark and lookup
  - edit: `lua/sensei/target.lua`, `tests/test_target.lua` | read: `lua/sensei/jump.lua:92-105`
  - contract: `M.mark(slot)` — fills reused table `{ buf, win, tick, lnum, col }`
  - contract: `M.find(slot, result) -> sensei.Target?` — first unmapped candidate; nil on failed guard, long line or error (pcall)
  - guard: `j`/`k` line distance == `result.count`; `h`/`l` same line and character distance == `result.count`; direction matches the key
  - done: `make test-file FILE=tests/test_target.lua`
- [ ] 3. Let the rules and the emitter take a target
  - edit: `lua/sensei/rules/repeat_jk.lua`, `lua/sensei/rules/repeat_hl.lua`, `lua/sensei/suggest.lua` (plus their tests)
  - read: `lua/sensei/suggest.lua:21-45`, `lua/sensei/rules/repeat.lua:16-25`, `tests/test_suggest.lua:37-51`
  - contract: `format(result, jump?, target?: string)` — `try } or flash (s) instead of jjjjjjjjj`; no target gives today's text
  - contract: both rules set `rule.context = true`; add the field to the `sensei.Rule` annotation
  - contract: `emit(rule_id, msg, scale?, before?: fun())` — `before` runs synchronously, only once limits pass
  - done: `for f in repeat_jk repeat_hl suggest; do make test-file FILE=tests/test_$f.lua || break; done`
- [ ] 4. Credit a suggested motion once
  - edit: `lua/sensei/progress.lua`, `tests/test_progress.lua` | read: `lua/sensei/progress.lua:78-113`
  - contract: `M.suggested(hint_id, command_id)` — session-only; next `hit` of that id, counted or not, raises the score once
  - contract: `hit` stays allocation-free; never credit the same score twice for one command; untracked `repeat_h`/`repeat_l` are no-ops
  - done: `make test-file FILE=tests/test_progress.lua`

--- session cut: modules -> key path ---

- [ ] 5. Wire into capture behind the `context` option (after: 2, 3, 4)
  - edit: `lua/sensei/capture.lua`, `lua/sensei/config.lua`, `doc/sensei.txt` (plus `tests/test_capture.lua`, `tests/test_config.lua`)
  - read: `lua/sensei/capture.lua:26-66`, `lua/sensei/config.lua:51-59`, `tests/test_capture.lua:256-289`, `doc/sensei.txt:111-180`
  - contract: `context = true`, validated boolean; needs tag `sensei-config-context` or `tests/test_help.lua` fails
  - contract: in `feed_rule`, for `rule.context` rules: use the old mark for a result first, then re-mark if `states[i].len == 1` (`jjjjkkkk` does both)
  - contract: also mark when the result is dropped or mastered; call `progress.suggested` only for a shown hint with `adaptive` on
  - cases: `}` hint; `jjjjjjdd` still gets its target; closed fold, mapped `}` and `context = false` give the plain hint
  - done: `for f in capture config help; do make test-file FILE=tests/test_$f.lua || break; done`

## Fresh session
- [ ] 6. Write `docs/decisions/0015-context-hints.md` from `git diff` + `PLAN.md`; update README and `docs/architecture.md`
  - read: `README.md:128-165`, `docs/architecture.md:1-36`, `docs/decisions/0008-jump-hints.md`
  - done: `make verify` passes; ADR records shipped behavior and deviations from `PLAN.md`

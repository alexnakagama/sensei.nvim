# Tasks: Visual-mode habits
Status: not started

- [ ] 1. Add the pure selection tracker
  - edit: `lua/sensei/visual.lua` (new), `tests/test_visual.lua` (new) | read: `lua/sensei/insert.lua:39-53`, `lua/sensei/parser.lua:48-59`, `tests/test_insert.lua:8-49`
  - contract: `M.accepts(mode) -> boolean` — true only for `v`, `V`
  - contract: `M.new_state()`, `M.reset(state)`, `M.start(state, cmd, now_ms)` — uncounted `v`/`V` starts, any other command resets
  - contract: `M.feed(state, key, now_ms, idle_ms) -> cmd?`, cmd = `{ id, keys, better, counted = false }`; strings built only on a match
  - contract: `v` + `i`/`a` + one of ``w W p ( ) b [ ] < > t " ' ` `` + `d c y x` → `visual_object` (`viwd`/`diw`)
  - contract: `V` + `d c y x > < =` → `visual_line` (`Vd`/`dd`)
  - contract: `V` + `j` run or `k` run or `{n}j`/`{n}k` + same operators → `visual_lines` (`Vjjd`/`d2j`, `Vjd`/`dj`)
  - contract: `vipd` ends in mode `V`: match on the start key, not on the mode
  - check: compare multi-line `vi(c`/`ci(`, `vi[c`/`ci[`, `vitc`/`cit` in headless nvim; drop objects whose text differs
  - silent cases: `v$d`, `viwiwd`, `Vjkd`, `vd`, `viw"ad`, `vi{d`, a pause over `idle_ms`
  - done: `make test-file FILE=tests/test_visual.lua`
- [ ] 2. Let one better command raise several scores
  - edit: `lua/sensei/progress.lua`, `tests/test_progress.lua` | read: `lua/sensei/progress.lua:12-62`, `tests/test_progress.lua:63-84`
  - contract: `BY_COUNTED`/`BY_BETTER`: command id → prebuilt `string[]` of hint ids; `M.hit(cmd)` raises each that has a score
  - contract: new `TRACKED` field `any: string[]` — hits with or without a count
  - contract: entries `visual_object`, `visual_line`, `visual_lines` with `weight = sequences.MIN_USES`; `any` built by loops over exported `visual.lua` lists
  - contract: labels `viwd -> diw`, `Vd -> dd`, `Vjd -> dj`
  - tests: `diw` raises both `seq_bde` and `visual_object`; `dj` and `d2j` raise `visual_lines`
  - done: `make test-file FILE=tests/test_progress.lua`
- [ ] 3. Add and register the `visual_ops` rule (after: 1)
  - edit: `lua/sensei/rules/visual_ops.lua` (new), `lua/sensei/rules/init.lua`, `tests/test_visual_ops.lua` (new) | read: `lua/sensei/rules/sequences.lua:37-90`, `tests/test_sequences.lua:10-41`
  - edit (one line each): `lua/sensei/config.lua:28-34` default `visual_ops = true`; `lua/sensei/rules/repeat.lua:21` field `visual? boolean`
  - contract: `M = { id = "visual_ops", visual = true }`; `feed` tallies per `cmd.id`, returns `{ id, keys, better }` every `MIN_USES`-th use
  - contract: `feed` ignores commands without `better`; `reset` keeps the tallies
  - contract: `format` → `try diw instead of viwd`; `hint_id(result)` → `result.id`
  - done: `make test-file FILE=tests/test_visual_ops.lua`

--- session cut: pure modules -> capture ---

- [ ] 4. Route Visual keys in capture (after: 2, 3)
  - edit: `lua/sensei/capture.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:81-160`, `tests/test_capture.lua:10-56`, `tests/test_capture.lua:281-299`
  - contract: `handle_visual(typed)`, chosen by `visual.accepts(mode)` before `parser.accepts`; resets the parser and every rule without `rule.visual`, feeds the others only on a match
  - contract: on a match, drop it if `vim.fn.maparg(typed, "x") ~= ""`; no lookup on other keys
  - contract: after each Normal command call `visual.start(visual_state, cmd, now)`; reset `visual_state` in Insert mode, on other modes and in `attach()`
  - tests: `viwd` ×3 hints once; ×2 silent; rule disabled silent; mapped `>` silent; `gv` then `d` silent
  - tests: `diw` after a hint raises the score; stats keys hold no Visual operator; `tests/test_capture.lua:52-56` still passes
  - done: `make test-file FILE=tests/test_capture.lua`
- [ ] 5. Document the hints
  - edit: `README.md`, `docs/architecture.md` | read: `README.md:93-109`, `README.md:139-149`, `docs/architecture.md:1-28`
  - contract: "In Visual mode" table after the Insert notes; `visual_ops = true` in the config block; new modules in the component table
  - done: `grep -n visual_ops README.md docs/architecture.md`

## Fresh session
- [ ] 6. Write `docs/decisions/0011-visual-habits.md` from `git diff` + `PLAN.md`
  - edit: also note in `docs/decisions/0009-operator-shortcuts.md` that better commands no longer need to be unique
  - done: records shipped behavior and deviations; `make verify` passes

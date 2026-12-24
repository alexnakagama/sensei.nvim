# Tasks: why and mute
Status: not started

- [ ] 1. Add the persisted mute set
  - edit: `lua/sensei/mute.lua` (new), `tests/test_mute.lua` (new) | read: `lua/sensei/stats.lua:135-139,179-251`, `tests/test_stats.lua:226-248`
  - contract: `path() -> string`; `load(file?)`; `is_muted(id) -> boolean` (lookup only, no I/O); `set(id, muted, file?) -> boolean ok` (re-read, change, write; false on a corrupt or unwritable file); `list() -> string[]` sorted, loads once if needed
  - done: `make test-file FILE=tests/test_mute.lua` (round trip, unmute, two instances muting different ids, missing file, corrupt file kept)
- [ ] 2. Remember the last shown hint
  - edit: `lua/sensei/suggest.lua`, `tests/test_suggest.lua` | read: `lua/sensei/suggest.lua:1-51`, `tests/test_suggest.lua:7-27`
  - contract: `last_hint() -> { id: string, text: string }?`, set in the scheduled callback, text without the `[sensei] ` prefix; `reset()` clears it; suppressed hints leave it unchanged
  - done: `make test-file FILE=tests/test_suggest.lua`
- [ ] 3. Skip muted hints in capture (after: 1)
  - edit: `lua/sensei/capture.lua`, `lua/sensei/init.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:44-71`, `lua/sensei/init.lua:8-33`, `tests/test_capture.lua:1-38`
  - contract: `hint()` returns right after `rule.hint_id(result)` if `mute.is_muted(id)`; `setup()` (when enabled) and `enable()` call `mute.load()` before `capture.attach()`
  - done: `make test-file FILE=tests/test_capture.lua` (muted `seq_xi` is silent with score and hint count unchanged; `seq_$a` still hints; works with `stats = false`)

--- session cut: core -> commands ---

- [ ] 4. Add reasons and the `why` view (after: 2)
  - edit: `lua/sensei/why.lua` (new), `tests/test_why.lua` (new) | read: `lua/sensei/learn.lua:134-161`, `lua/sensei/view.lua:7-16`, `lua/sensei/progress.lua:15-34`, `lua/sensei/rules/sequences.lua:18-35`, `lua/sensei/rules/repeat_cmd.lua:15-18`
  - contract: `ids() -> string[]` static ids, sorted; `known(id) -> boolean` (static, or prefix `repeat_d`, `repeat_>`, `repeat_<`); `reason(id) -> string`; `render(hint, score?) -> string[]`; `open()` uses `suggest.last_hint()` and `stats.score(id)`, no score line when `stats` or `adaptive` is off
  - done: `make test-file FILE=tests/test_why.lua` (every `sequences` id and every `exercises.list` id has a static reason; fallback; no-hint notify)
- [ ] 5. Wire the commands, health and help (after: 1, 3, 4)
  - edit: `plugin/sensei.lua`, `lua/sensei/init.lua`, `lua/sensei/health.lua`, `doc/sensei.txt`, `tests/test_help.lua`, `tests/test_mute.lua`, `tests/test_health.lua` | read: `plugin/sensei.lua:6-33`, `lua/sensei/health.lua:29-47`, `doc/sensei.txt:32-66,243-266`, `tests/test_help.lua:19-52`, `tests/test_health.lua:70-76`
  - contract: `M.why()`, `M.mute(id?)`, `M.unmute(id?)`; `nargs = "+"`, only mute/unmute take a second argument, anything else gets the usage warning; mute rejects ids that are not `why.known`; notify `muted {id}; undo with :Sensei unmute {id}`; health info `muted hints: a, b`; tags `*:Sensei-why*`, `*:Sensei-mute*`, `*:Sensei-unmute*` (one edit set: test_help fails if commands and tags are split)
  - done: `make test-file FILE=tests/test_help.lua && make test-file FILE=tests/test_mute.lua && make test-file FILE=tests/test_health.lua`

## Fresh session
- [ ] 6. Write `docs/decisions/0017-why-and-mute.md` from `git diff` + `PLAN.md`; update `README.md:64-73,274-295` and the `docs/architecture.md` module table; move this plan to `docs/plans/archive/why-and-mute.md`
  - done: `make verify`; ADR records shipped behavior and deviations from `PLAN.md`

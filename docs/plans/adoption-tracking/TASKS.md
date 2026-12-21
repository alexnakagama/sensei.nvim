# Tasks: Adoption tracking
Status: not started

- [ ] 1. Store and persist scores in stats
  - edit: `lua/sensei/stats.lua`, `tests/test_stats.lua` | read: `lua/sensei/stats.lua:1-130`, `tests/test_stats.lua:1-140`
  - contract: `M.score(id: string): number|nil` (delta, then totals); `M.set_score(id: string, value: number)` marks dirty
  - contract: `scores` table in `empty()`, `delta`, `snapshot()`, `reset()`; flush overwrites changed ids, never sums; a file without `scores` loads as `{}`
  - done: `make test-file FILE=tests/test_stats.lua`
- [ ] 2. Add the progress module
  - edit: `lua/sensei/progress.lua` (new), `tests/test_progress.lua` (new), `lua/sensei/rules/sequences.lua` | read: `lua/sensei/rules/sequences.lua:13-70`
  - contract: `M.hit(cmd: sensei.Command)`: table lookups only, no allocation; no-op without a score
  - contract: `M.miss(hint_id: string): integer|nil`: cooldown scale 1 or 6, nil when mastered; untracked id returns 1 and stores nothing
  - contract: `M.report(data: sensei.StatsData): { label: string, percent: integer, mastered: boolean }[], string|nil`: lowest score first; second value is the label of the unmastered id with most `data.hints`
  - contract: labels like `$a -> A`, `j -> {n}j`; `sequences.MIN_USES` exported and used as the miss weight
  - test: 4 hits give scale 6, 8 give nil, one slip is forgiven, relapse speaks again, plain `j` is not a hit
  - done: `make test-file FILE=tests/test_progress.lua`
- [ ] 3. Add options `adaptive` and `gap_ms`
  - edit: `lua/sensei/config.lua`, `tests/test_config.lua` | read: `lua/sensei/config.lua:3-58`, `tests/test_config.lua:25-80`
  - contract: `adaptive: boolean = true`; `gap_ms: integer = 5000`, validated like `cooldown_ms`
  - done: `make test-file FILE=tests/test_config.lua`
- [ ] 4. Add cooldown scale and global gap to suggest (after: 3)
  - edit: `lua/sensei/suggest.lua`, `tests/test_suggest.lua` | read: `lua/sensei/suggest.lua:1-39`, `tests/test_suggest.lua:1-65`
  - contract: `M.emit(rule_id: string, msg: string, scale?: integer): boolean`: cooldown is `cooldown_ms * (scale or 1)`; `reset()` clears the gap too
  - note: existing "cooldown is per rule" test needs `gap_ms = 0`
  - done: `make test-file FILE=tests/test_suggest.lua`
- [ ] 5. Wire capture and show progress in the stats view (after: 1, 2, 4)
  - edit: `lua/sensei/capture.lua`, `lua/sensei/stats.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:30-62`, `lua/sensei/stats.lua:180-246`, `tests/test_capture.lua:1-60`
  - contract: if `opts.stats and opts.adaptive`: `progress.hit(cmd)` before the rules, `progress.miss(id)` per result, no emit on nil; otherwise scale 1
  - contract: `M.render(data, report?, next_label?)`: `Progress` section with `  $a -> A  59%`, `mastered` suffix, then `Work on next: <label>`; omitted when report is nil or empty
  - contract: `open()` requires `sensei.progress` lazily, since progress requires stats
  - test: mastered hint is silent; `adaptive = false` and `stats = false` still hint; the view shows `Progress`
  - done: `make test-file FILE=tests/test_capture.lua && make test-file FILE=tests/test_stats.lua`

## Fresh session
- [ ] 6. Write `docs/decisions/0007-adoption-tracking.md` from `git diff` + `PLAN.md`; update `docs/architecture.md`
  - done: ADR records shipped behavior and deviations; `make verify` passes

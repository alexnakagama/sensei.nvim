# Tasks: Weekly trends
Status: not started

- [ ] 1. Add the pure trends module
  - edit: `lua/sensei/trends.lua` (new), `tests/test_trends.lua` (new) | read: `lua/sensei/stats.lua:237-306`, `lua/sensei/learn.lua:84-120`
  - contract: `M.week(now: integer): string` — local Monday `YYYY-MM-DD`; test Sunday, Monday and a year boundary
  - contract: `M.lines(data: sensei.StatsData, now: integer): string[]?` — heading plus rows as in PLAN.md; nil without two usable weeks or without rows; `keytrans` new command ids
  - contract: `---@class sensei.WeekCounts` with `keys`, `counted`, `hints` (`table<string, integer>`)
  - done: `make test-file FILE=tests/test_trends.lua`
- [ ] 2. Store weekly buckets in the stats file (after: 1)
  - edit: `lua/sensei/stats.lua`, `tests/test_stats.lua` | read: `lua/sensei/stats.lua:1-171`, `tests/test_stats.lua:70-136`
  - contract: `StatsData.weeks: table<string, sensei.WeekCounts>`; `empty()` and `decode()` default it to `{}`; `decode()` drops malformed buckets
  - contract: `M.flush(file?, now?)` — `now` defaults to `os.time()`; adds delta to `weeks[trends.week(now)]`, keeps newest 8; scores stay out
  - contract: `M.snapshot(now?)` — deep-copies `weeks` and adds the unsaved delta to the current one
  - tests: old file without `weeks`; two instances sum in one week; ninth week prunes the oldest; snapshot copy is independent
  - done: `make test-file FILE=tests/test_stats.lua`
- [ ] 3. Show trends in the stats view (after: 2)
  - edit: `lua/sensei/stats.lua`, `tests/test_stats.lua` | read: `lua/sensei/stats.lua:253-317`, `tests/test_stats.lua:201-264`
  - contract: `M.render(data, report?, next_label?, lesson?, trend?: string[])` — blank line plus `trend` after "Count usage"; nil leaves output unchanged
  - contract: `M.open()` passes `trends.lines(data, os.time())`
  - done: `make test-file FILE=tests/test_stats.lua`

## Fresh session
- [ ] 4. Document it and write `docs/decisions/0016-weekly-trends.md` from `git diff` + `PLAN.md`
  - edit: `docs/decisions/0016-weekly-trends.md` (new), `doc/sensei.txt`, `README.md`, `docs/architecture.md` | read: `docs/decisions/0014-discovery.md`, `doc/sensei.txt:40-54`, `doc/sensei.txt:231-239`
  - contract: help and README cover the section, the 100-command minimum, the hints caveat and weekly counts in the file (data and privacy); architecture gets a `trends.lua` row
  - done: `make verify`

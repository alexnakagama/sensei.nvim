# Tasks: usage stats
Status: not started

- [ ] 1. Create the stats core (in-memory counts, snapshot, reset)
  - edit: `lua/sensei/stats.lua` (new), `tests/test_stats.lua` (new) | read: `lua/sensei/suggest.lua:1-35`
  - contract: `record(key: string, counted: boolean)`, `hint(id: string)`, `snapshot() -> sensei.StatsData`, `reset()`, `is_dirty() -> boolean`; `sensei.StatsData = { version, since, keys, counted, hints }`; snapshot sums totals + delta and is a copy
  - done: `make test-file FILE=tests/test_stats.lua`

- [ ] 2. Add load/flush with merge to the stats module
  - edit: `lua/sensei/stats.lua`, `tests/test_stats.lua`
  - contract: `path() -> string` (`stdpath("data")/sensei/stats.json`); `load(path?)` reads into totals, missing file → empty, bad JSON/version → one WARN + empty; `flush(path?)` no-op unless dirty, else read file, add delta, mkdir -p, write, fold delta into totals; `delete(path?)` removes file and calls `reset()`
  - tests: two "instances" (reset + load between) flushing deltas to one temp file sum correctly; corrupt file warns once
  - done: `make test-file FILE=tests/test_stats.lua`

- [ ] 3. Add the `stats` option
  - edit: `lua/sensei/config.lua`, `tests/test_config.lua` | read: `lua/sensei/config.lua:3-56`
  - contract: `M.defaults.stats = true`; `---@field stats boolean`; non-boolean → WARN + defaults
  - done: `make test-file FILE=tests/test_config.lua`

- [ ] 4. Record keys and hints from capture and suggest
  - edit: `lua/sensei/capture.lua`, `lua/sensei/suggest.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:27-48`, `lua/sensei/rules/repeat.lua:66-75`, `lua/sensei/suggest.lua:22-33`
  - contract: in `handle`, Normal mode + `config.options.stats` → digit keys only set local `pending_count` (`0` counts only if already pending); other keys call `stats.record(typed, pending_count)` then clear it; non-Normal clears it. `emit` calls `stats.hint(rule_id)` only on the `return true` path, when `config.options.stats`
  - tests (child): `jj5jx` → `keys.j == 3`, `counted.j == 1`, no record for `5`; `stats = false` → snapshot empty; insert-mode text not counted
  - done: `make test-file FILE=tests/test_capture.lua && make test-file FILE=tests/test_suggest.lua`

--- session cut: core -> lifecycle/UI ---

- [ ] 5. Wire load, periodic flush and exit flush into setup/enable/disable
  - edit: `lua/sensei/init.lua`, `lua/sensei/stats.lua`, `tests/test_stats.lua` | read: `lua/sensei/init.lua:1-25`
  - contract: `stats.start()` — `load()` once per session, start one `vim.uv` timer (`stats._interval_ms`, default 60000) calling `flush` via `vim.schedule`, augroup `sensei_stats` with `VimLeavePre` → `flush()`; `stats.stop()` — flush, stop/close timer, clear augroup; idempotent. `setup` calls start when `enabled and stats`, else stop; `disable` → stop
  - tests (child, `XDG_DATA_HOME` = temp dir): type keys, `doautocmd VimLeavePre` → file has counts; `_interval_ms = 50` → file written without exit
  - done: `make test-file FILE=tests/test_stats.lua`

- [ ] 6. Render and open the stats view
  - edit: `lua/sensei/stats.lua`, `lua/sensei/init.lua`, `tests/test_stats.lua`
  - contract: `render(data: sensei.StatsData) -> string[]` (pure): header with `since` date, top 15 keys by count via `vim.fn.keytrans`, hints per id, `j k h l` count-usage % (`counted/keys`, skip if 0); `open()` — new split, scratch buf (`buftype=nofile`, `bufhidden=wipe`, `modifiable=false`), buffer-local `q` → close. Public `require("sensei").stats()` and `.reset_stats()` (`stats.delete()`)
  - tests: render on fixed data matches expected lines; empty data renders "no data yet"
  - done: `make test-file FILE=tests/test_stats.lua`

- [ ] 7. Add `:Sensei stats` and `:Sensei reset`
  - edit: `plugin/sensei.lua`, `tests/test_stats.lua` | read: `plugin/sensei.lua:6-25`
  - contract: `subcommands = { "enable", "disable", "stats", "reset" }`; usage message lists all four; `reset` notifies `[sensei] stats cleared`
  - tests (child): `:Sensei stats` opens a `nofile` buffer whose first line is the header; `:Sensei reset` empties snapshot and removes the file
  - done: `make test-file FILE=tests/test_stats.lua`

## Fresh session
- [ ] 8. Write `docs/decisions/0004-stats.md` from `git diff` + `PLAN.md`; update `docs/architecture.md` (status line, `stats.lua` and `plugin/sensei.lua` rows, resolve persistence TODO); move `PLAN.md` to `docs/plans/archive/stats.md` with `Status: done`, delete `TASKS.md`
  - done: `make verify`

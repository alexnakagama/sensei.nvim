Status: done 2026-12-21

# Usage stats
**Goal:** count typed Normal-mode keys, count-prefixed motions and shown hints; persist across sessions; show with `:Sensei stats`, clear with `:Sensei reset`.
**ADR:** `docs/decisions/0002-key-capture.md`, `docs/decisions/0003-rule-registry.md` (capture shape, Normal-only, typed keys)

## Decisions
- Count unit is the typed key from `on_key`, Normal mode only (same filter as rules); `dw` in op-pending only counts `d`.
- Separate `counted[key]` bucket: a non-digit key right after count digits (`5j`) — shows count usage vs runs.
- Count-digit rule matches `rules/repeat.lua:69`: `1-9`, or `0` only after another digit. Tracked with one local flag in `capture.lua`, not rule state.
- Hot path: `stats.record(key, counted)` = table increments + `dirty = true`; no I/O, no timer touch, no allocation after a key's first sight.
- Hints: `suggest.emit` calls `stats.hint(id)` only when the hint is actually shown; id is the cooldown id (`repeat_j`, ...).
- Storage: `vim.json` at `stdpath("data")/sensei/stats.json`, `{ version = 1, since = <epoch s>, keys = {}, counted = {}, hints = {} }`.
- In memory: `totals` (loaded from file) + `delta` (this session since last flush). `snapshot()` = totals + delta.
- Flush merges: read file, add delta, write, then fold delta into totals and clear it. Two instances don't overwrite each other.
- Flush triggers: `VimLeavePre` + one repeating `vim.uv` timer (60 s) that writes only if dirty. Never from the key handler.
- Corrupt/unknown-version file → one WARN, start empty, flush overwrites it.
- Lifetime counts, no rollover; `since` shows when tracking started.
- Config `stats = true` (boolean). `false` → nothing recorded, no timer, no autocmd.
- `:Sensei stats` opens a scratch split (`buftype=nofile`, `q` closes): top 15 keys, hints per id, count-usage % for `j k h l`. `:Sensei reset` clears memory and deletes the file.
- Rejected: last-writer-wins file writes (second instance erases the first's session).

## Assumptions
- ⚠ Counts include keys typed in Normal mode only; Visual/op-pending keys are invisible (acceptable for v1).
- Keys are stored as `typed` strings (e.g. `\27` for `<Esc>`); render uses `vim.fn.keytrans` for display.
- Tests isolate the file by setting `XDG_DATA_HOME` to a temp dir in the child, and by passing explicit paths to `load`/`flush` in unit tests.
- Timer interval is `stats._interval_ms` (replaceable in tests, same pattern as `suggest._now`).

## Touches
- `lua/sensei/stats.lua` (new), `tests/test_stats.lua` (new)
- `lua/sensei/config.lua`, `lua/sensei/capture.lua`, `lua/sensei/suggest.lua`, `lua/sensei/init.lua`, `plugin/sensei.lua` (modify)
- `tests/test_config.lua`, `tests/test_capture.lua`, `tests/test_suggest.lua` (extend)

## Risks
- Two instances flushing in the same instant can lose one delta (read-add-write is not atomic). Accepted; rare.
- `VimLeavePre` flush must be sync and fast; a slow disk delays exit slightly.
- Long-running sessions grow `keys` only by distinct keys typed — bounded in practice.

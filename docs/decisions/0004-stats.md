# 0004: Usage stats

Date: 2026-12-21 · Status: accepted · Builds on [0002](0002-key-capture.md), [0003](0003-rule-registry.md)

## Decision
- `lua/sensei/stats.lua` counts typed Normal-mode keys, count-prefixed keys (`counted`) and
  hints actually shown (by cooldown id, e.g. `repeat_j`). `dw` counts only `d`.
- Count digits are not recorded as keys; they mark the next key as counted. `0` is a count
  digit only after another digit. `capture.lua` tracks this with one local flag.
- The key path only increments tables and sets a dirty flag: no I/O and no timer work.
- Storage is `vim.json` at `stdpath("data")/sensei/stats.json`:
  `{ version = 1, since, keys, counted, hints }`. Counts are lifetime, with no rollover.
- Memory holds `totals` (from the file) and `delta` (not yet written). A flush reads the file,
  adds the delta and writes it back, so two instances do not overwrite each other.
- Flushes happen on `VimLeavePre` and from a repeating 60 s `vim.uv` timer, only if dirty.
- A corrupt or unknown-version file warns and starts empty; the next flush overwrites it.
- Config `stats = true`. With `false`, nothing is recorded and there is no timer or autocmd.
- `:Sensei stats` opens a scratch split (`q` closes) with the top 15 keys, hints per id and
  count usage for `j k h l`. `:Sensei reset` clears memory and deletes the file.

## Rejected
- Last-writer-wins file writes: a second instance would erase the first one's session.

## Departures from the plan
- `stats.open()` also loads the file once, so it works with `stats = false` or before `setup()`.
- `enable()` restarts the flush timer and exit autocmd that `disable()` stops.

## Consequences
- Keys typed in Visual and operator-pending mode are not counted.
- The read-add-write flush is not atomic: two instances flushing at once can lose one delta.
- A corrupt file warns twice if keys are recorded: once on load and once on the first flush.
- `VimLeavePre` writes synchronously, so a slow disk delays exit.

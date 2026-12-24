Status: done 2026-12-24
# Why and mute
**Goal:** act on the hint you just saw: `:Sensei why` explains it, `:Sensei mute` silences only it, for good.
**ADR:** 0017 (written in task 6); builds on 0003 (hint ids), 0004 (stats), 0007 (adoption).

## Decisions
- Mutes live in their own file, `stdpath("data")/sensei/mutes.json`: `{ version = 1, muted = { [id] = true } }`. Mute then works with `stats = false` and survives `:Sensei reset`; in `stats.json`, unmuting would also need tombstones to survive the merge.
- Each mute/unmute re-reads the file, changes one id and writes at once. No timer, no autocmd.
- The file is read in `setup()`/`enable()` or by a command, never per key. The key path does one table lookup.
- The mute check comes before `progress.miss`, so a muted hint does not lower its score, show or count.
- The last hint is kept in memory only, saved where `vim.notify` is called, so `why` shows the exact text seen.
- Reasons are static text per hint id in a new `why.lua`, with a generic fallback for dynamic ids (`repeat_d...`, `repeat_>...`, `repeat_<...`).

## Behavior
- `:Sensei why`: hint text, reason, adoption score if there is one, id, and the mute command. No hint yet: a notify says so.
- `:Sensei mute [id]`: defaults to the last hint. `:Sensei unmute {id}`; without an id it lists the muted ones.
- Completion: `mute` offers known ids, `unmute` offers muted ids.

## Assumptions
- ⚠ Muting is per hint id, not per variant: muting `visual_object` silences `viwd`, `vawc` and the rest.
- ⚠ Other running Neovim instances see a change after their next `enable`/`setup()` or restart.
- Muted hints still get practice exercises and progress rows; only the notification goes.
- Out of scope: timed snooze, a config option for mutes, `why` for older hints.

## Touches
- New: `lua/sensei/mute.lua`, `lua/sensei/why.lua`, `tests/test_mute.lua`, `tests/test_why.lua`
- Modify: `lua/sensei/{suggest,capture,init,health}.lua`, `plugin/sensei.lua`, their tests, `doc/sensei.txt`, `README.md`, `docs/architecture.md`

## Risks
- `nargs` goes from `1` to `+`: existing subcommands must still reject extra arguments.
- A corrupt `mutes.json` must warn and leave the file alone; a mute must not overwrite it.

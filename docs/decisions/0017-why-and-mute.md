# 0017: Why and mute

Date: 2026-12-24 · Status: accepted

## Decision
- `:Sensei why` explains the last hint shown: its text, a reason, the adoption score if there is
  one, its id and the command that mutes it. `:Sensei mute [id]` silences that id for good, by
  default the last one shown. `:Sensei unmute [id]` undoes it, or lists the muted ids.
- Mutes live in their own file, `stdpath("data")/sensei/mutes.json`:
  `{ version = 1, muted = { [id] = true } }`. So mute works with `stats = false` and survives
  `:Sensei reset`; in `stats.json`, unmuting would also need tombstones to survive the merge.
- Each mute or unmute re-reads the file, changes one id and writes at once. No timer, no autocmd.
- The file is read by `setup()` (when enabled), `enable()` or a command, never per key. The key
  path does one table lookup.
- The mute check runs before `progress.miss`, so a muted hint does not lower its score, show, count
  or use up a cooldown.
- The last hint is kept in memory only, saved where `vim.notify` is called, so `why` shows the
  exact text seen.
- Reasons are static text per hint id in `lua/sensei/why.lua`, with one fallback for the ids built
  from typed keys (`repeat_d...`, `repeat_>...`, `repeat_<...`).
- `mute` rejects ids that are neither static nor one of those prefixes. Completion offers the
  static ids for `mute` and the muted ids for `unmute`.
- `:Sensei` takes `nargs = "+"`; only `mute` and `unmute` accept a second argument.
- `why` shows no score when `stats` or `adaptive` is off.
- `:checkhealth sensei` lists the muted ids.

## Deviations from the plan
None in behavior. The plan did not spell out that `mute` rejects unknown ids.

## Consequences
- A mute is per hint id, not per variant: muting `visual_object` silences `viwd`, `vawc` and the
  rest.
- Other running Neovim instances see a change after their next `setup()`, `enable`, mute or unmute,
  or restart.
- A corrupt `mutes.json` warns and is left alone: nothing is muted, and `mute` and `unmute` fail
  until the file is fixed or deleted.
- `unmute` does not check the id, so a typo is reported as unmuted.
- A new hint id needs a reason in `why.lua`; a test checks the `sequences` and exercise ids.
- Muted hints still get practice exercises and progress rows; only the notification goes.
- There is no timed snooze, config option for mutes or `why` for older hints.

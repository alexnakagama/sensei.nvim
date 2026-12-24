Status: done 2026-12-24

# Discovery
**Goal:** `:Sensei learn` suggests one useful Normal mode command the user hardly ever uses, chosen from what they already do.
**ADR:** 0014; builds on 0004 (stats) and 0006 (parser).

## Decisions
- Only shown on request: `:Sensei learn`, plus a "New to you" line in `:Sensei stats`. No notifications.
- Read-only over existing `keys` counts. No stats format change, new option or work in the `on_key` path.
- A lesson qualifies when its related commands (`when`) total >= 20 uses and its own commands (`ids`) total < 5.
- Started lessons (1-4 uses) come first, then catalog order. A lesson stays until 5 uses, so no "current lesson" is saved.
- Under 300 recorded commands, report too little data instead of guessing.

## Catalog (lesson <- `when`)
- Quote objects `ci"`, bracket objects `ci(` <- `cw`, `ciw`, `dw`
- `t{char}` <- `f`, `df`, `dw`; `.` <- `x`, `dd`, `dw`, `cw`
- `}`/`{`, `<C-d>`/`<C-u>`, `%` <- `j`, `k`; `zz` <- `<C-d>`, `<C-u>`, `G`
- `*` <- `/`, `n`; `<C-o>` <- `gg`, `G`, `/`; `o`/`O` <- `A`, `$`
- `dap`/`yap` <- `dd`, `yy`; `<C-a>`, `~` <- `r`

## Assumptions
- ⚠ The user has not confirmed the limits 20, 5 and 300; they are constants in code.
- ⚠ No way to dismiss a lesson in v1; it stays until used 5 times.
- Normal mode only: Insert and Visual keys are not in the stats.
- With `stats = false`, existing data still works; without enough data, the message says stats must be on.
- Out of scope: practice exercises for lessons, weekly trends, user-defined lessons.

## Touches
- New: `lua/sensei/learn.lua`, `lua/sensei/view.lua`, `tests/test_learn.lua`
- Modify: `lua/sensei/{stats,init}.lua`, `plugin/sensei.lua`, `tests/test_stats.lua`, `doc/sensei.txt`, README, architecture

## Risks
- Someone who does the same thing through a plugin or custom mapping can be told a command is new to them.
- Counts are all-time, so a command used 5 times long ago counts as learned.

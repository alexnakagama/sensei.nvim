Status: done 2026-12-21
# Visual-mode habits
**Goal:** hint when a quick Visual selection plus operator has a direct Normal form (`viwd` → `diw`, `Vd` → `dd`, `Vjjd` → `d2j`).
**ADR:** 0011 (to write); builds on 0002, 0006, 0007, 0010; lifts the "unique better" rule in 0009.
## Decisions
- New pure `visual.lua` tracks one selection, `parser.lua` stays Normal-only — same split as `insert.lua`.
- A selection starts only from an uncounted Normal `v`/`V` command, so `gv`, mouse and `<C-v>` selections never match.
- Any key outside the grammar kills the selection until the next `v`/`V` — adjusted selections are a fair use of Visual mode.
- Three habits, each with one tally and one score: `visual_object`, `visual_line`, `visual_lines` — the habit is "operator first", not one object.
- Hints on every third use, like `sequences`; a pause over `idle_ms` between keys cancels, since the user was looking at the selection.
- `x` is treated as `d`. A mapped operator key (`maparg(key, "x")`) is ignored — `>` → `>gv` is a common mapping.
- Progress maps a better command to a list of hint ids — `diw`, `daw` and `ciw` already belong to `seq_b…`.
- Visual keys are not counted in `stats.keys` (keeps 0004); hints and scores are stored.
## Left out (compared in Neovim 0.12.7)
- `v$d` → `D`: `v$` also takes the newline, so the lines are joined.
- `i{`/`a{`/`B`: on multi-line blocks `vi{c` joins lines and `ci{` does not. `is`/`as`: `d` can turn linewise.
- `ap` with `d`, and `Vy`/`Vjy`, give the same text but a different cursor column: kept.
## Assumptions
- ⚠ Selections with a register (`viw"+y`) are silent in this version.
- ⚠ Charwise motions (`ved`, `vf,d`) are left out; `vwd` is not `dw`.
- On by default as rule `visual_ops`; no new threshold option.
## Touches
- `lua/sensei/visual.lua`, `lua/sensei/rules/visual_ops.lua` (new)
- `lua/sensei/{capture,progress,config}.lua`, `lua/sensei/rules/{init,repeat}.lua` (modify)
- `tests/test_visual.lua`, `tests/test_visual_ops.lua` (new); `tests/test_{capture,progress}.lua` (modify)
## Risks
- `(`, `[`, `<` and `t` objects were compared on one line only; multi-line ones may differ like `i{`. Task 1 checks them.
- Neovim 0.10 was not probed; `on_key` keys and modes were checked on 0.12.7 only.

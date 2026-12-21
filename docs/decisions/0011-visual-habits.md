# 0011: Visual-mode habits

Date: 2026-12-21 · Status: accepted · Extends [0002](0002-key-capture.md),
[0006](0006-command-parser.md), [0007](0007-adoption-tracking.md), [0010](0010-insert-habits.md)

## Decision
- A `visual_ops` rule, on by default with no new option, hints when a quick Visual selection plus
  operator has a direct Normal form. It hints on every third use (`MIN_USES`) of each habit.

  | Typed | Hint | Hint id |
  |---|---|---|
  | `v`, `i`/`a` and an object, then `d` `c` `y` `x` | `try diw instead of viwd` | `visual_object` |
  | `V`, then `d` `c` `y` `x` `>` `<` `=` | `try dd instead of Vd` | `visual_line` |
  | `V`, `j`/`k` moves, then the same operators | `try d2j instead of Vjjd` | `visual_lines` |

- One tally and one score per habit, not per object: the habit is "operator first".
- The objects are `w W p t " ' `` ` after `i` or `a`, plus `( ) b [ ] < >` after `a` only.
  `x` is suggested as `d`.
- The pure `visual.lua` tracks one selection; `parser.lua` stays Normal-only. A selection starts
  only from an uncounted Normal `v` or `V`, so `gv`, mouse and blockwise selections never match.
  A key outside the grammar, or a pause over `idle_ms`, drops it.
- A match is discarded if the operator key is mapped in Visual mode (`>` → `>gv` is common).
  `maparg` is called only on a match.
- Rules opt in with `rule.visual = true`; a Visual key resets all other rules.
- Visual keys are not counted in `stats.keys` (keeps [0004](0004-stats.md)). Hints and scores are
  stored.
- Each habit has an adoption score, raised by any of its Normal forms, with or without a count.
  `progress.lua` therefore maps a command to a list of hint ids: `diw` raises both `seq_bde` and
  `visual_object`. This lifts the "unique better" rule of [0009](0009-operator-shortcuts.md).

## Rejected (compared in Neovim 0.12.7)
- `v$d` → `D`: `v$` also takes the newline, so the lines are joined.
- `i{`, `a{`, `aB`: on multi-line blocks `vi{c` joins lines and `ci{` does not.
- `is`, `as`: `d` can turn linewise.
- Charwise motions (`ved`, `vf,d`): left out of this version; `vwd` is not `dw`.

## Departures from the plan
- The inner block objects `( ) b [ ] < >` were dropped: like `i{`, `vi(c` joins the lines of a
  multi-line block and `ci(` does not. The `a` forms, `t` and the quotes were kept.

## Consequences
- Selections with a register (`viw"+y`) or a count on the operator or object are silent.
- `ap` with `d`, and `Vy`/`Vjy`, give the same text as the hint but leave the cursor in a
  different column.
- `diw`, `dd`, `dj` and the other forms raise a Visual score even if they were never typed as a
  replacement for a selection.
- Neovim 0.10 was not probed; `on_key` keys and modes were checked on 0.12.7 only.

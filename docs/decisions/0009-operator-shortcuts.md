# 0009: Operator shortcuts

Date: 2026-12-21 · Status: accepted · Extends [0005](0005-sequence-rule.md), closes a gap listed in
[0006](0006-command-parser.md)

## Decision
- The `sequences` rule covers six more shortcuts. No new rule id: they share its tally
  (`MIN_USES = 3`), hint text and `sequences = false` switch, and config is unchanged.

  | Typed | Hint | Hint id |
  |---|---|---|
  | `d$` | `try D instead of d$` | `seq_d$` |
  | `c$` | `try C instead of c$` | `seq_c$` |
  | `y$` | `try Y instead of y$` | `seq_y$` |
  | `bdw` | `try daw instead of bdw (inside a word)` | `seq_bdw` |
  | `bde` | `try diw instead of bde (inside a word)` | `seq_bde` |
  | `bcw` | `try ciw instead of bcw (inside a word)` | `seq_bcw` |

- `d$`, `c$` and `y$` are single command ids from the parser, matched in a `SINGLES` table after
  the pair lookup. The three `b…` shortcuts are pairs.
- A result may carry a `note`, shown in parentheses. `b…` hints need it: from the start of a word,
  `b` goes to the previous word and the result differs.
- `bdw` maps to `daw`, not `diw`, because it also deletes the space (checked on 0.12.7).
- All six have adoption scores ([0007](0007-adoption-tracking.md)).
- Each `better` command must stay unique, since `progress.lua` maps it back to one hint id.
  No longer required since [0011](0011-visual-habits.md): a command maps to a list of hint ids.

## Rejected
- `dh`→`X`, `cl`→`s`, `bce`→`ciw`: the better command already belongs to another hint.

## Departures from the plan
- None in behavior.

## Consequences
- A count on the command or its motion silences the hint (`3d$`, `d3$`, `3bdw`, `b3dw`).
- Unlike the first key of a pair, a repeated single command still counts: `d$d$d$` hints.
- `Y` means `y$` only with Neovim's default mapping. A user who restored `Y` = `yy` gets a wrong
  hint.
- Hints do not look at the cursor, so `bdw` typed from the start of a word still counts.
- `d$d$d$d$` can also trigger the `repeat_cmd` "then ." hint; `gap_ms` normally shows only the
  first.

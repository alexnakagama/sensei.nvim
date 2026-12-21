# 0010: Insert-mode habits

Date: 2026-12-21 · Status: accepted · Extends [0002](0002-key-capture.md),
[0003](0003-rule-registry.md), [0006](0006-command-parser.md), [0007](0007-adoption-tracking.md)

## Decision
- A `repeat_insert` rule hints when `<BS>`, `<Del>` or an arrow key is repeated in Insert mode.
  It is on by default, with its own `insert_threshold = 6`: 4 `<BS>` is an ordinary typo fix.

  | Run of | Hint |
  |---|---|
  | `<BS>`, `<C-h>` | `try <C-w> (word) or <C-u> (line) instead of {n} <BS>` |
  | `<Del>` | `try <Esc> then dw or D instead of {n} <Del>` |
  | `<Left>` | `try <S-Left> to move by word, or <Esc> then a motion, instead of {n} <Left>` |
  | `<Right>` | `try <S-Right> to move by word, or <Esc> then a motion, instead of {n} <Right>` |
  | `<Up>` | `try <Esc> then {n}k instead of {n} <Up>` |
  | `<Down>` | `try <Esc> then {n}j instead of {n} <Down>` |

- Typed text is never recorded. The pure `insert.lua` maps raw key bytes to prebuilt commands;
  every key outside its list is one shared `OTHER` (id `""`), which ends a run.
  `parser.lua` stays Normal-only.
- Only `i`, `ic` and `ix` modes count. Replace mode and `<C-o>` commands are not tracked.
- Rules opt in with `rule.insert = true`; an Insert-mode key resets all other rules.
  `repeat.new` takes the name of the threshold option as a fourth argument.
- Insert ids are prefixed `i_` and are not counted in `stats.keys`: a held `<BS>` would swamp
  "Top commands". Hints and scores are still stored.
- Only `<BS>` has an adoption score, raised by `<C-w>` or `<C-u>`. Arrows and `<Del>` have no
  single trackable replacement.
- Nothing is watched when `buftype ~= ""` (prompts, terminals).
- `<Up>` and `<Down>` are ignored while the popup menu is visible or when mapped in Insert mode:
  they are then menu navigation. A mapped `<BS>` (autopairs) still counts, as it still deletes.

## Departures from the plan
- None in behavior.

## Consequences
- A hint appears when the run ends, so holding `<BS>` gives one hint, not many.
- `<C-w>` and `<C-u>` reach `on_key` in two byte forms (`\23`/`\21` and `\128\252\4W`/`U`); both
  are matched. The byte forms were probed only on 0.12.7, through `nvim_input`.
- A mapped `<Left>`, `<Right>` or `<Del>` still counts, even if the mapping does something else.

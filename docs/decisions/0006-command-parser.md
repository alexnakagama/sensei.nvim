# 0006: Command parser and the repeat_cmd rule

Date: 2026-12-21 · Status: accepted · Builds on [0002](0002-key-capture.md),
[0003](0003-rule-registry.md), [0005](0005-sequence-rule.md)

## Decision
- A pure `lua/sensei/parser.lua` sits between capture and rules. It turns typed keys into whole
  commands `{ id, arg, counted }`. `id` has no register, count or argument (`"a3dfx` is `df`), so
  argument characters never reach stats or hint ids.
- The parser reuses one command table. Rules copy the fields they need and never keep it.
- The rule contract is now `feed(state, cmd, now_ms, opts)`. `repeat.new(id, watch, format)` takes
  a list of ids or a predicate. A run needs the same `id` and `arg`; a counted command ends a run
  and never starts one.
- Capture feeds the parser in Normal mode, in operator-pending mode while the parser holds an
  operator, and in `R` mode for the argument of `r`. Any other mode resets parser and rules.
- Neovim reporting mode `n` while an operator is pending means it was cancelled, so it is dropped.
  `<Esc>` with anything pending cancels it; alone it is a command.
- A `typed` string longer than one key is a mapping (`gcc`, `<leader>w`): one opaque command.
- `vim.fn.reg_recording()` is called only for `q`, which takes no argument while recording.
- New `repeat_cmd` rule, on by default, sharing `threshold` (4):

  | Repeated | Hint |
  |---|---|
  | `x` | `try 5x or dw instead of repeating x` |
  | `dd` | `try 5dd instead of repeating dd` |
  | `d` + `w e b W E B` | `try 5dw, or dw then . to repeat` |
  | other `d`, `>`, `<` commands | `try diw once, then . to repeat` |
  | `w e W E` | `try f{char} or /{text} instead of wwwww` |
  | `b B` | `try F{char} or ?{text} instead of bbbbb` |
  | `f F`, same character | `try fx once, then ; to repeat` |

- `y`, `=` and `c` are not hinted: `.` or a count doesn't help, or the command enters Insert.
- Stats count commands, not keys (`dw`, not `d` and `w`). The view heading is `Top commands`.

## Departures from the plan
- The parser also reads a third key after `<C-w>g` (`<C-w>gf`).
- An operator followed by `/`, `?` or `:` is dropped and reaches neither rules nor stats.

## Fixed from earlier ADRs
- 0002: `x` spam is now detected. Its "Normal mode only" rule is widened as above, so operator
  commands are seen (`djdjdjdj` now gets a `repeat_cmd` hint; `dj` still never counts as `j`).
- 0005: the `q` that stops a recording no longer swallows the next key.
- 0005: argument keys no longer count towards a run (the `j` in `fj`).
- 0005: repeated `dd` is covered. `d$` → `D` is still not.
- 0005: the parser replaces the sequence rule's own list of argument-taking keys and its
  count tracking.

## Consequences
- The stats file stays at version 1, so old key counts mix with command counts until
  `:Sensei reset`.
- A cancelled or unfinished command doesn't end a run (`jj`, `d<Esc>`, `jj` is a run of 4).
- A run is reported only when the next command is complete.
- `wwww` hints at the same threshold as `jjjj`; `w` and `b` may need a higher one.
- Hints don't look at the cursor or buffer, and `bdw` → `diw` is not detected.
- Insert-mode `<C-o>` commands are not tracked.
- Plugins that read keys with `getchar()` (flash, surround) still look like Normal-mode commands.
- Operator-pending and `r` modes were probed only on 0.12.7, not on 0.10.

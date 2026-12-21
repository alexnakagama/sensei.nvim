# 0012: Practice mode

Date: 2026-12-21 · Status: accepted · Builds on [0002](0002-key-capture.md),
[0004](0004-stats.md), [0007](0007-adoption-tracking.md)

## Decision
- `:Sensei practice` (`require("sensei").practice()`) runs a round of 5 exercises in a scratch
  buffer in a new tab. There is one fixed exercise per tracked habit (18).
- Round order: unmastered habits, lowest score first, then habits without a score in table order,
  then mastered ones.
- An exercise is solved when its goal (text, or cursor for motions) is reached in Normal mode with
  at most `max_keys` typed keys that are not the habit's own keys. The second check is needed
  because `bdw`/`daw`, `bde`/`diw`, `bcw`/`ciw` and `Vd`/`dd` have equal key counts.
- Reaching the goal the slow way reloads the exercise and shows the answer. Extra keys before the
  goal never interrupt.
- Practice keys never reach stats, scores or hints: `capture.ignore(buf)` skips one buffer and
  resets the parser and rule states. Scores keep measuring real editing.
- Keys are counted by a separate `vim.on_key` namespace that lives only while the practice buffer
  does. Goals are checked from autocmds through `vim.schedule`, never inside `on_key`.
- Instructions are in the window-local `winbar`, so the buffer holds only exercise text. Loading an
  exercise drops undo history.
- Buffer-local Normal maps in our own buffer only: `q` quit, `<CR>` restart, `<Tab>` skip.
- No new config option: nothing runs unless the command is called. It works without `setup()`,
  while disabled and with `stats = false`. It reads saved scores and writes nothing.

## Departures from the plan
- None in behavior.

## Consequences
- The key limit, separate scores, 5 exercises and the new tab are defaults that were not explicitly
  confirmed.
- No random variants, and results are not saved.
- Autopairs or completion plugins can alter the Insert exercises; `<Tab>` is the way out.
- A user mapping counts as one key, so a mapped shortcut can pass.
- Goal detection was prototyped on Neovim 0.12.7 only; 0.10 is untested.

# 0015: Context-aware hints

Date: 2026-12-24 · Status: accepted · Builds on [0002](0002-key-capture.md),
[0007](0007-adoption-tracking.md), [0008](0008-jump-hints.md)

## Decision
- When a `j`/`k`/`h`/`l` run ends and one motion would have reached the same spot, the hint names it
  instead of the count: `try } instead of jjjjjjj`. Otherwise the text is unchanged. Jump-plugin
  text is still appended, and the `hint_id`, cooldown and stats are the same.
- New option `context = true` (off switch). Rules opt in with `context = true`; their
  `format(result, jump?, target?)` takes the keys to show.
- `capture` marks buffer, window, changedtick and cursor in a reused table when a run starts.
  `on_key` fires before a key acts, so at the run-ending key the cursor is still at the run's end.
  The same key may also start the next run, so the old mark is used before the new one is written.
  Runs that show no hint are marked too.
- The lookup (`lua/sensei/target.lua`) runs synchronously, because the run-ending command may edit
  the text. It is the `before` argument of `suggest.emit`, so it runs only for a hint that passed
  the cooldown and gap.
- The hint stays plain unless buffer, window and changedtick match the mark, and the distance in the
  key's direction equals the run length (lines for `j`/`k`, characters on one line for `h`/`l`).
  This covers closed folds, `gj` mappings, buffer edges and outside cursor moves. Lines over 10000
  bytes and lookup errors also give the plain hint.
- Candidates, first match wins:

  | Run | In order |
  |---|---|
  | `j` `k` | `gg`, `G`, `}`/`{` with a count up to 3 |
  | `h` `l` | `0`, `^`, `$`, `w`/`e` or `b`, `f{char}`/`F{char}`, then `w`/`e`/`b` with count 2 or 3 |

- Matches are exact: the line for vertical motions, the character for horizontal ones. Word classes
  come from `vim.fn.charclass`, so `iskeyword` is respected.
- A motion with a Normal mode mapping is skipped, since it may not do the built-in thing.
- Adoption: a shown target gives one credit, used up by the next use of that motion, counted or not
  (`progress.suggested`). A permanent link would let frequent `G` users master `j` without changing
  the habit. One command never credits the same score twice. Nothing is credited with
  `adaptive = false`.

## Differences from the plan
- `f` and `F` on a blank show `f<Space>` or `f<Tab>`. Other control characters and characters with
  composing marks are not suggested.
- `}` and `{` stop at empty lines and also at lines starting with a form feed.

## Consequences
- The key path now reads the cursor and changedtick at the start of each `j`/`k`/`h`/`l` run.
- The target replaces the count; the two are never shown together.
- Only `repeat_j` and `repeat_k` have adoption scores, so `h`/`l` targets earn no credit.
- A pending credit lasts for the session and is not saved.
- `%`, `H`/`M`/`L`, search and marks are not suggested, and `w`/`x`/`dd` runs and Insert and Visual
  mode are unchanged. `%` depends on matchit and quoting, `H`/`M`/`L` on scrolling and `scrolloff`.
- Nroff paragraph macros (`paragraphs`) are ignored.

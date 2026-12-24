Status: done 2026-12-24

# Context-aware hints
**Goal:** when a `j`/`k`/`h`/`l` run ends, name a motion that would have reached the same spot, e.g. `try } instead of jjjjjjj`. With no match, the hint is unchanged.
**ADR:** 0015 (task 6); builds on 0002, 0007, 0008.

## Decisions
- Mark the cursor when a run starts (`state.len == 1`). `on_key` fires before the key acts, so at the run-ending key the cursor is still at the run's end (checked on nvim 0.13).
- Compute the target synchronously, not in `vim.schedule`: the run-ending command may edit the text. It runs only for hints that pass the cooldown and gap, so at most once per `gap_ms`.
- Fall back to the plain hint unless buffer, window and changedtick match the mark and the distance equals the run length. This covers folds, `gj` maps, buffer edges and outside cursor moves.
- Vertical candidates, in order: `gg`/`G`, then `}`/`{` with count 1-3. Line match only.
- Horizontal, in order: `0`/`^`/`$`; `w`/`e` or `b`; `f{char}`/`F{char}` (first occurrence only); `{2,3}w`/`e`/`b`.
- Exact matches only. Word classes come from `vim.fn.charclass`, so `iskeyword` is respected.
- Skip a candidate if its motion has a Normal mode mapping; it may not do the built-in thing.
- Adoption: each shown target gives one credit, used up by the next use of that motion. A permanent link would let frequent `G` users "master" `j` without changing the habit.
- Same `hint_id`s, so stats and cooldowns are untouched. Jump-plugin text is still appended.
- New option `context = true` (off switch).

## Assumptions
- ⚠ The target replaces `7j` in the hint; they are not shown together.
- ⚠ `%` and `H`/`M`/`L` are left out of v1: `%` depends on matchit and quoting, `H`/`M`/`L` on scrolling and `scrolloff`.
- `}`/`{` stop at empty lines only; nroff macros (`paragraphs`) are ignored.
- Lines over 10000 bytes get the plain hint.
- Out of scope: `w`/`x`/`dd` runs, Insert and Visual mode, naming search or marks.

## Touches
- New: `lua/sensei/target.lua`, `tests/test_target.lua`
- Modify: `lua/sensei/{capture,config,progress,suggest}.lua`, `lua/sensei/rules/repeat_{jk,hl}.lua`, matching tests, `doc/sensei.txt`, README, architecture

## Risks
- Existing capture tests press `j` 9 times in a 10-line buffer, which now matches `G`. Add lines to that buffer; do not loosen the assertions.
- Multibyte text: compare in characters, but cursor columns are bytes.

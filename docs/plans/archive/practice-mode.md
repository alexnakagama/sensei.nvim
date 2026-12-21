Status: done 2026-12-21

# Practice mode
**Goal:** `:Sensei practice` runs a round of 5 short exercises on the user's weakest habits, in a scratch buffer.
**ADR:** 0012 (to write); builds on 0002, 0004, 0007.

## Decisions
- Solved = goal reached (text, or cursor for motions) in Normal mode, with `#keys <= max_keys` and typed keys ~= `slow`. The `slow` check is needed because `bdw`/`daw`, `bde`/`diw`, `bcw`/`ciw` and `Vd`/`dd` have equal key counts.
- Goal reached the slow way: reload the same exercise and show `answer`. Extra keys before the goal never interrupt.
- Practice keys never reach stats, scores or hints: `capture` ignores one buffer number. Scores keep measuring real editing.
- Round order: scored and unmastered (lowest first), then unscored in table order, then mastered. Always 5.
- Keys are counted by a separate `vim.on_key` namespace that lives only while the practice buffer does; goals are checked from autocmds via `vim.schedule`, never in `on_key`.
- UI: new tab (`tab split`), instructions in the window-local `winbar`, so the buffer holds only exercise text and `G`/`dd` cannot hit a header.
- Buffer-local Normal maps in our own scratch buffer only: `q` quit, `<CR>` restart, `<Tab>` skip. Same precedent as `q` in the stats view.
- No new config option: nothing runs unless the command is called.

## Assumptions
- ⚠ The user has not explicitly confirmed the defaults: key limit, separate scores, 5 exercises, new tab.
- One fixed exercise per tracked habit (18); no random variants, and results are not saved.
- Works before `setup()`, while disabled, and with `stats = false` (reads any existing scores, writes nothing).

## Touches
- New: `lua/sensei/exercises.lua`, `lua/sensei/practice.lua`, `tests/test_exercises.lua`, `tests/test_practice.lua`
- Modify: `lua/sensei/{capture,progress,stats,init}.lua`, `plugin/sensei.lua`, `tests/test_{capture,progress}.lua`, README, architecture

## Risks
- Autopairs or completion plugins can alter Insert exercises (`seq_$a`, `seq_^i`, `seq_xi`, `seq_c$`, `seq_bcw`, `repeat_i_<BS>`); `<Tab>` is the way out.
- A user mapping counts as one key per `on_key` call, so a mapped shortcut can pass. Accepted.
- Detection was prototyped on Neovim 0.12.7 only: all 18 answers and slow forms reached their goal. 0.10 is untested.

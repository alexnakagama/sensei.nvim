Status: done 2026-12-21

# Command parser and `repeat_cmd` rule
**Goal:** Turn typed keys into whole commands (`3dw`, `fx`, `diw`) so rules can see operators, then add hints for repeated `dd`, `dw`, `x`, `w`, `fx`.
**ADRs:** builds on `docs/decisions/0002`, `0003`, `0005`; new one is 0006 (task 7).
## Decisions
- New pure `lua/sensei/parser.lua` between capture and rules; `rule.feed` takes a command instead of a key.
- The parser reuses one mutable command table (no per-key allocation). Rules copy the fields they need, never keep the table.
- `cmd.id` leaves out register, count and argument (`"a3dfx` -> `df`), so typed characters never reach stats or hint ids.
- Operator state follows Neovim's mode: mode `n` while an operator is pending means it was cancelled, so drop it.
- A multi-key `typed` string (`gcc`, `<leader>w`) is a mapping: one opaque command.
- `repeat_cmd` reuses the `repeat.lua` factory and the global `threshold` (4); no new option except `rules.repeat_cmd = true`.
- Operators hinted: `d`, `>`, `<`. Not `y`/`=` (`.` or repeating doesn't help) or `c` (enters Insert).
## Probed on 0.12.7 (`typed`:mode)
- `dfx` = `d:n f:no x:no`; `gUiw` = `g:n U:n i:no w:no`; `g~~` = `g:n ~:n ~:no`; `dvj` = `d:n v:no j:nov`
- `fx` = `f:n x:n`; `rx` = `r:n x:R`; `d/x` = `d:n /:no x:c`; `i_<C-o>dw` = `d:niI w:no`; `gcc` = `gcc:n`
## Assumptions
- ⚠ Stats switch from keys to commands (`dw`, not `d`). File stays version 1, so old key counts mix in until `:Sensei reset`.
- ⚠ `wwww` hints at the same threshold as `jjjj`. If that is noisy, raise it for `w`/`b` later.
- Out of scope: `d$` -> `D`, `bdw` -> `diw`, cursor-aware hints, Insert-mode `<C-o>` commands, `d/x`.
## Touches
- new: `lua/sensei/parser.lua`, `lua/sensei/rules/repeat_cmd.lua`, `tests/test_parser.lua`, `tests/test_repeat_cmd.lua`
- modify: `lua/sensei/{capture,config,stats}.lua`, `lua/sensei/rules/{init,repeat,sequences}.lua`, matching tests, docs
## Risks
- Modes were not probed on 0.10; if one differs, the parser must drop the command, not misread it.
- Plugins that read keys with `getchar()` (flash, surround) still look like Normal-mode commands, as they do today.

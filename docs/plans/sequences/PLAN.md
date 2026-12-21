# Sequence rule
**Goal:** Hint when the user habitually types a two-key combo that has a one-key equivalent:
`$a`→`A`, `^i`→`I`, `xi`→`s`, `hx`→`X`.   **ADR:** builds on `docs/decisions/0003-rule-registry.md`
## Decisions
- One rule, id `sequences`, on by default, toggled with `rules = { sequences = false }`.
- Hint on every 3rd use of the same pair, then restart that pair's tally — one use is not a habit. Constant `MIN_USES = 3`, no new option.
- Tallies survive `reset()`; only `new_state()` clears them — three of the four pairs enter Insert mode, where capture calls `reset()` on every key.
- Rules own their cooldown/stats id via `hint_id(result)`, replacing the hardcoded `"repeat_" ..` in capture. `repeat_*` ids stay unchanged so saved stats still match.
- Sequence ids are per pair (`seq_$a`), so each pair has its own cooldown.
- The key after an argument-taking key is skipped: Neovim reports mode `n` for the `x` in `fxi`, `"xi` and `mxi` (probed on 0.12.7), so capture's mode check does not filter it.
- A pair is ignored if its first key had a count (`3$a` is not `3A`) or was repeated (`hhhx` is navigation).
- No per-key allocation: nested table lookup `PAIRS[prev][key]`, returning a prebuilt result.
## Assumptions
- Tallies are per session and not persisted.
- The two keys must be within `idle_ms` of each other.
- ⚠ `xi` is not the same as `s` on the last character of a line; the hint is still useful, so it is not special-cased.
## Touches
- `lua/sensei/rules/sequences.lua`, `tests/test_sequences.lua` (new)
- `lua/sensei/rules/repeat.lua`, `lua/sensei/rules/init.lua`, `lua/sensei/capture.lua`, `lua/sensei/config.lua` (modify)
- `tests/test_repeat_hl.lua`, `tests/test_config.lua`, `tests/test_capture.lua` (modify)
## Risks
- The mode probe ran only on 0.12.7, not on the minimum supported 0.10; the pure tests cover the skip logic either way.
- Out of scope: operator combos (`d$`, repeated `dd`), and the same argument-key flaw in `repeat.lua` (the `j` in `fj` counts towards a run).

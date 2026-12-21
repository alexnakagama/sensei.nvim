# 0005: Sequence rule

Date: 2026-12-21 · Status: accepted · Builds on [0003](0003-rule-registry.md)

## Decision
- One rule, id `sequences` (`rules/sequences.lua`), last in the registry and on by default.
  `rules = { sequences = false }` turns it off.
- Pairs: `$a`→`A`, `^i`→`I`, `xi`→`s`, `hx`→`X`. Hint text: `try A instead of $a`.
- A hint fires on every 3rd use of the same pair (`MIN_USES = 3`, not an option), then that
  pair's tally restarts. The two keys must be within `idle_ms` of each other.
- Tallies are per session, not persisted, and survive `reset()`: three pairs enter Insert mode,
  where capture resets rule state on every key.
- The rule contract gains `hint_id(result)`, the cooldown and stats id, replacing the
  `"repeat_" ..` prefix hardcoded in capture. Repeat ids are unchanged, so saved stats still
  match. Sequence ids are per pair (`seq_$a`), so each pair has its own cooldown.
- A pair is ignored if its first key had a count (`3$a`) or was repeated (`hhhx`).
- The key after `f F t T r " m ' ` @ q g z Z [ ]` or `<C-w>` is skipped: Neovim reports mode `n`
  for the `x` in `fxi`, so capture's mode check does not filter it.
- No per-key allocation: pairs are a nested table lookup returning prebuilt results.

## Rejected
- Hinting on the first use: one use is not a habit.

## Departures from the plan
- None in behavior. The `sensei.Rule` annotations in `rules/repeat.lua` now type state and
  result as `table`, since rules no longer all share the repeat types.

## Consequences
- `xi` differs from `s` on the last character of a line; the hint is shown anyway.
- The `q` that stops a macro recording also skips the following key, so a pair starting
  there is missed.
- The mode probe for argument keys ran only on 0.12.7, not on 0.10.
- Not covered: operator combos (`d$`, repeated `dd`). `repeat.lua` still counts argument keys
  (the `j` in `fj` counts towards a run).

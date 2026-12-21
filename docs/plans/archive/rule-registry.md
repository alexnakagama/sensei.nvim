Status: done 2026-12-21

# Rule registry + repeat_hl rule
**Goal:** capture feeds every typed key to all enabled rules (not just `repeat_jk`); a new rule hints on `llllll` ("try w/e or f{char}") and `hhhhh` ("try b or F{char}").
**ADR:** `docs/decisions/0002-key-capture.md` (capture shape, Normal-only, pure `feed`, cooldown per rule)

## Decisions
- Rule contract: `{ id, new_state(), reset(state), feed(state, key, now_ms, opts), format(result) }`; each rule builds its own hint text, so `capture.lua` stops formatting messages.
- Run logic moves from `rules/repeat_jk.lua` into a factory `rules/repeat.lua`; `repeat_jk` and `repeat_hl` are thin wrappers. Rejected: copying the logic (count/idle edge cases would drift).
- `rules/init.lua` returns a static ordered array of rules; capture keeps a parallel array of states built in `attach()`.
- Non-Normal mode resets states in place via `reset(state)`, removing today's per-key allocation in Insert mode (`capture.lua:23-25`).
- Config `rules = { repeat_jk = true, repeat_hl = true }`: booleans only; unknown name or bad value → one WARN, fall back to defaults. Capture skips disabled rules.
- Cooldown ids stay per key (`repeat_j`, `repeat_l`, …); `suggest.emit` is unchanged.
- Fix in the factory: `0` is a count digit only after another digit (alone it's a motion).

## Assumptions
- ⚠ `repeat_hl` shares `threshold` (4) with j/k; `llll` inside a word may be noisy. Per-rule thresholds can come later.
- Registry is static: users can toggle built-in rules, not register their own.
- Out of scope: hint when a run ends by idling with no next key; stats; flash.

## Touches
- `lua/sensei/rules/repeat.lua`, `lua/sensei/rules/repeat_hl.lua`, `lua/sensei/rules/init.lua` (new)
- `lua/sensei/rules/repeat_jk.lua`, `lua/sensei/capture.lua`, `lua/sensei/config.lua` (modify)
- `tests/test_repeat_hl.lua` (new); `tests/test_repeat_jk.lua`, `tests/test_config.lua`, `tests/test_capture.lua` (extend)

## Risks
- Key repeat on `l` looks like a typed run (same limitation as ADR 0002).
- `tests/test_capture.lua:19` buffer has 1-char lines; `l`-run tests need a long line or `l` won't move (the hint still fires, since detection uses typed keys, but keep the test realistic).

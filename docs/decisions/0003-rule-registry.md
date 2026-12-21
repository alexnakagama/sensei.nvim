# 0003: Rule registry and the repeat_hl rule

Date: 2026-12-21 · Status: accepted · Builds on [0002](0002-key-capture.md)

## Decision
- Rule contract: `{ id, new_state(), reset(state), feed(state, key, now_ms, opts), format(result) }`.
  Each rule builds its own hint text; `capture.lua` no longer formats messages.
- The run logic lives in a factory, `rules/repeat.lua` (`repeat.new(id, keys, format)`).
  `repeat_jk` and `repeat_hl` are thin wrappers over it.
- `rules/init.lua` returns a static ordered array `{ repeat_jk, repeat_hl }`. `capture.attach()`
  builds a parallel array of states and feeds every typed key to each enabled rule.
- Outside Normal mode, capture calls `rule.reset(state)` in place, so Insert mode no longer
  allocates a table per key.
- New `repeat_hl` rule, keys `l` and `h`: `try w/e or f{char} instead of llllll`,
  `try b or F{char} instead of hhhhh`. It shares `threshold` (4) with `repeat_jk`.
- Config `rules = { repeat_jk = true, repeat_hl = true }`. Values must be booleans and names must
  be in the registry; otherwise one WARN and the defaults. Capture skips rules set to `false`.
- Cooldown ids stay per key (`repeat_j`, `repeat_l`, ...); `suggest.emit` is unchanged.
- Fix: `0` is a count digit only after another digit. Alone it is a motion, so `0jjjjl` is a run
  of 4 and `10j` is not.

## Rejected
- Copying the run logic into each rule: count and idle edge cases would drift.
- User-registered rules: the registry is static, so users can only toggle built-in rules.

## Departures from the plan
- The `sensei.Rule` and `sensei.RepeatState` types are annotated in `rules/repeat.lua`,
  and the state has an extra `digits` field to track "previous key was a count digit".
- `selene.toml` used an invalid `include` key; changed to `exclude = ["deps/*"]`.

## Consequences
- `llll` inside a word may trigger `repeat_hl` hints; per-rule thresholds can come later.
- Key repeat on `l` still looks like a typed run (same limitation as 0002).
- A run that ends by idling with no next key is still not reported.

Status: done 2026-12-21

# Sequence rule
**Goal:** hint when the user habitually types a two-key combo with a one-key equivalent:
`$a`→`A`, `^i`→`I`, `xi`→`s`, `hx`→`X`.
**ADR:** `docs/decisions/0005-sequence-rule.md` (decisions, departures, limits)

## Shipped
- `rules/sequences.lua`, on by default; hint on every 3rd use of a pair.
- `hint_id(result)` added to the rule contract; capture no longer builds repeat ids.
- Tests: `tests/test_sequences.lua`, plus cases in `test_capture`, `test_config`, `test_repeat_hl`.

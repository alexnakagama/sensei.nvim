Status: done 2026-12-21

# Operator shortcuts
**Goal:** hint when an operator command has a shorter or better equivalent (`d$` → `D`, `bdw` → `daw`).
**ADR:** extends [0005](../../decisions/0005-sequence-rule.md), closes a gap listed in [0006](../../decisions/0006-command-parser.md)
## Decisions
- Extend the `sequences` rule, no new rule id — same tally, hint and toggle; config stays unchanged.
- Single commands: `d$`→`D`, `c$`→`C`, `y$`→`Y`. The parser already emits each as one command id.
- Pairs: `bdw`→`daw`, `bde`→`diw`, `bcw`→`ciw`. Checked on 0.12.7: `bdw` also deletes the space, so it is not `diw`.
- `b…` hints end in `(inside a word)` — from the start of a word, `b` goes to the previous word and the result differs.
- All six get adoption scores. Every `better` must stay unique, since `BY_BETTER` maps one command to one hint id.
- Left out: `dh`→`X`, `cl`→`s`, `bce`→`ciw`, because their better command is already taken.
## Assumptions
- Same `MIN_USES = 3` and `sequences = false` switch as the existing pairs.
- ⚠ `Y` means `y$` (Neovim's default mapping); a user who restored `Y` = `yy` gets a wrong hint.
- ⚠ Hints don't look at the cursor (ADR 0006), so `bdw` typed from the start of a word still counts.
## Touches
- `lua/sensei/rules/sequences.lua`, `lua/sensei/progress.lua` (modify)
- `tests/test_sequences.lua`, `tests/test_progress.lua`, `tests/test_capture.lua` (modify)
- `README.md`, `docs/architecture.md` (modify), `docs/decisions/0009-operator-shortcuts.md` (new)
## Risks
- `d$d$d$d$` can trigger both this hint and `repeat_cmd`'s "then ." hint; `gap_ms` normally shows only the first.

Status: done 2026-12-21

# Adoption tracking
**Goal:** Notice when the user adopts a suggested command, show that hint less and then not at all, bring it back if the habit returns, and show progress in `:Sensei stats`.
**ADRs:** builds on `docs/decisions/0004`, `0005`, `0006`; new one is 0007 (task 6).
## Decisions
- One score per hint id, 0..1, a moving average: `s = s + 0.2 * (x - s)`, `x` = 1 for the better command (hit), 0 for the old habit (miss). It favours recent use, so relapses show; lifetime ratios react too slowly.
- A score starts at 0 on the first miss. Hits without a score are ignored, so habits the user never had are not tracked.
- Tiers: below 0.5 normal cooldown; 0.5 to 0.8 cooldown x6; 0.8 and up silent. From 0 that is 4 hits to slow down, 8 to retire.
- The tier uses the score from before the miss, so one slip after mastery is forgiven.
- Misses count every rule result, including those the cooldown hides.
- Tracked pairs live in one table in new `lua/sensei/progress.lua`; the rule contract is unchanged.
- Tracked: counted `j`, `k`, `x`, `dd`; `A` for `$a`, `I` for `^i`, `s` for `xi`, `X` for `hx`. Other hints have no clear success signal and keep the plain cooldown.
- A sequence result stands for 3 uses, so it counts as 3 misses.
- Scores go in the stats file as optional field `scores`; version stays 1, so existing data survives.
- New options: `adaptive = true`, and `gap_ms = 5000`, the minimum time between any two hints. A hint dropped by the gap does not start its own cooldown.
- `stats = false` also turns adaptation off, keeping ADR 0004's "nothing is recorded".
## Assumptions
- ⚠ The rate 0.2, the tiers and `gap_ms = 5000` are guesses; tune after real use.
- ⚠ Any counted use is a hit, even `2j`.
- Out of scope: tracking `h`/`l`, `w`/`b`, `dw`, `fx` hints; new rules; idle-ended runs; flash.
## Touches
- new: `lua/sensei/progress.lua`, `tests/test_progress.lua`, `docs/decisions/0007-adoption-tracking.md`
- modify: `lua/sensei/{stats,config,suggest,capture}.lua`, `lua/sensei/rules/sequences.lua`, matching tests, `docs/architecture.md`
## Risks
- Scores can't be summed like counts: with two instances, the last flush wins for ids both changed.
- If the user maps `s` (flash, surround), typing it still counts as a hit for `xi`.

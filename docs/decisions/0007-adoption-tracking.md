# 0007: Adoption tracking

Date: 2026-12-21 · Status: accepted · Builds on [0004](0004-stats.md),
[0005](0005-sequence-rule.md), [0006](0006-command-parser.md)

## Decision
- Sensei keeps one score (0 to 1) per tracked hint id, a moving average
  `s = s + 0.2 * (x - s)`: `x` is 1 for the better command (hit), 0 for the old habit (miss).
  It favours recent use, so a relapse shows; lifetime ratios react too slowly.
- The tracked pairs live in one table in `lua/sensei/progress.lua`; the rule contract is unchanged.

  | Hint id | Hit |
  |---|---|
  | `repeat_j`, `repeat_k`, `repeat_x`, `repeat_dd` | counted `j`, `k`, `x`, `dd` |
  | `seq_$a`, `seq_^i`, `seq_xi`, `seq_hx` | `A`, `I`, `s`, `X`, without a count |

  Other hints have no clear success signal and keep the plain cooldown.
- A score starts at 0 on the first miss. Hits without a score are ignored, so habits the user
  never had are not tracked.
- A miss is every rule result, including those a cooldown hides. A sequence result stands for
  3 uses, so it counts as 3 misses.
- The score from before the miss picks the tier, so one slip after mastery is forgiven:

  | Score | Hint | Hits needed from 0 |
  |---|---|---|
  | below 0.5 | normal cooldown | |
  | 0.5 to 0.8 | cooldown x6 | 4 |
  | 0.8 and up | silent | 8 |

- New option `adaptive = true`. `stats = false` also turns adaptation off, keeping 0004's
  "nothing is recorded".
- New option `gap_ms = 5000`: the minimum time between any two hints, of any rule. A hint dropped
  by the gap does not start its own cooldown.
- Scores are stored in the stats file as `scores`. The version stays 1 and a file without the
  field loads as empty. Flush overwrites the ids changed in this session instead of summing them.
- `:Sensei stats` adds a `Progress` section, lowest score first, with `mastered` marked, and
  `Work on next:` for the unmastered habit hinted most often.

## Consequences
- The rate 0.2, the tiers and `gap_ms = 5000` are guesses; tune after real use.
- Any counted use is a hit, even `2j`.
- With two instances, the last flush wins for a score both changed.
- A user who maps `s` (flash, surround) still gets a hit for `xi` when typing it.
- With `cooldown_ms = 0` the slowed tier has no effect; only mastery silences a hint.
- With `adaptive = false`, stored scores are kept but not updated, mastered hints speak again,
  and the stats view still shows the old progress.
- `h`/`l`, `w`/`b`, `dw` and `fx` hints are not tracked.
- `:Sensei reset` also clears the scores.

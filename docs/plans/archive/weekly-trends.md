Status: done 2026-12-24
# Weekly trends
**Goal:** `:Sensei stats` compares this week with the last active one, so the user can see habits change.
**ADR:** 0016 (written in task 4); builds on 0004 (stats) and 0006 (command ids).

## Decisions
- Buckets are filled in `stats.flush()` from the session delta. No new work in the `on_key` path.
- New optional file field `weeks = { ["YYYY-MM-DD"] = { keys, counted, hints } }`, keyed by the local Monday. `version` stays 1: a missing field loads as `{}`, and older sensei versions write it back untouched.
- Build the Monday date with `os.date("*t")` and `os.time` at noon, not `%G-%V` (not portable to Windows; noon avoids DST shifts).
- Keep the newest 8 buckets, pruned on flush.
- Compare rates, not totals, because the current week is partial.
- Compare with the newest earlier bucket that has enough data, so a week off does not empty the view. The heading names its date.
- Both weeks need 100 commands; otherwise the section is left out.
- "New" commands come from all-time counts: `keys[id] - week.keys[id] == 0`, with 3 uses or more this week. This works from the first week.
- Date and trend logic goes in a new pure `trends.lua` that does not require `stats`.

## Output (after "Count usage")
```
This week vs week of 2026-12-14
  j with a count  12% -> 31%
  hints per 1000 commands  18 -> 9
  new commands  ci"  }
```
- `j`, `k`, `h`, `l` rows need 20 uses in both weeks. At most 5 new commands, most used first. Rows without data are left out.

## Assumptions
- ⚠ The limits 100, 20, 3, 5 and 8 are untuned constants in code.
- ⚠ Weeks start on Monday, local time; not configurable.
- No new option or subcommand: `stats = false` already stops recording.
- Out of scope: charts, trends for scores, using recent counts in `:Sensei learn`.

## Touches
- New: `lua/sensei/trends.lua`, `tests/test_trends.lua`, `docs/decisions/0016-weekly-trends.md`
- Modify: `lua/sensei/stats.lua`, `tests/test_stats.lua`, `doc/sensei.txt`, `README.md`, `docs/architecture.md`

## Risks
- Hints per 1000 also falls because adaptive cooldowns hide hints, and changes with config. Hints include Insert and Visual mode; commands are Normal mode only. Document it as a rough signal.
- A comparison needs data in two calendar weeks, so users see only the old view at first.

# 0016: Weekly trends

Date: 2026-12-24 · Status: accepted

## Decision
- `:Sensei stats` compares this week with an earlier one: how often `j`, `k`, `h` and `l` had a
  count, hints per 1000 commands and commands used for the first time.
- Weekly buckets are filled in `stats.flush()` from the session delta. No new work in the
  `on_key` path, option or subcommand; `stats = false` already stops recording.
- New optional file field `weeks = { ["YYYY-MM-DD"] = { keys, counted, hints } }`, keyed by the
  local Monday. `version` stays 1: a missing field loads as `{}`, and older sensei versions write
  it back untouched. Malformed buckets are dropped on load.
- The Monday date is built with `os.date("*t")` and `os.time` at noon, not `%G-%V` (not portable to
  Windows; noon avoids DST shifts).
- The newest 8 buckets are kept, pruned on flush.
- Rates are compared, not totals, because the current week is partial.
- The comparison is with the newest earlier bucket that has enough data, so a week off does not
  empty the section. The heading names its date.
- Both weeks need 100 commands. A `j`, `k`, `h` or `l` row needs 20 uses in both.
- "New" commands come from all-time counts (none before this week) with 3 uses or more, at most 5,
  most used first. This works from the first week of buckets.
- The date and trend logic is in a pure `lua/sensei/trends.lua` that does not require `stats`.

## Consequences
- The limits 100, 20, 3, 5 and 8 are untuned constants.
- Weeks start on Monday, local time; not configurable.
- A comparison needs data in two calendar weeks, so new users see only the old view at first.
- Counts go to the week in which they are flushed, so a few typed just before Monday midnight can
  land in the new week.
- Hints per 1000 is a rough signal: adaptive cooldowns hide hints, config changes affect it, and
  hints include Insert and Visual mode while commands are Normal mode only.
- There are no charts, score trends or use of recent counts in `:Sensei learn`.

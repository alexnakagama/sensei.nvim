# 0014: Discovery

Date: 2026-12-24 · Status: accepted

## Decision
- `:Sensei learn` (`require("sensei").learn()`) shows one Normal mode command the user hardly ever
  uses, with what it does, the related commands that led to it and how often it has been used.
- It is shown only on request, plus a "New to you" line in `:Sensei stats`. No notifications.
- It reads the existing all-time `keys` counts (ADR 0004, ids from ADR 0006): no stats format
  change, new option or work in the `on_key` path.
- The catalog is fixed in `lua/sensei/learn.lua`. A lesson qualifies when its related commands total
  20 uses or more and its own commands total fewer than 5.
- A started lesson (1-4 uses) comes first, then catalog order, so no current lesson is saved.
- Under 300 recorded commands it reports too little data instead of guessing.
- The scratch split is now `lua/sensei/view.lua`, shared by the stats and lesson views.

## Consequences
- The limits 20, 5 and 300 are untuned constants.
- A lesson cannot be dismissed; it stays until used 5 times.
- Someone who does the same thing through a plugin or custom mapping can be told it is new to them.
- A command used 5 times long ago counts as learned.
- Only Normal mode commands are suggested; Insert and Visual keys are not in the counts.
- With `stats = false`, lessons still come from the counts already saved.
- There are no practice exercises for lessons, weekly trends or user-defined lessons.

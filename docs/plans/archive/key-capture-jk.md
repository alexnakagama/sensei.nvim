Status: done 2026-12-21

# Key capture + repeated j/k detection
**Goal:** after `setup()`, typing `jjjjj` (or `kkkkk`) in Normal mode shows one hint: `[sensei] try 5j instead of jjjjj`.
**ADR:** `docs/decisions/0001-test-and-lint-tooling.md` (mini.test, stylua + selene, Neovim 0.10+)

## Decisions
- Capture with `vim.on_key(fn, ns)` using only its `typed` arg (0.10+); keys produced by mappings are ignored.
- Analyze only when `nvim_get_mode().mode == "n"`; this skips operator-pending (`dj`), visual, insert and cmdline.
- Detection is pure (`repeat_jk.feed(state, key, now_ms)`), with no Neovim calls, so it's easy to test.
- A count digit, any other key or a mode change resets the run; a `j` with a count (`5j`) never counts.
- The run ends on a different key or after `idle_ms` (checked by timestamp, no timer); the hint reports the final length.
- Delivery: `vim.schedule` → `vim.notify`, one cooldown per rule; nothing heavy runs inside the key handler.
- Rejected: catching keys with `CursorMoved` diffs, which can't tell `jjjjj` from `5j`.

## Assumptions
- Defaults: `enabled = true`, `threshold = 4`, `idle_ms = 1000`, `cooldown_ms = 10000`.
- ⚠ The hint fires when the run ends, not when the threshold is hit; a run still going when you stop typing is reported on the next key.
- Only `j`/`k` for now; later rules (`h`/`l`/`w`, `x` spam) reuse the same `feed` shape.
- Out of scope: stats, saving to disk, flash suggestion.

## Touches
- `lua/sensei/config.lua`, `lua/sensei/rules/repeat_jk.lua`, `lua/sensei/suggest.lua`,
  `lua/sensei/capture.lua`, `lua/sensei/init.lua`, `plugin/sensei.lua` (all new)
- `tests/test_config.lua`, `tests/test_repeat_jk.lua`, `tests/test_suggest.lua`, `tests/test_capture.lua` (new)

## Risks
- `typed` may be empty for replayed macros or `feedkeys`, which can hide runs; in child tests, check that `type_keys` fills `typed`.
- Keys that arrive together (a paste, key repeat over SSH) look like typed runs; `idle_ms` can't tell them apart.
- If `j` is remapped to `gj`, `typed` is still `j`, so the hint is right, but this needs a test.
- stylua/selene are not installed yet, so `make lint` (and `make verify`) fail until they are.

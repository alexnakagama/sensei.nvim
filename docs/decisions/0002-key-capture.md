# 0002: Key capture and repeated j/k detection

Date: 2026-12-21 · Status: accepted

## Decision
- Capture with `vim.on_key(fn, ns)` using only the `typed` argument. Keys from mappings, macros
  or `feedkeys` have an empty `typed` and are ignored.
- Analyze only in Normal mode (`nvim_get_mode().mode == "n"`). Any other mode resets the run,
  so `dj`, visual `jjjjj` and insert-mode `j` never count.
- Detection is pure: `rules/repeat_jk.feed(state, key, now_ms, opts)` makes no Neovim calls.
  A count digit, another key or an idle gap (`idle_ms`, checked by timestamp, no timer) resets the run.
- The hint fires when the run ends (on the next key), reporting the final length:
  `[sensei] try 5j instead of jjjjj`.
- Delivery goes through `suggest.emit(rule_id, msg)`: `vim.schedule` then `vim.notify`,
  with one cooldown per rule. Nothing heavy runs inside the key handler.
- The handler is wrapped in `pcall`; after 3 errors it detaches (scheduled) and warns once.
- Config defaults: `enabled = true`, `threshold = 4`, `idle_ms = 1000`, `cooldown_ms = 10000`.
  An invalid config gives one WARN and falls back to defaults.
- Public API: `setup(opts)`, `enable()`, `disable()`, and `:Sensei enable|disable`.

## Rejected
- Diffing `CursorMoved`: it can't tell `jjjjj` from `5j`.

## Departures from the plan
- No `detect.lua`: each rule's `feed` is the detector, so `capture.lua` calls rules directly.
- `config.validate` uses a version guard (`vim.validate` signature changed in 0.11).

## Consequences
- A run still going when the user stops typing is only reported on the next key.
- Pasted or key-repeated input looks like a typed run; `idle_ms` can't separate them.
- Later rules (`h`/`l`/`w`, `x` spam) reuse the `feed` shape. Stats, persistence and flash
  suggestions are not built yet.

# Architecture

> Status: **partly built**. Key capture, a rule registry, repeated `j`/`k` and `h`/`l` detection, hints and usage stats work (see ADRs 0002, 0003, 0004). Other rules are still planned (TODO(verify)).

## Pipeline

```
keypress ──vim.on_key──▶ capture ──▶ detect ──▶ suggest ──▶ notify / UI
                            │                       
                            └──────────▶ stats (persisted)
```

| Module | Responsibility |
|---|---|
| `lua/sensei/init.lua` | `setup(opts)`, enable/disable, public API |
| `lua/sensei/config.lua` | defaults, merging and validating user options |
| `lua/sensei/capture.lua` | `vim.on_key` handler (built); feeds typed keys to rules in Normal mode |
| `lua/sensei/rules/` | `init.lua` is the static rule registry; `repeat.lua` is the run-detection factory; `repeat_jk` and `repeat_hl` are built, others planned. Each rule has a pure `feed(state, key, now_ms, opts)` and its own `format` |
| `lua/sensei/suggest.lua` | per-rule cooldown, then `vim.notify` (built) |
| `lua/sensei/stats.lua` | usage counts per typed key and shown hint, persisted to `stdpath("data")/sensei/stats.json`; renders the stats view (built) |
| `plugin/sensei.lua` | `:Sensei` user command (enable, disable, stats, reset) |

## Key decisions to confirm (TODO(verify))
- Decided in ADR 0002: capture via `vim.on_key` typed keys only; Normal mode only; detection on each key with a cheap pure check.
- Decided in ADR 0004: persistence is JSON via `vim.json`, merged on write, flushed on `VimLeavePre` and every 60 s if dirty.
- How "flash"-style suggestions are made: only if such a plugin is detected (`pcall(require, "flash")`).

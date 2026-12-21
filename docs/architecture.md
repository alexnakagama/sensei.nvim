# Architecture

> Status: **partly built**. Key capture, a rule registry, repeated `j`/`k` and `h`/`l` detection and hints work (see ADRs 0002, 0003). Stats and other rules are still planned (TODO(verify)).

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
| `lua/sensei/stats.lua` | usage counts per motion/command, persisted under `stdpath("data")/sensei/` |
| `plugin/sensei.lua` | `:Sensei` user command (enable, disable built; stats, reset planned) |

## Key decisions to confirm (TODO(verify))
- Decided in ADR 0002: capture via `vim.on_key` typed keys only; Normal mode only; detection on each key with a cheap pure check.
- Persistence format: JSON via `vim.json`, written on `VimLeavePre` and debounced.
- How "flash"-style suggestions are made: only if such a plugin is detected (`pcall(require, "flash")`).

# Architecture

> Status: **planned**. No code exists yet. Everything here is TODO(verify) until implemented.

## Pipeline

```
keypress ──vim.on_key──▶ capture ──▶ detect ──▶ suggest ──▶ notify / UI
                            │                       
                            └──────────▶ stats (persisted)
```

| Module (planned) | Responsibility |
|---|---|
| `lua/sensei/init.lua` | `setup(opts)`, enable/disable, public API |
| `lua/sensei/config.lua` | defaults, merging and validating user options |
| `lua/sensei/capture.lua` | `vim.on_key` handler; records keys + current mode into a small ring buffer |
| `lua/sensei/detect.lua` | pattern rules over the buffer (e.g. repeated `j`/`k`, `x` spam, `dd` repeated) |
| `lua/sensei/rules/` | one file per rule: match function + suggestion text |
| `lua/sensei/suggest.lua` | rate-limiting / dedup, then delivers via `vim.notify` (or a float) |
| `lua/sensei/stats.lua` | usage counts per motion/command, persisted under `stdpath("data")/sensei/` |
| `plugin/sensei.lua` | `:Sensei` user command (enable, disable, stats, reset) |

## Key decisions to confirm (TODO(verify))
- Capture source: `vim.on_key` (sees typed keys, before mappings) vs. also tracking mapped/expanded keys.
- Mode awareness: only analyze normal/visual/operator-pending; ignore insert and cmdline.
- Detection timing: on each key with a cheap check, or batched on `CursorHold`.
- Persistence format: JSON via `vim.json`, written on `VimLeavePre` and debounced.
- How "flash"-style suggestions are made: only if such a plugin is detected (`pcall(require, "flash")`).

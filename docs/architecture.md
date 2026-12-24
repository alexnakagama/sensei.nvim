# Architecture

> Status: **partly built**. Key capture, a rule registry, a command parser, repeated `j`/`k`, `h`/`l` and command detection, two-key sequences, hints, usage stats, adoption tracking, jump-plugin hints, context-aware hints, practice mode, discovery, weekly trends, why and mute, and the health check work (see ADRs 0002, 0003, 0004, 0005, 0006, 0007, 0008, 0009, [0010](decisions/0010-insert-habits.md), [0012](decisions/0012-practice-mode.md), [0013](decisions/0013-release-readiness.md), [0014](decisions/0014-discovery.md), [0015](decisions/0015-context-hints.md), [0016](decisions/0016-weekly-trends.md), [0017](decisions/0017-why-and-mute.md)). Other rules are still planned (TODO(verify)).

## Pipeline

```
keypress ──vim.on_key──▶ capture ──▶ parser ──▶ rules ──▶ suggest ──▶ notify / UI
                                        │         ▲
                                        │         │ cooldown scale
                                        ├──────▶ progress
                                        │         │ scores
                                        └──────▶ stats (persisted)
```

| Module | Responsibility |
|---|---|
| `lua/sensei/init.lua` | `setup(opts)`, enable/disable, public API |
| `lua/sensei/config.lua` | defaults, merging and validating user options |
| `lua/sensei/capture.lua` | `vim.on_key` handler (built); feeds typed keys to the parser in Normal and operator-pending mode, and whole commands to rules and stats; in Insert mode feeds `insert.lua` commands to rules with `insert = true` only, never to stats counts; in Visual mode feeds `visual.lua` and passes a matched command to rules with `visual = true` only, also never to stats counts; marks where a run starts for rules with `context = true` |
| `lua/sensei/parser.lua` | pure parser: typed keys to commands `{ id, arg, counted }` (built) |
| `lua/sensei/insert.lua` | pure classifier: one typed Insert-mode key to a prebuilt command (`i_<BS>`, arrows and so on); every other key is one shared `OTHER`, so typed text stays inside (built) |
| `lua/sensei/visual.lua` | pure tracker of one quick `v`/`V` selection: typed keys to a command `{ id, keys, better }` when an operator has a direct Normal form (built) |
| `lua/sensei/rules/` | `init.lua` is the static rule registry; `repeat.lua` is the run-detection factory; `repeat_jk`, `repeat_hl`, `repeat_cmd` (`dd`, `dw`, `x`, `w`, `fx`) and `sequences` (key pairs and single commands: `$a` → `A`, `d$` → `D` and similar) and `repeat_insert` (`<BS>`, `<Del>` and arrows in Insert mode) and `visual_ops` (`viwd` → `diw`, `Vd` → `dd`, `Vjjd` → `d2j`) are built, others planned. Each rule has a pure `feed(state, cmd, now_ms, opts)`, its own `format` and a `hint_id` |
| `lua/sensei/progress.lua` | one adoption score per tracked hint id: a better command raises it, a rule result lowers it and gets a cooldown scale, or silence once mastered (built) |
| `lua/sensei/jump.lua` | finds an installed jump plugin and its mapping without loading it, cached until `setup()`; names it in long `j`/`k`/`h`/`l` hints (built) |
| `lua/sensei/target.lua` | marks the cursor at the start of a `h`/`j`/`k`/`l` run and finds a single motion (`gg`, `}`, `$`, `w`, `f{char}` and so on) that reaches where it ended (built) |
| `lua/sensei/suggest.lua` | per-hint-id cooldown (scaled by progress) and a global gap between hints, then `vim.notify`; keeps the last hint shown in memory (built) |
| `lua/sensei/stats.lua` | usage counts per command and shown hint, in total and per week, plus adoption scores, persisted to `stdpath("data")/sensei/stats.json`; renders the stats view with progress (built) |
| `lua/sensei/trends.lua` | pure: the local Monday of a time, and the stats view section comparing this week with the newest earlier one with enough data (built) |
| `lua/sensei/exercises.lua` | one fixed exercise per tracked hint id, and a pure `pick` that orders a round by score (built) |
| `lua/sensei/practice.lua` | practice round in a scratch buffer in a new tab: counts typed keys with its own `vim.on_key` namespace while the buffer lives, checks the goal from scheduled autocmds, and tells `capture` to ignore the buffer (built) |
| `lua/sensei/learn.lua` | lesson catalog, a pure `pick` of one command the user hardly ever uses from the stats counts, and its view; reads stats only, on request (built) |
| `lua/sensei/view.lua` | opens lines in a scratch split that `q` closes, used by the stats, lesson and why views (built) |
| `lua/sensei/mute.lua` | the muted hint ids, persisted to `stdpath("data")/sensei/mutes.json`; `capture` does one lookup per hint (built) |
| `lua/sensei/why.lua` | a static reason per hint id, and the `:Sensei why` view of the last hint (built) |
| `lua/sensei/health.lua` | `:checkhealth sensei`: reads Neovim version, capture state and last error, config error, disabled rules, stats file, muted hints and jump plugin; never attaches capture or writes (built) |
| `doc/sensei.txt` | hand-written `:help sensei`; a test checks that every option and subcommand has a tag |
| `plugin/sensei.lua` | `:Sensei` user command (enable, disable, stats, reset, practice, learn, why, mute, unmute) |

## Key decisions to confirm (TODO(verify))
- Decided in ADR 0002: capture via `vim.on_key` typed keys only; Normal mode only (widened by ADR 0006, and to Insert-mode editing keys); detection on each key with a cheap pure check.
- Decided in ADR 0004: persistence is JSON via `vim.json`, merged on write, flushed on `VimLeavePre` and every 60 s if dirty.
- Decided in ADR 0007: adoption is a moving average per hint id; `stats = false` turns it off.
- Decided in ADR 0008: jump plugins are named in long-run hints, detected without `require`.
- Decided in ADR 0015: `h`/`j`/`k`/`l` hints name an exact motion to the spot reached; looked up synchronously, only for shown hints.

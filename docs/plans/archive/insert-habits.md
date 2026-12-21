Status: done 2026-12-21

# Insert-mode habits
**Goal:** hint when `<BS>`, `<Del>` or an arrow key is repeated in Insert mode, without ever recording typed text.
**ADR:** 0010 (to write); builds on 0002, 0003, 0006, 0007.
## Decisions
- New pure `insert.lua` maps raw key bytes to prebuilt commands; `parser.lua` stays Normal-only — table lookup, no allocation per typed character.
- Every key outside the allowlist becomes one shared `OTHER` command (id `""`) — it ends a run and typed text never leaves the module.
- Insert ids are prefixed `i_` — `<BS>` in Normal mode is a different habit.
- Insert keys are not counted in `stats.keys` — held `<BS>` would swamp "Top commands"; hints and scores are still stored.
- Rules opt in with `rule.insert = true`; on Insert keys all other rules reset, exactly as today.
- Own `insert_threshold` (default 6) — 4 `<BS>` is an ordinary typo fix.
- Only `<BS>` gets an adoption score (`<C-w>` or `<C-u>` raises it); arrows and `<Del>` have no single trackable replacement.
- Up/Down are ignored when the popup menu is visible or the key is mapped in Insert mode — they are then menu navigation (nvim-cmp, Telescope).
- Nothing is watched when `buftype ~= ""` — prompts and terminals are not text editing.
## Assumptions
- ⚠ Rule is on by default with `insert_threshold = 6`.
- `<C-h>` counts as `<BS>`. Replace mode and `<C-o>` commands stay untracked.
- A mapped `<BS>` (autopairs) still counts: it still deletes.
## Touches
- `lua/sensei/insert.lua`, `lua/sensei/rules/repeat_insert.lua` (new)
- `tests/test_insert.lua`, `tests/test_repeat_insert.lua` (new)
- `lua/sensei/{capture,config,progress}.lua`, `lua/sensei/rules/{init,repeat}.lua` (modify)
- `tests/test_{capture,config,progress}.lua`, `README.md`, `docs/architecture.md` (modify)
## Risks
- `on_key` byte forms were probed only on 0.12.7, via `nvim_input`: `<BS>` `\x80kb`, `<C-h>` `\8`, arrows `\x80k{l,r,u,d}`, `<Del>` `\x80kD`; `<C-w>`/`<C-u>` arrive as `\x80\xfc\x04W`/`U`, not `\x17`/`\x15`. Match both forms.
- Holding `<BS>` auto-repeats, so one long hold is one run and one hint; cooldown and `gap_ms` limit the rest.

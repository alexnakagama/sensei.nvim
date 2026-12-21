# Tasks: insert-habits
Status: not started

- [ ] 1. Add the Insert-mode key classifier
  - edit: `lua/sensei/insert.lua` (new), `tests/test_insert.lua` (new) | read: `lua/sensei/parser.lua:61-90`
  - contract: `M.accepts(mode: string): boolean` — true for `i`, `ic`, `ix`; false for `niI`, `R`
  - contract: `M.command(typed: string): sensei.Command` — shared `{ id, counted = false }`, never nil, never allocates
  - contract: ids `i_<BS>` (also `<C-h>`), `i_<Del>`, `i_<Left>`, `i_<Right>`, `i_<Up>`, `i_<Down>`, `i_<C-w>`, `i_<C-u>`; else `M.OTHER` (id `""`)
  - contract: `<C-w>`/`<C-u>` match both `\23`/`\21` and `\128\252\4W`/`\128\252\4U`
  - done: `make test-file FILE=tests/test_insert.lua`
- [ ] 2. Let a repeat rule name its own threshold option, and add the option
  - edit: `lua/sensei/rules/repeat.lua`, `lua/sensei/config.lua`, `tests/test_config.lua` | read: `lua/sensei/rules/repeat.lua:14-89`, `lua/sensei/config.lua:3-70`
  - contract: `repeat.new(id, watch, format, threshold_key?: string)` — default `"threshold"`; `feed` reads `opts[threshold_key]`
  - contract: `insert_threshold = 6` — non-negative integer check, and `>= 1` like `threshold`
  - contract: `sensei.Rule` gains `---@field insert? boolean` (fed Insert-mode keys)
  - done: `make test-file FILE=tests/test_config.lua`
- [ ] 3. Add and register the `repeat_insert` rule
  - edit: `lua/sensei/rules/repeat_insert.lua` (new), `lua/sensei/rules/init.lua`, `lua/sensei/config.lua` | read: `lua/sensei/rules/repeat_hl.lua:1-12`
  - edit (tests): `tests/test_repeat_insert.lua` (new), `tests/test_config.lua:52-57` | read: `tests/test_repeat_hl.lua:1-60`
  - contract: `rule.insert = true`; threshold key `insert_threshold`; hint ids `repeat_i_<BS>` etc.; default `rules.repeat_insert = true`
  - contract: hints, with `{n}` = run length:
    - `<BS>`: `try <C-w> (word) or <C-u> (line) instead of {n} <BS>`
    - `<Del>`: `try <Esc> then dw or D instead of {n} <Del>`
    - `<Left>`/`<Right>`: `try <S-Left> to move by word, or <Esc> then a motion, instead of {n} <Left>` (`<S-Right>` for Right)
    - `<Up>`/`<Down>`: `try <Esc> then {n}k instead of {n} <Up>` (`{n}j` for Down)
  - done: `make test-file FILE=tests/test_repeat_insert.lua && make test-file FILE=tests/test_config.lua`
- [ ] 4. Score `<BS>` adoption
  - edit: `lua/sensei/progress.lua`, `tests/test_progress.lua` | read: `lua/sensei/progress.lua:12-57`, `tests/test_progress.lua:7-35`
  - contract: `["repeat_i_<BS>"] = { better = "i_<C-w>", also = "i_<C-u>", label = "<BS> -> <C-w>" }`; `also` is a second `BY_BETTER` key
  - done: `make test-file FILE=tests/test_progress.lua`

--- session cut: pure modules -> capture ---

- [ ] 5. Feed Insert-mode keys to opted-in rules (after: 1, 3, 4)
  - edit: `lua/sensei/capture.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:43-86`, `tests/test_capture.lua:10-30`, `tests/test_capture.lua:149-159`
  - contract: `insert.accepts(mode)` branch runs before `parser.accepts`; it resets the parser and every rule without `insert`
  - contract: extract the rule body of the loop (`:72-84`) into a local shared by both branches; Normal-mode behavior unchanged
  - contract: use `OTHER` if `vim.bo.buftype ~= ""`, or for Up/Down if `pumvisible() == 1` or `maparg(key, "i") ~= ""`; check only when the id is not `""`
  - contract: `progress.hit` when adaptive; never `stats.record`
  - cases: 6 `<BS>` then a letter hints; 5 don't; `rules.repeat_insert = false` silences; Down with popup or mapping doesn't hint; `jj`, `i<Esc>`, `jj` is no run; `stats.keys` holds no `i_` id or typed text
  - done: `make test-file FILE=tests/test_capture.lua`
- [ ] 6. Document the rule and option
  - edit: `README.md`, `docs/architecture.md` | read: `README.md:70-134`, `docs/architecture.md:1-27`
  - contract: README hint rows, `insert_threshold` and `repeat_insert` in the defaults block, note that Insert text is never recorded; architecture gets an `insert.lua` row
  - done: `grep -q insert_threshold README.md && grep -q 'sensei/insert.lua' docs/architecture.md && make verify`

## Fresh session
- [ ] 7. Write `docs/decisions/0010-insert-habits.md` from `git diff` + `PLAN.md`
  - done: records shipped behavior and deviations from `PLAN.md`; linked from `docs/architecture.md:3`

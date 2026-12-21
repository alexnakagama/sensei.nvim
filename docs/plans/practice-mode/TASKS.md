# Tasks: practice mode
Status: not started

- [ ] 1. Add the exercise table and the picker
  - edit: `lua/sensei/exercises.lua` (new), `tests/test_exercises.lua` (new) | read: `lua/sensei/progress.lua:15-34`
  - contract: `---@class sensei.Exercise` `{id, goal, lines, cursor, want_lines?, want_cursor?, max_keys, answer, slow}`; cursors are `{row1, col0}`
  - contract: `M.list` (ordered array, table below); `M.pick(entries: sensei.ProgressEntry[], n: integer): sensei.Exercise[]`, order per PLAN; skip ids without an exercise, no duplicates
  - contract: `goal` is one plain sentence that does not reveal the answer, e.g. `Go to line 6`
  - done: `make test-file FILE=tests/test_exercises.lua`

  | id | lines (`/` = new line) | cursor | want | max | answer | slow |
  |---|---|---|---|---|---|---|
  | `repeat_j` | 7 lines | 1,0 | cursor 6,0 | 3 | `5j` | `jjjjj` |
  | `repeat_k` | 7 lines | 7,0 | cursor 2,0 | 3 | `5k` | `kkkkk` |
  | `repeat_x` | `abcdef` | 1,0 | `ef` | 2 | `4x` | `xxxx` |
  | `repeat_dd` | `a/b/c/d/e` | 1,0 | `e` | 3 | `4dd` | `dddddddd` |
  | `repeat_i_<BS>` | `hello wrold` | 1,0 | `hello world` | 8 | `A<C-w>world<Esc>` | `A<BS><BS><BS><BS><BS>world<Esc>` |
  | `seq_$a` | `foo()` | 1,0 | `foo();` | 3 | `A;<Esc>` | `$a;<Esc>` |
  | `seq_^i` | `  foo` | 1,4 | `  -foo` | 3 | `I-<Esc>` | `^i-<Esc>` |
  | `seq_xi` | `cat` | 1,0 | `bat` | 3 | `sb<Esc>` | `xib<Esc>` |
  | `seq_hx` | `abxc` | 1,3 | `abc` | 1 | `X` | `hx` |
  | `seq_d$` | `keep drop it` | 1,4 | `keep` | 1 | `D` | `d$` |
  | `seq_c$` | `x = old one` | 1,4 | `x = 1` | 3 | `C1<Esc>` | `c$1<Esc>` |
  | `seq_y$` | `ab` | 1,0 | `abab` | 3 | `Y$p` | `y$$p` |
  | `seq_bdw` | `one extra two` | 1,6 | `one two` | 3 | `daw` | `bdw` |
  | `seq_bde` | `(word)` | 1,3 | `()` | 3 | `diw` | `bde` |
  | `seq_bcw` | `(word)` | 1,3 | `(a)` | 5 | `ciwa<Esc>` | `bcwa<Esc>` |
  | `visual_object` | `(word)` | 1,3 | `()` | 3 | `diw` | `viwd` |
  | `visual_line` | `a/b` | 1,0 | `b` | 2 | `dd` | `Vd` |
  | `visual_lines` | `a/b/c` | 1,0 | `c` | 2 | `dj` | `Vjd` |

- [ ] 2. Expose habit ids and loaded stats
  - edit: `lua/sensei/progress.lua`, `lua/sensei/stats.lua`, `tests/test_progress.lua` | read: `lua/sensei/progress.lua:115-150`, `lua/sensei/stats.lua:169-174,277-291`, `tests/test_progress.lua:113-126`
  - contract: `sensei.ProgressEntry` gains `id: string`, set in `report`; the exact-table test needs it too
  - contract: `stats.data(): sensei.StatsData` = `ensure_loaded()` then `snapshot()`; `open()` uses it
  - done: `make test-file FILE=tests/test_progress.lua`
- [ ] 3. Let capture ignore one buffer
  - edit: `lua/sensei/capture.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:125-164`, `tests/test_capture.lua:10-38`
  - contract: `M.ignore(buf: integer?)`, nil clears; when the current buffer matches, `handle` resets parser, visual and rule states (share the existing reset block) and returns before Insert/Visual handling
  - contract: with no ignored buffer, the key path gains only a nil check
  - tests: `jjjjjl` in the ignored buffer gives no hint and no counts; hints work again after `ignore(nil)`
  - done: `make test-file FILE=tests/test_capture.lua`

--- session cut: data/capture -> practice UI ---

- [ ] 4. Build the practice session (after: 1, 2, 3)
  - edit: `lua/sensei/practice.lua` (new), `tests/test_practice.lua` (new) | read: `lua/sensei/stats.lua:277-291`, `lua/sensei/exercises.lua`, `tests/test_stats.lua:241-256`
  - contract: `M.open(list?: sensei.Exercise[])`; default `exercises.pick(progress.report(stats.data()), 5)` (pass only the first return value); an open session is closed first
  - contract: buffer `nofile`, `bufhidden=wipe`, `noswapfile`; `capture.ignore(buf)`; `BufWipeout` clears `ignore`, the `on_key` namespace and the augroup
  - contract: `on_key` only appends non-empty `typed` while the practice buffer is current; compare `keytrans` of the joined keys with `keytrans(nvim_replace_termcodes(slow))`
  - contract: check on buffer-local `TextChanged`, `CursorMoved`, plus `ModeChanged` `*:n` (verify buffer in callback); scheduled, skipped unless mode is `n`
  - contract: loading an exercise clears typed keys and undo history (`u` must not restore the previous exercise)
  - contract: winbar `2/5  <goal>  (max N keys)  <CR> restart  <Tab> skip  q quit`; after a slow solve, prefix `Solved in 5 keys, try 5j.`; escape `%` as `%%`
  - contract: after the last one, list each exercise as `solved`, `solved after N retries` or `skipped`, with its `answer`; `modifiable=false`, only `q` active
  - tests: for every `exercises.list` item, `answer` solves and `slow` does not; skip, restart, `q` returns to one tab; stats counts and scores unchanged after a round
  - done: `make test-file FILE=tests/test_practice.lua`
- [ ] 5. Wire the command and the public API (after: 4)
  - edit: `lua/sensei/init.lua`, `plugin/sensei.lua`, `tests/test_practice.lua` | read: `lua/sensei/init.lua:38-46`, `plugin/sensei.lua:6-30`, `tests/test_stats.lua:323-336`
  - contract: `M.practice()` requires `sensei.practice` inside the function; add `practice` to `subcommands`, dispatch and usage text
  - tests: `:Sensei practice` works without `setup()` and with `stats = false`
  - done: `make test-file FILE=tests/test_practice.lua`, then `make verify`

## Fresh session
- [ ] 6. Update README (Features, Commands, Lua API) and `docs/architecture.md` (module table; `plugin/sensei.lua` row)
  - done: `grep -n practice README.md docs/architecture.md`
- [ ] 7. Write `docs/decisions/0012-practice-mode.md` from `git diff` + `PLAN.md`
  - done: records shipped behavior and deviations from `PLAN.md`

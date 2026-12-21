# Tasks: command parser
Status: not started

Shared contract, used by every task:
`sensei.Command = { id: string, arg: string|nil, counted: boolean }`
`gg`->`gg` · `3dw`->`dw`,counted · `d2w`->`dw`,counted · `diw`->`diw` · `fx`->`f`,arg `x` · `dfx`->`df`,arg `x` · `"add`->`dd` · `gUU`->`gUU`

- [ ] 1. Add the pure command parser
  - edit: `lua/sensei/parser.lua` (new), `tests/test_parser.lua` (new) | read: `lua/sensei/rules/sequences.lua:27-32`
  - contract: `new_state(): table`; `reset(state)`; `accepts(state, mode): boolean`; `feed(state, key, mode, recording): sensei.Command|nil`
  - contract: `accepts` is true for `n`; for `no*` only with an operator pending; for `R` only when `r` awaits its argument
  - contract: argument takers `f F t T r m ' `` ` `` @ q [ ] Z z <C-w>`, plus `g'`, ``g` ``, `gr`; `z`/`[`/`]`/`Z`/`<C-w>`/`g` put the 2nd key in `id` (`zz`), the rest in `arg`
  - contract: operators `d c y < > = !`, `g~ gu gU g? gq gw g@`, `zf`; after one, `i`/`a` + key goes in `id`; `v V <C-v>` are skipped; `g`, `[`, `]` take a 2nd key
  - contract: `q` takes no argument when `recording`; `0` is a count only after a digit; `<Esc>` with anything pending cancels, alone it is a command
  - done: `make test-file FILE=tests/test_parser.lua` (cover every probe line in PLAN.md, plus `d<Esc>j` -> only `j`)
- [ ] 2. Move the repeat factory to commands
  - edit: `lua/sensei/rules/repeat.lua`, `tests/test_repeat_jk.lua`, `tests/test_repeat_hl.lua` | read: `lua/sensei/parser.lua`
  - contract: `M.new(id, watch, format)`, `watch: string[] | fun(cmd): boolean`; `rule.feed(state, cmd, now_ms, opts)`; result `{ key = cmd.id, count, arg }`
  - contract: a run needs equal `id` and `arg`; a counted command ends a run and never starts one; drop `counted`/`digits` state
  - contract: test helpers feed keys through the parser in mode `n`; existing expectations stay the same
  - done: `make test-file FILE=tests/test_repeat_jk.lua && make test-file FILE=tests/test_repeat_hl.lua`
- [ ] 3. Move sequences to commands
  - edit: `lua/sensei/rules/sequences.lua`, `tests/test_sequences.lua` | read: `lua/sensei/parser.lua`
  - contract: `feed(state, cmd, now_ms, opts)`; pairs match on `cmd.id`; a counted 1st or 2nd command never matches; delete `TAKES_ARGUMENT`, `skip`, `counted`, `digits`
  - done: `make test-file FILE=tests/test_sequences.lua`
- [ ] 4. Wire the parser into capture and stats (after: 2, 3; `test_capture` is red until here)
  - edit: `lua/sensei/capture.lua`, `tests/test_capture.lua` | read: `lua/sensei/capture.lua:10-85`, `tests/test_capture.lua:89-150`
  - contract: not `accepts` -> reset parser and rules, return; no command yet -> return; else `stats.record(cmd.id, cmd.counted)`, then rules
  - contract: call `vim.fn.reg_recording()` only when the key is `q`; delete `pending_count`; reset the parser on attach
  - contract: new cases: `fjjjjl` silent (3 `j`), `dw` counts as `dw` with no `w`, `rxjjjjl` gives one `j` hint
  - done: `make test-file FILE=tests/test_capture.lua`

--- session cut: parser and migration -> new rule ---

- [ ] 5. Add the `repeat_cmd` rule
  - edit: `lua/sensei/rules/repeat_cmd.lua` (new), `tests/test_repeat_cmd.lua` (new) | read: `lua/sensei/rules/repeat_hl.lua`, `lua/sensei/rules/repeat.lua`
  - contract: `x` -> `try 5x or dw instead of repeating x`; `dd` -> `try 5dd instead of repeating dd`
  - contract: `d` + `w e b W E B` -> `try 5dw, or dw then . to repeat`; any other `d`, `>`, `<` command -> `try diw once, then . to repeat`
  - contract: `w e W E` -> `try f{char} or /{text} instead of wwwww`; `b B` -> `try F{char} or ?{text} instead of bbbbb`
  - contract: `f F` with the same arg -> `try fx once, then ; to repeat`; hint ids come out as `repeat_dw`, `repeat_f`
  - contract: silent: `4dd`, `yyyyyyyy`, `fafbfcfd`, `dwdwdd`
  - done: `make test-file FILE=tests/test_repeat_cmd.lua`
- [ ] 6. Register it and relabel the stats view
  - edit: `lua/sensei/rules/init.lua`, `lua/sensei/config.lua`, `lua/sensei/stats.lua`, `tests/test_config.lua`, `tests/test_stats.lua`, `tests/test_capture.lua` (one-line changes, plus one test)
  - read: `lua/sensei/config.lua:12-19`, `lua/sensei/stats.lua:205-215`, `tests/test_config.lua:52-57`, `tests/test_stats.lua:141-164`
  - contract: `rules.repeat_cmd = true` by default; heading `Top keys` -> `Top commands`; child test: `dw` x4 then `l` gives one hint
  - done: `make verify`

## Fresh session
- [ ] 7. Write `docs/decisions/0006-command-parser.md` from `git diff` + `PLAN.md`; update `docs/architecture.md` (pipeline, module table)
  - done: records shipped behavior, deviations from `PLAN.md`, and which 0002/0005 consequences it fixes

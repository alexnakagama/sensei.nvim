# Tasks: discovery
Status: not started

- [ ] 1. Add the lesson catalog and picker
  - edit: `lua/sensei/learn.lua` (new), `tests/test_learn.lua` (new) | read: `lua/sensei/exercises.lua:1-20`, `tests/test_parser.lua:1-30`
  - contract: `M.list` of `{ id, ids, label, tip, when }`; `ids`/`when` are parser command ids, special keys via `vim.keycode`
  - contract: `M.pick(data) -> lesson?, integer|"few_data"|"done"` — pure; the integer is uses so far
  - tests: every `ids`/`when` id round-trips through `parser.feed`; limits, order, empty data
  - done: `make test-file FILE=tests/test_learn.lua`
- [ ] 2. Move the scratch split out of `stats.open()`
  - edit: `lua/sensei/view.lua` (new), `lua/sensei/stats.lua` | read: `lua/sensei/stats.lua:303-318`
  - contract: `view.open(lines)` — `q` still closes it
  - done: `make test-file FILE=tests/test_stats.lua`
- [ ] 3. Render the lesson view
  - edit: `lua/sensei/learn.lua`, `tests/test_learn.lua`
  - contract: `M.render(data) -> string[]` — label, tip, why picked, "used 2 of 5 times"; also "few_data" and "done" texts
  - contract: `M.open()` — `view.open(M.render(stats.data()))`
  - done: `make test-file FILE=tests/test_learn.lua`
- [ ] 4. Add the "New to you" line to the stats view (after: 1)
  - edit: `lua/sensei/stats.lua`, `tests/test_stats.lua` | read: `lua/sensei/stats.lua:256-318`, `tests/test_stats.lua:200-260`
  - contract: `M.render(data, report, next_label, lesson?)` — no line when nil; require `learn` inside `M.open()`
  - done: `make test-file FILE=tests/test_stats.lua`

--- session cut: modules -> command and docs ---

- [ ] 5. Add the subcommand, API and help together (`test_help.lua` needs a tag per subcommand)
  - edit: `plugin/sensei.lua`, `lua/sensei/init.lua`, `doc/sensei.txt` | read: `lua/sensei/init.lua:38-53`, `doc/sensei.txt:32-50`
  - contract: `:Sensei learn` calls `require("sensei").learn()`; tag `:Sensei-learn`
  - done: `make test-file FILE=tests/test_help.lua`
- [ ] 6. Document the feature in the README and architecture (after: 5)
  - edit: `README.md`, `docs/architecture.md`
  - done: `make verify`

## Fresh session
- [ ] 7. Write `docs/decisions/0014-discovery.md` from `git diff` + `PLAN.md`; move `PLAN.md` to `docs/plans/archive/discovery.md` and delete this file
  - done: records shipped behavior and deviations from `PLAN.md`

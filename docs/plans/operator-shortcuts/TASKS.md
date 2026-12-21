# Tasks: operator shortcuts
Status: not started

- [ ] 1. Detect the six shortcuts in the `sequences` rule
  - edit: `lua/sensei/rules/sequences.lua`, `tests/test_sequences.lua` | read: `lua/sensei/parser.lua:99-107`, `lua/sensei/parser.lua:128-132`
  - contract: `PAIRS.b = { dw = …, de = …, cw = … }`; new prebuilt `SINGLES` table keyed by command id (`d$`, `c$`, `y$`)
  - contract: `feed` uses the pair result, else `SINGLES[id]` if not counted; both share the tally code; no per-key allocation
  - contract: `sensei.SequenceResult` gains `note string|nil`; `format` → `try daw instead of bdw (inside a word)`, unchanged without a note
  - contract: hint ids are `seq_d$`, `seq_c$`, `seq_y$`, `seq_bdw`, `seq_bde`, `seq_bcw`
  - test helper: `press` must pass mode `"no"` when `keys_state.op` is set, or the parser drops the operator
  - tests: each fires on the 3rd use; `3d$`, `d3$`, `3bdw`, `b3dw`, `bbdw` are silent; format with a note
  - done: `make test-file FILE=tests/test_sequences.lua`
- [ ] 2. Track adoption and cover the full key path (after: 1)
  - edit: `lua/sensei/progress.lua`, `tests/test_progress.lua`, `tests/test_capture.lua` | read: `lua/sensei/progress.lua:12-32`, `tests/test_capture.lua:160-186`
  - contract: six `TRACKED` entries `{ better = "D", label = "d$ -> D", weight = sequences.MIN_USES }` and so on
  - tests: an uncounted `D` and `daw` raise `seq_d$` and `seq_bdw`; in the child nvim, `c$` three times gives one hint and `hints["seq_c$"] == 1`
  - done: `make test-file FILE=tests/test_progress.lua && make test-file FILE=tests/test_capture.lua`
- [ ] 3. Update the user docs, then run the full check
  - edit: `README.md`, `docs/architecture.md` | read: `README.md:14-18`, `README.md:81-87`, `README.md:138-142`, `docs/architecture.md:22`
  - contract: six new table rows under `sequences`; "key pair" and "four key pairs" wording also covers single commands
  - done: `make verify`

## Fresh session
- [ ] 4. Write `docs/decisions/0009-operator-shortcuts.md` from `git diff` + `PLAN.md`; add 0009 to the status line at `docs/architecture.md:3`
  - done: records shipped behavior and deviations from `PLAN.md`

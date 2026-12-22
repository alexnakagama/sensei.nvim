# Tasks: release readiness
Status: not started · Plan: [PLAN.md](PLAN.md)

- [ ] 1. Expose the state that health needs
  - edit: `lua/sensei/config.lua`, `lua/sensei/capture.lua`, `lua/sensei/stats.lua` | read: `config.lua:83-92`, `capture.lua:175-207`, `stats.lua:102-128`
  - contract: `config.error: string|nil`, cleared by a valid `setup()`
  - contract: `capture.last_error() -> string|nil`, set only when the handler fails, cleared by `attach()`
  - contract: `stats.check_file(file?) -> "missing"|"ok"|"corrupt"`, silent; shares its decoding with `read_file`
  - tests: add cases to `tests/test_config.lua`, `tests/test_capture.lua`, `tests/test_stats.lua`
  - done: `make test-file FILE=tests/test_stats.lua`, then the same for the other two
- [ ] 2. Add the health check (after: 1)
  - edit: `lua/sensei/health.lua` (new), `tests/test_health.lua` (new) | read: `tests/test_jump.lua:1-30`, `jump.lua:77-92`
  - contract: `M.check()` reports Neovim version, capture on/off, config, disabled rules, stats file and jump plugin
  - levels: error below 0.10; warn on bad config, capture error or corrupt stats; info when off or no jump plugin
  - done: `make test-file FILE=tests/test_health.lua`
- [ ] 3. Write the help file
  - edit: `doc/sensei.txt` (new), `tests/test_help.lua` (new), `.gitignore` | read: `README.md:57-232`
  - contract: tags `sensei`, `:Sensei-<subcommand>`, `sensei-config-<option>`, `sensei-api`, `sensei-health`
  - test: `:helptags` succeeds; every key in `config.defaults` and every `:Sensei` completion has a tag
  - done: `make test-file FILE=tests/test_help.lua`
- [ ] 4. Add CI
  - edit: `.github/workflows/ci.yml` (new) | read: `Makefile`
  - contract: runs on push and pull request; calls `make lint` and `make test`; pins stylua 2.7.0 and selene 0.33.0
  - done: `make verify` locally; the workflow itself is only proven by its first run after you push
- [ ] 5. Update the docs (after: 1-4)
  - edit: `README.md`, `docs/architecture.md`, `docs/decisions/0013-release-readiness.md` (new)
  - contract: README points to `:help sensei` and `:checkhealth sensei`; the ADR records the tested versions
  - done: `make verify`, plus `make test NVIM=<path>` on 0.10.0

# sensei

Neovim plugin with a learning mode: it tracks which motions and commands you actually use
and suggests better ones (e.g. "you pressed `jjjjj`, try `5j` or a jump plugin").

## Stack
- Lua (LuaJIT / Lua 5.1 semantics), Neovim **0.10+** (don't use APIs newer than 0.10 without a guard)
- Tests: mini.test (headless nvim; `deps/mini.nvim` is cloned by `make deps`)
- Format: stylua · Lint: selene (with Neovim std in `vim.toml`)

## Commands
| Task | Command |
|------|---------|
| Fetch test deps | `make deps` |
| Run all tests | `make test` |
| Run one test file | `make test-file FILE=tests/test_x.lua` |
| Lint + format check | `make lint` |
| Format | `make fmt` |
| Everything before "done" | `make verify` |

## Layout
- `plugin/sensei.lua`: load-time entry point (user commands only, no heavy work)
- `lua/sensei/`: plugin modules; `require("sensei").setup(opts)` is the public API
- `tests/`: mini.test specs (`test_*.lua`), `tests/minimal_init.lua`

## Hard rules
- No work at startup beyond defining commands; nothing runs until `setup()` or a command is called.
- The key-tracking path (`vim.on_key`) must stay cheap: no allocation-heavy logic, I/O or notify per key.
- Never remap or swallow the user's keys; sensei only observes.
- No required external dependencies at runtime.
- Suggestions must be easy to turn off and must not spam (rate-limited).

## Workflow
- Plan before large changes (use `/plan-feature`); keep diffs small and focused.
- Write or update tests alongside code; run `make verify` before declaring done.
- Don't commit unless asked.

## Docs
- [docs/architecture.md](docs/architecture.md): components and data flow
- [docs/conventions.md](docs/conventions.md): code, config and testing conventions
- [docs/decisions/](docs/decisions/): ADRs

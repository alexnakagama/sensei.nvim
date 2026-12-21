# 0001: Test, lint tooling and minimum Neovim

Date: 2026-12-21 · Status: accepted

## Decision
- **Tests:** mini.test, run headless via `nvim --headless -u tests/minimal_init.lua`.
- **Format/lint:** stylua + selene (Neovim std defined in `vim.toml`).
- **Minimum Neovim:** 0.10.

## Why
- mini.test needs no luarocks; it's just a git clone into `deps/`. It also supports child-Neovim
  tests, which a keypress-tracking plugin needs (`child.type_keys`).
- stylua and selene are single binaries, easy to run from a post-edit hook.
- 0.10 has the needed APIs (`vim.on_key`, `vim.uv`, `vim.keycode`) and covers most users.

## Consequences
- Contributors install stylua and selene themselves (e.g. `cargo install stylua selene` or via a package manager).
- Must not use 0.11+ APIs without a version guard.

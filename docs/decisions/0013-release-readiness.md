# 0013: Release readiness

Date: 2026-12-22 · Status: accepted

## Decision
- `:checkhealth sensei` only reads state: it never attaches capture, writes stats or loads a jump
  plugin.
- The last config error (`config.error`) and capture error (`capture.last_error()`) are kept in
  their modules, so health can report them after the notification is gone.
- `doc/sensei.txt` is written by hand; a generator would add a dev dependency. A test fails when an
  option or subcommand has no tag. `doc/tags` is gitignored.
- CI (GitHub Actions) lints once with stylua 2.7.0 and selene 0.33.0, then tests on Neovim 0.10.0
  (the minimum), 0.11.5 and stable.

## Tested versions
- With these changes (418 cases): 0.10.0 and 0.13.0.
- Before them: 0.10.0, 0.10.4, 0.11.5 and 0.12.7.

## Consequences
- The runs use simulated input in headless Neovim, so real-terminal key codes on 0.10 are unproven.
- After a bad `setup()`, `:Sensei enable` uses the defaults; health says so.
- The workflow is unproven until its first run on GitHub.

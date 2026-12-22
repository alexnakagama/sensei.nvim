Status: done 2026-12-22

# Release readiness: `:checkhealth`, `:help`, Neovim 0.10 CI

**Goal:** a new user can diagnose sensei with `:checkhealth sensei`, read `:help sensei`, and trust the 0.10+ claim.
**Already checked:** the full test suite passes on Neovim 0.10.0, 0.10.4, 0.11.5 and 0.12.7, so no compatibility fixes are planned.

## Decisions
- Health only reads state: it never attaches capture, writes stats or loads a jump plugin.
- Keep the last config error and capture error in their modules. Today both are lost after one notification, or never shown.
- Hand-write `doc/sensei.txt`; a generator would add a dev dependency. A test catches missing options and subcommands.
- CI on GitHub Actions: lint once, then test on 0.10.0 (the minimum), 0.11.5 and stable.

## Assumptions
- ⚠ GitHub Actions is acceptable (`origin` is on GitHub; there is no CI today).
- `doc/tags` is gitignored, since plugin managers generate it.
- Out of scope: version tag, changelog, nightly CI, new hints.

## Risks
- The version runs used simulated input in headless Neovim, so real-terminal key codes on 0.10 stay unproven.
- `:Sensei enable` after a bad `setup()` still uses defaults; health must say so rather than report the config as fine.

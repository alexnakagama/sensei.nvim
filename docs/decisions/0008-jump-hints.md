# 0008: Jump-plugin hints

Date: 2026-12-21 · Status: accepted · Builds on [0002](0002-key-capture.md),
[0007](0007-adoption-tracking.md)

## Decision
- When a `j`/`k`/`h`/`l` run of 8 or more ends and a jump plugin is installed, the hint also names
  it: `try 9j or flash (s) instead of jjjjjjjjj`. `h`/`l` hints read
  `try w/e or f{char} or flash (s) instead of …`. Otherwise the text is unchanged.
- The text is appended to the existing hint under the same `hint_id`, so cooldowns, stats and
  adoption scores are untouched.
- New options `jump = true` (off switch) and `jump_threshold = 8`.
- Supported plugins, first found wins: flash, leap, hop, mini.jump2d. They live in one table in
  `lua/sensei/jump.lua`.
- Sensei never `require`s the plugin, because that would load a lazy one. A plugin is present if:

  | Plugin | Any of |
  |---|---|
  | flash, leap, hop | module in `package.loaded`, `lua/<mod>.lua` or `lua/<mod>/init.lua` on the runtime path, or `<mod>.nvim` known to lazy.nvim |
  | mini.jump2d | `_G.MiniJump2d`, or `mini.jump2d` known to lazy.nvim |

  The lazy.nvim check is needed because an unloaded plugin has no runtime file. mini.jump2d ignores
  runtime files because mini.nvim ships the file even when the module is unused.
- The key shown is a global Normal mode mapping whose `desc` or `rhs` names the plugin. The
  shortest matching text wins (`Flash` on `s` over `Flash Treesitter` on `S`), then the shortest
  lhs. `<Plug>` mappings are skipped because they cannot be typed (not in the plan).
- Rules opt in with `jump = true`; their `format(result, jump?)` takes the plugin text.
- `suggest.emit` also accepts a function, called inside its `vim.schedule`. The lookup stays out of
  the key path and runs only for hints actually shown.
- The lookup result, including "none", is cached until the next `setup()`. A lookup error gives the
  plain hint.

## Consequences
- Using the jump plugin does not raise the adoption score; only the counted command does.
- Command hints (`dd`, `dw`, `x`, `w`, `fx`) and sequence hints never name a plugin.
- Buffer-local mappings are ignored.
- A mapping without a telling `desc` or `rhs` shows the plugin name with no key.
- Opt packages not yet loaded by a manager other than lazy.nvim are not detected.
- A plugin or mapping added after the first lookup is not seen until `setup()` runs again.
- A `jump_threshold` below `threshold` has no effect beyond `threshold`: shorter runs give no hint.

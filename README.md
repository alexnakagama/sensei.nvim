# sensei.nvim

A Neovim plugin with a learning mode. It watches the Normal mode commands you actually use, plus
repeated editing keys in Insert mode, and suggests better ones.

```
[sensei] try 5j instead of jjjjj
```

sensei only observes: it never remaps or swallows your keys.

## Features

- **Hints for repeated keys**: counts, `.`, `;` and motions that replace long runs of the same
  command.
- **Context-aware hints**: after a run of `h`, `j`, `k` or `l`, the motion that would have reached
  the same spot, such as `}` or `f,`.
- **Hints for shortcuts**: key pairs and commands with a shorter or better equivalent, such as
  `$a` (`A`) and `d$` (`D`).
- **Adoption tracking**: a hint slows down, then goes quiet, as you pick up the better command.
- **Jump plugin awareness**: long runs can name your installed jump plugin and its mapping.
- **Practice mode**: short exercises on your weakest habits, in a scratch buffer.
- **Discovery**: on request, one command you hardly ever use, picked from what you already do.
- **Usage stats**: your most used commands, hints shown and progress, kept across sessions.
- **No spam**: hints are rate-limited, and every rule can be turned off.

## Requirements

- Neovim 0.10 or newer
- No runtime dependencies

## Installation

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "alexnakagama/sensei.nvim",
  opts = {},
}
```

With [mini.deps](https://github.com/echasnovski/mini.deps):

```lua
MiniDeps.add("alexnakagama/sensei.nvim")
require("sensei").setup()
```

With [vim-plug](https://github.com/junegunn/vim-plug):

```vim
Plug 'alexnakagama/sensei.nvim'
" after plug#end()
lua require("sensei").setup()
```

Nothing is observed until you call `setup()` or run `:Sensei enable`.

## Help

`:help sensei` is the full reference. If something does not work, run `:checkhealth sensei`.

## Commands

| Command            | Description                                          |
| ------------------ | ---------------------------------------------------- |
| `:Sensei enable`   | Start observing keys                                 |
| `:Sensei disable`  | Stop observing keys                                  |
| `:Sensei stats`    | Open the stats view (`q` closes it)                  |
| `:Sensei reset`    | Delete all stats and progress, in memory and on disk |
| `:Sensei practice` | Start a practice round in a new tab                  |
| `:Sensei learn`    | Suggest a command you hardly ever use                |
| `:Sensei why`      | Explain the last hint shown (`q` closes it)          |
| `:Sensei mute`     | Silence one hint for good, by default the last one   |
| `:Sensei unmute`   | Show a muted hint again, or list the muted ones      |

`mute` and `unmute` take an optional hint id, which `:Sensei why` shows. A mute covers every
variant of its id: muting `visual_object` silences `viwd`, `vawc` and the rest. A muted hint keeps
its adoption score and stays in practice rounds.

## Hints

A repeat hint appears once the run is over, that is, when you type a different command (or the
same one again after a pause).

| You type                  | sensei suggests                                | Rule         |
| ------------------------- | ---------------------------------------------- | ------------ |
| `jjjjj`, `kkkkk`          | `5j`, `5k`                                     | `repeat_jk`  |
| `lllll`                   | `w`/`e` or `f{char}`                           | `repeat_hl`  |
| `hhhhh`                   | `b` or `F{char}`                               | `repeat_hl`  |
| `xxxx`                    | `4x` or `dw`                                   | `repeat_cmd` |
| `dddddddd`                | `4dd`                                          | `repeat_cmd` |
| `wwww`, `eeee`            | `f{char}` or `/{text}`                         | `repeat_cmd` |
| `bbbb`                    | `F{char}` or `?{text}`                         | `repeat_cmd` |
| `dwdwdwdw`                | `4dw`, or `dw` then `.`                        | `repeat_cmd` |
| `fxfxfxfx`                | `fx` once, then `;`                            | `repeat_cmd` |
| Repeated `>` or `<` edits | the edit once, then `.`                        | `repeat_cmd` |
| `$a`                      | `A`                                            | `sequences`  |
| `^i`                      | `I`                                            | `sequences`  |
| `xi`                      | `s`                                            | `sequences`  |
| `hx`                      | `X`                                            | `sequences`  |
| `d$`                      | `D`                                            | `sequences`  |
| `c$`                      | `C`                                            | `sequences`  |
| `y$`                      | `Y`                                            | `sequences`  |
| `bdw`                     | `daw`, inside a word                           | `sequences`  |
| `bde`                     | `diw`, inside a word                           | `sequences`  |
| `bcw`                     | `ciw`, inside a word                           | `sequences`  |

In Insert mode:

| You press                   | sensei suggests                                   | Rule            |
| --------------------------- | ------------------------------------------------- | --------------- |
| `<BS>` or `<C-h>` 6 times   | `<C-w>` (word) or `<C-u>` (line)                  | `repeat_insert` |
| `<Del>` 6 times             | `<Esc>`, then `dw` or `D`                         | `repeat_insert` |
| `<Left>`, `<Right>` 6 times | `<S-Left>`, `<S-Right>`, or `<Esc>` then a motion | `repeat_insert` |
| `<Up>`, `<Down>` 6 times    | `<Esc>`, then `6k`, `6j`                          | `repeat_insert` |

Insert mode hints need a run of at least `insert_threshold` keys. `<Up>` and `<Down>` are ignored
while the popup menu is visible or when you have mapped them in Insert mode, and nothing is
watched in Insert mode in special buffers such as prompts and terminals. Text you type is never
recorded, and Insert mode keys are not counted in the stats.

In Visual mode:

| You type                                  | sensei suggests                          | Rule         |
| ----------------------------------------- | ---------------------------------------- | ------------ |
| `v`, a text object, then `d`, `c` or `y`  | the operator first: `viwd` is `diw`      | `visual_ops` |
| `V`, then `d`, `c`, `y`, `>`, `<` or `=`  | the doubled operator: `Vd` is `dd`       | `visual_ops` |
| `V`, `j` or `k` moves, then the same ones | the operator and motion: `Vjjd` is `d2j` | `visual_ops` |

Visual mode hints appear on every third use of each of these three habits. `x` counts as `d`. Only
a quick selection is matched: `gv`, mouse and blockwise selections, adjusted selections, a pause
over `idle_ms`, a register (`viw"+y`) and mapped operators are ignored, as are inner block objects
such as `vi(`. Visual mode keys are not counted in the stats.

In Normal mode, repeat hints need a run of at least `threshold` commands (4 by default). `sequences` hints appear
on every third use of the key pair or command. Typing a count, such as `5j`, never triggers a
hint.

### Motions to the same spot

When a run of `h`, `j`, `k` or `l` ends and one motion would have reached the same spot, the hint
names it instead of the count:

```
[sensei] try } instead of jjjjjjj
```

| Run      | Motions named                                                        |
| -------- | -------------------------------------------------------------------- |
| `j`, `k` | `gg`, `G`, and `}` or `{` with a count up to 3                       |
| `h`, `l` | `0`, `^`, `$`, `w`, `e`, `b` with a count up to 3, `f{char}`, `F{char}` |

The match must be exact. Otherwise, or when the motion is mapped, the hint is unchanged, as it is
across a closed fold or when something else moved the cursor. Set `context = false` to turn this
off.

### Jump plugins

When a run of `h`, `j`, `k` or `l` reaches `jump_threshold` and a jump plugin is installed, the
hint names it too:

```
[sensei] try 9j or flash (s) instead of jjjjjjjjj
```

Supported: [flash.nvim](https://github.com/folke/flash.nvim),
[leap.nvim](https://github.com/ggandor/leap.nvim), [hop.nvim](https://github.com/smoka7/hop.nvim)
and [mini.jump2d](https://github.com/echasnovski/mini.jump2d). sensei never loads the plugin for
you.

## Configuration

These are the defaults. You only need to pass what you want to change.

```lua
require("sensei").setup({
  enabled = true,      -- start observing on setup
  threshold = 4,       -- minimum run length that triggers a hint
  insert_threshold = 6, -- the same, for keys in Insert mode
  idle_ms = 1000,      -- a run ends after this much idle time
  cooldown_ms = 10000, -- minimum time between hints of the same kind
  gap_ms = 5000,       -- minimum time between any two hints
  stats = true,        -- count commands and hints, saved across sessions
  adaptive = true,     -- show a hint less as you adopt the better command
  jump = true,         -- name an installed jump plugin in long-run hints
  jump_threshold = 8,  -- minimum run length that names it
  context = true,      -- name a motion to the spot an h/j/k/l run reached
  rules = {
    repeat_jk = true,
    repeat_hl = true,
    sequences = true,
    repeat_cmd = true,
    repeat_insert = true,
    visual_ops = true,
  },
})
```

An invalid option produces a warning, and the defaults are used instead.

Hints are sent through `vim.notify`, so notification plugins pick them up.

### Turning things off

```lua
require("sensei").setup({ rules = { repeat_hl = false } }) -- one rule
require("sensei").setup({ enabled = false })               -- until :Sensei enable
```

## Adoption tracking

For `j`, `k`, `x`, `dd`, Insert mode `<BS>`, every `sequences` shortcut and the Visual mode habits, sensei keeps a score from 0 to 100%. Using the
better command raises it and repeating the old habit lowers it. The first use of a motion named in a
`j` or `k` hint raises it too.

| Score      | Effect on the hint     |
| ---------- | ---------------------- |
| Below 50%  | Normal cooldown        |
| 50% to 80% | Cooldown six times longer |
| 80% and up | Silent (mastered)      |

`:Sensei stats` lists the scores, lowest first, and names the habit to work on next. Adoption
tracking needs `stats = true`.

## Weekly trends

`:Sensei stats` also compares this week (from Monday, local time) with the newest earlier week
that has data:

```
This week vs week of 2026-12-14
  j with a count  12% -> 31%
  hints per 1000 commands  18 -> 9
  new commands  ci"  }
```

Both weeks need 100 recorded commands, otherwise the section is left out, so you will not see it
in your first week. A `j`, `k`, `h` or `l` row also needs 20 uses in both weeks. New commands are
ones first used this week, at least 3 times.

Treat hints per 1000 commands as a rough signal. Adaptive cooldowns hide hints, config changes
affect them, and they include Insert and Visual mode, while commands are Normal mode only.

## Practice

`:Sensei practice` opens a new tab with a round of 5 exercises. Your unmastered habits come first,
lowest score first, then habits without a score, then mastered ones. The winbar gives the goal and
a key limit:

```
1/5  Go to line 6  (max 3 keys)  <CR> restart  <Tab> skip  q quit
```

An exercise is solved when you reach the goal in Normal mode, within the limit and without typing
the old habit. Reaching it the slow way reloads the exercise and shows the better keys. Every key
counts toward the limit, so after a mistake press `<CR>` to start over. After the last exercise, a
summary lists each one with its answer.

Practice works without `setup()`, while sensei is disabled and with `stats = false`. Keys typed in
the practice buffer give no hints and do not change your stats or scores, and results are not
saved.

Autopairs or completion plugins can change what an Insert mode exercise types; press `<Tab>` to
skip it.

## Discovery

`:Sensei learn` suggests one Normal mode command you hardly ever use, chosen from the commands
you already use. If you often change words with `cw`, for example, it can suggest `ci"`. It shows
what the command does, why it was picked and how often you have used it; `q` closes it.

It needs 300 recorded commands. A command counts as learned after 5 uses, and until then a lesson
you have started comes first. `:Sensei stats` names the current one on its "New to you" line.
There are no notifications.

It only reads the all-time counts in your stats, so it can suggest something you already do
through a plugin or a custom mapping.

## Data and privacy

Stats are stored locally in `stdpath("data")/sensei/stats.json`. The file holds command names,
counts and scores, not the text you edit or type. Command and hint counts are also kept per week,
for the newest 8 weeks you used sensei. Nothing is sent anywhere.

Set `stats = false` to record nothing, or run `:Sensei reset` to delete the file.

Muted hint ids are kept in `stdpath("data")/sensei/mutes.json`, also with `stats = false`, and
`:Sensei reset` leaves them.

## Lua API

```lua
local sensei = require("sensei")

sensei.setup(opts)
sensei.enable()
sensei.disable()
sensei.stats()
sensei.reset_stats()
sensei.practice()
sensei.learn()
sensei.why()
sensei.mute(id)   -- id is optional
sensei.unmute(id) -- id is optional
```

## Development

Requires [stylua](https://github.com/JohnnyMorganz/StyLua) and
[selene](https://github.com/Kampfkarren/selene) for linting.

```sh
make deps                              # fetch test dependencies
make test                              # run all tests
make test-file FILE=tests/test_x.lua   # run one test file
make lint                              # lint and check formatting
make fmt                               # format
make verify                            # lint and test
```

See [docs/architecture.md](docs/architecture.md) for how the pieces fit together,
[docs/conventions.md](docs/conventions.md) for code conventions and
[docs/decisions](docs/decisions/) for design decisions.

## License

[MIT](LICENSE)

if vim.g.loaded_sensei then
  return
end
vim.g.loaded_sensei = true

local subcommands = { "enable", "disable", "stats", "reset", "practice", "learn", "why", "mute", "unmute" }
-- The subcommands that take a hint id.
local takes_id = { mute = true, unmute = true }

vim.api.nvim_create_user_command("Sensei", function(args)
  local sub, id = args.fargs[1], args.fargs[2]
  -- Extra arguments fall through to the usage warning.
  if #args.fargs > (takes_id[sub] and 2 or 1) then
    sub = nil
  end
  if sub == "enable" then
    require("sensei").enable()
  elseif sub == "disable" then
    require("sensei").disable()
  elseif sub == "stats" then
    require("sensei").stats()
  elseif sub == "reset" then
    require("sensei").reset_stats()
    vim.notify("[sensei] stats cleared")
  elseif sub == "practice" then
    require("sensei").practice()
  elseif sub == "learn" then
    require("sensei").learn()
  elseif sub == "why" then
    require("sensei").why()
  elseif sub == "mute" then
    require("sensei").mute(id)
  elseif sub == "unmute" then
    require("sensei").unmute(id)
  else
    vim.notify(
      "[sensei] usage: :Sensei enable|disable|stats|reset|practice|learn|why|mute [id]|unmute [id]",
      vim.log.levels.WARN
    )
  end
end, {
  nargs = "+",
  desc = "Control sensei and view its stats",
  complete = function(arglead, cmdline, cursorpos)
    -- The words already typed after the command, without the one being completed.
    local rest = cmdline:sub(1, cursorpos):match("Sen%a*!?%s+(.*)$") or ""
    local done = vim.split(rest:sub(1, #rest - #arglead), "%s+", { trimempty = true })
    local items = {}
    if #done == 0 then
      items = subcommands
    elseif #done == 1 and done[1] == "mute" then
      items = require("sensei.why").ids()
    elseif #done == 1 and done[1] == "unmute" then
      items = require("sensei.mute").list()
    end
    return vim.tbl_filter(function(s)
      return vim.startswith(s, arglead)
    end, items)
  end,
})

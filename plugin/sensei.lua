if vim.g.loaded_sensei then
  return
end
vim.g.loaded_sensei = true

local subcommands = { "enable", "disable", "stats", "reset", "practice", "learn" }

vim.api.nvim_create_user_command("Sensei", function(args)
  local sub = args.fargs[1]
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
  else
    vim.notify("[sensei] usage: :Sensei enable|disable|stats|reset|practice|learn", vim.log.levels.WARN)
  end
end, {
  nargs = 1,
  desc = "Control sensei and view its stats",
  complete = function(arglead)
    return vim.tbl_filter(function(s)
      return vim.startswith(s, arglead)
    end, subcommands)
  end,
})

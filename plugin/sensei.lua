if vim.g.loaded_sensei then
  return
end
vim.g.loaded_sensei = true

local subcommands = { "enable", "disable" }

vim.api.nvim_create_user_command("Sensei", function(args)
  local sub = args.fargs[1]
  if sub == "enable" then
    require("sensei").enable()
  elseif sub == "disable" then
    require("sensei").disable()
  else
    vim.notify("[sensei] usage: :Sensei enable|disable", vim.log.levels.WARN)
  end
end, {
  nargs = 1,
  desc = "Enable or disable sensei",
  complete = function(arglead)
    return vim.tbl_filter(function(s)
      return vim.startswith(s, arglead)
    end, subcommands)
  end,
})

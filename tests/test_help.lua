local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local tags

---Build the tags in a temporary copy, leaving the repository untouched.
local function build_tags()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  assert(vim.uv.fs_copyfile("doc/sensei.txt", dir .. "/sensei.txt"))
  vim.cmd.helptags(dir)
  local found = {}
  for _, line in ipairs(vim.fn.readfile(dir .. "/tags")) do
    found[line:match("^[^\t]+")] = true
  end
  return found
end

local T = new_set({
  hooks = {
    pre_once = function()
      vim.cmd("runtime plugin/sensei.lua")
      tags = build_tags()
    end,
  },
})

local function missing(names)
  return vim.tbl_filter(function(name)
    return not tags[name]
  end, names)
end

T["has the main tags"] = function()
  eq(missing({ "sensei", "sensei-api", "sensei-health" }), {})
end

T["documents every option"] = function()
  local names = vim.tbl_map(function(key)
    return "sensei-config-" .. key
  end, vim.tbl_keys(require("sensei.config").defaults))
  eq(missing(names), {})
end

T["documents every subcommand"] = function()
  local subcommands = vim.fn.getcompletion("Sensei ", "cmdline")
  eq(#subcommands > 0, true)
  local names = vim.tbl_map(function(sub)
    return ":Sensei-" .. sub
  end, subcommands)
  eq(missing(names), {})
end

return T

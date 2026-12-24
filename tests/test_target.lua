local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local target = require("sensei.target")

local function keys(targets)
  return vim.tbl_map(function(t)
    return t.keys
  end, targets)
end

-- `}`/`{` over a whole buffer given as a list of lines.
local function vertical(buf, from, to)
  local lines = vim.list_slice(buf, math.min(from, to), math.max(from, to))
  return keys(target.vertical(from, to, #buf, lines))
end

local function horizontal(line, from, to)
  return keys(target.horizontal(line, from, to))
end

local T = new_set()

T["vertical"] = new_set()

local BUF = { "a", "b", "", "c", "  ", "d", "", "", "e", "", "f", "", "g", "h" }

T["vertical"]["names gg and G"] = function()
  eq(vertical({ "a", "b", "c" }, 3, 1), { "gg", "{" })
  eq(vertical({ "a", "b", "c" }, 1, 3), { "G", "}" })
end

T["vertical"]["counts paragraphs"] = function()
  eq(vertical(BUF, 1, 3), { "}" })
  eq(vertical(BUF, 1, 7), { "2}" })
  eq(vertical(BUF, 1, 10), { "3}" })
  eq(vertical(BUF, 1, 12), {})
  eq(vertical(BUF, 14, 12), { "{" })
  eq(vertical(BUF, 14, 8), { "3{" })
end

T["vertical"]["does not treat a whitespace-only line as empty"] = function()
  eq(vertical(BUF, 4, 5), {})
  eq(vertical(BUF, 4, 7), { "}" })
end

T["vertical"]["skips the empty lines it starts on"] = function()
  eq(vertical(BUF, 7, 10), { "}" })
  eq(vertical(BUF, 7, 8), {})
  eq(vertical(BUF, 8, 3), { "{" })
end

T["vertical"]["finds nothing inside a paragraph"] = function()
  eq(vertical(BUF, 1, 2), {})
  eq(vertical(BUF, 4, 4), {})
end

T["vertical"]["reports the parser id"] = function()
  eq(target.vertical(1, 7, 14, vim.list_slice(BUF, 1, 7)), { { keys = "2}", id = "}" } })
end

T["horizontal"] = new_set()

T["horizontal"]["names 0, ^ and $"] = function()
  eq(horizontal("  ab cd", 5, 0), { "0" })
  eq(horizontal("  ab cd", 6, 2)[1], "^")
  eq(horizontal("ab cd", 0, 4)[1], "$")
  eq(horizontal("ab cé", 0, 4)[1], "$")
end

T["horizontal"]["names word motions"] = function()
  eq(horizontal("foo bar baz qux", 0, 4), { "w", "fb" })
  eq(horizontal("foo bar baz qux", 0, 6), { "fr", "2e" })
  eq(horizontal("foo bar baz qux", 0, 8), { "2w" })
  eq(horizontal("foo bar baz qux", 12, 4), { "2b" })
end

T["horizontal"]["splits punctuation from words"] = function()
  eq(horizontal("foo.bar x", 0, 3), { "w", "f.", "2e" })
  eq(horizontal("foo.bar x", 6, 4), { "b", "Fb" })
end

T["horizontal"]["takes only the first occurrence for f"] = function()
  eq(horizontal("abcxdexg", 0, 3), { "fx" })
  eq(horizontal("abcxdexg", 0, 6), {})
  eq(horizontal("abcxdexg", 7, 3), {})
end

T["horizontal"]["names a blank for f"] = function()
  eq(horizontal("abc def", 0, 3), { "f<Space>" })
end

T["horizontal"]["compares characters but takes byte columns"] = function()
  -- "é" and "ñ" are two bytes each.
  eq(horizontal("éé ñandú fin", 0, 5), { "w", "fñ" })
  eq(horizontal("éé ñandú fin", 5, 0), { "0", "^", "b" })
end

T["horizontal"]["returns nothing without a match"] = function()
  eq(horizontal("aaaaaaaa", 0, 4), {})
  eq(horizontal("abc", 0, 0), {})
  eq(horizontal("é", 1, 0), {})
end

T["find"] = new_set({
  hooks = {
    pre_case = function()
      vim.cmd("enew!")
      vim.api.nvim_buf_set_lines(0, 0, -1, false, { "a", "b", "c", "d", "e", "", "f", "g" })
    end,
    post_case = function()
      pcall(vim.keymap.del, "n", "}")
      vim.cmd("silent! only")
    end,
  },
})

local function cursor(lnum, col)
  vim.api.nvim_win_set_cursor(0, { lnum, col or 0 })
end

-- Mark at `from`, move to `to` and ask for the target of a run of `count` `key`s.
local function find(from, to, key, count)
  local slot = {}
  cursor(unpack(from))
  target.mark(slot)
  cursor(unpack(to))
  local found = target.find(slot, { key = key, count = count })
  return found and found.keys
end

T["find"]["returns the first candidate"] = function()
  eq(find({ 1 }, { 6 }, "j", 5), "}")
  eq(find({ 8 }, { 1 }, "k", 7), "gg")
end

T["find"]["skips a mapped motion"] = function()
  vim.keymap.set("n", "}", "j")
  eq(find({ 1 }, { 6 }, "j", 5), nil)
  vim.api.nvim_buf_set_lines(0, 6, -1, false, {})
  eq(find({ 1 }, { 6 }, "j", 5), "G")
end

T["find"]["needs the distance and direction of the run"] = function()
  eq(find({ 1 }, { 6 }, "j", 4), nil)
  eq(find({ 1 }, { 6 }, "k", 5), nil)
  eq(find({ 1 }, { 6 }, "l", 5), nil)
end

T["find"]["counts characters for h and l"] = function()
  vim.api.nvim_buf_set_lines(0, 0, 2, false, { "éééé fin", "abcd efg" })
  eq(find({ 1, 0 }, { 1, 9 }, "l", 5), "w")
  eq(find({ 1, 9 }, { 1, 0 }, "h", 5), "0")
  eq(find({ 1, 0 }, { 1, 9 }, "l", 9), nil)
  eq(find({ 1, 0 }, { 2, 5 }, "l", 5), nil)
end

T["find"]["gives up when the text, buffer or window changed"] = function()
  local result = { key = "j", count = 5 }
  local function moved(change)
    local slot = {}
    cursor(1)
    target.mark(slot)
    cursor(6)
    change()
    return target.find(slot, result)
  end
  eq(moved(function() end).keys, "}")
  eq(
    moved(function()
      vim.api.nvim_buf_set_lines(0, 7, 8, false, { "x" })
    end),
    nil
  )
  eq(
    moved(function()
      vim.cmd("split")
    end),
    nil
  )
  eq(
    moved(function()
      vim.cmd("enew!")
    end),
    nil
  )
end

T["find"]["gives up on a long line"] = function()
  vim.api.nvim_buf_set_lines(0, 0, 1, false, { "a " .. ("b"):rep(10000) })
  eq(find({ 1, 0 }, { 1, 2 }, "l", 2), nil)
end

T["find"]["gives up on an error"] = function()
  eq(target.find({}, { key = "j" }), nil)
end

return T

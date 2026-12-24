local M = {}

---@type table<string, boolean>
local muted = {}
local loaded = false

---@return string
function M.path()
  return vim.fs.joinpath(vim.fn.stdpath("data"), "sensei", "mutes.json")
end

---A missing file is an empty set; bad content warns and returns nil.
---@param file string
---@return table<string, boolean>?
local function read_file(file)
  local fd = io.open(file, "r")
  if not fd then
    return {}
  end
  local raw = fd:read("*a")
  fd:close()
  local ok, data = pcall(vim.json.decode, raw)
  if not ok or type(data) ~= "table" or data.version ~= 1 or type(data.muted) ~= "table" then
    vim.notify("[sensei] mutes file is corrupt or has an unknown version; leaving it alone", vim.log.levels.WARN)
    return nil
  end
  local set = {}
  for id, value in pairs(data.muted) do
    if type(id) == "string" and value == true then
      set[id] = true
    end
  end
  return set
end

---@param file string
---@param set table<string, boolean>
---@return boolean ok
local function write_file(file, set)
  if not pcall(vim.fn.mkdir, vim.fs.dirname(file), "p") then
    return false
  end
  local fd = io.open(file, "w")
  if not fd then
    return false
  end
  local data = { version = 1, muted = next(set) and set or vim.empty_dict() }
  local ok = fd:write(vim.json.encode(data))
  fd:close()
  return ok ~= nil
end

---Read the muted ids from the file into memory.
---@param file? string
function M.load(file)
  muted = read_file(file or M.path()) or {}
  loaded = true
end

---Hot path: a table lookup only.
---@param id string
---@return boolean
function M.is_muted(id)
  return muted[id] == true
end

---Change one id in the file, keeping what other instances wrote.
---@param id string
---@param value boolean
---@param file? string
---@return boolean ok
function M.set(id, value, file)
  file = file or M.path()
  local set = read_file(file)
  if not set then
    return false
  end
  set[id] = value or nil
  if not write_file(file, set) then
    return false
  end
  muted = set
  loaded = true
  return true
end

---@return string[]
function M.list()
  if not loaded then
    M.load()
  end
  local ids = vim.tbl_keys(muted)
  table.sort(ids)
  return ids
end

return M

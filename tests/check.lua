-- Command-line test runner for machines without LOVE (CI, cloud environments).
-- Run from the project root: luajit tests/check.lua
-- Exit code 0 = every test passed, 1 = a test failed or the suite could not load.
-- A few tests look for files on disk through love.filesystem. Give them the same calls over plain io.
-- Nothing else of LOVE is stood in for, so code that draws or plays sound still sees none of it.
if not love then
  local tmp = os.getenv("TMPDIR") or os.getenv("TEMP") or "/tmp"
  local function read(path)
    local f = io.open(path, "rb"); if not f then return nil end
    local t = f:read("*a"); f:close(); return t
  end
  love = { filesystem = {
    read = read,
    load = function(path) return loadfile(path) end,
    getInfo = function(path) local f = io.open(path, "rb"); if f then f:close(); return { type = "file" } end end,
    getSaveDirectory = function() return tmp end,
    createDirectory = function(name) os.execute('mkdir "' .. tmp .. "/" .. name .. '"'); return true end,
    remove = function(name) return os.remove(tmp .. "/" .. name) end,
  } }
end
local ok, passed = pcall(dofile, "tests/run.lua")
if not ok then
  io.stderr:write("Test suite failed to load: " .. tostring(passed) .. "\n")
  os.exit(1)
end
os.exit(passed and 0 or 1)

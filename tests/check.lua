-- Command-line test runner for machines without LOVE (CI, cloud environments).
-- Run from the project root: luajit tests/check.lua
-- Exit code 0 = every test passed, 1 = a test failed or the suite could not load.
local ok, passed = pcall(dofile, "tests/run.lua")
if not ok then
  io.stderr:write("Test suite failed to load: " .. tostring(passed) .. "\n")
  os.exit(1)
end
os.exit(passed and 0 or 1)

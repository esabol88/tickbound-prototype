-- A route: a playthrough written down as bridge commands (src/playtest.lua), replayed with no one watching.
-- `lovec . --route tests/prologue_route.txt` plays it and exits 0 if it reached the end, 1 if not: a check of
-- the whole path through main.lua that costs no one anything.
--
-- A route file, one step a line (blank lines and lines starting with # are skipped):
--   <commands>             sent as one batch (as to the bridge: "n 3; e 2; choose 1")
--   until <text> | <cmds>  send <cmds> again and again until an answer holds <text> (at most 80 times)
--   expect <text>          the last answer must hold <text>, or the route fails
local Playtest = require("src.playtest")
local Route = {}

function Route.start(path, quit)
  local lines = {}
  for l in (love.filesystem.read(path) or ""):gmatch("[^\r\n]+") do
    if l:match("%S") and not l:match("^%s*#") then lines[#lines + 1] = l end
  end
  local i, tries = 1, 0
  local function fail(why, text)
    print(("ROUTE FAIL at step %d (%s): %s"):format(i, lines[i] or "end", why))
    print(text or "")
    quit(1)
  end
  Playtest.onEmit = function(text)
    while true do
      local l = lines[i]
      if not l then print(("ROUTE PASS: %d steps"):format(#lines)); quit(0); return end
      local want = l:match("^expect%s+(.+)$")
      local untilText, cmds = l:match("^until%s+(.-)%s*|%s*(.+)$")
      if want then
        if not text:find(want, 1, true) then return fail("expected \"" .. want .. "\"", text) end
        i = i + 1
      elseif untilText then
        if text:find(untilText, 1, true) then i, tries = i + 1, 0
        else
          tries = tries + 1
          if tries > 80 then return fail("never saw \"" .. untilText .. "\"", text) end
          Playtest.push(cmds); return
        end
      else
        i = i + 1
        Playtest.push(l); return
      end
    end
  end
end

return Route

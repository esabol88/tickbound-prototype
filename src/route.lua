-- A route: a playthrough written down as bridge commands (src/playtest.lua), replayed with no one watching.
-- `lovec . --route tests/prologue_route.txt` plays it and exits 0 if it reached the end, 1 if not: a check of
-- the whole path through main.lua that costs no one anything. Add --transcript <file> to write down what a
-- player saw on the way (Route.transcriber), for one cheap read by a tester (README, "Playtesting").
--
-- A route file, one step a line (blank lines and lines starting with # are skipped):
--   <commands>             sent as one batch (as to the bridge: "n 3; e 2; choose 1")
--   until <text> | <cmds>  send <cmds> again and again until an answer holds <text> (at most 80 times);
--                          "until <a> || <b> | <cmds>" stops at either
--   expect <text>          the last answer must hold <text>, or the route fails
local Playtest = require("src.playtest")
local Route = {}

-- The transcript (--transcript <file>): what a player saw and did, in order, for a reader to judge in one pass.
-- Each answer adds only its new lines, with the map, the people list, the war board's places and the key help
-- left out; each command the route sent is a line starting with ">".
local SKIP = { "^SEQ ", "^MAP ", "^  |", "^Other ground", "^YOU:", "^Send:", "^Keys:", "^key a", "^END",
  "^RECENT:", "^LOG:", "^  %u [^%l]", "^  %u %l", "^CURSOR:", "^KEEP:", "^WALL ", "^  place ", "^  ground ",
  "^%(", "^Brief answers", "^  host " }
local function keep(l)
  if not l:match("%S") then return false end
  for _, p in ipairs(SKIP) do if l:match(p) then return false end end
  return true
end
function Route.transcriber(file)
  local f = assert(io.open(file, "w"))
  local last, logged = {}, {} -- logged: every log line written, so an old log shown again is not news
  local T = {}
  local lastSent, times = nil, 0
  local function flushSent() if lastSent then f:write("> ", lastSent, times > 1 and (" (x" .. times .. ")") or "", "\n") end; lastSent = nil end
  function T.sent(cmds) -- the same command again and again is one line: "> space (x43)"
    if cmds == lastSent then times = times + 1 else flushSent(); lastSent, times = cmds, 1 end
  end
  function T.saw(text)
    local now, log, inLog, goal, wrote = {}, {}, false, nil, false
    for l in (text .. "\n"):gmatch("(.-)\n") do
      now[l] = true
      if l == "RECENT:" or l == "LOG:" then inLog = true
      elseif not l:match("^  ") then inLog = false end
      goal = goal or l:match("^GOAL: (.*)$")
      local line = (l:gsub("^  ", ""))
      if keep(l) and not last[l] and line ~= goal then
        if not wrote then flushSent(); wrote = true end
        if inLog then
          if not logged[line] then logged[line] = true; log[#log + 1] = line end -- (the log comes oldest first)
        else f:write(line, "\n") end
      end
    end
    for _, l in ipairs(log) do f:write(l, "\n") end
    last = now
    f:flush()
  end
  function T.close() flushSent(); f:close() end
  return T
end

function Route.start(path, quit, transcript)
  local lines = {}
  for l in (love.filesystem.read(path) or ""):gmatch("[^\r\n]+") do
    if l:match("%S") and not l:match("^%s*#") then lines[#lines + 1] = l end
  end
  if #lines == 0 then print("ROUTE FAIL: no steps in " .. path); quit(1); return end
  local i, tries = 1, 0
  local function fail(why, text)
    print(("ROUTE FAIL at step %d (%s): %s"):format(i, lines[i] or "end", why))
    print(text or "")
    quit(1)
  end
  local T = transcript and Route.transcriber(transcript)
  if T then Playtest.recent = 14 end -- a transcript keeps every line of a busy moment
  local send = function(cmds, repeated)
    -- a repeated step is written as its first command (the rest are its fallbacks: "choose strike; choose spare")
    if T and not cmds:match("^wait") then T.sent(repeated and cmds:match("^[^;]+") or cmds) end
    Playtest.push(cmds)
  end
  local done = quit
  quit = function(code) if T then T.close() end; done(code) end
  Playtest.onEmit = function(text)
    if T then T.saw(text) end
    while true do
      local l = lines[i]
      if not l then print(("ROUTE PASS: %d steps"):format(#lines)); quit(0); return end
      local want = l:match("^expect%s+(.+)$")
      local untilText, cmds = l:match("^until%s+(.+)%s+|%s+(.-)$") -- (split at the last " | ")
      if want then
        if not text:find(want, 1, true) then return fail("expected \"" .. want .. "\"", text) end
        i = i + 1
      elseif untilText then
        local seen = false -- "until A || B | cmds": either text ends the repeat
        for alt in (untilText .. " || "):gmatch("(.-)%s*||%s*") do if alt ~= "" and text:find(alt, 1, true) then seen = true end end
        if seen then i, tries = i + 1, 0
        else
          tries = tries + 1
          if tries > 80 then return fail("never saw \"" .. untilText .. "\"", text) end
          send(cmds, true); return
        end
      else
        i = i + 1
        send(l); return
      end
    end
  end
end

return Route

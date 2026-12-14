-- The playtest bridge: lets a program (a browser agent, a script, Claude) play by text instead of by pixels.
-- On with `--playtest` (the web page passes it for ?playtest=1). Commands come in as lines of text; after they
-- have all run and the game has settled, the state goes out as text.
--
--   In:  the file playtest_in.txt in the bridge's folder (the web page's panel writes it), read and removed each
--        frame. One command a line, or several on a line split by ";".
--   Out: print() lines, each starting "@@PT " and ending with "@@PT END" (the web page's panel shows them),
--        and the same text in playtest_out.txt in the bridge's folder. Its first line is "SEQ <n>", counting up
--        from 0 at every answer, so a program can tell a fresh answer from one left over.
--   The folder: the save folder (%APPDATA%\LOVE\scyld on Windows), or any folder the program can write to,
--        given as `--playtest-dir <folder>`. At start the game says where it is listening, in the lines
--        "@@PT DIR <folder>" and "@@PT READY <folder>", and in the file playtest_ready.txt in that folder.
--
-- Commands (case does not matter):
--   state                    say where things stand (also sent after every batch)
--   n | s | e | w [count]    step north, south, east or west (count steps; bumping a person talks to them)
--   wait [count]             let a turn pass
--   choose <n>               pick choice n of a popup, or the menu entry with key n
--   type <text>              type text (the captain's name), then use "enter"
--   enter | space | esc | tab | back
--   key <name>               any LOVE key name, for anything else (the war board: key a, key m, ...)
--   help                     this list
local Playtest = { on = false, queue = {}, log = {}, IN = "playtest_in.txt", OUT = "playtest_out.txt",
  READY = "playtest_ready.txt", seq = 0 }

-- The bridge's files: through love.filesystem in the save folder, or plain io in Playtest.dir.
local function path(name) return Playtest.dir .. "/" .. name end
function Playtest.read(name)
  if Playtest.dir then
    local f = io.open(path(name), "rb"); if not f then return nil end
    local t = f:read("*a"); f:close(); return t
  end
  local fs = love and love.filesystem
  if fs and fs.getInfo(name) then return fs.read(name) end
end
function Playtest.write(name, text)
  if Playtest.dir then
    local f = io.open(path(name), "wb"); if f then f:write(text); f:close() end
  elseif love and love.filesystem then pcall(love.filesystem.write, name, text) end
end
function Playtest.remove(name)
  if Playtest.dir then os.remove(path(name))
  elseif love and love.filesystem then love.filesystem.remove(name) end
end
function Playtest.where()
  return Playtest.dir or (love and love.filesystem and love.filesystem.getSaveDirectory()) or "?"
end
-- Start listening: clear old commands, say where.
function Playtest.start()
  Playtest.on, Playtest.pending = true, true
  Playtest.remove(Playtest.IN)
  local w = Playtest.where()
  print("@@PT DIR " .. w) -- the web page's panel writes its commands there
  print("@@PT READY " .. w)
  Playtest.write(Playtest.READY, "READY " .. w .. "\nWrite commands to playtest_in.txt here; answers come in playtest_out.txt.\n")
end

local DIRS = { n = "up", north = "up", up = "up", s = "down", south = "down", down = "down",
  e = "right", east = "right", right = "right", w = "left", west = "left", left = "left" }
local KEYS = { enter = "return", ["return"] = "return", space = "space", esc = "escape", escape = "escape",
  tab = "tab", back = "backspace", backspace = "backspace" }

local HELP = [[Commands: state | n, s, e, w [count] (step; bump a person to talk) | wait [count] | choose <n or words> |
type <text> then enter | enter | space | esc | tab | back | key <LOVE key name> | go <name> (walk to someone and bump them) | to <x> <y> | fight (the nearest enemy, until none is
in sight) | brief [off] | shot (save the screen as shot.png) | help.
Several at once: split them with ";" (for example: n 3; e 2; choose 1).]]

-- Text with the game's colour codes ({c1}, {white}) taken out.
local function plain(t) return (tostring(t or ""):gsub("{[%w_]+}", "")) end

function Playtest.push(text)
  Playtest.warnedPopup = nil -- a new batch: warn again if it walks into a popup
  for line in tostring(text):gmatch("[^\r\n;]+") do
    local words = {}
    for w in line:gmatch("%S+") do words[#words + 1] = w end
    if #words > 0 then
      local verb = words[1]:lower()
      local n = tonumber(words[2])
      if DIRS[verb] then
        for _ = 1, math.max(1, math.min(n or 1, 50)) do Playtest.queue[#Playtest.queue + 1] = { kind = "key", key = DIRS[verb], step = true, walk = true } end
      elseif verb == "wait" then
        for _ = 1, math.max(1, math.min(n or 1, 50)) do Playtest.queue[#Playtest.queue + 1] = { kind = "key", key = "space", step = true, walk = true } end
      elseif verb == "choose" or verb == "pick" or tonumber(verb) then
        local k = tonumber(verb) and verb or words[2]
        if k and not tonumber(k) then -- choose <words>: the option whose label holds them (a route survives reordering)
          Playtest.queue[#Playtest.queue + 1] = { kind = "label", text = line:match("^%s*%S+%s+(.-)%s*$"):lower() }
        elseif k then Playtest.queue[#Playtest.queue + 1] = { kind = "key", key = k:lower() } end
      elseif verb == "type" then
        Playtest.queue[#Playtest.queue + 1] = { kind = "type", text = line:match("^%s*%S+%s(.*)$") or "" }
      elseif KEYS[verb] then
        Playtest.queue[#Playtest.queue + 1] = { kind = "key", key = KEYS[verb] }
      elseif verb == "key" and words[2] then
        Playtest.queue[#Playtest.queue + 1] = { kind = "key", key = words[2]:lower() }
      elseif verb == "go" and words[2] then
        -- go <name>: walk to the nearest person whose name holds <name> (or "enemy") and bump them.
        Playtest.queue[#Playtest.queue + 1] = { kind = "go", target = line:match("^%s*%S+%s+(.-)%s*$"):lower(), left = 80, step = true, walk = true }
      elseif verb == "to" and tonumber(words[2]) and tonumber(words[3]) then
        -- to <x> <y>: walk to a tile and step into it (a door, a log pile, the road out).
        Playtest.queue[#Playtest.queue + 1] = { kind = "go", tile = { x = tonumber(words[2]), y = tonumber(words[3]) }, left = 120, step = true, walk = true }
      elseif verb == "fight" then
        -- fight: go to the nearest enemy and strike it until none is in sight.
        Playtest.queue[#Playtest.queue + 1] = { kind = "go", target = "enemy", left = 120, fight = true, step = true, walk = true }
      elseif verb == "shot" then
        -- shot: save the screen as shot.png beside the answers (to look at, not to read).
        Playtest.queue[#Playtest.queue + 1] = { kind = "shot" }
      elseif verb == "brief" then
        -- brief on: each answer is only what changed (no map unless asked with "state"); brief off: everything.
        Playtest.brief = words[2] ~= "off"
        Playtest.queue[#Playtest.queue + 1] = { kind = "note", text = "Brief answers " .. (Playtest.brief and "on." or "off.") }
      elseif verb == "state" or verb == "look" then
        Playtest.queue[#Playtest.queue + 1] = { kind = "state" }
      elseif verb == "help" then
        Playtest.queue[#Playtest.queue + 1] = { kind = "note", text = HELP }
      else
        Playtest.queue[#Playtest.queue + 1] = { kind = "note", text = "Unknown command: " .. line .. "\n" .. HELP }
      end
    end
  end
  Playtest.pending = true
end

---------------------------------------------------------------------------
-- The state, as text.
---------------------------------------------------------------------------
local FIXED = { floor = ".", wall = "#", door_open = "+", door_closed = "+", snow = ",", trail = ":", grass = ",",
  forest_snow = "T", forest = "T", water = "~", ice = "_" }
local SYMBOLS = "abcdfghijklmopqrsuvxyz0123456789"

local function mapView(game, R)
  local W, p = game.world, game.player
  local RX, RY = 9, 6
  local legend, symFor, used = {}, {}, 0
  local actors, letter = {}, 0
  local rows = {}
  for y = p.y - RY, p.y + RY do
    local row = {}
    for x = p.x - RX, p.x + RX do
      local ch = " "
      if W:inBounds(x, y) and W:isSeen(x, y) then
        local id = W:terrainId(x, y)
        local name = plain(W:terrain(x, y).name or id)
        ch = FIXED[id]
        if not ch then
          if not symFor[name] then
            used = used + 1
            symFor[name] = SYMBOLS:sub(used, used) ~= "" and SYMBOLS:sub(used, used) or "?"
            legend[#legend + 1] = symFor[name] .. " " .. name
              .. (W:canEnter(p, x, y) and "" or " (blocks)")
          end
          ch = symFor[name]
        end
        local a = W:actorAt(x, y)
        if a and a.is_player then ch = "@"
        elseif a and not a.dead and W:isVisible(x, y) then
          letter = letter + 1
          ch = string.char(64 + math.min(letter, 26))
          local dx, dy = x - p.x, y - p.y
          local where = {}
          if dy ~= 0 then where[#where + 1] = math.abs(dy) .. (dy < 0 and " north" or " south") end
          if dx ~= 0 then where[#where + 1] = math.abs(dx) .. (dx < 0 and " west" or " east") end
          actors[#actors + 1] = ("%s %s%s, %s, health %d"):format(ch, plain(a.name or a.def.name or "someone"),
            a.npc and (" (" .. a.npc .. ")") or "", R.hostile(p, a) and "HOSTILE" or "not hostile",
            a.health or 0) .. " - " .. table.concat(where, ", ")
        end
      end
      row[#row + 1] = ch
    end
    rows[#rows + 1] = table.concat(row)
  end
  return rows, legend, actors
end

-- ctx: { game, board, ui, splash, intro, R }
-- The war board as text: the keep, the orders left, the cursor, and wall by wall who stands where and what
-- comes at them, so a program can play it with judgement and not blind.
function Playtest.boardState(b, ui, add)
  local function unit(u)
    if not u then return "empty" end
    local t = ("%s (%s), %d/%d strength, %d pips"):format(plain(u.name or "?"), plain(u.def and u.def.name or "?"),
      math.floor((u.health or 0) + 0.5), math.floor((u.max or u.health or 0) + 0.5), b:pips(u))
    if u.recruit and u.recruit.ability then t = t .. ", ability: " .. tostring(u.recruit.ability) end
    if u.second then t = t .. ", second: " .. plain(u.second.name or "?") end
    return t
  end
  local function bands(list)
    local out = {}
    for _, e in ipairs(list) do
      out[#out + 1] = ("%s x%d (%d health)%s"):format(plain(e.name or "?"), e.count or 1, math.floor((e.health or 0) + 0.5),
        e.champion and (", led by " .. plain(e.champion)) or "")
    end
    return #out > 0 and table.concat(out, "; ") or "none"
  end
  add(("KEEP: %d/%d. Wave %s. Orders left this round: %s."):format(math.floor(b.keep.health + 0.5), b.keep.max,
    tostring(b.wave or 0), tostring(b.points or 0)))
  if ui.bw then
    add(("CURSOR: wall %d, %s %d%s"):format(ui.bw, ui.bf and "ground in front, place" or "walkway, place", ui.bs or 1,
      ui.held and ("; holding " .. plain(ui.held.name or "?")) or ""))
  end
  for wi, w in ipairs(b.walls) do
    local lost = (b.lost or 0) >= wi
    add(("WALL %d, %s: %s%d/%d"):format(wi, plain(w.name or "?"), lost and "LOST, " or "", math.floor((w.hp or 0) + 0.5), w.max_hp or 0))
    if not lost then
      for si = 1, w.size do
        local tag = si == 1 and " (outer end, vanguard, ladder)" or (si <= b:ladderCount(wi) and " (ladder)" or "")
        add(("  place %d%s: %s"):format(si, tag, unit(b:unitAt(wi, si))))
      end
      if w.field then
        for si = 1, w.field.size do add(("  ground in front, place %d: %s"):format(si, unit(b:unitAt(wi, si, true)))) end
      end
      local top, foot, ground = b:column(wi)
      if #top + #foot + #ground > 0 then
        add("  host on the wall: " .. bands(top)); add("  host at the foot: " .. bands(foot)); add("  host crossing: " .. bands(ground))
      end
    end
  end
end

function Playtest.state(ctx)
  local out = {}
  local function add(s) out[#out + 1] = s end
  local ui, game, board = ctx.ui, ctx.game, ctx.board
  if ctx.splash or ctx.intro then
    add("SCREEN: opening (studio splash or cutscene). Send: esc")
    return table.concat(out, "\n")
  end
  if ui.nameEntry then
    add("SCREEN: name your captain. Typed so far: \"" .. ui.nameEntry.text .. "\"")
    add("Send: type <name>; enter   (enter alone uses the default name)")
    return table.concat(out, "\n")
  end
  if ui.overlay == "prompt" and ui.prompt then
    local p = ui.prompt.p
    add("SCREEN: popup - " .. plain(p.title))
    if p.text then add(plain(p.text)) end
    for i, o in ipairs(p.options or {}) do
      add(("  choose %d: %s%s%s"):format(i, plain(o.label), o.detail and (" - " .. plain(o.detail)) or "",
        o.disabled and " (not available)" or ""))
    end
    add("Send: choose <n>")
  elseif ui.overlay == "title" then
    add("SCREEN: title menu" .. (ui.titlePage and (" (" .. ui.titlePage .. ")") or ""))
    for i, e in ipairs(ui.titleMenu or {}) do
      add(("  choose %s: %s%s"):format(e.key or i, plain(e.name), e.sub and (" - " .. plain(e.sub)) or ""))
    end
    add("Send: choose <key>   (esc goes back)")
  elseif board then
    add("SCREEN: war board (siege). Phase: " .. tostring(board.phase))
    Playtest.boardState(board, ui, add)
    add("LOG:")
    for i = math.max(1, #board.log - (Playtest.recent or 6) + 1), #board.log do add("  " .. plain(board.log[i])) end
    add("Keys: space = go on / next action; enter = pick up or put down a unit; arrows (key left/right/up/down) move the cursor;")
    add("key a / key s = abilities, key m = repair, key o = fitting, key f = change fitting. space again when the siege ends.")
  elseif ui.overlay then
    add("SCREEN: " .. tostring(ui.overlay) .. ". Send: esc (or key r to start again)")
  end
  if game and game.player and game.world and not board and ui.overlay ~= "title" then
    local p, R = game.player, ctx.R
    local where = game.world.def and game.world.def.name or "?"
    local hud = game.mode.hud and plain(game.mode.hud(game)) or ""
    add("")
    add(("PLACE: %s%s"):format(plain(where), hud ~= "" and (" - " .. hud) or ""))
    local goals = game.mode.trip and game.mode.trip(game) or {}
    if type(goals) == "table" and goals[1] then add("GOAL: " .. plain(table.concat(goals, " / "))) end
    if R then
      add(("YOU: %s at x=%d y=%d. Health %d/%d, poise %d/%d"):format(plain((game.pro and game.pro.name) or (game.run and game.run.hero and game.run.hero.name) or p.name or "you"), p.x, p.y,
        p.health or 0, R.maxHealth(game, p), p.poise or 0, R.maxPoise(game, p)))
    end
    local rows, legend, actors = mapView(game, R)
    add("MAP (north is up; @ you; letters A-Z people; . floor, # wall, + door, , snow, : trail, T trees, ~ water, _ thin ice; blank = unseen):")
    for _, r in ipairs(rows) do add("  |" .. r .. "|") end
    if #legend > 0 then add("Other ground: " .. table.concat(legend, "; ")) end
    for _, a in ipairs(actors) do add("  " .. a) end
    add("RECENT:")
    for i = math.max(1, #game.log - (Playtest.recent or 5) + 1), #game.log do add("  " .. plain(game.log[i])) end
    if not ui.overlay then add("Send: n/s/e/w [count] to walk (walk into a person or thing to use it), wait, help") end
  end
  return table.concat(out, "\n")
end

-- The first step toward someone: a breadth-first search over the tiles the player can enter, to any tile next to
-- them. Returns a key, "bump" when already next to them, or nil when there is no way.
local STEP = { { 0, -1, "up" }, { 0, 1, "down" }, { -1, 0, "left" }, { 1, 0, "right" } }
function Playtest.findTarget(game, target)
  local p, best, bd = game.player, nil, math.huge
  for _, a in ipairs(game.world.actors) do
    if a ~= p and not a.dead then
      local hit = target == "enemy" and a.faction == "enemy" or (target ~= "enemy" and tostring(a.name or ""):lower():find(target, 1, true))
      local d = math.abs(a.x - p.x) + math.abs(a.y - p.y)
      if hit and d < bd then best, bd = a, d end
    end
  end
  return best
end
function Playtest.stepToward(game, t)
  local p, W = game.player, game.world
  for _, d in ipairs(STEP) do if p.x + d[1] == t.x and p.y + d[2] == t.y then return d[3], true end end
  local seen, q, head = { [p.x * 4096 + p.y] = true }, { { p.x, p.y } }, 1
  while q[head] and head < 4000 do
    local c = q[head]; head = head + 1
    for _, d in ipairs(STEP) do
      local x, y = c[1] + d[1], c[2] + d[2]
      local k = x * 4096 + y
      if not seen[k] and W:inBounds(x, y) then
        seen[k] = true
        local first = c.first or d[3]
        if math.abs(x - t.x) + math.abs(y - t.y) == 1 and W:isFree(p, x, y) then return first end
        if W:isFree(p, x, y) then q[#q + 1] = { x, y, first = first } end
      end
    end
  end
end

-- Brief answers: the lines of a state that were not in the last one, leaving out the map (it changes with
-- every step; "state" sends it whole). Costs an agent a fraction of the full answer.
function Playtest.diff(full)
  local seen, out, inMap = {}, {}, false
  for l in (Playtest.lastFull .. "\n"):gmatch("(.-)\n") do seen[l] = true end
  for l in (full .. "\n"):gmatch("(.-)\n") do
    if l:match("^MAP ") then inMap = true
    elseif inMap and l:match("^  |") then -- a map row
    else
      inMap = false
      if not l:match("^Other ground") and l ~= "" and not seen[l] then out[#out + 1] = l end
    end
  end
  return #out > 0 and table.concat(out, "\n") or "(nothing changed)"
end

function Playtest.emit(text)
  text = ("SEQ %d\n"):format(Playtest.seq) .. text
  Playtest.seq = Playtest.seq + 1
  Playtest.last = text
  for line in (text .. "\n"):gmatch("(.-)\n") do print("@@PT " .. line) end
  print("@@PT END")
  Playtest.write(Playtest.OUT, text)
  if Playtest.onEmit then Playtest.onEmit(text) end -- a route replaying itself (src/route.lua)
end

---------------------------------------------------------------------------
-- Running the queue. ctx: as for state, plus busy() (true while a fade, an animation or a step is under way),
-- key(k) and text(t) (main.lua's own handlers, so everything behaves exactly as at the keyboard).
---------------------------------------------------------------------------
function Playtest.update(ctx)
  if not Playtest.on then return end
  local text = Playtest.read(Playtest.IN)
  if text then
    Playtest.remove(Playtest.IN)
    if text:match("%S") then Playtest.push(text) end
  end
  if not Playtest.pending then return end
  local notes = {}
  -- Run what can run now; a step waits for the last one to finish.
  for _ = 1, 100 do
    local c = Playtest.queue[1]
    if not c then break end
    if c.kind == "state" then table.remove(Playtest.queue, 1); Playtest.wantFull = true
    elseif c.kind == "note" then table.remove(Playtest.queue, 1); notes[#notes + 1] = c.text
    elseif ctx.busy() then break
    else
      table.remove(Playtest.queue, 1)
      if c.kind == "go" and not (ctx.ui and ctx.ui.overlay == "prompt") then
        -- One step of a go or a fight: put it back for the next frame unless it has arrived.
        local g = ctx.game
        c.world = c.world or (g and g.world) -- a walk ends where its screen ends
        local t = g and g.player and g.world and g.world == c.world and (c.tile or Playtest.findTarget(g, c.target))
        if c.tile and g and g.player and g.player.x == c.tile.x and g.player.y == c.tile.y then t = nil; c.target = "" end
        if not t then
          if not c.fight and not c.tile then notes[#notes + 1] = "(No one here called \"" .. c.target .. "\".)" end
          c = nil
        else
          local key, next = Playtest.stepToward(g, t)
          if not key then notes[#notes + 1] = "(No way through to " .. plain(t.name) .. ".)"; c = nil
          else
            c.left = c.left - 1
            if (c.fight or not next) and c.left > 0 then table.insert(Playtest.queue, 1, c) end
            c = { kind = "key", key = key, step = true }
          end
        end
      end
      if c and c.kind == "shot" then
        local file = (Playtest.dir and (Playtest.dir .. "/") or (love.filesystem.getSaveDirectory() .. "/")) .. "shot.png"
        love.graphics.captureScreenshot(function(img)
          local f = io.open(file, "wb")
          if f then f:write(img:encode("png"):getString()); f:close() end
        end)
        notes[#notes + 1] = "(The screen is saved as " .. file .. ".)"
        c = nil
      end
      if c and c.kind == "label" then
        local pr = ctx.ui and ctx.ui.overlay == "prompt" and ctx.ui.prompt and ctx.ui.prompt.p
        local n
        for i, o in ipairs(pr and pr.options or {}) do
          if not n and not o.disabled and tostring(o.label):lower():find(c.text, 1, true) then n = i end
        end
        if n then c = { kind = "key", key = tostring(n) }
        else notes[#notes + 1] = "(No choice saying \"" .. c.text .. "\" is open.)"; c = nil end
      end
      if c and c.walk and ctx.ui and ctx.ui.overlay == "prompt" then
        -- n/s/e/w and wait are arrow keys and Space: in a popup they would move the choice or answer it.
        if not Playtest.warnedPopup then
          notes[#notes + 1] = "(A popup is open, so the walk and wait commands were not sent. Answer it with choose <n>.)"
          Playtest.warnedPopup = true
        end
        c = nil
      elseif c and c.kind == "type" then
        for ch in c.text:gmatch(".") do ctx.text(ch) end
      elseif c then
        ctx.key(c.key)
      end
      if c and c.step then break end -- one step a frame: let the game move and the world answer
    end
  end
  local now = love and love.timer and love.timer.getTime() or os.clock()
  if not ctx.busy() then Playtest.busySince = nil else Playtest.busySince = Playtest.busySince or now end
  local stuck = Playtest.busySince and now - Playtest.busySince > 8
  if (#Playtest.queue == 0 and not ctx.busy()) or stuck then
    Playtest.pending = #Playtest.queue > 0
    Playtest.busySince = nil
    if stuck then notes[#notes + 1] = "(The game has been busy for 8 seconds; here is where it stands.)" end
    if ctx.refresh then ctx:refresh() end
    local s = Playtest.state(ctx)
    if Playtest.brief and not Playtest.wantFull and Playtest.lastFull then s, Playtest.lastFull = Playtest.diff(s), s
    else Playtest.lastFull = s end
    Playtest.wantFull = nil
    if #notes > 0 then s = table.concat(notes, "\n") .. "\n\n" .. s end
    Playtest.emit(s)
  elseif #notes > 0 then
    Playtest.emit(table.concat(notes, "\n"))
  end
end

return Playtest

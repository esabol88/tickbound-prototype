-- The fortress between sieges (bible: Run structure > The days between sieges, The fortress grows). The
-- leader walks the fortress on the tile engine. It starts as ruins; recruits and resources bring rooms back.
-- Bump a recruit in the great hall to send them on a task, a ruin's heap to restore it, the workbench or the
-- forge to make things, the memorial stone to read the names of the dead, your bed to end the day. If the
-- fortress falls, you walk through it one last time while it burns. The rules live in src/run.lua; this
-- mode only shows them and asks. It sets game.prompt (a popup) and main.lua shows it: no LOVE calls here.
--
-- A prompt: { title, text, portrait = { sprite, ramp }, options = { { label, detail, disabled, fade, act } } }.
-- Choosing an option calls act(); with fade, the screen fades out first and act() runs while it is dark.
-- act() may return another prompt to show next, or "siege", "newrun" or "title".
local U = require("src.util")

local Fortress = {
  id = "fortress",
  name = "The Fortress",
  map = "fortress",
  globals = { food_drain_ticks = 1e9, think_radius = 0, player_sight = 30 },
  intro = "Arrows move; bump into people and things to use them.",
}

local function cap(s) return (s:gsub("^%l", string.upper)) end

local function costText(run, cost)
  local parts = {}
  for _, res in ipairs(run:resourceIds()) do if cost[res] then parts[#parts + 1] = cost[res] .. " " .. res end end
  return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- Ruins and rooms
---------------------------------------------------------------------------
local RUINED = { floor = "rubble", grass = "weeds", gravel = "weeds", brazier = "cold_brazier", bunk = "rubble",
                 cot = "rubble", practice_post = "weeds" }

-- Show every room as the run has it: restored rooms as the map draws them, the rest as ruins.
function Fortress.applyRooms(game)
  local run, world = game.run, game.world
  for id, place in pairs(world.def.rooms) do
    local rm = run.D.rooms[id]
    local x0, y0, x1, y1 = U.unpack(place.rect)
    for y = y0, y1 do
      for x = x0, x1 do
        local orig = game.fortOrig[world:idx(x, y)]
        local want = orig
        if not run.rooms[id] then
          if x == place.site[1] and y == place.site[2] then want = rm.ruin_site or "heap"
          else
            want = RUINED[orig] or orig
            if want == "rubble" and (x * 7 + y * 3) % 5 == 0 then want = "debris" end -- fallen stone, here and there
          end
        end
        if world:terrainId(x, y) ~= want then world:setTerrain(x, y, want) end
      end
    end
  end
end

-- Which room's heart is at this tile, if any.
local function roomAt(game, x, y)
  for id, place in pairs(game.world.def.rooms) do
    if place.site[1] == x and place.site[2] == y then return id end
  end
end

-- Put the recruits and folk who are at home where they belong: recruits in the hall; folk in the hall until
-- their room is restored, then at work in it.
function Fortress.refresh(game)
  local run, world = game.run, game.world
  for k = #world.actors, 1, -1 do
    local a = world.actors[k]
    if a.rid or a.folk then world:remove(a) end
  end
  local spot = 0
  local function nextHallSpot()
    while true do
      spot = spot + 1
      local s = world.def.hall[spot]
      if not s then return nil end
      if world:isFree(game.player, s[1], s[2]) then return s end
    end
  end
  local function place(kind, x, y, sprite, ramp, name)
    local a = game:spawn(kind, x, y)
    a.def = U.copy(a.def)
    a.def.sprite, a.def.ramp = sprite, ramp
    a.name = name
    return a
  end
  for _, r in ipairs(run:present()) do
    local s = nextHallSpot()
    if s then
      local company = run.D.actors[r.recruit.company]
      place("hero", s[1], s[2], company.sprite, company.ramp, r.recruit.name).rid = r.rid
    end
  end
  for _, fid in ipairs(run.folk) do
    local f = run.D.folk[fid]
    local w = world.def.rooms[f.room].worker
    local s = (run.rooms[f.room] and w and world:isFree(game.player, w[1], w[2])) and w or nextHallSpot()
    if s then place("hero", s[1], s[2], f.sprite, f.ramp, f.name).folk = fid end
  end
  world:refresh(game.player)
end

---------------------------------------------------------------------------
-- Popups
---------------------------------------------------------------------------
-- After a choice that took the day forward: what the morning brings.
local function morning(game)
  local run = game.run
  Fortress.refresh(game)
  if run.phase == "siege" then
    return { title = "The host is at the walls", text = ("Day %d. Horns on the road, and the host is at the first wall. Every company is home.")
      :format(run.day), options = { { label = "Man the walls", act = function() return "siege" end } } }
  end
  if run.notice then
    return { title = "The host is coming", text = run.notice .. (" Riders have gone out to call everyone home."),
      options = { { label = "Make ready" } } }
  end
end

local function bedPrompt(game)
  local run = game.run
  local away = #run.recruits - #run:present()
  return {
    title = "Your bed",
    text = ("Day %d. %s"):format(run.day, away > 0
      and ("%d of your recruits %s away on tasks."):format(away, away == 1 and "is" or "are")
      or "Everyone is in the hall."),
    options = {
      { label = "Sleep until morning", fade = true, act = function()
          run:endDay()
          game:msg(("{c1}Day %d.{white}"):format(run.day))
          return morning(game)
        end },
      { label = "Not yet" },
    },
  }
end

local function heroPrompt(game, a)
  local run = game.run
  local r = run:recruitById(a.rid)
  local company = run.D.actors[r.recruit.company]
  local gear = {}
  for _, slot in ipairs({ "weapon", "armour" }) do if r.gear[slot] then gear[#gear + 1] = run.D.gear[r.gear[slot]].name:lower() end end
  local p = {
    title = ("%s, %s"):format(r.recruit.name, r.recruit.title),
    text = ("%s: %d of %d men%s%s. Where should we go?"):format(cap(company.name), run:men(r),
      math.ceil(r.max / run.G.health_per_man), #gear > 0 and (", with " .. table.concat(gear, " and ")) or "",
      (r.drill or 0) > 0 and (", %d days of drill"):format(r.drill) or ""),
    portrait = { r.recruit.portrait, company.ramp },
    options = {},
  }
  local ids = U.keys(run.D.tasks)
  table.sort(ids, function(x, y) return run.D.tasks[x].order < run.D.tasks[y].order end)
  for _, id in ipairs(ids) do
    local t = run.D.tasks[id]
    local ok, why = run:canAssign(r.rid, id)
    local haul, finds = run:taskHaul(r, id)
    local detail = ("%d days. Brings back about %s"):format(t.days, costText(run, haul))
    if finds then detail = detail .. ", and someone who may join you" end
    p.options[#p.options + 1] = { label = t.name, detail = ok and detail or cap(why) .. ".", disabled = not ok, fade = true,
      act = function()
        run:assign(r.rid, id)
        Fortress.refresh(game)
      end }
  end
  local rest = run:restOf(r)
  p.options[#p.options + 1] = { label = "Stay in the fortress",
    detail = (rest > 0 and ("Rest: about %d men back on their feet each day"):format(math.ceil(rest / run.G.health_per_man))
      or "The company is at full strength") .. (run.rooms.drill_yard and ", and drill." or ".") }
  return p
end

local function restorePrompt(game, roomId)
  local run = game.run
  local rm = run.D.rooms[roomId]
  local ok, why = run:canRestore(roomId)
  local who = rm.folk and run.D.folk[rm.folk]
  local text = ("It could be %s again, with %s%s. %s"):format(rm.name:lower(), costText(run, rm.cost),
    who and (" and someone who knows the work: " .. who.title) or "", rm.text)
  return {
    title = rm.ruin, text = text,
    portrait = who and run:hasFolk(rm.folk) and { who.portrait, who.ramp } or nil,
    options = {
      { label = ("Restore %s"):format(rm.name:lower()), detail = ok and costText(run, rm.cost) or (cap(why) .. "."),
        disabled = not ok, fade = true, act = function()
          run:restore(roomId)
          Fortress.applyRooms(game)
          Fortress.refresh(game)
        end },
      { label = "Leave it for now" },
    },
  }
end

local craftPrompt
local function gearPrompt(game, recipeId)
  local run = game.run
  local rc = run.D.recipes[recipeId]
  local g = run.D.gear[rc.makes.gear]
  local p = { title = rc.name, text = ("%s Whose company gets them?"):format(g.text), options = {} }
  for _, r in ipairs(run.recruits) do
    local fits = not g.fits or g.fits == (run:isRanged(r) and "ranged" or "melee")
    local has = r.gear[g.slot] == rc.makes.gear
    local detail = not fits and ("These are for %s companies."):format(g.fits)
      or has and "They have them already."
      or r.gear[g.slot] and ("Replaces their %s."):format(run.D.gear[r.gear[g.slot]].name:lower())
      or (r.task and "Away: they will be ready when the company is back." or "")
    p.options[#p.options + 1] = { label = r.recruit.name, detail = detail, disabled = not fits or has,
      act = function()
        local ok, why = run:craft(recipeId, r.rid)
        if not ok then game:msg(cap(why) .. ".") end
        return craftPrompt(game, rc.room)
      end }
  end
  p.options[#p.options + 1] = { label = "Back", act = function() return craftPrompt(game, rc.room) end }
  return p
end

-- What a restored room can make (the forge: gear; the workshop: fittings and repairs).
craftPrompt = function(game, roomId)
  local run = game.run
  local rm = run.D.rooms[roomId]
  local stock = {}
  for _, res in ipairs(run:resourceIds()) do stock[#stock + 1] = ("%d %s"):format(run.res[res], res) end
  local who = rm.folk and run.D.folk[rm.folk]
  local p = { title = rm.name, text = (who and (who.name .. ": " .. who.working .. "\n") or "")
      .. "In the stores: " .. table.concat(stock, ", ") .. ".",
    portrait = who and { who.portrait, who.ramp } or nil, options = {} }
  local ids = {}
  for id, rc in pairs(run.D.recipes) do if rc.room == roomId then ids[#ids + 1] = id end end
  table.sort(ids, function(x, y) return run.D.recipes[x].order < run.D.recipes[y].order end)
  for _, id in ipairs(ids) do
    local rc = run.D.recipes[id]
    local m = rc.makes
    local why
    if not run:canAfford(rc.cost) then why = "Not enough: needs " .. costText(run, rc.cost) .. "."
    elseif m.repair_keep and run.keep.health >= run.keep.max then why = "The keep needs no repair." end
    p.options[#p.options + 1] = { label = rc.name, detail = why or costText(run, rc.cost), disabled = why ~= nil,
      act = function()
        if m.gear then return gearPrompt(game, id) end
        local ok, err = run:craft(id)
        if not ok then game:msg(cap(err) .. ".") end
        return craftPrompt(game, roomId)
      end }
  end
  p.options[#p.options + 1] = { label = "Nothing today" }
  return p
end

local function namesOfTheFallen(run)
  if #run.fallen == 0 then return "The stone is still blank." end
  local names = {}
  for _, f in ipairs(run.fallen) do names[#names + 1] = ("%s (siege %d)"):format(f.name, f.siege) end
  return "Cut into the stone: " .. table.concat(names, ", ") .. "."
end

local function folkPrompt(game, a)
  local run = game.run
  local f = run.D.folk[a.folk]
  if run.rooms[f.room] and (f.room == "forge") then return craftPrompt(game, "forge") end
  return { title = ("%s, %s"):format(f.name, f.title), text = run.rooms[f.room] and f.working or f.waiting,
    portrait = { f.portrait, f.ramp }, options = { { label = "Go on" } } }
end

---------------------------------------------------------------------------
-- The fall: one last walk through the fortress while it burns
---------------------------------------------------------------------------
local function burnRoom(game, id)
  local world, place = game.world, game.world.def.rooms[id]
  local x0, y0, x1, y1 = U.unpack(place.rect)
  for y = y0, y1 do
    for x = x0, x1 do
      local t = world:terrain(x, y)
      if t.flammable > 0 or ((x * 3 + y * 5) % 4 == 0 and t.walkable) then world:setTerrain(x, y, "fire") end
    end
  end
  -- Stand the player in the room, by its heart.
  for r = 1, 3 do
    for dy = -r, r do
      for dx = -r, r do
        local x, y = place.site[1] + dx, place.site[2] + dy
        if x >= x0 and x <= x1 and y >= y0 and y <= y1 and world:canEnter(game.player, x, y) and not world:actorAt(x, y) then
          world:moveActor(game.player, x, y)
          game.player.dx, game.player.dy = x, y
          world:refresh(game.player)
          return
        end
      end
    end
  end
end

-- The first prompt of the fall (main.lua calls it, in the dark, when the keep falls).
function Fortress.fall(game)
  local run = game.run
  Fortress.refresh(game)
  local steps = run:history()
  local i = 0
  local finale
  local function step()
    i = i + 1
    local h = steps[i]
    if not h then return finale() end
    local rm = run.D.rooms[h.room]
    burnRoom(game, h.room)
    return { title = rm.name, low = true, text = ("%s %s on day %d. %s"):format(h.by, rm.built, h.day,
        h.room == "chapel" and namesOfTheFallen(run) or "Now it burns."),
      options = { { label = i < #steps and "Walk on" or "Leave", fade = true, act = step } } }
  end
  finale = function()
    return { title = "The fortress has fallen",
      text = ("Day %d, siege %d of %d. %s It is written in the chronicle (6 on the title screen)."):format(run.day, run.siege,
        run.G.run_sieges, #steps == 0 and "There was never time to rebuild anything." or ("You rebuilt %d of its rooms."):format(#steps)),
      options = { { label = "A new campaign", act = function() return "newrun" end },
                  { label = "Back to the title", act = function() return "title" end } } }
  end
  game:msg("{warn}The host is inside the walls. The fortress burns.{white}")
  if #steps == 0 then return finale() end
  return step()
end

---------------------------------------------------------------------------
-- Hooks
---------------------------------------------------------------------------
function Fortress.on_start(game)
  local run = game.run
  run.sink = function(text) game:msg(text) end
  game.fortOrig = U.copy(game.world.t)
  Fortress.applyRooms(game)
  Fortress.refresh(game)
  game:msg("The fortress is a ruin. Your captains wait in the great hall: bump one to give them a task. Bump the "
    .. "heaps of stone in the ruined rooms to see what they could be. Sleep in your bed, in your quarters, to end the day.")
end

function Fortress.on_bump(game, other, tx, ty)
  local run = game.run
  if not run then return false end
  if other and other.rid then game.prompt = heroPrompt(game, other); return true end
  if other and other.folk then game.prompt = folkPrompt(game, other); return true end
  local id = game.world:terrainId(tx, ty)
  local room = roomAt(game, tx, ty)
  if room and not run.rooms[room] then game.prompt = restorePrompt(game, room); return true end
  if room == "workshop" or room == "forge" then game.prompt = craftPrompt(game, room); return true end
  if room == "chapel" then
    game.prompt = { title = "The hall of the fallen", text = namesOfTheFallen(run), options = { { label = "Go on" } } }
    return true
  end
  if room then game:msg(("{c1}%s{white}. %s"):format(run.D.rooms[room].name, run.D.rooms[room].text)); return true end
  if id == "bed" then game.prompt = bedPrompt(game); return true end
  if id == "gate" then
    game:msg("The gate to the walls stays barred. Send your recruits out from the hall; they know the way.")
    return true
  end
  return false
end

-- The side panel: the day, the host, the stores, the rooms, who is away.
function Fortress.panel(game)
  local run = game.run
  local when
  if run.warned then when = ("{warn}The host arrives on day %d.{white}"):format(run.arrival)
  else when = ("The host: day %d to %d."):format(run.window[1], run.window[2]) end
  local stock = {}
  for _, res in ipairs(run:resourceIds()) do stock[#stock + 1] = ("%s %d"):format(cap(res), run.res[res]) end
  local away = {}
  for _, r in ipairs(run.recruits) do
    if r.task then away[#away + 1] = ("%s %dd"):format(r.recruit.short or r.recruit.name:match("^%S+"), r.task.left) end
  end
  return {
    ("{c1}Day %d{white}  Siege %d of %d  Rooms %d/%d"):format(run.day, run.siege, run.G.run_sieges,
      #U.keys(run.rooms), #U.keys(run.D.rooms)),
    when,
    table.concat(stock, "  "),
    #away > 0 and ("{quiet}Away: " .. table.concat(away, ", ")) or "{quiet}Everyone is home.",
  }
end

function Fortress.check_victory() return false end

return Fortress

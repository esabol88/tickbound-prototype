-- Beyond the fortress (bible: Exploration): the game's mode while the leader is out of a gate or down in the
-- delve. The fortress (modes/fortress.lua) hands over by calling Expedition.leave or Expedition.delve; the mode
-- hands back with Expedition.home. Maps come from src/expedition.lua. While away, game.trip holds:
--   kind ("road" or "delve"), road ("north" or "south"), seed, max, sx, sy (the screen), screens (kept for this
--   trip), depth (in the delve), carried ({ res = n }), home ({ x, y } in the fortress), inv and equip (the
--   leader's kit at the gate: what was picked up out here is lost with the loot).
-- Time passes only when you cross from one place to the next (src/run.lua passWatches). Like the fortress, it
-- sets game.fade or game.prompt; main.lua shows them. No LOVE calls here.
local U = require("src.util")
local Exp = require("src.expedition")
local R = require("src.rules")

local Expedition = {
  id = "expedition",
  name = "Beyond the fortress",
  globals = {},
}

local WATCH = { "morning", "midday", "evening", "night" }
local function Fortress() return require("modes.fortress") end

local function cap(s) return (s:gsub("^%l", string.upper)) end

-- "6 iron, 2 pitch", in the stores' order.
local function haulText(run, haul)
  local parts = {}
  for _, id in ipairs(run:resourceIds()) do if (haul[id] or 0) > 0 then parts[#parts + 1] = haul[id] .. " " .. id end end
  return #parts > 0 and table.concat(parts, ", ") or nil
end
Expedition.haulText = haulText

-- Two of the fortress's own tunings (no creature thinks, sight to the end of the pass) give way to the defaults
-- out here, and come back with you. Food still does not run down: out here, time is the cost.
local AWAY = { "think_radius", "player_sight" }
local function setGlobals(game, away)
  for _, k in ipairs(AWAY) do game.G[k] = away and game.D.globals[k] or Fortress().globals[k] end
end

local function kit(p)
  local inv = {}
  for _, it in ipairs(p.inventory) do inv[it.id] = (inv[it.id] or 0) + it.n end
  return inv, U.copy(p.equip)
end

local function startTrip(game, trip)
  local p = game.player
  trip.carried = {}
  trip.home = { p.x, p.y }
  trip.inv, trip.equip = kit(p)
  game.fortWorld = game.world
  game.trip = trip
  game.mode = Expedition
  setGlobals(game, true)
end

-- Out of a gate: road is "north" or "south".
function Expedition.leave(game, road)
  local run = game.run
  run.trips = (run.trips or 0) + 1
  startTrip(game, { kind = "road", road = road, seed = Exp.hash(run.seed, run.trips, road == "north" and 1 or 2),
    max = run.G.trip_screens_max, sx = 0, sy = 0, screens = {} })
  Expedition.enterScreen(game, 0, 0, nil)
  game:msg(("{c1}%s{white}. You go out through the gate. Every stretch of road takes a watch of the day."):format(
    Exp.ROADS[road].name))
end

-- Down through the crack in the cellar.
function Expedition.delve(game)
  startTrip(game, { kind = "delve", depth = 0 })
  Expedition.toFloor(game, 1, "down")
end

-- The screen at (sx, sy), made the first time this trip comes to it. from: the side you come in by.
function Expedition.screenWorld(game, sx, sy)
  local trip = game.trip
  local key = sx .. "," .. sy
  if not trip.screens[key] then
    local w = game:makeWorld(Exp.screen(trip, game.D.terrain, sx, sy))
    trip.screens[key] = w
    -- The host's advance (bible: Exploration > The host's advance): on the road north, the host's soldiers on a
    -- stretch go about as one band: foragers if there is a camp, else scouts. Break it (kill them all) and the
    -- host pays in the next siege (src/run.lua breakBand).
    if trip.road == "north" then
      local band = { kind = w.def.camp and "foragers" or "scouts" }
      for _, a in ipairs(w.actors) do if Exp.HOST[a.kind] then a.band = band; band.n = (band.n or 0) + 1 end end
      if band.n then w.band = band end
    end
  end
  return trip.screens[key]
end

-- What the dead carry (bible: Exploration > Spoils): a kill out here adds to what you carry home.
-- { res, least, most }. The host's soldiers carry iron and arrows; cultists pitch; a stone sentry is stone.
local SPOILS = {
  host_spearman = { "iron", 1, 2 }, host_axeman = { "iron", 1, 2 }, host_bowman = { "wood", 1, 2 },
  cultist = { "pitch", 1, 2 }, stone_sentry = { "stone", 2, 4 },
}
Expedition.SPOILS = SPOILS

-- How many of a band are still standing in this world.
local function bandLeft(world, band)
  local n = 0
  for _, a in ipairs(world.actors) do if a.band == band and not a.dead then n = n + 1 end end
  return n
end
Expedition.bandLeft = bandLeft

function Expedition.on_kill(game, a, killer)
  local run, trip = game.run, game.trip
  if not (run and trip) then return end
  local byYou = killer and (killer.is_player or killer.faction == "ally")
  local sp = SPOILS[a.kind]
  if sp and byYou then
    local n = game.rng:int(sp[2], sp[3])
    trip.carried[sp[1]] = (trip.carried[sp[1]] or 0) + n
    game:msg(("{c2}+%d %s{white} from the body. You carry %s."):format(n, sp[1], haulText(run, trip.carried)))
  end
  local band = a.band
  if band and not band.broken and bandLeft(game.world, band) == 0 then
    band.broken = true
    local text = run:breakBand(band.kind)
    if text then game:msg(text) end
  end
end

function Expedition.enterScreen(game, sx, sy, from)
  local trip = game.trip
  local w = Expedition.screenWorld(game, sx, sy)
  trip.sx, trip.sy = sx, sy
  local x, y = Exp.arrival(w.def, trip, from)
  game:enterWorld(w, x, y)
end

-- A delve floor, kept for the whole run.
function Expedition.floorWorld(game, depth)
  local run = game.run
  run.delveFloors = run.delveFloors or {}
  if not run.delveFloors[depth] then
    run.delveFloors[depth] = game:makeWorld(Exp.floor(run.seed, depth, game.D.terrain, run.G.delve_floors_max))
  end
  return run.delveFloors[depth]
end

-- Go to floor `depth`, arriving by the stair up (going down) or the stair down (coming up).
function Expedition.toFloor(game, depth, way)
  local trip, run = game.trip, game.run
  local w = Expedition.floorWorld(game, depth)
  trip.depth = depth
  run.delveDeepest = math.max(run.delveDeepest or 0, depth)
  local at = way == "down" and w.def.start or w.def.down_from
  game:enterWorld(w, at[1], at[2])
  -- A story buried this deep (data/stories.lua start on = "delve") begins here.
  if way == "down" and run:storyDue("delve", depth) then game.prompt = Fortress().storyPrompt(game, "delve", depth) end
end

-- After time passes: if the host has come, riders bring you home with what you carry.
local function hostCame(game)
  local run = game.run
  if run.phase == "siege" then
    Expedition.home(game, "riders")
    return true
  end
  return false
end

local function pass(game, watches)
  local run = game.run
  local before = run.day
  run:passWatches(watches)
  if run.day ~= before then game:msg(("{c1}Day %d.{white} You are still away."):format(run.day)) end
  return hostCame(game)
end

-- Cross from this screen to the next one through side d.
function Expedition.cross(game, d)
  local trip = game.trip
  local road = Exp.ROADS[trip.road]
  local back = Exp.OPP[road.forward]
  if trip.sx == 0 and trip.sy == 0 and d == back then
    game.fade = function()
      if pass(game, game.run.G.trip_screen_watches) then return end
      Expedition.home(game, "safe")
    end
    return
  end
  local v = Exp.DIRS[d]
  local nx, ny = trip.sx + v[1], trip.sy + v[2]
  game.fade = function()
    if pass(game, game.run.G.trip_screen_watches) then return end
    Expedition.enterScreen(game, nx, ny, Exp.OPP[d])
    local w = game.world
    if not trip.seen then trip.seen = {} end
    if not trip.seen[nx .. "," .. ny] then
      trip.seen[nx .. "," .. ny] = true
      game:msg(("{c1}%s{white}."):format(w.def.name))
    end
  end
end

-- Home again. how: "safe" (walked home: the haul goes into the stores), "riders" (the host has come: the same,
-- in a hurry), or "fallen" (carried home: everything found out here is lost).
function Expedition.home(game, how)
  local run, trip, p = game.run, game.trip, game.player
  if how == "fallen" then
    -- Keep what you set out with (less what you used); lose what you picked up.
    local have = {}
    for k = #p.inventory, 1, -1 do
      local it = p.inventory[k]
      local allowed = (trip.inv[it.id] or 0) - (have[it.id] or 0)
      local keep = math.max(0, math.min(it.n, allowed))
      have[it.id] = (have[it.id] or 0) + keep
      if keep <= 0 then table.remove(p.inventory, k) else it.n = keep end
    end
    for slot, id in pairs(p.equip) do
      if id and (have[id] or 0) <= 0 then p.equip[slot] = trip.equip[slot] end
    end
  else
    local text = haulText(run, trip.carried)
    for res, n in pairs(trip.carried) do run.res[res] = run.res[res] + n end
    if text then run:msg(("You bring home {c2}%s{white}. It goes into the stores."):format(text)) end
  end
  local fort = game.fortWorld
  game.trip, game.fortWorld = nil, nil
  game.mode = Fortress()
  setGlobals(game, false)
  local def = fort.def
  if how == "fallen" then
    game:enterWorld(fort, def.start[1], def.start[2])
  else
    game:enterWorld(fort, trip.home[1], trip.home[2])
  end
  Fortress().refresh(game)
  if how == "riders" then
    game.prompt = Fortress().morning(game)
  elseif how == "safe" then
    game:msg(trip.kind == "delve" and "You squeeze back up through the crack into the cellar."
      or "You come back in through the gate.")
  end
end

-- The leader falls out here: carried home, empty-handed, to wake the next morning.
function Expedition.on_death(game)
  local run, trip = game.run, game.trip
  game.fade = function()
    local p = game.player
    p.dead = false
    p.status, p.fresh, p.buffs, p.cooldowns = {}, {}, {}, {}
    p.health = R.maxHealth(game, p)
    p.poise = R.maxPoise(game, p)
    p.since_hurt = 100000
    p.move_fraction, p.warp = 1, false
    game.running, game.overtime, game.block = 0, 0, 0
    local lost = haulText(run, trip.carried)
    Expedition.home(game, "fallen")
    if run.phase == "camp" then run.watch = 0; run:endDay() end
    game:msg(("You wake in your bed, aching. %s%s"):format(
      trip.kind == "delve" and "Someone found you at the foot of the crack and carried you up. "
        or "The sentries found you on the road and carried you home. ",
      lost and ("The %s you carried is gone."):format(lost) or "You brought nothing back."))
    game:msg(("{c1}Day %d.{white}"):format(run.day))
    game.prompt = Fortress().morning(game)
  end
end

-- Take what a stash holds.
local function take(game, x, y)
  local run, trip, w = game.run, game.trip, game.world
  local s = w.def.stash[x .. "," .. y]
  if not s then return false end
  local res, n = s[1], s[2]
  trip.carried[res] = (trip.carried[res] or 0) + n
  w.def.stash[x .. "," .. y] = nil
  w:setTerrain(x, y, trip.kind == "delve" and "gravel" or Exp.ROADS[trip.road].path)
  game:emit("text", { actor = game.player, text = ("+%d %s"):format(n, res), ramp = "gold" })
  game:msg(("{c2}+%d %s{white}. You carry %s."):format(n, res, haulText(run, trip.carried)))
  return true
end

function Expedition.on_bump(game, other, tx, ty)
  local trip, w, run = game.trip, game.world, game.run
  if not trip then return false end
  if other then return false end -- creatures: fight them as anywhere else
  if not w:inBounds(tx, ty) then
    if trip.kind ~= "road" then return false end
    local d = ty < 0 and "n" or (ty >= w.h and "s" or (tx < 0 and "w" or "e"))
    if w.def.exits[d] then Expedition.cross(game, d); return true end
    return false
  end
  local id = w:terrainId(tx, ty)
  if id:match("^stash_") then return take(game, tx, ty) end
  if id == "tent" then
    local sc = w.def.scout
    if sc and sc[1] == tx and sc[2] == ty and not run.scouted then
      run.scouted = true
      w.def.scout = nil
      game.prompt = { title = "The host's tent", text = ("Under a pile of hides, a tally stick and a map scratched on "
        .. "bark: the host's marching orders. They will be at the walls on day %d."):format(run.arrival),
        options = { { label = "Take it home in your head" } } }
    else
      game:msg("A hide tent, the host's. It smells of smoke and wet dogs. Nothing in it worth carrying.")
    end
    return true
  end
  if id == "campfire" then game:msg("The host's fire, still warm. They are not far."); return true end
  if id == "stairs_down" then
    local d = trip.depth
    game.fade = function()
      if pass(game, run.G.delve_floor_watches) then return end
      Expedition.toFloor(game, d + 1, "down")
      game:msg(("{c1}%s{white}. %s"):format(game.world.def.name, d + 1 > (run.delveSeen or 0)
        and "Nobody has walked here in a long time." or "The dark is as you left it."))
      run.delveSeen = math.max(run.delveSeen or 0, d + 1)
    end
    return true
  end
  if id == "stairs_up" then
    local d = trip.depth
    game.fade = function()
      if d <= 1 then Expedition.home(game, "safe")
      else Expedition.toFloor(game, d - 1, "up"); game:msg(("{c1}%s{white}."):format(game.world.def.name)) end
    end
    return true
  end
  return false
end

function Expedition.check_victory() return false end

-- The panel's status line (src/render.lua drawText: mode.hud) and the lines under it (mode.trip).
function Expedition.hud(game)
  local run = game.run
  return ("Day %d, %s"):format(run.day, WATCH[(run.watch or 0) + 1] or "night")
end

function Expedition.trip(game)
  local run, trip = game.run, game.trip
  if not trip then return {} end
  local lines = {}
  if trip.kind == "delve" then
    lines[#lines + 1] = ("{c1}Below{white}, level %d"):format(trip.depth)
  else
    local dist = Exp.distance(trip.road, trip.sx, trip.sy)
    lines[#lines + 1] = ("{c1}%s{white}, %s"):format(Exp.ROADS[trip.road].name,
      dist == 0 and "at the gate" or (dist == 1 and "1 stretch out" or (dist .. " stretches out")))
  end
  local when = (run.warned or run.scouted) and ("{warn}The host: day %d{white}"):format(run.arrival)
    or ("The host: day %d to %d"):format(run.window[1], run.window[2])
  lines[#lines + 1] = when
  local carried = haulText(run, trip.carried)
  lines[#lines + 1] = carried and ("Carrying {c2}" .. carried .. "{white}") or "{quiet}Carrying nothing yet"
  -- A band of the host on this stretch, and what breaking it would do.
  local band = game.world.band
  if band and not band.broken then
    local left = bandLeft(game.world, band)
    if left > 0 then
      local what = band.kind == "scouts" and "the host loses a day" or "fewer come to the walls"
      if not run:bandRoom(band.kind) then what = "it would change nothing more this siege" end
      lines[#lines + 1] = ("{warn}Host %s here: %d left.{white} Break them: %s."):format(band.kind, left, what)
    end
  end
  return lines
end

-- The delve's line shows only down there: the game never names the delve before it is found.
local HELP = {
  "{c1}Beyond the fortress", "",
  "{c2}Arrows / WASD{white}  walk; walk into a creature to fight it. {c2}F{white} fire bolt  {c2}M{white} mend  {c2}V{white} shove.",
  "Walk off the edge of a screen through a gap to go on. Every stretch you cross takes a watch: four watches make a day.",
  "Walk into timber, stone, barrels and chests to take them. You carry them home; if you fall, you are carried home with nothing.",
  "On the road north the host's scouts and foragers go in bands: break one and the host pays for it in the next siege.",
  "",
  "{c2}F1{white} this help",
}
function Expedition.help(game)
  if not (game.trip and game.trip.kind == "delve") then return HELP end
  local out = {}
  for i, l in ipairs(HELP) do
    out[#out + 1] = l
    if i == #HELP - 2 then out[#out + 1] = "Below, a stair down takes a watch; climbing back is free. The floors stay as you leave them." end
  end
  return out
end

return Expedition

-- The fortress between sieges (bible: Run structure > The days between sieges, The fortress grows, Secrets of
-- the fortress). The leader walks the whole pass on the tile engine, from the keep to the first wall. It
-- starts as ruins; recruits and resources bring rooms back. Bump a recruit in the great hall to send them on
-- a task, a ruin's heap to restore it, the workbench or the forge to make things, the memorial stone to read
-- the names of the dead, your bed to end the day. The fortress hides things: loose stones, bricked-up doors,
-- choked passages, a false bookcase. Each run chooses which hiding places are real. Ground the host crossed in
-- the last siege is scarred, and rooms on it are wrecked. If the fortress falls, you walk through it one last
-- time while it burns. The rules live in src/run.lua; this mode only shows them and asks. It sets
-- game.prompt (a popup) or game.fade (a fade with no popup); main.lua shows them: no LOVE calls here.
--
-- A prompt: { title, text, portrait = { sprite, ramp, person }, options = { { label, detail, disabled, fade, act } } }.
-- person: a recruit or folk id; the popup shows their figure from data/tiles.lua people.
-- Choosing an option calls act(); with fade, the screen fades out first and act() runs while it is dark.
-- act() may return another prompt to show next, or "siege", "newrun" or "title".
local U = require("src.util")
local RNG = require("src.rng")

local Fortress = {
  id = "fortress",
  name = "The Fortress",
  map = "fortress",
  globals = { food_drain_ticks = 1e9, think_radius = 0, player_sight = 30 },
  intro = "Arrows move; bump into people and things to use them.",
  hiding_places = 5, -- how many of the map's hiding places are real in one run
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

-- Deal out the hiding places for this run: which of the map's secrets are real, and what each holds. The
-- key always goes into one of them; the vault behind the black iron door always holds the vault find.
function Fortress.dealSecrets(game)
  local run, def = game.run, game.world.def
  local rng = RNG.new(run.seed * 31 + 5)
  local ids = U.keys(def.secrets); table.sort(ids)
  local finds, keyId = {}, nil
  for id, f in pairs(run.D.finds) do
    if f.key then keyId = id elseif not f.vault then finds[#finds + 1] = id end
  end
  table.sort(finds)
  for i = #ids, 2, -1 do local j = rng:int(1, i); ids[i], ids[j] = ids[j], ids[i] end
  for i = #finds, 2, -1 do local j = rng:int(1, i); finds[i], finds[j] = finds[j], finds[i] end
  table.insert(finds, 1, keyId)
  run.secrets = {}
  for i = 1, math.min(Fortress.hiding_places, #ids) do run.secrets[ids[i]] = { find = finds[i] } end
  run.vault = {}
end

-- A hiding place's tell until it is opened, and what it becomes once it is.
local TELL = { loose = "loose_stone", bricked = "bricked_door", choked = "choked", bookcase = "false_bookcase" }
local OPENED = { loose = "rubble", bricked = "door_open", choked = "rubble", bookcase = "floor" }
local SCAR_ON = { gravel = true, grass = true, weeds = true, floor = true, road = true }

-- Show the fortress as the run has it: the map as drawn, then the scars of the last siege, the rooms
-- (restored rooms as drawn, the rest as ruins), and the hiding places.
function Fortress.applyRooms(game)
  local run, world = game.run, game.world
  local def = world.def
  local want = {}
  for i, id in ipairs(game.fortOrig) do want[i] = id end
  local function set(x, y, id) want[world:idx(x, y)] = id end
  local function orig(x, y) return game.fortOrig[world:idx(x, y)] end
  -- Scars: ash and fallen stone on the ground the host crossed (zone k lies behind wall k: def.zones[k + 1]).
  local scar = RNG.new(run.seed * 17 + run.siege) -- the same scars every time you look, until the next siege
  for k = 1, math.max(run.lost or 0, (run.reached or 1) - 1) do
    local z = def.zones[k + 1]
    for y = z[2], z[3] do
      for x = 0, world.w - 1 do
        if SCAR_ON[orig(x, y)] then
          local roll = scar:float()
          if roll < 0.10 then set(x, y, "ash") elseif roll < 0.14 then set(x, y, "debris") end
        end
      end
    end
  end
  -- The host holds the ground behind every lost wall: the gate of the first wall still held is barred.
  if (run.lost or 0) > 0 then
    local row = def.walls[run.lost + 1]
    for x = def.gate[1], def.gate[2] do set(x, row, "gate") end
  end
  -- Rooms not working (never restored, or lost with their wall) show as ruins.
  for id, place in pairs(def.rooms) do
    local rm = run.D.rooms[id]
    if not run:working(id) then
      local x0, y0, x1, y1 = U.unpack(place.rect)
      for y = y0, y1 do
        for x = x0, x1 do
          local o = orig(x, y)
          local w = RUINED[o] or o
          if x == place.site[1] and y == place.site[2] then w = rm.ruin_site or "heap"
          elseif w == "rubble" and (x * 7 + y * 3) % 5 == 0 then w = "debris" end -- fallen stone, here and there
          set(x, y, w)
        end
      end
    end
  end
  -- Hiding places: the real ones show their tell until opened; what they hold, until taken.
  for cid, st in pairs(run.secrets or {}) do
    local sd = def.secrets[cid]
    if st.opened then
      set(sd.tell[1], sd.tell[2], OPENED[sd.kind])
      for _, p in ipairs(sd.opens) do set(p[1], p[2], "floor") end
    else
      set(sd.tell[1], sd.tell[2], TELL[sd.kind])
    end
    if not st.taken then set(sd.cache[1], sd.cache[2], "cache") end
  end
  if def.vault and run.vault then
    if run.vault.opened then set(def.vault.door[1], def.vault.door[2], "door_open") end
    if not run.vault.taken then set(def.vault.cache[1], def.vault.cache[2], "cache") end
  end
  for y = 0, world.h - 1 do
    for x = 0, world.w - 1 do
      local i = world:idx(x, y)
      if world.t[i] ~= want[i] then world:setTerrain(x, y, want[i]) end
    end
  end
end

-- Where the player is: the zone's name, or the cellar.
function Fortress.where(game, x, y)
  local def = game.world.def
  local c = def.cellar
  if c and x >= c[1] and x <= c[3] and y >= c[2] and y <= c[4] then return "The cellar" end
  for _, f in ipairs(def.floors or {}) do -- the keep's upper floors (bible: The keep's storeys)
    if x >= f[2] and x <= f[4] and y >= f[3] and y <= f[5] then return f[1] end
  end
  for _, z in ipairs(def.zones or {}) do
    if y >= z[2] and y <= z[3] then return z[1] end
  end
  return "On the walls"
end

-- The room this tile lies in, if any: its name if restored, else what its ruin is called.
function Fortress.roomHere(game, x, y)
  local run = game.run
  for id, place in pairs(game.world.def.rooms) do
    local r = place.rect
    if x >= r[1] and x <= r[3] and y >= r[2] and y <= r[4] then
      local rm = run.D.rooms[id]
      return run:working(id) and rm.name or rm.ruin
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
  local function place(kind, x, y, sprite, ramp, name, tile)
    local a = game:spawn(kind, x, y)
    a.def = U.copy(a.def)
    a.def.sprite, a.def.ramp, a.def.tile = sprite, ramp, tile -- tile: data/tiles.lua people
    a.name = name
    return a
  end
  for _, r in ipairs(run:present()) do
    local s
    for id, rm in pairs(run.D.rooms) do -- someone with a room of their own works in it once it is restored
      local w = world.def.rooms[id] and world.def.rooms[id].worker
      if rm.recruit == r.rid and run:working(id) and w and world:isFree(game.player, w[1], w[2]) then s = w end
    end
    s = s or nextHallSpot()
    if s then
      local company = r.recruit.company and run.D.actors[r.recruit.company]
      place("hero", s[1], s[2], company and company.sprite or r.recruit.sprite, company and company.ramp or r.recruit.ramp,
        r.recruit.name, r.rid).rid = r.rid
    end
  end
  for _, fid in ipairs(run.folk) do
    local f = run.D.folk[fid]
    local w = world.def.rooms[f.room].worker
    local s = (run:working(f.room) and w and world:isFree(game.player, w[1], w[2])) and w or nextHallSpot()
    if s then place("hero", s[1], s[2], f.sprite, f.ramp, f.name, fid).folk = fid end
  end
  world:refresh(game.player)
end

---------------------------------------------------------------------------
-- Recruits' stories (src/story.lua): the beat that is due, as a popup. Choosing runs its effects and shows
-- the next beat due, if any.
---------------------------------------------------------------------------
local function storyFace(run, who)
  if not who then return nil end
  local rec, f = run.D.recruits[who], run.D.folk[who]
  if rec then
    local c = rec.company and run.D.actors[rec.company]
    return { rec.portrait, c and c.ramp or rec.ramp, who }
  end
  if f then return { f.portrait, f.ramp, who } end
end

function Fortress.storyPrompt(game, where, arg)
  local run = game.run
  local id = run:storyDue(where or "morning", arg)
  if not id then return nil end
  local sc = run:storyScene(id)
  local p = { title = sc.title, text = sc.text, portrait = storyFace(run, sc.who), options = {} }
  for i, c in ipairs(sc.choices) do
    p.options[#p.options + 1] = { label = c.label, detail = c.detail, disabled = c.disabled, act = function()
      local ok, why = run:storyChoose(id, i)
      if not ok then game:msg(cap(why)) end
      if not game.trip then Fortress.applyRooms(game); Fortress.refresh(game) end -- not while out in the delve
      return Fortress.storyPrompt(game, where, arg) or Fortress.storyPrompt(game, "morning")
    end }
  end
  return p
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
      options = { { label = "Make ready", act = function() return Fortress.storyPrompt(game, "morning") end } } }
  end
  return Fortress.storyPrompt(game, "morning")
end

Fortress.morning = morning

-- Out of a gate (modes/expedition.lua): what lies beyond it, what it costs, and the choice to go.
local function gatePrompt(game, road)
  local run = game.run
  local north = road == "north"
  local text
  if north and (run.lost or 0) > 0 then
    text = ("The gate in the %s. Beyond it the host's fires burn on ground that was ours; past them the road climbs "
      .. "on into the north."):format(run.def.walls[run.lost + 1].name:lower())
  elseif north then
    text = "The gate in the first wall. Beyond it the road climbs north toward the host's country: its outriders, "
      .. "its camps, and what it leaves lying about. Iron and pitch, for those who dare."
  else
    text = "The south gate, and the road down to the lowlands: pine woods, old ruins, and timber and stone for the "
      .. "taking. Wild things live there, and worse the farther you go."
  end
  local per = run.G.run_watches_per_day
  text = text .. (" Every stretch of road you cross takes a watch: %d make a day. Whatever you find, you carry; if "
    .. "you fall out there, you are carried home with nothing."):format(per)
  return { title = north and "The north gate" or "The south gate", text = text, options = {
    { label = "Go out", detail = run.phase ~= "camp" and "Not with the host at the walls." or nil,
      disabled = run.phase ~= "camp", fade = true,
      act = function() require("modes.expedition").leave(game, road) end },
    { label = "Not now" } } }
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
          run.watch = 0
          run:endDay()
          game:msg(("{c1}Day %d.{white}"):format(run.day))
          return morning(game)
        end },
      { label = "Not yet" },
    },
  }
end

-- Send a recruit away for good, to free a bed: asked twice.
local function sendAwayPrompt(game, r)
  local run = game.run
  local ok, why = run:canSendAway(r.rid)
  return { title = ("Send %s away?"):format(r.recruit.name),
    text = ("%s will leave the fortress for good%s, and will not come back this campaign."):format(r.recruit.name,
      r.recruit.company and (", with " .. run.D.actors[r.recruit.company].name) or ""),
    options = {
      { label = "Send them away", detail = not ok and (cap(why) .. ".") or nil, disabled = not ok, act = function()
          run:sendAway(r.rid, "sent")
          Fortress.refresh(game)
          return Fortress.storyPrompt(game, "morning")
        end },
      { label = "Keep them" } } }
end

-- Someone who brings no company: they talk, and may be sent away.
local function companionPrompt(game, r)
  local run = game.run
  local rec = r.recruit
  local works
  for id, rm in pairs(run.D.rooms) do if rm.recruit == r.rid then works = id end end
  local text = cap(rec.title) .. "."
  if works then
    local rm = run.D.rooms[works]
    text = text .. (run:working(works) and (" " .. rm.text)
      or (" %s could work %s, once it is restored."):format(rec.short or rec.name, rm.name:lower()))
  end
  return { title = rec.name, text = text, portrait = { rec.portrait, rec.ramp, r.rid },
    options = { { label = "Go on" },
                { label = "Send them away", act = function() return sendAwayPrompt(game, r) end } } }
end

local function heroPrompt(game, a)
  local run = game.run
  local r = run:recruitById(a.rid)
  if not r.recruit.company then return companionPrompt(game, r) end
  local company = run.D.actors[r.recruit.company]
  local gear = {}
  for _, slot in ipairs({ "weapon", "armour" }) do if r.gear[slot] then gear[#gear + 1] = run.D.gear[r.gear[slot]].name:lower() end end
  local p = {
    layout = "cards", name = r.recruit.name, subtitle = cap(r.recruit.title), ask = "Where should we go?",
    section = "Expeditions",
    bar = { label = cap((company.short or company.name):gsub(" company", "")), cur = run:men(r),
            max = math.ceil(r.max / run.G.health_per_man) },
    title = ("%s, %s"):format(r.recruit.name, r.recruit.title),
    text = ("%s: %d of %d men%s%s. Where should we go?"):format(cap(company.name), run:men(r),
      math.ceil(r.max / run.G.health_per_man), #gear > 0 and (", with " .. table.concat(gear, " and ")) or "",
      (r.drill or 0) > 0 and (", %d days of drill"):format(r.drill) or "")
      .. (r.wounded and (" %s is wounded: if the company breaks again before the next siege ends, %s dies."):format(
        r.recruit.short or r.recruit.name:match("^%S+"), r.recruit.short or r.recruit.name:match("^%S+")) or ""),
    portrait = { r.recruit.portrait, company.ramp, r.rid },
    options = {},
  }
  local ids = U.keys(run.D.tasks)
  table.sort(ids, function(x, y) return run.D.tasks[x].order < run.D.tasks[y].order end)
  for _, id in ipairs(ids) do
    local t = run.D.tasks[id]
    local ok, why = run:canAssign(r.rid, id)
    local haul, finds = run:taskHaul(r, id)
    local days = run:taskDays(r, id)
    local detail = ("%d days. Brings back about %s"):format(days, costText(run, haul))
    if finds then detail = detail .. ", and someone who may join you" end
    p.options[#p.options + 1] = { label = t.name, detail = ok and detail or cap(why) .. ".", disabled = not ok, fade = true,
      card = { name = t.short or t.name, days = days, haul = haul, recruit = finds, why = not ok and (cap(why) .. ".") or nil },
      act = function()
        run:assign(r.rid, id)
        Fortress.refresh(game)
      end }
  end
  local rest = run:restOf(r)
  p.options[#p.options + 1] = { label = "Stay in the fortress", wide = true,
    detail = (rest > 0 and ("Rest: about %d men back on their feet each day"):format(math.ceil(rest / run.G.health_per_man))
      or "The company is at full strength") .. (run:working("drill_yard") and ", and drill." or ".") }
  p.options[#p.options + 1] = { label = "Send away", wide = true, act = function() return sendAwayPrompt(game, r) end,
    detail = ("%d of %d beds taken. They leave the fortress for good."):format(#run.recruits, run:beds()) }
  return p
end

local function restorePrompt(game, roomId, back)
  local run = game.run
  run.firstRuin = true -- the first days' lesson (Fortress.firstStep)
  local rm = run.D.rooms[roomId]
  local ok, why = run:canRestore(roomId)
  local who = rm.folk and run.D.folk[rm.folk]
  local rec = rm.recruit and run:recruitById(rm.recruit) and run.D.recruits[rm.recruit]
  local cost = run:restoreCost(roomId)
  local text = ("It could be %s again, with %s%s. %s"):format(rm.name:lower(), costText(run, cost),
      who and (" and someone who knows the work: " .. who.title) or "", rm.text)
  if run.lostRooms[roomId] then -- taken apart in a story: it never stands again (data/stories.lua lose_room)
    text = ("It will never be %s again: %s."):format(rm.name:lower(), run.lostRooms[roomId])
    return { title = rm.ruin, text = text, options = { { label = back and "Back to the war table" or "Go on", act = back } } }
  end
  return {
    title = rm.ruin, text = text,
    portrait = (who and run:hasFolk(rm.folk) and { who.portrait, who.ramp, rm.folk })
      or (rec and { rec.portrait, rec.ramp, rm.recruit }) or nil,
    options = {
      { label = ("Restore %s"):format(rm.name:lower()),
        detail = ok and costText(run, cost) or (cap(why) .. "."),
        disabled = not ok, fade = true, act = function()
          run:restore(roomId)
          Fortress.applyRooms(game)
          Fortress.refresh(game)
          if back then return back() end
        end },
      { label = back and "Back to the war table" or "Leave it for now", act = back },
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
    if r.recruit.company then
      -- Each company pays for its own men (bible: Equipment).
      local ok, why = run:canForgeFor(rc.makes.gear, r.rid)
      local cost = run:recipeCost(recipeId, r)
      local afford = run:canAfford(cost)
      local parts = { ("%d men: %s."):format(run:menMax(r), costText(run, cost)) }
      if not ok then parts = { cap(why) .. "." }
      elseif not afford then parts[1] = ("%d men: needs %s."):format(run:menMax(r), costText(run, cost)) end
      if ok and r.gear[g.slot] then parts[#parts + 1] = ("Replaces their %s."):format(run.D.gear[r.gear[g.slot]].name:lower()) end
      if ok and r.task then parts[#parts + 1] = "Away: ready when the company is back." end
      local detail = table.concat(parts, " ")
      p.options[#p.options + 1] = { label = r.recruit.name, detail = detail, disabled = not ok or not afford,
        act = function()
          local ok, why = run:craft(recipeId, r.rid)
          if not ok then game:msg(cap(why) .. ".") end
          return craftPrompt(game, rc.room)
        end }
    end
  end
  p.options[#p.options + 1] = { label = "Back", act = function() return craftPrompt(game, rc.room) end }
  return p
end

-- What a restored room can make (the forge: gear; the workshop: fittings and repairs).
-- A room's upgrade (data/rooms.lua upgrade) as a popup choice, or nil when there is none left to build.
local function upgradeOption(game, roomId, reopen)
  local run = game.run
  local rm = run.D.rooms[roomId]
  if not (rm.upgrade and run:working(roomId)) or (run.upgrades and run.upgrades[roomId]) then return nil end
  local ok, why = run:canUpgrade(roomId)
  local cost = run:upgradeCost(roomId)
  return { label = ("Build %s"):format((rm.upgrade.name:gsub("^%u", string.lower))),
    detail = (ok and (cap(costText(run, cost)) .. ".") or ("Needs " .. costText(run, cost) .. ".")) .. " " .. rm.upgrade.text,
    disabled = not ok, fade = true, act = function()
      run:upgrade(roomId)
      Fortress.refresh(game)
      if reopen then return reopen() end
    end }
end
Fortress.upgradeOption = upgradeOption

-- A restored room that makes nothing: what it does, and its upgrade if there is one.
local function roomPrompt(game, roomId)
  local run = game.run
  local rm = run.D.rooms[roomId]
  local text = rm.text
  if run:upgraded(roomId) then text = text .. "\n\n" .. rm.upgrade.name .. ": " .. rm.upgrade.text end
  local p = { title = rm.name, text = text, options = {} }
  local up = upgradeOption(game, roomId)
  if up then p.options[#p.options + 1] = up end
  p.options[#p.options + 1] = { label = "Go on" }
  return p
end

craftPrompt = function(game, roomId)
  local run = game.run
  local rm = run.D.rooms[roomId]
  local stock = {}
  for _, res in ipairs(run:resourceIds()) do stock[#stock + 1] = ("%d %s"):format(run.res[res], res) end
  local who = rm.folk and run.D.folk[rm.folk]
  local p = { title = rm.name, text = (who and (who.name .. ": " .. (run:storyHint(rm.folk) or who.working) .. "\n") or "")
      .. "In the stores: " .. table.concat(stock, ", ") .. ".",
    portrait = who and { who.portrait, who.ramp, rm.folk } or nil, options = {} }
  local ids = {}
  for id, rc in pairs(run.D.recipes) do
    -- Steel stays out of the list until the forge can make it (bible: The cold anvil).
    local steel = rc.makes.gear and run.D.gear[rc.makes.gear].step == "steel"
    if rc.room == roomId and (run.flags.steel or not steel) then ids[#ids + 1] = id end
  end
  table.sort(ids, function(x, y) return run.D.recipes[x].order < run.D.recipes[y].order end)
  for _, id in ipairs(ids) do
    local rc = run.D.recipes[id]
    local m = rc.makes
    local why
    local cost = run:recipeCost(id)
    local detail
    if rc.per_men then
      detail = ("For every %d men: %s."):format(rc.per_men, costText(run, cost)) -- what it does: on the next screen
    elseif not run:canAfford(cost) then why = "Not enough: needs " .. costText(run, cost) .. "."
    elseif m.repair_keep and run.keep.health >= run.keep.max then why = "The keep needs no repair." end
    p.options[#p.options + 1] = { label = rc.name, detail = why or detail or costText(run, cost), disabled = why ~= nil,
      act = function()
        if m.gear then return gearPrompt(game, id) end
        local ok, err = run:craft(id)
        if not ok then game:msg(cap(err) .. ".") end
        return craftPrompt(game, roomId)
      end }
  end
  local up = upgradeOption(game, roomId, function() return craftPrompt(game, roomId) end)
  if up then p.options[#p.options + 1] = up end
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
  if run:working(f.room) and (f.room == "forge") then return craftPrompt(game, "forge") end
  return { title = ("%s, %s"):format(f.name, f.title), text = run:storyHint(a.folk) or (run:working(f.room) and f.working or f.waiting),
    portrait = { f.portrait, f.ramp, a.folk }, options = { { label = "Go on" } } }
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
      text = run:epitaph() .. " It is written in the chronicle (6 on the title screen).",
      options = { { label = "A new campaign", act = function() return "newrun" end },
                  { label = "Back to the title", act = function() return "title" end } } }
  end
  game:msg("{warn}The host is inside the walls. The fortress burns.{white}")
  if #steps == 0 then return finale() end
  return step()
end

---------------------------------------------------------------------------
-- Hiding places
---------------------------------------------------------------------------
local function secretAt(game, x, y, field)
  for cid, st in pairs(game.run.secrets or {}) do
    local sd = game.world.def.secrets[cid]
    if sd[field][1] == x and sd[field][2] == y then return st, sd end
  end
end

-- Work that takes the rest of the day: the day ends, the work is done, the morning comes.
local function dayWork(game, act)
  local run = game.run
  run:endDay()
  act()
  Fortress.applyRooms(game)
  game:msg(("{c1}Day %d.{white}"):format(run.day))
  return morning(game)
end

local function opener(game, st, title, text, label, takesDay, done)
  local run = game.run
  local act = function()
    st.opened = true
    Fortress.applyRooms(game)
    game:msg(done)
  end
  return { title = title, text = text, options = {
    { label = label, detail = takesDay and "The rest of the day goes on it." or nil,
      disabled = takesDay and run.phase ~= "camp", fade = true,
      act = takesDay and function() return dayWork(game, act) end or act },
    { label = "Leave it" } } }
end

local OPEN_TEXT = {
  loose = { "Fitted stones", "Someone fitted these stones in by hand, and the mortar has gone soft. Air moves "
    .. "between them.", "Pull them out", false, "You pull the stones out. There is a space behind them." },
  bricked = { "A bricked-up doorway", "Someone bricked this doorway up long ago, and in a hurry: the courses do "
    .. "not line up. Breaking through will take the rest of the day.", "Break through", true,
    "By evening the bricks are down. A doorway, and darkness behind it." },
  choked = { "A choked passage", "Rubble fills a passage here, packed in from the other side. Clearing it will "
    .. "take the rest of the day.", "Clear it", true, "By evening the passage is clear." },
  bookcase = { "A bookcase", "The ledgers on one shelf are glued together. When you pull at them, the whole case "
    .. "shifts, and cold air breathes out from behind it.", "Swing it open", false,
    "The bookcase swings open on a hinge of black iron." },
}

local function cachePrompt(game, st)
  local run = game.run
  st.taken = true
  local f = run:takeFind(st.find)
  Fortress.applyRooms(game)
  local got = {}
  for _, res in ipairs(run:resourceIds()) do
    if (f.gives[res] or 0) > 0 then got[#got + 1] = ("%d %s"):format(f.gives[res], res) end
  end
  if #got > 0 then game:msg(("You take %s to the stores."):format(table.concat(got, ", "))) end
  return { title = f.name, text = f.text .. (#got > 0 and ("\n\nInto the stores: %s."):format(table.concat(got, ", ")) or ""),
    options = { { label = "Go on" } } }
end

local FLAVOUR = {
  bookcase = { "Ledgers of grain and arrows, swollen with damp.", "Muster rolls. Most of the names are crossed out.",
    "Prayers, in a hand that grows shakier page by page.", "Accounts of a siege long ago. The last pages are blank." },
  well = { "The water is far down, and very cold." },
  barrels = { "Salt meat, and wine gone to vinegar." },
  high_seat = { "The lord's seat. The arms of the chair are worn pale where hands rested on them for a hundred years.",
    "Someone has sat here since the last lord. There is a ring in the dust where a cup stood." },
  statue = { "A knight in stone, both hands on the pommel of a sword. The name on the plinth is worn away." },
  statue_broken = { "A pair of stone legs on a plinth. The rest lies where it fell." },
  pillar_broken = { "The pillar snapped at its waist. The upper drums lie where they rolled." },
  long_table = { "Plates left on the linen, and the linen left to rot. Whoever ate here got up in a hurry." },
  table_broken = { "Split down the middle, as if something heavy came down on it." },
  weapon_rack = { "Spears and swords, still racked. Rust has them now." },
  rack_fallen = { "Someone took the rack down in a hurry and took what was on it." },
  armour_stand = { "A mail coat, gone the colour of old blood with rust." },
  lectern = { "A book of hours left open. The last page anyone read is spotted with damp." },
  crate = { "Nails, and the straw that packed something long since taken." },
  brazier_tipped = { "Kicked over. The coals are long cold." },
  chest_open = { "Empty. The lock was forced." },
  bookcase_toppled = { "Pulled over on its face. The books under it are pulp." },
}

---------------------------------------------------------------------------
-- The keep's storeys and the war table (bible: The keep's storeys; The war table)
---------------------------------------------------------------------------
-- The keep stair: every floor but this one.
function Fortress.stairPrompt(game, tx, ty)
  local p = { title = "The keep stair", text = "Worn stone steps, a rail of old oak beside them.", options = {} }
  for _, sp in ipairs(game.world.def.keep_stair) do
    if math.max(math.abs(sp.at[1] - tx), math.abs(sp.at[2] - ty)) > 1 then -- the flight's arch is two tiles wide
      p.options[#p.options + 1] = { label = "To " .. sp.name, fade = true, act = function()
        local w = game.world
        w:moveActor(game.player, sp.arrive[1], sp.arrive[2])
        game.player.dx, game.player.dy = sp.arrive[1], sp.arrive[2]
        w:refresh(game.player)
        if sp == game.world.def.keep_stair[#game.world.def.keep_stair] then
          game:msg("The wind is cold up here. Lean on the north parapet to look out over the pass.")
        end
      end }
    end
  end
  p.options[#p.options + 1] = { label = "Stay here" }
  return p
end

-- What you see from the battlements: the walls, and the road north.
function Fortress.battlementsView(game)
  local run = game.run
  local walls = 6 - (run.lost or 0)
  local text = ("From the keep's roof you can see the whole pass: %s, and beyond them the road north."):format(
    walls == 6 and "all six walls" or ("the %s walls still yours, and the host's fires on the rest"):format(
      ({ "one", "two", "three", "four", "five" })[walls] or tostring(walls)))
  if run.phase == "camp" and run.daysLeft then
    local d = run:daysLeft()
    if d <= 2 then text = text .. " Dust hangs over the road. The host is close." end
  end
  return text
end

-- The lookout (bible: The keep's storeys): leaning on the north parapet, the whole pass laid out below, drawn as
-- a scene (src/render/vista.lua): the walls as the run has them, the sky of this watch, the host if it is close.
function Fortress.lookout(game)
  local run = game.run
  local reached = math.max(run.lost or 0, (run.reached or 1) - 1)
  return { layout = "vista", title = "From the battlements", text = Fortress.battlementsView(game),
    vista = { lost = run.lost or 0, scarred = reached, watch = run.watch or 0,
              near = run.phase == "camp" and run.daysLeft and run:daysLeft() <= 2 or false },
    options = Fortress.lookoutOptions(game) }
end

-- Waiting on the roof: the day goes on a watch at a time, until night (the last watch). Sleep ends the day.
local WATCH = { "morning", "midday", "evening", "night" }
function Fortress.lookoutOptions(game)
  local run = game.run
  local w, per = run.watch or 0, run.G.run_watches_per_day
  local opts = {}
  if run.phase == "camp" and w < per - 1 then
    opts[#opts + 1] = { label = ("Wait until %s"):format(WATCH[w + 2] or "later"),
      detail = "Watch the pass while the day goes on. The time is gone for today's work.",
      act = function() run.watch = w + 1; return Fortress.lookout(game) end }
  end
  opts[#opts + 1] = { label = "Go back" }
  return opts
end

-- The war table: a plan of the fortress and a checklist of what is left to do. Hiding places and stories are
-- never on it. Each room: a ruin, restored, upgraded, lost in a story, or held by the host.
function Fortress.roomState(run, id)
  if run.lostRooms[id] then return "lost", "lost for good" end
  if run:heldByHost(id) then return "held", "held by the host" end
  if run.rooms[id] and not run:working(id) then return "idle", "restored, but nobody is left to work it" end
  if run.rooms[id] and run.upgrades and run.upgrades[id] then return "upgraded", "upgraded" end
  if run.rooms[id] then return "restored", "restored" end
  return "ruin", "a ruin"
end

-- The war table (bible: The war table): a schematic of the fortress, the host's side to the right, made of
-- chambers you can point at and inspect: each room, each wall and the keep's ground floor. Choosing a ruined
-- room offers to restore it. Hiding places and stories are never on it.
local STATE_SAID = { ruin = "A ruin", restored = "Restored", upgraded = "Upgraded", lost = "Lost for good",
  held = "Held by the host", idle = "Restored, but nobody is left to work it" }
local NUMBER = { "first", "second", "third", "fourth", "fifth", "sixth" }
function Fortress.warTable(game, sel)
  local run, def = game.run, game.world.def
  local chambers, done, total = {}, 0, 0
  local function back(i) return function() return Fortress.warTable(game, i) end end
  local ids = U.keys(def.rooms)
  table.sort(ids, function(a, b) return (run.D.rooms[a].order or 99) < (run.D.rooms[b].order or 99) end)
  for _, id in ipairs(ids) do
    local rm, place = run.D.rooms[id], def.rooms[id]
    local state = Fortress.roomState(run, id)
    total = total + 1
    if state == "restored" or state == "upgraded" then done = done + 1 end
    local lines = { rm.text }
    local who = rm.folk and run.D.folk[rm.folk]
    if who and run:hasFolk(rm.folk) and run.rooms[id] then lines[#lines + 1] = who.name .. " works here." end
    local hint
    if state == "ruin" then
      local ok, why = run:canRestore(id)
      lines[#lines + 1] = "To restore: " .. costText(run, run:restoreCost(id))
        .. (who and (", and someone who knows the work: " .. who.title) or "") .. "."
      hint = ok and "Choose it to restore it." or (cap(why) .. ".")
    elseif state == "lost" then lines = { ("It will never be %s again: %s."):format(rm.name:lower(), run.lostRooms[id]) } end
    chambers[#chambers + 1] = { kind = "room", name = state == "ruin" and rm.ruin or rm.name, state = state,
      said = STATE_SAID[state], rect = place.rect, tile = state == "ruin" and rm.ruin_site or rm.site,
      lines = lines, hint = hint, room = id }
  end
  for k, y in ipairs(def.walls) do
    local lost = k <= (run.lost or 0)
    local o = def.outline[y + 1]
    chambers[#chambers + 1] = { kind = "wall", name = ("The %s wall"):format(NUMBER[k]), state = lost and "held" or "wall",
      said = lost and "Lost to the host" or "Held", rect = { o[1], y, o[2], y + 1 },
      lines = { lost and "The host's fires burn on it now." or
        (k == (run.lost or 0) + 1 and "The host comes here first." or "Behind the walls in front of it.") } }
  end
  for _, kr in ipairs(def.keep_rooms) do
    chambers[#chambers + 1] = { kind = "keep", name = kr[1], state = "keep", said = "The keep",
      rect = { kr[2], kr[3], kr[4], kr[5] }, lines = { kr[6] } }
  end
  local options = {}
  for i, c in ipairs(chambers) do
    options[i] = { label = c.name, chamber = c, act = function()
      if c.room and c.state == "ruin" then return restorePrompt(game, c.room, back(i)) end
      return Fortress.warTable(game, i)
    end }
  end
  options[#options + 1] = { label = "Step back" }
  return { layout = "wartable", title = "The war table", sel = sel,
    text = ("%d of %d rooms restored; %d of 6 walls held."):format(done, total, 6 - (run.lost or 0)),
    outline = def.outline, keep = { 14, 96, 54, 110 }, options = options }
end

---------------------------------------------------------------------------
-- Hooks
---------------------------------------------------------------------------
function Fortress.on_start(game)
  local run = game.run
  run.sink = function(text) game:msg(text) end
  game.fortOrig = U.copy(game.world.t)
  if not run.secrets then Fortress.dealSecrets(game) end
  Fortress.applyRooms(game)
  Fortress.refresh(game)
  if run.day > 1 then
    game:msg(("Day %d. You wake in the keep, as you left it."):format(run.day))
    return
  end
  game:msg("The fortress is a ruin. You wake in the keep. The panel says what to try first.")
end

function Fortress.on_bump(game, other, tx, ty)
  local run = game.run
  if not run then return false end
  -- A story waiting on this person (bible: Stories that take legwork) comes before their usual popup.
  local who = other and (other.rid or other.folk)
  if who and run:storyDue("talk", who) then game.prompt = Fortress.storyPrompt(game, "talk", who); return true end
  if other and other.rid then game.prompt = heroPrompt(game, other); return true end
  if other and other.folk then game.prompt = folkPrompt(game, other); return true end
  local world, def = game.world, game.world.def
  -- A place a story sends the player to.
  for place, xy in pairs(def.places or {}) do
    if xy[1] == tx and xy[2] == ty and run:storyDue("go", place) then
      game.prompt = Fortress.storyPrompt(game, "go", place)
      return true
    end
  end
  local id = world:terrainId(tx, ty)
  local room = roomAt(game, tx, ty)
  if room and not run:working(room) then game.prompt = restorePrompt(game, room); return true end
  if room == "workshop" or room == "forge" then game.prompt = craftPrompt(game, room); return true end
  if room == "chapel" then
    game.prompt = { title = "The hall of the fallen", text = namesOfTheFallen(run), options = { { label = "Go on" } } }
    return true
  end
  if room and run.D.rooms[room].upgrade then game.prompt = roomPrompt(game, room); return true end
  if room then game:msg(("{c1}%s{white}. %s"):format(run.D.rooms[room].name, run.D.rooms[room].text)); return true end
  if id == "bed" or id == "bed_foot" then game.prompt = bedPrompt(game); return true end
  if id == "keep_stair" or id == "keep_stair_down" then game.prompt = Fortress.stairPrompt(game, tx, ty); return true end
  if id == "war_table" or id == "war_table_w" or id == "war_table_e" then game.prompt = Fortress.warTable(game); return true end
  if id == "wall" and Fortress.where(game, tx, ty) == "The battlements" then
    local roof = def.floors and def.floors[#def.floors]
    if roof and ty == roof[3] then game.prompt = Fortress.lookout(game); return true end -- the north parapet
    game:msg(Fortress.battlementsView(game))
    return true
  end
  -- Hiding places and what they hold.
  local st, sd = secretAt(game, tx, ty, "tell")
  if st and not st.opened then
    local o = OPEN_TEXT[sd.kind]
    game.prompt = opener(game, st, o[1], o[2], o[3], o[4], o[5])
    return true
  end
  if id == "cache" then
    st = secretAt(game, tx, ty, "cache")
    if not st and def.vault and def.vault.cache[1] == tx and def.vault.cache[2] == ty then
      st = run.vault
      for fid, f in pairs(run.D.finds) do if f.vault then st.find = fid end end
    end
    if st then game.prompt = cachePrompt(game, st); return true end
  end
  if id == "sealed_door" then
    if run.hasKey then
      game.prompt = opener(game, run.vault, "The black iron door", "The iron key fits. It turns as if the lock "
        .. "were oiled yesterday.", "Open the door", false, "The door swings inward without a sound.")
    else
      game:msg("A door of black iron, with no handle. Its keyhole is shaped like a closed eye.")
    end
    return true
  end
  if id == "crack" then
    run.heardCrack = true
    if run.crackOpen then
      game.prompt = { title = "The crack", text = "The crack is wide enough now to squeeze through, sideways. Cold air "
        .. "rises out of it. Whatever is down there has been waiting a long time. Each way down you find will take a "
        .. "watch of the day; whatever you find, you carry, and if you fall, you lose it.",
        options = { { label = "Go down", fade = true, act = function() require("modes.expedition").delve(game) end },
                    { label = "Not now" } } }
    else
      game.prompt = { title = "A crack in the rock", text = "A crack in the cellar wall, too narrow for a hand. Cold "
        .. "air breathes out of it, slow and steady, like something asleep. Far below, water drips. Or something knocks.",
        options = {
          { label = "Work at it with a bar", detail = "The rest of the day goes on it.", disabled = run.phase ~= "camp",
            fade = true, act = function()
              return dayWork(game, function()
                run.crackOpen = true
                game:msg("By evening the crack is wide enough to squeeze through. The air from it is very cold.")
              end)
            end },
          { label = "Leave it" } } }
    end
    return true
  end
  if id == "stairs_down" or id == "stairs_up" then
    local s = def.stairs
    local to = id == "stairs_down" and s.down_to or s.up_to
    game.fade = function()
      world:moveActor(game.player, to[1], to[2])
      game.player.dx, game.player.dy = to[1], to[2]
      world:refresh(game.player)
      game:msg(id == "stairs_down" and "You go down into the cellar. It is cold, and smells of salt and old stone."
        or "You climb back up into the keep.")
    end
    return true
  end
  if FLAVOUR[id] then
    local list = FLAVOUR[id]
    game:msg(list[(tx * 3 + ty) % #list + 1])
    return true
  end
  if id == "gate" then
    game.prompt = gatePrompt(game, ty > world.def.walls[#world.def.walls] and "south" or "north")
    return true
  end
  return false
end

-- The side panel: the day, the host, where you are, the stores, the rooms, who is away.
function Fortress.panel(game)
  local run = game.run
  local when
  if run.warned or run.scouted then when = ("{warn}The host arrives on day %d.{white}"):format(run.arrival)
  else when = ("The host: day %d to %d."):format(run.window[1], run.window[2]) end
  -- Stores two to a line, in columns.
  local stock, ids = {}, run:resourceIds()
  for i = 1, #ids, 2 do
    local a = ("%-6s{c2}%3d{white}"):format(cap(ids[i]), run.res[ids[i]])
    local b = ids[i + 1] and ("     %-6s{c2}%3d"):format(cap(ids[i + 1]), run.res[ids[i + 1]]) or ""
    stock[#stock + 1] = a .. b
  end
  local away = {}
  for _, r in ipairs(run.recruits) do
    if r.task then away[#away + 1] = ("%s (%d days)"):format(r.recruit.short or r.recruit.name:match("^%S+"), r.task.left) end
  end
  local working = 0
  for id in pairs(run.rooms) do if run:working(id) then working = working + 1 end end
  local px, py = game.player.x, game.player.y
  local room = Fortress.roomHere(game, px, py)
  local lines = {
    ("#Day %d|{quiet}Siege %d of %d"):format(run.day, run.siege, run.G.run_sieges),
    when, "",
    "#Here", Fortress.where(game, px, py),
  }
  if room then lines[#lines + 1] = "{quiet}" .. room end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "#Stores"
  for _, l in ipairs(stock) do lines[#lines + 1] = l end
  lines[#lines + 1] = ""
  lines[#lines + 1] = ("#Fortress|{quiet}%d of %d rooms"):format(working, #U.keys(run.D.rooms))
  lines[#lines + 1] = #away > 0 and ("Away: " .. table.concat(away, ", ")) or "{quiet}Everyone is home."
  return lines
end

-- The same, as parts the renderer lays out (src/render.lua drawSidebar): the day track, store tiles,
-- a slot for each room. Fortress.panel stays for text-only use.
function Fortress.sidebar(game)
  local run = game.run
  local px, py = game.player.x, game.player.y
  local stores = {}
  for _, id in ipairs(run:resourceIds()) do stores[#stores + 1] = { id = id, name = cap(id), n = run.res[id] } end
  local ids = U.keys(run.D.rooms)
  table.sort(ids, function(a, b) return run.D.rooms[a].order < run.D.rooms[b].order end)
  local rooms, working = {}, 0
  for _, id in ipairs(ids) do
    local rm = run.D.rooms[id]
    local state = run:working(id) and "built" or (run:heldByHost(id) and "lost" or "ruin")
    if state == "built" then working = working + 1 end
    rooms[#rooms + 1] = { id = id, tile = rm.site, state = state }
  end
  local away = {}
  for _, r in ipairs(run.recruits) do
    if r.task then away[#away + 1] = ("%s (%d days)"):format(r.recruit.short or r.recruit.name:match("^%S+"), r.task.left) end
  end
  return {
    day = run.day, siege = run.siege, sieges = run.G.run_sieges,
    from = run.windowFrom or 1, window = run.window, arrival = (run.warned or run.scouted) and run.arrival or nil,
    where = Fortress.where(game, px, py), room = Fortress.roomHere(game, px, py),
    stores = stores, rooms = rooms, working = working,
    away = #away > 0 and ("Away: " .. table.concat(away, ", ")) or "Everyone is home.",
    goal = Fortress.firstStep(game),
  }
end

-- The first days, taught by doing: the next thing to try, until each has been done once. Then nothing.
function Fortress.firstStep(game)
  local run = game.run
  if run.siege > 1 or run.taught then return nil end
  local sent = false
  for _, r in ipairs(run.recruits) do if r.task then sent = true end end
  if not (sent or run.firstSent) then
    return "Find your captains in the great hall and walk into one. Send their company out for timber or stone."
  end
  run.firstSent = true
  if not run.firstRuin then return "Walk north into the ruined rooms and bump a heap of stone to see what it could become." end
  if run.day == 1 then return "Sleep in your bed in the keep to end the day. Your captains come back with what they found." end
  run.taught = true
  return nil
end

function Fortress.check_victory() return false end

Fortress.peaceful = true -- main.lua: no combat keys here

Fortress.help = {
  "{c1}In the fortress", "",
  "{c2}Arrows / WASD{white}  walk. Hold a direction to keep walking. {c2}Click{white} a place to walk there.",
  "Walk into people and things to use them: talk to your captains, restore a ruin, open a door, sleep in your bed.",
  "{c2}1-9{white} or {c2}arrows{white} and {c2}Enter{white}  choose in a popup.   {c2}Esc{white}  close it.", "",
  "{c1}The goal",
  "Hold the fortress through three sieges. A wall the host takes stays taken; if the keep falls, the campaign ends.", "",
  "{c1}The days",
  "Every task and every night costs a day. The panel shows when the host may come; the sentries see it a few days before, and riders call everyone home.", "",
  "{c1}Beyond the walls",
  "Walk into the north gate or the south gate to go out. Every stretch of road takes a watch of the day. Bring home what you find; fall, and you lose it.", "",
  "{c2}F1{white} this help   {c2}F2{white} scanlines   {c2}F3{white} calm mode",
  "{quiet}Esc on the map leaves for the title screen. The campaign is saved each morning: Continue picks it up.",
}

return Fortress

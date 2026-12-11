-- Loads every data table and checks it against the schemas in the design bible.
-- A missing field or a broken reference stops the game at load with a clear message.
local U = require("src.util")

local Data = {}

local REQUIRED = {
  terrain = { "name", "sprite", "ramp", "walkable", "flyable", "blocks_sight", "move_mult", "flammable",
              "burns_into", "on_enter", "light", "noise_mult", "breakable", "door" },
  actors = { "name", "sprite", "ramp", "health", "might", "magic", "luck", "dodge", "phys_def", "mag_def",
             "move_speed", "sight", "hearing", "smell", "faction", "brain", "flee_at", "back_off", "powers",
             "power_delay", "flags", "corpse", "xp" },
  actions = { "name", "time", "block_ticks", "energy", "cooldown", "global_cooldown", "shape", "range", "radius",
              "effects", "noise", "violent", "fine", "overworld" },
  items = { "name", "kind", "sprite", "ramp", "value", "weight", "stack" },
  statuses = { "name", "decay", "icon", "ramp" },
  encounters = { "members", "level", "terrain", "weight" },
  war_host = { "members", "level", "weight" },
  resources = { "name", "ramp", "order", "text" },
  tasks = { "name", "order", "days", "text" },
  rooms = { "name", "order", "ruin", "cost", "site", "built", "text" },
  folk = { "name", "title", "sprite", "ramp", "portrait", "room", "waiting", "working" },
  finds = { "name", "order", "text", "gives" },
  gear = { "name", "slot", "text" },
  recipes = { "name", "order", "cost", "makes" },
  recruits = { "name", "title", "arms", "hands", "field" },
  stories = { "first", "start", "beats" },
  abilities = { "name", "cost", "effect", "text" },
  war_events = { "after_wave", "title", "text", "choices" },
  fittings = { "name", "text" },
}

local WEAPON_FIELDS = { "phys", "mag", "variance", "time", "crit", "statuses", "wide", "reach", "verb" }

local FACTIONS = { player = true, ally = true, villager = true, neutral = true, enemy = true, chaos = true }

local function fail(fmt, ...) error("Data error: " .. string.format(fmt, ...), 0) end

local function hasSprite(D, name)
  return D.sprites[name] ~= nil or D.sprites[name .. "_1"] ~= nil
end

function Data.load()
  local D = {}
  for _, n in ipairs({ "globals", "terrain", "actors", "items", "actions", "encounters", "palette",
                       "statuses", "sprites", "sounds", "recruits", "abilities", "war_events", "fittings",
                       "war_host", "champions", "resources", "tasks", "gear", "recipes", "rooms", "folk", "stories",
                       "finds", "tiles", "duels" }) do
    D[n] = require("data." .. n)
  end

  -- Companies: health comes from their men.
  for _, row in pairs(D.actors) do
    if row.men then row.health = row.men * D.globals.health_per_man end
  end

  -- Required fields; every row learns its own id.
  for tname, fields in pairs(REQUIRED) do
    for id, row in pairs(D[tname]) do
      for _, f in ipairs(fields) do
        if row[f] == nil then fail("data/%s.lua: '%s' is missing field '%s'", tname, id, f) end
      end
      row.id = id
    end
  end

  -- Palette: hex strings to RGB.
  local P = D.palette
  P.rgb = { black = U.hexToRGB(P.black), white = U.hexToRGB(P.white) }
  P.ramp = {}
  for name, ramp in pairs(P.ramps) do
    P.ramp[name] = { U.hexToRGB(ramp[1]), U.hexToRGB(ramp[2]), U.hexToRGB(ramp[3]) }
  end
  local function colour(spec) return P.ramp[spec[1]][spec[2]] end
  P.fixedRGB, P.uiRGB = {}, {}
  for k, spec in pairs(P.fixed) do P.fixedRGB[k] = colour(spec) end
  for k, spec in pairs(P.ui) do P.uiRGB[k] = colour(spec) end

  local function checkRamp(where, r) if not P.ramp[r] then fail("%s uses unknown ramp '%s'", where, r) end end
  local function checkSprite(where, s) if not hasSprite(D, s) then fail("%s uses unknown sprite '%s'", where, s) end end

  for id, t in pairs(D.terrain) do
    checkRamp("terrain " .. id, t.ramp); checkSprite("terrain " .. id, t.sprite)
    if not D.terrain[t.burns_into] then fail("terrain %s burns into unknown '%s'", id, t.burns_into) end
    for _, op in ipairs(t.on_enter) do
      if not D.statuses[op[2]] then fail("terrain %s on_enter uses unknown status '%s'", id, op[2]) end
    end
  end

  for id, it in pairs(D.items) do
    checkRamp("item " .. id, it.ramp); checkSprite("item " .. id, it.sprite)
    if it.kind == "weapon" then
      for _, f in ipairs(WEAPON_FIELDS) do
        if it[f] == nil then fail("data/items.lua: weapon '%s' is missing field '%s'", id, f) end
      end
      for s in pairs(it.statuses) do if not D.statuses[s] then fail("weapon %s uses unknown status %s", id, s) end end
    end
    if it.use and not D.actions[it.use] then fail("item %s uses unknown action '%s'", id, it.use) end
  end

  for id, a in pairs(D.actors) do
    checkRamp("actor " .. id, a.ramp); checkSprite("actor " .. id, a.sprite)
    if a.corpse then checkSprite("actor " .. id .. " corpse", a.corpse) end
    if not FACTIONS[a.faction] then fail("actor %s has unknown faction '%s'", id, a.faction) end
    if a.melee and not D.items[a.melee] then fail("actor %s melee weapon '%s' not in items", id, a.melee) end
    if a.ranged and not D.items[a.ranged] then fail("actor %s ranged weapon '%s' not in items", id, a.ranged) end
    for _, p in ipairs(a.powers) do if not D.actions[p] then fail("actor %s power '%s' not in actions", id, p) end end
  end

  for id, e in pairs(D.encounters) do
    for _, m in ipairs(e.members) do
      if not D.actors[m[1]] then fail("encounter %s uses unknown actor '%s'", id, m[1]) end
    end
  end

  for id, s in pairs(D.statuses) do checkRamp("status " .. id, s.ramp) end

  for id, r in pairs(D.recruits) do
    if r.company then
      local c = D.actors[r.company]
      if not c or not c.men then fail("recruit %s leads unknown company '%s'", id, tostring(r.company)) end
    elseif not (r.sprite and r.ramp) then
      fail("recruit %s has no company, so needs a sprite and a ramp", id)
    end
    for _, k in ipairs({ "arms", "hands", "field" }) do
      local v = r[k]
      if type(v) ~= "number" or v < 1 or v > (k == "arms" and r.solitary and 4 or 3) then fail("recruit %s has a bad %s", id, k) end
    end
    if r.solitary and not r.company then fail("recruit %s fights alone, so needs a company row for themself", id) end
    if r.story and not (D.stories[r.story] and D.stories[r.story].recruit == id) then fail("recruit %s names story '%s', which does not bring them", id, r.story) end
    if r.ability and not D.abilities[r.ability] then fail("recruit %s has unknown ability '%s'", id, r.ability) end
    if r.portrait then checkSprite("recruit " .. id, r.portrait) end
    if r.crest and not ({ bar = true, pale = true, chevron = true, cross = true, chief = true, saltire = true })[r.crest] then
      fail("recruit %s has unknown crest '%s'", id, r.crest)
    end
  end
  for id, g in pairs(D.war_host) do
    for _, m in ipairs(g.members) do
      if not D.actors[m[1]] then fail("war host group %s uses unknown actor '%s'", id, m[1]) end
    end
  end
  if #D.champions == 0 then fail("data/champions.lua needs at least one name") end
  -- The days between sieges.
  local function checkResources(where, t)
    for r, n in pairs(t) do
      if not D.resources[r] then fail("%s uses unknown resource '%s'", where, r) end
      if type(n) ~= "number" or n < 0 then fail("%s has a bad amount of %s", where, r) end
    end
  end
  for id, t in pairs(D.tasks) do
    if t.resource and (not D.resources[t.resource] or not t.per_men) then fail("task %s needs a known resource and per_men", id) end
    if t.gives then checkResources("task " .. id, t.gives) end
    if not (t.resource or t.gives) then fail("task %s brings back nothing", id) end
    if t.recruit and not D.recruits[t.recruit] then fail("task %s brings unknown recruit '%s'", id, t.recruit) end
    if t.folk and not D.folk[t.folk] then fail("task %s brings unknown folk '%s'", id, t.folk) end
  end
  for id, g in pairs(D.gear) do
    if g.slot ~= "weapon" and g.slot ~= "armour" then fail("gear %s has unknown slot '%s'", id, tostring(g.slot)) end
  end
  for id, r in pairs(D.recipes) do
    checkResources("recipe " .. id, r.cost)
    local m = r.makes
    if m.fitting and not D.fittings[m.fitting] then fail("recipe %s makes unknown fitting '%s'", id, m.fitting) end
    if m.gear and not D.gear[m.gear] then fail("recipe %s makes unknown gear '%s'", id, m.gear) end
    if not (m.fitting or m.gear or m.repair_keep) then fail("recipe %s makes nothing", id) end
    if r.room and not D.rooms[r.room] then fail("recipe %s is made in unknown room '%s'", id, r.room) end
  end
  for id, rm in pairs(D.rooms) do
    checkResources("room " .. id, rm.cost)
    if rm.folk and not D.folk[rm.folk] then fail("room %s needs unknown folk '%s'", id, rm.folk) end
    for _, t in ipairs({ rm.site, rm.ruin_site }) do
      if not D.terrain[t] then fail("room %s uses unknown terrain '%s'", id, t) end
    end
  end
  for id, f in pairs(D.folk) do
    if not D.rooms[f.room] then fail("folk %s works in unknown room '%s'", id, f.room) end
  end
  for id, rm in pairs(D.rooms) do
    if rm.recruit and not D.recruits[rm.recruit] then fail("room %s needs unknown recruit '%s'", id, rm.recruit) end
  end
  for id, r in pairs(D.recruits) do if r.upkeep then checkResources("recruit " .. id .. " upkeep", r.upkeep) end end
  -- Recruits' stories (data/stories.lua; src/story.lua runs them).
  local STORY_EFFECTS = { ["next"] = 3, ["end"] = 2, recruit = 2, leave = 2, threat = 2, siege_note = 2, close_task = 2,
                          open_task = 2, lose_task = 2, upkeep = 3, upkeep_end = 1, beds = 2, flag = 2, msg = 2,
                          lose_room = 2, wait = 1 }
  local STARTS = { morning = true, task = true, delve = true, talk = true, go = true }
  for id, st in pairs(D.stories) do
    local where = "story " .. id
    if st.recruit and not D.recruits[st.recruit] then fail("%s brings unknown recruit '%s'", where, tostring(st.recruit)) end
    if not st.recruit and not st.always then fail("%s brings no recruit, so it must be dealt every run (always)", where) end
    if not st.beats[st.first] then fail("%s starts with unknown beat '%s'", where, tostring(st.first)) end
    local person
    local function checkStart(w, s0)
      if not STARTS[s0.on or "morning"] then fail("%s starts on unknown trigger '%s'", w, tostring(s0.on)) end
      if s0.on == "task" and not D.tasks[s0.task] then fail("%s waits on unknown task '%s'", w, tostring(s0.task)) end
      if s0.on == "delve" and type(s0.depth) ~= "number" then fail("%s needs a depth", w) end
      if s0.on == "talk" then
        if not s0.who then fail("%s waits to talk to nobody", w) end
        person(w, s0.who)
        if s0.room and not D.rooms[s0.room] then fail("%s waits on unknown room '%s'", w, s0.room) end
      end
      if s0.on == "go" and type(s0.place) ~= "string" then fail("%s needs a place", w) end
      if s0.by and not (type(s0.by) == "number" and st.beats[s0.late or ""]) then fail("%s: a deadline needs days and a late beat", w) end
      if s0.hint and type(s0.hint) ~= "string" then fail("%s: hint must be text", w) end
      if s0.hint_who then person(w, s0.hint_who) end
    end
    for _, w in ipairs(st.witness or {}) do
      if not D.recruits[w] then fail("%s names unknown witness '%s'", where, w) end
    end
    function person(w, who)
      if who == "$witness" then
        if not st.witness then fail("%s uses a witness but the story names none", w) end
      elseif who and not D.recruits[who] and not D.folk[who] then fail("%s names unknown person '%s'", w, who) end
    end
    checkStart(where, st.start)
    for bid, b in pairs(st.beats) do
      local bw = where .. " beat " .. bid
      if type(b.title) ~= "string" or type(b.text) ~= "string" then fail("%s needs a title and a text", bw) end
      person(bw, b.who)
      if not b.choices or #b.choices == 0 then fail("%s has no choices", bw) end
      for i, ch in ipairs(b.choices) do
        local cw = ("%s choice %d"):format(bw, i)
        if type(ch.label) ~= "string" then fail("%s needs a label", cw) end
        local goes = false
        if ch.cost then checkResources(cw, ch.cost) end
        for _, e in ipairs(ch.effects or {}) do
          local n = STORY_EFFECTS[e[1]]
          if not n then fail("%s uses unknown effect '%s'", cw, tostring(e[1])) end
          if #e < n then fail("%s: effect '%s' is missing a value", cw, e[1]) end
          if e[1] == "next" or e[1] == "end" or e[1] == "wait" then goes = true end
          if e[1] == "lose_room" and not D.rooms[e[2]] then fail("%s names unknown room '%s'", cw, e[2]) end
          if e[1] == "next" then
            if not st.beats[e[2]] then fail("%s goes on to unknown beat '%s'", cw, tostring(e[2])) end
            if type(e[3]) == "table" then checkStart(cw, e[3])
            elseif type(e[3]) ~= "number" and e[3] ~= "after_siege" then fail("%s: bad 'when' for next", cw) end
          end
          if e[1] == "recruit" and not D.recruits[e[2]] then fail("%s brings unknown recruit '%s'", cw, e[2]) end
          if e[1] == "leave" then person(cw, e[2]); if e[2] ~= "$witness" and not D.recruits[e[2]] then fail("%s: '%s' is no recruit", cw, e[2]) end end
          if (e[1] == "close_task" or e[1] == "open_task" or e[1] == "lose_task") and not D.tasks[e[2]] then
            fail("%s names unknown task '%s'", cw, e[2])
          end
          if e[1] == "upkeep" and not D.resources[e[2]] then fail("%s uses unknown resource '%s'", cw, e[2]) end
        end
        if not goes then fail("%s neither goes on nor ends the story", cw) end
      end
    end
  end
  local keys, vaults = 0, 0
  for id, f in pairs(D.finds) do
    checkResources("find " .. id, f.gives)
    if f.key then keys = keys + 1 end
    if f.vault then vaults = vaults + 1 end
  end
  if keys ~= 1 or vaults ~= 1 then fail("data/finds.lua needs exactly one key and one vault find") end
  local EFFECTS = { msg = true, chance = true, weaken_next_wave = true, unit_loss = true }
  local function checkEffects(where, list)
    for _, e in ipairs(list) do
      if not EFFECTS[e[1]] then fail("%s uses unknown effect '%s'", where, tostring(e[1])) end
      if e[1] == "chance" then checkEffects(where, e[3]); checkEffects(where, e[4]) end
      if e[1] == "unit_loss" and not D.recruits[e[2]] then fail("%s names unknown recruit '%s'", where, e[2]) end
    end
  end
  for id, f in pairs(D.fittings) do
    if f.effect and not ({ pour_oil = true })[f.effect] then fail("fitting %s has unknown effect '%s'", id, f.effect) end
    if f.effect and (not f.cost or not f.charges) then fail("fitting %s has an effect but no cost or charges", id) end
  end
  for id, ev in pairs(D.war_events) do
    for i, ch in ipairs(ev.choices) do checkEffects(("war event %s choice %d"):format(id, i), ch.effects) end
  end

  -- World tiles (data/tiles.lua): every terrain, creature and item seen in the world view has one.
  local TL = D.tiles
  for id in pairs(D.terrain) do
    if not TL.terrain[id] then fail("data/tiles.lua: terrain '%s' has no tile", id) end
  end
  for id, a in pairs(D.actors) do
    if not a.men and not TL.sprites[a.sprite] then fail("data/tiles.lua: creature '%s' (sprite %s) has no tile", id, a.sprite) end
  end
  for id, it in pairs(D.items) do
    if not TL.sprites[it.sprite] then fail("data/tiles.lua: item '%s' (sprite %s) has no tile", id, it.sprite) end
  end
  for _, group in pairs({ TL.terrain, TL.sprites, TL.people, TL.folk16 or {} }) do
    for id, t in pairs(group) do
      if t.on and not TL.terrain[t.on] then fail("data/tiles.lua: '%s' stands on unknown tile '%s'", id, t.on) end
      if t[1] and not TL.sheets[t[1]] then fail("data/tiles.lua: '%s' names unknown sheet '%s'", id, t[1]) end
      if not (t[1] or t.blank or t.wall or t.doorway) then fail("data/tiles.lua: '%s' has no sheet, wall or blank", id) end
      if t.hd and not TL.sheets[t.hd[1]] then fail("data/tiles.lua: '%s' has 16 px art on unknown sheet '%s'", id, t.hd[1]) end
    end
  end

  return D
end

return Data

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
                       "statuses", "sprites", "sounds" }) do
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

  return D
end

return Data

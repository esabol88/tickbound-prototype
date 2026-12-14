-- One record type for every actor: the player, creatures, allies (bible: Actors).
local R = require("src.rules")

local Actor = {}

local function base(game, kind)
  local def = game.D.actors[kind]
  assert(def, "unknown actor " .. tostring(kind))
  return {
    uid = game:newId(), kind = kind, def = def, name = def.name, faction = def.faction,
    x = 0, y = 0, dx = 0, dy = 0, fx = 0, fy = 0, -- logic tile, drawn position, slide start
    move_fraction = 1, warp = false, ox = 0, oy = 0, recoil = 0, flash = 0,
    budget = 0, cooldowns = {}, status = {}, fresh = {}, buffs = {},
    flying = def.flags.flying == true,
    awareness = "unaware", sleep = 0, target = nil, last_hit_by = nil, last_hit_tick = -100000,
    last_known = nil, search = 0, power_timer = 0, path = nil, path_age = 0, path_wait = 0,
    since_hurt = 100000, facing = 2, face_left = false, dead = false, is_player = false, grudge = {},
  }
end

function Actor.new(game, kind, opts)
  opts = opts or {}
  local a = base(game, kind)
  local G, def = game.G, a.def
  a.health = R.maxHealth(game, a)
  a.poise = R.maxPoise(game, a)
  a.energy = R.maxEnergy(game, a)
  if #def.powers > 0 then a.power_timer = game.rng:int(def.power_delay[1], def.power_delay[2]) end
  if not opts.awake and def.flags.sleeps and game.rng:chance(G.sleep_chance) then
    a.awareness = "asleep"
    a.sleep = game.rng:int(G.sleep_min, G.sleep_max)
  end
  return a
end

function Actor.newPlayer(game)
  local a = base(game, "player")
  local G = game.G
  a.is_player = true
  a.name = "you"
  a.attr = { might = G.attribute_start, finesse = G.attribute_start, endurance = G.attribute_start,
             wits = G.attribute_start, presence = G.attribute_start, luck = G.attribute_start }
  a.equip = { weapon = "sword", armour = "leather", shield = "buckler" }
  a.inventory = {
    { id = "sword", n = 1 }, { id = "leather", n = 1 }, { id = "buckler", n = 1 },
    { id = "dagger", n = 1 }, { id = "healing_draught", n = 2 }, { id = "ration", n = 2 },
  }
  a.powers = { "fire_bolt", "mend", "shove" }
  a.food = G.food_max * 0.8
  a.gold = 50
  a.xp, a.level, a.points = 0, 1, 0
  a.lamp, a.sneaking = true, false
  a.awareness = "alert"
  a.health = R.maxHealth(game, a)
  a.poise = R.maxPoise(game, a)
  a.energy = R.maxEnergy(game, a)
  return a
end

function Actor.countItem(a, id)
  if not a.inventory then return 0 end
  for _, s in ipairs(a.inventory) do if s.id == id then return s.n end end
  return 0
end

function Actor.addItem(game, a, id, n)
  n = n or 1
  local def = game.D.items[id]
  for _, s in ipairs(a.inventory) do
    if s.id == id and s.n < def.stack then s.n = s.n + n; return end
  end
  a.inventory[#a.inventory + 1] = { id = id, n = n }
end

function Actor.removeItem(a, id, n)
  n = n or 1
  for k, s in ipairs(a.inventory) do
    if s.id == id then
      s.n = s.n - n
      if s.n <= 0 then
        table.remove(a.inventory, k)
        for slot, eid in pairs(a.equip) do
          if eid == id and Actor.countItem(a, id) == 0 then a.equip[slot] = nil end
        end
      end
      return true
    end
  end
  return false
end

function Actor.displayName(a, capital)
  -- A name with a capital (Garmund, Old Hunlaf) is a person's own: no "the" before it.
  local s = a.is_player and "you" or (a.name:match("^%u") and a.name or ("the " .. a.name))
  if capital then s = s:gsub("^%l", string.upper) end
  return s
end

return Actor

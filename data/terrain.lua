-- Tile types. Every row must fill every field (src/data.lua checks this).
-- on_enter: list of { "set" | "add", status, amount } applied each tick an actor stands here.
local function tile(t)
  local base = {
    walkable = true, flyable = true, blocks_sight = false, move_mult = 1,
    flammable = 0, on_enter = {}, light = 0, noise_mult = 1, breakable = false, door = "none",
  }
  for k, v in pairs(t) do base[k] = v end
  return base
end

return {
  floor = tile { name = "stone floor", sprite = "floor", ramp = "slate", burns_into = "floor" },
  wall = tile { name = "stone wall", sprite = "wall", ramp = "stone", burns_into = "wall",
    walkable = false, flyable = false, blocks_sight = true },
  door_closed = tile { name = "wooden door", sprite = "door_closed", ramp = "bone", burns_into = "ash",
    walkable = false, flyable = false, blocks_sight = true, flammable = 0.2, breakable = true, door = "closed" },
  door_open = tile { name = "open door", sprite = "door_open", ramp = "bone", burns_into = "ash",
    flammable = 0.2, breakable = true, door = "open" },
  door_locked = tile { name = "locked door", sprite = "door_locked", ramp = "gold", burns_into = "door_locked",
    walkable = false, flyable = false, blocks_sight = true, door = "locked" },
  -- Siege walls: a parapet stops movement but not sight or arrows. Gaps in it are the slots companies hold.
  parapet = tile { name = "parapet", sprite = "wall", ramp = "bone", burns_into = "parapet",
    walkable = false, flyable = true, blocks_sight = false },
  water = tile { name = "shallow water", sprite = "water", ramp = "sea", burns_into = "water",
    move_mult = 0.5, noise_mult = 1.5, on_enter = { { "set", "wet", 1 }, { "set", "aflame", 0 } } },
  grass = tile { name = "tall grass", sprite = "grass", ramp = "moss", burns_into = "ash",
    flammable = 0.2, noise_mult = 0.8 },
  swamp = tile { name = "swamp", sprite = "swamp", ramp = "moss", burns_into = "swamp",
    move_mult = 0.5, noise_mult = 1.2, on_enter = { { "add", "rot", 0.02 } } },
  web = tile { name = "web", sprite = "web", ramp = "stone", burns_into = "floor",
    move_mult = 0.25, flammable = 0.5, on_enter = { { "add", "grappled", 0.05 } } },
  brazier = tile { name = "brazier", sprite = "brazier", ramp = "ember", burns_into = "brazier",
    walkable = false, flyable = false, light = 4 },
  fire = tile { name = "fire", sprite = "fire", ramp = "ember", burns_into = "ash",
    light = 2, on_enter = { { "add", "aflame", 0.2 } } },
  ash = tile { name = "ash", sprite = "ash", ramp = "stone", burns_into = "ash", noise_mult = 0.7 },
  shrine = tile { name = "shrine", sprite = "shrine", ramp = "arcane", burns_into = "shrine", light = 2 },
  -- The fortress between sieges (maps/fortress.lua).
  gate = tile { name = "the gate", sprite = "door_locked", ramp = "stone", burns_into = "gate",
    walkable = false, flyable = false, blocks_sight = true },
  bed = tile { name = "your bed", sprite = "bed", ramp = "blood", burns_into = "ash", walkable = false, flammable = 0.2 },
  -- Ruins and what they become (data/rooms.lua). A room's heap is where you bump to restore it.
  rubble = tile { name = "rubble", sprite = "ash", ramp = "stone", burns_into = "rubble", noise_mult = 1.3 },
  debris = tile { name = "fallen stone", sprite = "heap", ramp = "slate", burns_into = "debris", move_mult = 0.6,
    noise_mult = 1.5 },
  weeds = tile { name = "weeds", sprite = "grass", ramp = "stone", burns_into = "ash", flammable = 0.3 },
  cold_brazier = tile { name = "a cold brazier", sprite = "brazier", ramp = "stone", burns_into = "cold_brazier",
    walkable = false, flyable = false },
  heap = tile { name = "a heap of fallen stone", sprite = "heap", ramp = "stone", burns_into = "heap",
    walkable = false, flyable = false },
  cold_hearth = tile { name = "a cracked hearth", sprite = "brazier", ramp = "stone", burns_into = "cold_hearth",
    walkable = false, flyable = false },
  workbench = tile { name = "a workbench", sprite = "workbench", ramp = "ember", burns_into = "ash",
    walkable = false, flammable = 0.3 },
  bunk = tile { name = "bunks", sprite = "bed", ramp = "bone", burns_into = "ash", walkable = false, flammable = 0.3 },
  cot = tile { name = "a cot", sprite = "bed", ramp = "moss", burns_into = "ash", walkable = false, flammable = 0.3 },
  memorial = tile { name = "the memorial stone", sprite = "shrine", ramp = "bone", burns_into = "memorial",
    walkable = false, flyable = false, light = 1 },
  practice_post = tile { name = "a practice post", sprite = "post", ramp = "ember", burns_into = "ash",
    walkable = false, flammable = 0.3 },
  signal_fire = tile { name = "the signal fire", sprite = "brazier", ramp = "ember", burns_into = "signal_fire",
    walkable = false, flyable = false, light = 4 },
  forge_fire = tile { name = "the forge", sprite = "brazier", ramp = "ember", burns_into = "forge_fire",
    walkable = false, flyable = false, light = 4 },
  gravel = tile { name = "gravel", sprite = "gravel", ramp = "stone", burns_into = "gravel", noise_mult = 1.5 },
}

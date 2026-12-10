-- Every deed in the game. The player and creatures run the same records through src/actions.lua.
-- time: ticks, or "step" (8 / speed) or "weapon" (the weapon's time).
-- Actions with energy > 0 must match the spell-energy budget (tests/run.lua checks this).
local function act(t)
  local base = { block_ticks = 0, energy = 0, cooldown = 0, global_cooldown = 0, shape = "self",
    range = 1, radius = 0, effects = {}, noise = 0, violent = false, fine = 0, overworld = true }
  for k, v in pairs(t) do base[k] = v end
  return base
end

return {
  -- Movement table actions (see the bible, "Movement > Bump to act")
  step       = act { name = "Step", time = "step", shape = "adjacent", effects = { { "step" } }, noise = 5 },
  wait       = act { name = "Wait", time = 8, shape = "self", noise = 3 },
  nudge      = act { name = "Nudge", time = 0, shape = "adjacent", effects = { { "nudge" } } },
  noisy_bump = act { name = "Rattle", time = 8, shape = "adjacent", effects = { { "nudge" } }, noise = 4 },
  open_door  = act { name = "Open", time = 12, shape = "adjacent", effects = { { "open_door" } }, noise = 4 },
  swap       = act { name = "Swap", time = "step", shape = "adjacent", effects = { { "swap" } }, noise = 5 },
  talk       = act { name = "Talk", time = 12, shape = "adjacent", effects = { { "talk" } }, noise = 2 },

  -- Attacks
  attack = act { name = "Hit", time = "weapon", block_ticks = 12, shape = "adjacent",
    effects = { { "weapon_attack" } }, noise = 3, violent = true },
  shoot  = act { name = "Shoot", time = "weapon", block_ticks = 12, shape = "bolt", range = "weapon",
    effects = { { "weapon_attack", projectile = "spit" } }, noise = 3, violent = true },

  -- Player powers
  fire_bolt = act { name = "Fire Bolt", time = 24, block_ticks = 12, energy = 15, shape = "bolt", range = 7,
    noise = 4, violent = true, icon = "icon_fire_bolt",
    effects = {
      { "projectile", particle = "ember", on_hit = {
        { "damage", phys = 0, mag = 10, variance = 0.3, scale_stat = "wits" },
        { "apply_status", status = "aflame", amount = 0.4 },
        { "alter_terrain", to = "fire", radius = 0, chance = 0.5, only_flammable = true },
      } },
    } },
  mend = act { name = "Mend", time = 24, block_ticks = 12, energy = 40, cooldown = 80, shape = "self", noise = 2,
    effects = {
      { "heal", fraction = 0.15 },
      { "restore", what = "poise", fraction = 0.5 },
      { "cure", statuses = { "bleeding" } },
      { "fx", particle = "sparkle", text = "Mended" },
    } },
  shove = act { name = "Shove", time = 12, block_ticks = 8, energy = 5, shape = "adjacent", noise = 4, violent = true,
    effects = { { "push", distance = 2 }, { "apply_status", status = "stunned", amount = 0.3 } } },

  -- Item uses
  drink_heal = act { name = "Healing Draught", time = 12, shape = "self", noise = 1,
    effects = { { "heal", fraction = 0.4 }, { "cure", statuses = { "poisoned", "bleeding" } },
                { "fx", particle = "sparkle", text = "Healed" } } },
  eat = act { name = "Eat", time = 12, shape = "self", noise = 1,
    effects = { { "restore", what = "food", amount = "item" } } },

  -- Creature powers
  summon_rats = act { name = "Call the Swarm", time = 24, block_ticks = 12, energy = 10, cooldown = 400,
    shape = "self", noise = 5, effects = { { "summon", actor = "marsh_rat", count = 2 } } },
  slam = act { name = "Slam", time = 24, block_ticks = 12, energy = 45, cooldown = 120, shape = "burst", radius = 1,
    noise = 6, violent = true,
    effects = { { "damage", phys = 6, mag = 0, variance = 0.5 }, { "apply_status", status = "stunned", amount = 0.3 },
                { "fx", shake = 4 } } },
}

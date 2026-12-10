-- Weapons, armour, shields, consumables, keys, and creatures' natural weapons.
-- Values follow the item-value budget (tests/run.lua checks weapons, armour and shields).
local function weapon(t)
  local base = { kind = "weapon", category = "melee", mag = 0, variance = 0.5, crit = 0.05,
    statuses = {}, wide = false, reach = 1, durability = 1, wear = 0, stack = 1,
    sprite = "i_blade", ramp = "stone", verb = "hits", weight = 0, value = 0 }
  for k, v in pairs(t) do base[k] = v end
  return base
end

return {
  -- Player weapons
  dagger   = weapon { name = "dagger",   phys = 5,  time = 8,  crit = 0.10, weight = 2,  value = 470, verb = "stab" },
  sword    = weapon { name = "sword",    phys = 9,  time = 12, weight = 6,  value = 565, verb = "slash" },
  greataxe = weapon { name = "great axe", phys = 14, time = 16, wide = true, weight = 14, value = 655, verb = "cleave",
    sprite = "i_axe" },

  -- Armour and shields
  leather  = { name = "leather coat", kind = "armour", slot = "body", phys_def = 6, mag_def = 2, status_def = 10,
    poise = 5, sprite = "i_coat", ramp = "bone", weight = 8, value = 185, stack = 1 },
  buckler  = { name = "buckler", kind = "shield", slot = "shield", block = 0.3, reduction = 0.6, poise = 5,
    sprite = "i_shield", ramp = "stone", weight = 4, value = 95, stack = 1 },

  -- Consumables and keys
  healing_draught = { name = "healing draught", kind = "consumable", use = "drink_heal", sprite = "potion",
    ramp = "arcane", weight = 1, value = 155, stack = 5 },
  ration   = { name = "ration", kind = "food", use = "eat", food = 40, sprite = "ration", ramp = "bone",
    weight = 1, value = 40, stack = 5 },
  iron_key = { name = "iron key", kind = "key", sprite = "key", ramp = "gold", weight = 0, value = 0, stack = 1 },

  -- Natural weapons (creatures). Exempt from pricing.
  bite         = weapon { name = "bite", natural = true, phys = 6, time = 12, statuses = { bleeding = 0.2 }, verb = "bite" },
  rat_teeth    = weapon { name = "teeth", natural = true, phys = 2, time = 8, statuses = { bleeding = 0.1 }, verb = "nip" },
  spit         = weapon { name = "spit", natural = true, category = "ranged", phys = 2, time = 12, crit = 0,
    statuses = { poisoned = 0.3 }, reach = 6, verb = "spit at" },
  company_spears = weapon { name = "spears", natural = true, phys = 8, time = 12, verb = "stab" },
  company_axes   = weapon { name = "axes", natural = true, phys = 10, time = 14, verb = "hack" },
  company_bows   = weapon { name = "bows", natural = true, category = "ranged", phys = 5, time = 12, reach = 7,
                            crit = 0, verb = "shoot" },
  host_spear   = weapon { name = "spear", natural = true, phys = 7, time = 12, verb = "stab" },
  host_axe     = weapon { name = "axe", natural = true, phys = 10, time = 14, verb = "hack" },
  host_bow     = weapon { name = "bow", natural = true, category = "ranged", phys = 4, time = 12, reach = 7,
                          crit = 0, verb = "shoot" },
  staff        = weapon { name = "staff", natural = true, phys = 3, mag = 3, time = 12, verb = "strike" },
  stone_fist   = weapon { name = "stone fist", natural = true, phys = 8, time = 16, verb = "pound" },
  lantern_club = weapon { name = "lantern", natural = true, phys = 4, time = 12, verb = "club" },
  fists        = weapon { name = "fists", natural = true, phys = 2, time = 8, verb = "punch" },
}

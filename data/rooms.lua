-- The fortress grows (bible: Run structure > The fortress grows). Every room starts as a ruin. Restoring one
-- costs resources, and some rooms need someone who knows the trade (data/folk.lua). Bump the ruin's heap to
-- restore it. Where each room lies is in maps/fortress.lua (rooms); what it does is in src/run.lua.
-- site: the terrain at the room's heart once restored (the ruin shows a heap or a cold hearth there).
-- zone: a room between the walls stands on the ground behind wall `zone`. If the host crosses that ground in a
-- siege, the room is wrecked and must be repaired. Rooms with no zone stand behind all six walls.
-- recruit: a recruit (data/recruits.lua) who must be in the fortress to restore it, and for it to work.
return {
  workshop   = { name = "The workshop", order = 1, ruin = "A roofless storehouse", cost = { wood = 8 },
                 site = "workbench", built = "raised the workshop",
                 text = "Makes oil vats and ladder poles for the walls, and repairs the keep." },
  forge      = { name = "The forge", order = 2, ruin = "A dusty corner with a cracked hearth", cost = { stone = 6, iron = 4 },
                 folk = "hild", site = "forge_fire", ruin_site = "cold_hearth", built = "rekindled the forge",
                 text = "Makes weapons and armour for your companies." },
  barracks   = { name = "The barracks", order = 3, ruin = "A hollow, dank ruin", cost = { wood = 10, stone = 6 },
                 site = "bunk", built = "roofed the barracks",
                 text = "Companies at home rest twice as fast." },
  infirmary  = { name = "The infirmary", order = 4, ruin = "A flooded cellar", cost = { wood = 6, pitch = 2 },
                 folk = "wenna", site = "cot", built = "dried out the cellar and opened the infirmary",
                 text = "After each siege, a third of the men a company lost are saved: they were only wounded." },
  drill_yard = { name = "The drill yard", order = 5, ruin = "A weed-choked yard", cost = { wood = 4 },
                 folk = "corran", zone = 5, site = "practice_post", built = "cleared the drill yard",
                 text = "Each day at home, companies drill: after 3 days a company has an edge against every foe in the next siege." },
  watchtower = { name = "The watchtower", order = 6, ruin = "A broken tower", cost = { stone = 12, wood = 6 },
                 zone = 1, site = "signal_fire", built = "rebuilt the watchtower",
                 text = "Sentries see the host a day sooner: one more day of warning." },
  chapel     = { name = "The hall of the fallen", order = 7, ruin = "A shattered chapel", cost = { stone = 8 },
                 site = "memorial", built = "raised the hall of the fallen",
                 text = "The names of everyone who dies defending the fortress are cut into its stone." },
  bakehouse  = { name = "The bakehouse", order = 8, ruin = "An empty house with a fallen oven", cost = { wood = 6, stone = 6 },
                 recruit = "hanna", site = "oven", ruin_site = "cold_hearth", built = "lit the bakehouse oven",
                 text = "While it bakes, companies at home regain their strength half again as fast." },
}

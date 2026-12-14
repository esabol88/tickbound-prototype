-- The war board slice: six walls and a keep along a pass (bible: Defense mode > The board slice).
-- Walls from the outside in; the host attacks wall 1 first. The ground rises toward the keep, so each
-- wall is tall on the side facing the enemy and only a step high on the inside. The first walls are long
-- (more slots), the last ones short.
return {
  name = "The Pass",
  walls = {
    -- field: slots on the killing ground in front of the wall, for companies that fight in the open.
    { name = "First wall", slots = 4 },
    { name = "Second wall", slots = 4, field = 2 },
    { name = "Third wall", slots = 3, field = 2 },
    { name = "Fourth wall", slots = 3, field = 2 },
    { name = "Fifth wall", slots = 2, field = 2 },
    { name = "Sixth wall", slots = 2, field = 2 },
  },
  keep_health = 300,
  waves = 3,
  fittings = { "oil_vats", "oil_vats", "ladder_poles" }, -- in stock; the player places them before a wave
  -- { recruit, wall, slot[, "field"] } at the start. The player may redeploy freely before each wave.
  -- Spears and pikes at the first wall's ladders (the outer three places), the bows at its inner end.
  garrison = { { "aldo", 1, 1 }, { "tam", 1, 2 }, { "hesk", 1, 3 }, { "mirel", 1, 4 } },
}

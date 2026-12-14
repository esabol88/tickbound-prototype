-- Leader abilities on the war board (bible: Defense mode > Orders). Paid from the round's order points;
-- each company may use its ability once a round. effect names a primitive in src/board.lua.
return {
  volley      = { name = "Volley", cost = 2, effect = "volley",
                  text = "Shoot now, at the first band in reach." },
  shield_wall = { name = "Shield wall", cost = 2, effect = "shield_wall",
                  text = "Blocks the first blow on each company on this wall." },
  brace       = { name = "Brace", cost = 1, effect = "brace",
                  text = "Blocks the first blow on this company." },
  rally       = { name = "Rally", cost = 2, effect = "rally", pips = 2,
                  text = "The weakest company here gets 2 pips back." },
  sally       = { name = "Sally", cost = 2, effect = "sally",
                  text = "Strike the band on the ladder now, 1 pip harder." },
  foresight   = { name = "Foresight", cost = 1, effect = "foresight",
                  text = "The band at the foot climbs a round later. Once a band." },
  breaker     = { name = "Breaker", cost = 1, effect = "breaker",
                  text = "Strike the band at the foot. Its climb starts again." },
}

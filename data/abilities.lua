-- Leader abilities on the war board (bible: Defense mode > Orders). Paid from the round's order points;
-- each company may use its ability once a round. effect names a primitive in src/board.lua.
return {
  volley      = { name = "Volley", cost = 2, effect = "volley",
                  text = "An extra volley now at the first enemy in reach." },
  shield_wall = { name = "Shield wall", cost = 1, effect = "shield_wall",
                  text = "This round, blows of 2 or more against companies on this wall take a pip less." },
  brace       = { name = "Brace", cost = 1, effect = "brace",
                  text = "This round, blows of 2 or more against this company take a pip less." },
  rally       = { name = "Rally", cost = 2, effect = "rally", pips = 2,
                  text = "The weakest company here gets 2 pips back." },
  sally       = { name = "Sally", cost = 2, effect = "sally",
                  text = "Strike the band on the ladders now, a pip harder." },
  foresight   = { name = "Foresight", cost = 1, effect = "foresight",
                  text = "The band at the foot of this wall needs a round longer to raise its ladders (once a band)." },
  breaker     = { name = "Breaker", cost = 1, effect = "breaker",
                  text = "Throw down the ladders of the band at the foot of this wall: it takes a blow and starts its climb again." },
}

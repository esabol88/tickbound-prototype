-- Leader abilities on the war board (bible: Defense mode > Orders). Paid from the round's order points;
-- each company may use its ability once a round. effect names a primitive in src/board.lua.
return {
  volley      = { name = "Volley", cost = 2, effect = "volley",
                  text = "An extra volley now at the front enemy at this wall." },
  shield_wall = { name = "Shield wall", cost = 1, effect = "shield_wall",
                  text = "Companies on this wall take half damage this round." },
}

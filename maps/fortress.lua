-- The fortress between sieges (bible: Run structure > The days between sieges). 40 x 19 tiles.
-- Your quarters (west: sleep in the bed to end the day), the great hall (middle: your recruits wait here
-- when they are not away on a task), the forge (east: the smith makes gear and weapons of war), the
-- courtyard and the gate in the south wall. Placements use 0-based (x, y), origin top left.
return {
  name = "The Fortress",
  ambient_light = 1,          -- daylight
  rows = [[
########################################
#*.....#*..............*#*............*#
#......#................#..............#
#.B....#................#..F...........#
#......#................#..............#
#......#................#..............#
###+###########++##############+########
#::::::::::::::::::::::::::::::::::::::#
#:::::*::::::::::::::::::::::::::*:::::#
#::::":"""""":"""""":"""""":"""""":::::#
#:::::"""""":"""""":"""""":"""""":"::::#
#::::"""""":"""""":"""""":"""""":""::::#
#::::""""":"""""":"""""":"""""":"""::::#
#::::"""":"""""":"""""":"""""":""""::::#
#:::::*::::::::::::::::::::::::::*:::::#
#::::::::::::::::::::::::::::::::::::::#
#==================GG==================#
:"""":"""":"""":"""":"""":"""":"""":""""
""""""""""""""""""::::""""""""""""""""""
]],
  legend = {
    ["#"] = "wall", ["."] = "floor", ["+"] = "door_closed", ["*"] = "brazier", [":"] = "gravel", ['"'] = "grass",
    ["="] = "parapet", ["G"] = "gate", ["B"] = "bed", ["F"] = "forge_fire",
  },
  start = { 4, 4 },
  -- Where recruits stand in the hall, in the order they joined.
  hall = { { 10, 2 }, { 13, 2 }, { 16, 2 }, { 19, 2 }, { 22, 2 }, { 10, 4 }, { 13, 4 }, { 16, 4 }, { 19, 4 }, { 22, 4 } },
  actors = { { "smith", 29, 3 } },
  items = {},
}

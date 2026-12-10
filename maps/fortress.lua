-- The fortress between sieges (bible: Run structure > The fortress grows). 48 x 20 tiles, behind all six
-- walls of the pass. North: your quarters (sleep in the bed to end the day), the great hall (your recruits
-- wait here), the forge corner and the storehouse. The courtyard and the yard in the middle; south: the
-- barracks, the cellar, the chapel and the tower; the gate in the south-east leads out to the walls.
-- Rows show every room restored; rooms lists the ones that start as ruins (modes/fortress.lua ruins them).
-- Placements use 0-based (x, y), origin top left.
return {
  name = "The Fortress",
  ambient_light = 1,          -- daylight
  rows = [[
################################################
#*.....#*..............*#*......*#*...........*#
#......#................#........#.............#
#.B....#................#...F....#......K......#
#......#................#........#.............#
#......#................#........#.............#
###+###########++###########+###########+#######
#:::::::::::::::::::"""""""""""":::::::::::::::#
#:*":""":""":""":"":""""""""""""::::::::::::::*#
#:::""":""":""":""":"""""P"""""":::::::::::::::#
#::""":""":""":"""::"""""""""""":::::::::::::::#
#:::::::::::::::::::"""""""""""":::::::::::::::#
#####+#########+#######+######+##::::::::::::::#
#*........*#*......#*.....*#....#::::::::::::::#
#....b.....#...c...#...M...#..S.#::::::::::::::#
#.b.b..b.b.#.......#.......#....#::::::::::::::#
#..........#.c...c.#.......#....#:*:::::::::::*#
#######################################GG#######
"""""""""""""""""""""""""""""""""""""::::::"""""
"""""""""""""""""""""""""""""""""""""::::::"""""
]],
  legend = {
    ["#"] = "wall", ["."] = "floor", ["+"] = "door_closed", ["*"] = "brazier", [":"] = "gravel", ['"'] = "grass",
    ["G"] = "gate", ["B"] = "bed", ["F"] = "forge_fire", ["K"] = "workbench", ["b"] = "bunk", ["c"] = "cot",
    ["M"] = "memorial", ["S"] = "signal_fire", ["P"] = "practice_post",
  },
  start = { 4, 4 },
  -- Where recruits and folk wait in the hall, in the order they joined.
  hall = { { 10, 2 }, { 13, 2 }, { 16, 2 }, { 19, 2 }, { 22, 2 }, { 10, 4 }, { 13, 4 }, { 16, 4 }, { 19, 4 }, { 22, 4 } },
  -- Rooms (data/rooms.lua): the tiles that are ruined until it is restored (x0, y0, x1, y1), the heap you
  -- bump to restore it, and where its folk works once it is.
  rooms = {
    workshop = { rect = { 34, 1, 46, 5 }, site = { 40, 3 } },
    forge = { rect = { 25, 1, 32, 5 }, site = { 28, 3 }, worker = { 29, 4 } },
    barracks = { rect = { 1, 13, 10, 16 }, site = { 5, 14 } },
    infirmary = { rect = { 12, 13, 18, 16 }, site = { 15, 14 }, worker = { 16, 15 } },
    drill_yard = { rect = { 20, 7, 31, 11 }, site = { 25, 9 }, worker = { 27, 9 } },
    watchtower = { rect = { 28, 13, 31, 16 }, site = { 30, 14 } },
    chapel = { rect = { 20, 13, 26, 16 }, site = { 23, 14 } },
  },
  actors = {},
  items = {},
}

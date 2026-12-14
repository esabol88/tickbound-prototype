-- The prologue, chapter 2, first screen (modes/prologue.lua LEG): the trail south from the Golden Hart, alone.
-- Hoofprints cross it (read by walking over them) and a soldiers' cairn stands beside it. South: the crossroads.
return {
  name = "The wood below the inn",
  ambient_light = 0.8,
  leg = "prologue_woods",
  rows = [[
FFFFFFFFFFFFF::FFFFFFFFFFFFFFF
FFFFFFF,,,,,,::,,,,,,FFFFFFFFF
FFFFF,,,P,,,,::,,,,,,,,FFFFFFF
FFFF,,,,,,,,,::,,,,P,,,,FFFFFF
FFF,,,P,,,,,,::,,,,,,,,,,FFFFF
FF,,,,,,,,,,,::,,,,,,b,,,,FFFF
FF,,,,,,,,,,,::,,,,,,,,,,,,FFF
F,vv,vv,v,vv,vv,vv,v,vv,v,,,FF
F,,,,,P,,,,,,::,,,,,,,,P,,,,FF
FF,,,,,,,,,,,::,,,,,,,,,,,,FFF
FF,,,b,,,,,,,::,c,,,,,,,,,FFFF
FFF,,,,,,,,,,::,,,,,,,,,FFFFFF
FFF,,,,,P,,,,::,,,,,P,,,,FFFFF
FFFF,,,,,,,,,::,,,,,,,,,FFFFFF
FFFFF,,,,,,,,::,,,,,,,,FFFFFFF
FFFFFF,,,,,,,::,,,,,,FFFFFFFFF
FFFFFFFF,,,,,::,,,,,FFFFFFFFFF
FFFFFFFFFFFFF::FFFFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["P"] = "pine", ["b"] = "boulder",
    ["v"] = "hoofprints", ["c"] = "cairn",
  },
  start = { 13, 1 },
  spots = { cairn = { 16, 10 } },
  leg_exit = { { 13, 17 }, { 14, 17 } },
  actors = {},
  items = {},
}

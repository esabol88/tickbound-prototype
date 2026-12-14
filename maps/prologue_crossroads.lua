-- The prologue, chapter 2, second screen: the trail meets the old road. A signpost, a gallows, a family going
-- south with a handcart. East is the river country, and the ford. South: the Graven road, and the ambush.
return {
  name = "The crossroads",
  ambient_light = 0.8,
  leg = "prologue_crossroads",
  rows = [[
FFFFFFFFFFFFF::FFFFFFFFFFFFFFF
FFFFFFFF,,,,,::,,,,,FFFFFFFFFF
FFFFFF,,,,,,,::,,,,,,,FFFFFFFF
FFFF,,,,P,,,,::,,,,,,,,,FFFFFF
FF,,,,,,,,,,,::,,,,,,,,,,,FFFF
F,,,,,,,,,,g,::s,,,,,,P,,,,FFF
::::::::::::::::::::::::::::::
::::::::::::::::::::::::::::::
F,,,,,,,,,,,,::,,,,,,,,,,,,,FF
FF,,,,P,,,,,,::,,,,,,,,,,,,FFF
FF,,,,,,,,,,,::,,,,,,,P,,,FFFF
FFF,,,,,,,,,,::k,,,,,,,,,FFFFF
FFF,,,b,,,,,,::,,,,,,,,,,FFFFF
FFFF,,,,,,,,,::,,,,,,,,,FFFFFF
FFFFF,,,,,,,,::,,,,,,,,FFFFFFF
FFFFFF,,,,,,,::,,,,,,FFFFFFFFF
FFFFFFFF,,,,,::,,,,,FFFFFFFFFF
FFFFFFFFFFFFF::FFFFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["P"] = "pine", ["b"] = "boulder",
    ["g"] = "gallows", ["s"] = "signpost", ["k"] = "handcart",
  },
  start = { 13, 1 },
  spots = { mother = { 16, 11 }, boy = { 16, 12 } },
  leg_exit = { { 13, 17 }, { 14, 17 } },
  actors = {},
  items = {},
}

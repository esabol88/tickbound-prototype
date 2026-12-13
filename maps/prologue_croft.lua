-- The prologue, chapter 3 (modes/prologue.lua): a roofless croft in a blizzard, the light going. Dead wood lies
-- about in the snow; the croft's hearth is cold. The track you came up leaves south.
return {
  name = "A croft in the snow",
  ambient_light = 0.35,
  rows = [[
FFFFFFFFFFFFFFFFFFFFFFFF
FF,,,,,,,,,,,,,,,,,,,,FF
F,,,w,,,,,,,,,,,,,P,,,,F
F,,,,,,%#####%#,,,,,,,,F
F,,P,,,#......#,,,w,,,,F
F,,,,,,#..j...%,,,,,,,,F
F,,,,,,#......#,,,,,,,,F
F,,,,,,%#..###,,,,,P,,,F
F,,w,,,,,,,,,,,,,,,,,,,F
F,,,,,,,,,P,,,,,,,w,,,,F
F,,,,,,,,,,,,,,,,,,,,,,F
FF,,,,,,,::,,,,,,,,,,,FF
FFFFFFFFF::FFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["P"] = "pine", ["#"] = "wall", ["%"] = "rubble",
    ["."] = "floor", ["j"] = "cold_hearth", ["w"] = "stash_wood",
  },
  start = { 9, 11 },
  spots = { hearth = { 10, 5 }, bed = { 11, 4 } },
  exit = { { 9, 12 }, { 10, 12 } },
  actors = {},
  items = {},
}

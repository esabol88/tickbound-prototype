-- The prologue, chapter 4 (modes/prologue.lua): Garmund's sellswords, camped in the snow round a fire.
return {
  name = "The sellswords' camp",
  ambient_light = 0.75,
  rows = [[
FFFFFFFFFFFFFFFFFFFFFFFFFFFF
FFF,,,,,,,,,,,,,,,,,,,,,,FFF
FF,,,T,,,,,T,,,,,T,,,,,,,,FF
FF,,,,,,,,,,,,,,,,,,,,,,,,FF
F,,,,,,,,,,,,,,,,,,,,,,,,,,F
F,,,T,,,,,,,c,,,,,,,,,T,,,,F
F,,,,,,,,,,,,,,,,,,,,,,,,,,F
F,,,,,,,,,,,,,,,,,,,,,,,,,,F
FF,,,,,T,,,,,,,,,,T,,,,,,,FF
FF,,,,,,,,,,,,,,,,,,,,,,,,FF
FFF,,,,,,,,,,::,,,,,,,,,,FFF
FFFFFFFFFFFFF::FFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["T"] = "tent", ["c"] = "campfire",
  },
  start = { 13, 10 },
  spots = { garmund = { 12, 7 }, men = { { 8, 5 }, { 16, 6 }, { 10, 3 }, { 20, 4 }, { 15, 8 } }, messenger = { 13, 9 } },
  actors = {},
  items = {},
}

-- The prologue, chapter 3, second screen: the snow closes in. Freawyn falters halfway (spots.falter); you carry
-- her or keep her walking. The croft is at the top.
return {
  name = "The blizzard",
  ambient_light = 0.3,
  leg = "prologue_blizzard",
  rows = [[
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
FFF,,,,,b,,,,:,FFFFFFFFFFFFFFF
FFF,::::::::::,FFFFFFFFFFFFFFF
FFF,:,,,,,,,,,,FFFFFFFFFFFFFFF
FFF,:,FFFFFFFFFFFFFFFFFFFFFFFF
FFF,:,FFFPFFFFFFFFFFFFFFFFFFFF
FFF,:,FFFFFFFFFFFFFFFFFFFFFFFF
FFF,:,,,,,,,,,,,,,,,,,,,,,,FFF
FFF,::::::::::::::::::::::,FFF
FFF,,,,,,,,,,,,,,,,,,,,,,:,FFF
FFFFFFFFFFFFFFFFFFFFFFFF,:,FFF
FFFFFFFFFFFFFFFFFFPFFFFF,:,FFF
FFFFFFFFFFFF,,,,,,,,,,,,,:,FFF
FFFFFFFFFFFF,:::::::::::::,FFF
FFFFFFFFFFFF,:,,,,,,,,,,,,,FFF
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["P"] = "pine", ["b"] = "boulder",
  },
  start = { 13, 16 },
  spots = { falter = 9, croft = 3 }, -- rows: where she goes down, and where the croft shows
  leg_exit = { { 12, 0 }, { 13, 0 }, { 14, 0 } },
  actors = {},
  items = {},
}

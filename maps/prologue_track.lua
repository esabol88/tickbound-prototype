-- The prologue, chapter 3, first screen: north with Freawyn, wounded, the light going. A stream across the
-- track, frozen where the track meets it (the short way) and crossed by stepping stones upstream (the long way).
return {
  name = "The north track",
  ambient_light = 0.6,
  leg = "prologue_track",
  rows = [[
FFFFFFFFFFFFFFFFFFFFFFFF,:,FFF
FFFFFFFFFFFFFFFFFFFFFFFF,:,FFF
FFFFFFFFFFFFFFFFFFFFFFFF,:,FFF
FFFFFFFFFFFFFFFFFFFFFFFF,:,FFF
FF,,,,,,,,,,,,,,,,,,b,,,,:,FFF
FF,:::::::::::::::::::::::,FFF
FF,:,,,,,,,,,,P,,,,,,,,,,,,FFF
FF,:,FFFFFFFFFFFFFFFFFFFFFFFFF
FF,:,,,,,FFFFFFFFFFFFFFFFFFFFF
~~~i~~~o~~~~~~~~~~~~~~~~~~~~~~
~~~i~~~o~~~~~~~~~~~~~~~~~~~~~~
FF,:,,,,,FFFFFFFFFFFFFFFFFFFFF
FF,:,,P,,,,,,,,FFFFFFFFFFFFFFF
FF,:::::::::::,FFFFFFFFFFFFFFF
FF,,,,,,,,,,,:,FFFFFFFFFFFFFFF
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
FFFFFFFFFFFF,:,FFFFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["P"] = "pine", ["b"] = "boulder",
    ["~"] = "stream", ["i"] = "ice", ["o"] = "stepping_stones",
  },
  start = { 13, 16 },
  spots = { bank = 11, across = 7 }, -- rows: nearing the stream, and over it
  leg_exit = { { 24, 0 }, { 25, 0 }, { 26, 0 } },
  actors = {},
  items = {},
}

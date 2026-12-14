-- The prologue, chapter 2 (modes/prologue.lua): the Graven road, grey morning. You come down the road from the
-- north. Halfway down, a horse lies dead in the snow; its rider, Freawyn, shelters behind it while three of the
-- host's outriders close in. East of the road, a pond under thin ice: shove someone onto it and it gives way.
return {
  name = "The Graven road",
  ambient_light = 0.8,
  rows = [[
FFFFFFFFFFFFF::FFFFFFFFFFFFFFF
FFFFFFFF,,,,,::,,,,,FFFFFFFFFF
FFFFFF,,,,P,,::,,,,,,,FFFFFFFF
FFFFF,,,,,,,,::,,,,,,,,,FFFFFF
FFFF,,,b,,,,,::,,,,,,,,,,,FFFF
FFFF,,,,,,,,,::,,,,,,,,,,,FFFF
FFF,,,,,,,,,,::,,,,,,,,,,,,FFF
FFF,,P,,,,,,,::,,,,,,,,,,,,FFF
FFF,,,,,,,,,,::,,,,,,,,,,,,FFF
FFFF,,,,,,,,,::h,,,,,,,,,,FFFF
FFFF,,,,,,,,,::,,,,iiiii,,FFFF
FFFFF,,,P,,,,::,,,,iiiiii,FFFF
FFFFF,,,,,,,,::,,,,iiiiii,FFFF
FFFFFF,,,,,,,::,,,,,iiii,FFFFF
FFFFFFF,,,,,,::,,,,,,FFFFFFFFF
FFFFFFFF,,,,,::,,,,FFFFFFFFFFF
FFFFFFFFFFFFF::FFFFFFFFFFFFFFF
]],
  legend = {
    ["F"] = "forest_snow", [","] = "snow", [":"] = "trail", ["P"] = "pine", ["b"] = "boulder", ["i"] = "ice",
    ["h"] = "dead_horse",
  },
  start = { 13, 1 }, -- you hear it from the crossroads; the ambush comes into view a few steps on
  spots = { rider = { 14, 9 }, see = 6 }, -- see: the row where the ambush comes into view
  outriders = { { "host_spearman", 12, 11 }, { "host_spearman", 16, 11 }, { "host_bowman", 14, 13 } },
  actors = {},
  items = {},
}

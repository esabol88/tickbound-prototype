-- The prologue, chapter 5 (modes/prologue.lua): the south gate of the fortress in the pass, abandoned. No banner
-- over it, half the roofs gone, the gate standing open. Inside, Old Ealhstan and a handful; horns from the north wall.
return {
  name = "The fortress in the pass",
  ambient_light = 0.7,
  rows = [[
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
^############################^
^#....*.................*...#^
^#..........................#^
^#...oo................CC...#^
^#..........................#^
^#..........................#^
^#############GG#############^
^^,,,,,,,,,,,,::,,,,,,,,,,,,^^
^,,,,,,,,,,,,,::,,,,,,,,,,,,,^
F,,,P,,,,,,,,,::,,,,,,,,P,,,,F
FF,,,,,,,,,,,,::,,,,,,,,,,,,FF
FFFFFFFFFFFFFF::FFFFFFFFFFFFFF
]],
  legend = {
    ["^"] = "rock", ["#"] = "wall", ["."] = "floor", [","] = "snow", [":"] = "trail", ["G"] = "door_open", ["*"] = "brazier",
    ["o"] = "barrels", ["C"] = "crate", ["P"] = "pine", ["F"] = "forest_snow",
  },
  start = { 14, 11 },
  spots = { ealhstan = { 14, 4 }, osric = { 10, 5 }, guards = { { 6, 3 }, { 21, 3 }, { 18, 5 } } },
  actors = {},
  items = {},
}

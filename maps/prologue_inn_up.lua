-- The prologue, chapter 1: the Golden Hart's lodgings, up the stair from the taproom (maps/prologue_inn.lua).
-- Drawn from the owner's Golden Hart study (Lodgings-empty.png); the rows are only for walking and sight.
-- Two rooms of beds under the windows; the captain's is the first, by the west wall. The kitchen along the south
-- wall, where Eadwig's daughter Hildeburh bakes. Nothing up here is needed: a look at the man he has been.
return {
  name = "The Golden Hart, the lodgings",
  floor = "up",
  baked = "art/hart/Lodgings.png",
  ambient_light = 1,
  rows = [[
######################
######################
###################vv#
#BhBLBhB.pBhBLBhB.p..#
#f.f.f.f.pf.f.f.f.p..#
#h......hph......hpL.#
#........p........p..#
###p..p##p##p..p##p..#
#....................#
#....................#
#OOOOOOOO....TTTT...k#
#OOOOOOOO..........bb#
######################
]],
  legend = {
    ["#"] = "wall", ["."] = "floor", ["v"] = "stairs_down", ["B"] = "bed", ["f"] = "bed_foot", ["h"] = "chest_open",
    ["L"] = "lectern", ["p"] = "pillar", ["O"] = "oven", ["T"] = "long_table", ["k"] = "bookcase", ["b"] = "barrels",
  },
  start = { 19, 3 },
  spots = { daughter = { 9, 10 }, my_bed = { 1, 3 }, tally = { 4, 3 } },
  stairs = { arrive = { 19, 3 } }, -- where you come up to
  exit = {},
  actors = {},
  items = {},
}

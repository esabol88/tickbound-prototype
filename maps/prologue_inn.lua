-- The prologue, chapter 1 (modes/prologue.lua): the Ox and Ember, an inn on the border, before dawn.
-- You wake in the back room. The front door (east) opens on the yard and the road south; Eadwig the innkeeper
-- stands in it until you settle with him. The back door (south) lets you slip out without paying.
return {
  name = "The Ox and Ember",
  ambient_light = 0.55,
  rows = [[
FFFFFFFFFFFFFFFFFFFFFFFFFF
F###############,,,,,,,,,F
F#QJW..oo..#B.B#,,,,,,,,,F
F#.........#f.f#,ww,,,,,,F
F#..t..t...#...#,,,,,,,,,F
F#..t..t...##+##,,,,,,,,,F
F#.............+,,,,,::,,F
F#..t..t.......#,,,,,::,,F
F#..t..t..CC...#,,,,,::,,F
F#o..........oo#,,,,,::,,F
F#######+#######,,,,,::,,F
F,,,,,,,,,,,,,,,,,,,,::,,F
FFFFFFFFFFFFFFFFFFFFF::FFF
]],
  legend = {
    ["F"] = "forest_snow", ["#"] = "wall", ["."] = "floor", [","] = "snow", [":"] = "trail", ["+"] = "door_open",
    ["Q"] = "great_hearth_w", ["J"] = "great_hearth", ["W"] = "great_hearth_e", ["o"] = "barrels", ["C"] = "crate",
    ["t"] = "long_table", ["B"] = "bed", ["f"] = "bed_foot", ["w"] = "stash_wood",
  },
  start = { 13, 3 },
  -- Where the people of the scene stand, and the way out (modes/prologue.lua reads these).
  spots = { innkeeper = { 14, 6 }, innkeeper_aside = { 12, 7 }, drunk = { 5, 6 }, guest1 = { 8, 8 }, guest2 = { 3, 4 } },
  exit = { { 21, 12 }, { 22, 12 } },
  actors = {},
  items = {},
}

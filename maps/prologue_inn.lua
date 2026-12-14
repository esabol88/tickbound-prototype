-- The prologue, chapter 1 (modes/prologue.lua): the Ox and Ember, an inn on the border, before dawn.
-- You come to slumped at a table by the hearth, with Eadwig the innkeeper standing over you. The front door (east)
-- opens on the yard and the road south; Eadwig goes back to stand in it until you settle with him. The back door
-- (south) lets you slip out without paying. Two travellers talk over the near table; Cuthred, very drunk, sits by
-- a sleeping carter; old Hunlaf plays his game of siege (G) by the front door.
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
F#..t..t....G..#,,,,,::,,F
F#..t..t..CC...#,,,,,::,,F
F#o..........oo#,,,,,::,,F
F#######+#######,,,,,::,,F
F,,,,,,,,,,,,,,,,,,,,::,,F
FFFFFFFFFFFFFFFFFFFFF::FFF
]],
  legend = {
    ["F"] = "forest_snow", ["#"] = "wall", ["."] = "floor", [","] = "snow", [":"] = "trail", ["+"] = "door_open",
    ["Q"] = "great_hearth_w", ["J"] = "great_hearth", ["W"] = "great_hearth_e", ["o"] = "barrels", ["C"] = "crate",
    ["t"] = "long_table", ["B"] = "bed", ["f"] = "bed_foot", ["w"] = "stash_wood", ["G"] = "siege_game",
  },
  start = { 3, 5 }, -- the captain's seat, at the table nearest the fire
  -- Where the people of the scene stand, and the way out (modes/prologue.lua reads these).
  spots = {
    innkeeper_open = { 3, 6 },   -- Eadwig, standing over you as the scene opens
    innkeeper = { 14, 6 },       -- Eadwig in the front doorway
    innkeeper_aside = { 14, 7 }, -- Eadwig out of the way, once you've settled
    drunk = { 6, 7 }, carter = { 6, 8 },
    traveller = { 6, 4 }, drover = { 8, 5 },
    hunlaf = { 11, 7 }, opponent = { 13, 7 }, game = { 12, 7 },
  },
  exit = { { 21, 12 }, { 22, 12 } },
  actors = {},
  items = {},
}

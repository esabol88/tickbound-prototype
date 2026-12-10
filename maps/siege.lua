-- Siege slice: two walls and a keep across a pass (bible: Fortress and sieges > The siege slice).
-- The host enters at the top. Each wall is a parapet with one gate gap.
return {
  name = "The Pass",
  rows = [[
#.................#
#.................#
#.................#
#.................#
#.......:::.......#
#.....""":::""....#
#.................#
#========.========#
#.................#
#..""".......""...#
#.................#
#....:::..........#
#.................#
#.................#
#========.========#
#.................#
#.................#
#.................#
#.................#
#.................#
###################
]],
  legend = { ["#"] = "wall", ["."] = "floor", ["="] = "parapet", ['"'] = "grass", [":"] = "gravel" },
  ambient_light = 1,          -- daylight on every tile
  start = { 11, 9 },          -- the player starts behind the first wall
  actors = {},
  items = {},
  spawn_rows = { 0, 3 },      -- each wave enters in these rows
  keep = { 9, 19 },
  -- Walls from the outside in. slots: gate gaps a company holds. posts: places behind the parapet.
  walls = {
    { row = 7,  slots = { { 9, 7 } },  posts = { { 8, 8 } } },
    { row = 14, slots = { { 9, 14 } }, posts = { { 8, 15 } } },
  },
  -- The garrison: { actor id, "slot" or "post", index } on the first wall.
  companies = { { "infantry_company", "slot", 1 }, { "archer_company", "post", 1 } },
}

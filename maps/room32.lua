-- 32px tile prototype: one keep room to walk around in.
-- At ZOOM 8 (64 canvas pixels per tile) the view is about 7x5.6 tiles; the camera follows the player.
return {
  name = "The Great Hall (32px test)",
  rows = [[
###############
#.....*.....+.#
#.............#
#.............#
#.............#
#.....*.......#
#.............#
#.............#
#.............#
#...*.........#
###############
]],
  legend = {
    ["#"] = "wall", ["."] = "floor", ["+"] = "door_closed",
    ["*"] = "brazier",
  },
  start = { 7, 5 },
  actors = {},
  items = {},
}

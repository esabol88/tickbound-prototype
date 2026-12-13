-- 32px tile prototype: one keep room rendered with Erik's Atlas art.
-- Layout matches Erik's Maps/Keep.json reference exactly.
-- Cols 0-3: exterior void (rendered as wall). Col 4: left wall. Cols 5-13: interior. Col 14: right wall.
-- Brazier bowl (*) at row 10 — flame renders one tile north via above=true in tiles.lua.
return {
  name = "The Great Hall",
  ambient_light = 1,
  rows = [[
###############
###############
######ghiABC#j#
#####n.l.DEF.k#
#####o.m...G..#
#####.........#
#####.p..RST..#
#####q...UVW..#
#####....XYZ..#
#####.........#
#####*.......*#
]],
  legend = {
    ["#"] = "wall",   ["."] = "floor",
    -- Tapestry (cols 6-8, row 2 — hanging on top wall)
    ["g"] = "keep_tap_l",  ["h"] = "keep_tap_m",  ["i"] = "keep_tap_r",
    -- Shelves top row (cols 9-11, row 2) and bottom row (cols 9-11, row 3)
    ["A"] = "keep_shelf_tl", ["B"] = "keep_shelf_tm", ["C"] = "keep_shelf_tr",
    ["D"] = "keep_shelf_bl", ["E"] = "keep_shelf_bm", ["F"] = "keep_shelf_br",
    -- Hearth top/bottom (col 13, rows 2-3)
    ["j"] = "keep_hearth_top", ["k"] = "keep_hearth_bot",
    -- Armour stand top/bottom (col 5, rows 3-4)
    ["n"] = "keep_armour_top", ["o"] = "keep_armour_bot",
    -- Bed top/bottom (col 7, rows 3-4)
    ["l"] = "keep_bed_top",  ["m"] = "keep_bed_bot",
    -- Books (col 11, row 4)
    ["G"] = "keep_books",
    -- Candle (col 6, row 6)
    ["p"] = "keep_candle",
    -- Chest (col 5, row 7)
    ["q"] = "keep_chest",
    -- Brazier bowl (cols 5 and 13, row 10); flame at row 9 via above=true
    ["*"] = "brazier",
    -- Rug 3×3 (cols 9-11, rows 6-8)
    ["R"] = "keep_rug_tl", ["S"] = "keep_rug_tm", ["T"] = "keep_rug_tr",
    ["U"] = "keep_rug_ml", ["V"] = "keep_rug_mm", ["W"] = "keep_rug_mr",
    ["X"] = "keep_rug_bl", ["Y"] = "keep_rug_bm", ["Z"] = "keep_rug_br",
  },
  start = { 7, 5 },
  actors = {},
  items = {},
}

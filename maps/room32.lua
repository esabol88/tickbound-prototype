-- 32px tile prototype: one keep room rendered with Erik's Atlas art.
-- Keep room layout based on Erik's Maps/Keep.json reference.
return {
  name = "The Great Hall",
  ambient_light = 1,
  rows = [[
###############
#..ghiABC.j...#
#.n.l.DEFk....#
#.o.m..G......#
#.............#
#..p..RST.....#
#.q...UVW.....#
#.....XYZ.....#
#.*........*..#
#.............#
###############
]],
  legend = {
    ["#"] = "wall",   ["."] = "floor",
    -- Tapestry (cols 3-5, row 1)
    ["g"] = "keep_tap_l",  ["h"] = "keep_tap_m",  ["i"] = "keep_tap_r",
    -- Shelves top row (cols 6-8, row 1) and bottom row (cols 6-8, row 2)
    ["A"] = "keep_shelf_tl", ["B"] = "keep_shelf_tm", ["C"] = "keep_shelf_tr",
    ["D"] = "keep_shelf_bl", ["E"] = "keep_shelf_bm", ["F"] = "keep_shelf_br",
    -- Hearth top/bottom (col 10, rows 1-2)
    ["j"] = "keep_hearth_top", ["k"] = "keep_hearth_bot",
    -- Armour stand top/bottom (col 2, rows 2-3)
    ["n"] = "keep_armour_top", ["o"] = "keep_armour_bot",
    -- Bed top/bottom (col 4, rows 2-3)
    ["l"] = "keep_bed_top",  ["m"] = "keep_bed_bot",
    -- Books (col 8, row 3)
    ["G"] = "keep_books",
    -- Candle (col 3, row 5)
    ["p"] = "keep_candle",
    -- Chest (col 2, row 6)
    ["q"] = "keep_chest",
    -- Braziers (col 2 and col 11, row 8)
    ["*"] = "brazier",
    -- Rug (cols 6-8, rows 5-7)
    ["R"] = "keep_rug_tl", ["S"] = "keep_rug_tm", ["T"] = "keep_rug_tr",
    ["U"] = "keep_rug_ml", ["V"] = "keep_rug_mm", ["W"] = "keep_rug_mr",
    ["X"] = "keep_rug_bl", ["Y"] = "keep_rug_bm", ["Z"] = "keep_rug_br",
  },
  start = { 7, 5 },
  actors = {},
  items = {},
}

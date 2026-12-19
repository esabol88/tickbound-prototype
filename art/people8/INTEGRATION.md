# SCYLD · The household

Extract from the project root. The existing art folders stay in place. The optional LÖVE 11 helper reads the bundled manifest and uses nearest filtering.

    local pack = require("art.people8.people8")
    local manifest = pack.configure()

The source sheets and portraits stay in art/roster. Each two-digit directory has a 128 × 32 rightward walk strip and a 64 × 32 pair of work poses with straight transparency. Select the work pose by index and read its name in poses. Keep the feet on row 30. Drive the 16 px cycle by distance with floor(distance/4) % 4 or let the eight fps clock play it. Mirror about the cell centre for leftward travel.

    pack.draw("05_jog", seconds, x, y)
    pack.draw("05_work", 1, x, y)

## Drawing order

Draw the hall shell, exactly one of ruin, t1, t2 or t3, then any lost overlay. Add purchased decorations, people and the matching heart. Use the lost heart for a fallen hall.

Stack the map base, optional dawn tint, restored halls, lost halls, walls, current rank, host and pointer states. Place the opening cloth over the painting. The UI sits above the map.

## Cells and light

Select cells from zero, across then down. Pass seconds for loop and once modes. Respect holdLast. The four slices are left, top, right, bottom in source pixels. Keep corners fixed, stretch edges along their long axis and fill the centre. Use pack.panel(id,x,y,w,h,index). Use nearest filtering and integer coordinates.

All of this pack’s sheets use ordinary alpha blending. Paths in files are relative to this folder. Preview images are for inspection only. All player-facing text belongs to the game.

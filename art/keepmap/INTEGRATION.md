# SCYLD · Winter map

Extract from the project root. The existing art folders stay in place. The optional LÖVE 11 helper reads the bundled manifest and uses nearest filtering.

    local pack = require("art.keepmap.keepmap")
    local manifest = pack.configure()

Draw the 1440 × 936 painting at [0,72] within 1920 × 1080. layout.halls and layout.walls are local [x,y,width,height] boxes. Both ends of each shared edge snap to a multiple of three. Use exactly one rank overlay. Smoke coordinates are local to the painting. Add a portrait clipped to a 60 px circle behind each optional map_keeper. The side panel and the bars use the UI controls and rank crests. map_open covers the composed painting and becomes transparent. The optional dawn tint affects only the top 300 px.

Example with count of consecutive lost walls, 1-based front wall and zero-based tiers

    pack.paint(0, 72, elapsed, {rank=3, fallen=1, front=2, host=2,
      halls={gatehouse="lost",beacon="lost",kitchen=3}, selected="kitchen"})

## Drawing order

Draw the hall shell, exactly one of ruin, t1, t2 or t3, then any lost overlay. Add purchased decorations, people and the matching heart. Use the lost heart for a fallen hall.

Stack the map base, optional dawn tint, restored halls, lost halls, walls, current rank, host and pointer states. Place the opening cloth over the painting. The UI sits above the map.

## Cells and light

Select cells from zero, across then down. Pass seconds for loop and once modes. Respect holdLast. The four slices are left, top, right, bottom in source pixels. Keep corners fixed, stretch edges along their long axis and fill the centre. Use pack.panel(id,x,y,w,h,index). Use nearest filtering and integer coordinates.

Use love.graphics.setBlendMode("add", "alphamultiply") for map_glint. Restore the caller’s blend mode afterwards. Paths in files are relative to this folder. Preview images are for inspection only. All player-facing text belongs to the game.

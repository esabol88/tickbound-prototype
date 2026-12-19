# SCYLD · Keep interface

Extract from the project root. The existing art folders stay in place. The optional LÖVE 11 helper reads the bundled manifest and uses nearest filtering.

    local pack = require("art.keep8ui.keep8ui")
    local manifest = pack.configure()

Draw at 1920 × 1080, scaled to two thirds for 1280 × 720. One art pixel occupies a 3 × 3 block. layout.hud positions one reusable hud_buttons control four times. Use icon48, icon72 and the index in layout.icons. Actor portraits use a circular crop before the medallion. Draw previews and portrait contents before the rims. The dialogue list reuses choice_row. For a compact hall track, use the alternative boxes in layout.hallpanel_tier_track.

Use ledger/ledger_stamp_more.png for 66 × 33 grid cells. compat/ledger_stamp_more.png provides the two requested legacy 64 × 32 cells at exact ledger dimensions. Keep the original ledger renderer for the latter. The optional illustration previews contain sample names, prices, dates and effects only.

## Drawing order

Draw the hall shell, exactly one of ruin, t1, t2 or t3, then any lost overlay. Add purchased decorations, people and the matching heart. Use the lost heart for a fallen hall.

Stack the map base, optional dawn tint, restored halls, lost halls, walls, current rank, host and pointer states. Place the opening cloth over the painting. The UI sits above the map.

## Cells and light

Select cells from zero, across then down. Pass seconds for loop and once modes. Respect holdLast. The four slices are left, top, right, bottom in source pixels. Keep corners fixed, stretch edges along their long axis and fill the centre. Use pack.panel(id,x,y,w,h,index). Use nearest filtering and integer coordinates.

Use love.graphics.setBlendMode("add", "alphamultiply") for tier_pip_next_glow, ribbon_building_shimmer, toast_sheen, rank_crest_shimmer, moment_sparks, rank_rays, join_glow. Restore the caller’s blend mode afterwards. Paths in files are relative to this folder. Preview images are for inspection only. All player-facing text belongs to the game.

# SCYLD · Ten sieges

Extract from the project root. The existing art folders stay in place. The optional LÖVE 11 helper reads the bundled manifest and uses nearest filtering.

    local pack = require("art.siege8.siege8")
    local manifest = pack.configure()

Use the siege origin of 1536 × 1024. Place card_wolf, card_stair, card_return and card_brokenice in the Round 5 card_frame for sieges 6 to 9. Their lower-left panels accept runtime copy. Play the matching dawn banners once and hold. Swerting remains the tenth siege. The new hall banners and the full trophy set live in the Keep pack. Use the ten tray sockets with muster_keep_icon. Draw muster_recovery_pip on muster_recovery. Draw brief_calendar_node separately in each calendar socket so the ten outcomes can differ.

## Drawing order

Draw the hall shell, exactly one of ruin, t1, t2 or t3, then any lost overlay. Add purchased decorations, people and the matching heart. Use the lost heart for a fallen hall.

Stack the map base, optional dawn tint, restored halls, lost halls, walls, current rank, host and pointer states. Place the opening cloth over the painting. The UI sits above the map.

## Cells and light

Select cells from zero, across then down. Pass seconds for loop and once modes. Respect holdLast. The four slices are left, top, right, bottom in source pixels. Keep corners fixed, stretch edges along their long axis and fill the centre. Use pack.panel(id,x,y,w,h,index). Use nearest filtering and integer coordinates.

All of this pack’s sheets use ordinary alpha blending. Paths in files are relative to this folder. Preview images are for inspection only. All player-facing text belongs to the game.

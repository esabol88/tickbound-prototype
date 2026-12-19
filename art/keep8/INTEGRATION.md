# SCYLD · The restored halls

Extract from the project root. The existing art folders stay in place. The optional LÖVE 11 helper reads the bundled manifest and uses nearest filtering.

    local pack = require("art.keep8.keep8")
    local manifest = pack.configure()

Use a 32 px tile and a 2× camera. Each entry in layout.halls has its Round 5 origin or a local [0,0] origin for a new map. All tile coordinates start at zero. Add the bare collision mask to the current overlay mask. For loss, close the room and retain the previous tier mask. Use the approach tile south of the heart for the bump. lights entries give tile x, y, radius, strength and colour. The overlays contain ambient light. Use these entries for dynamic flicker. Work positions and optional actor anchors never bake in residents. Positions under reserved are the existing decoration footprints.

The chapel and belltower share one rank. When both are loaded, pass heart=false to one view. Use active=false to stop the winding drum or leave the bell still. Trigger the eight bell frames by resetting seconds to zero. New maps use room.tmj with tiles.png in sixteen columns. The tiles reconstruct scene.png at tier III without actors. Use them as a static alternative to the live layers. The new gaol uses a stair at the right. Keep engine stairs and door transitions interactive. Use keeper_absent by hall index and add the candle at flameAt. The host hand and drifts are separate loss components.

Example call inside the camera transform

    pack.hall("kitchen", "t2", elapsed, 0, 0, {people=drawResidents})

## Drawing order

Draw the hall shell, exactly one of ruin, t1, t2 or t3, then any lost overlay. Add purchased decorations, people and the matching heart. Use the lost heart for a fallen hall.

Stack the map base, optional dawn tint, restored halls, lost halls, walls, current rank, host and pointer states. Place the opening cloth over the painting. The UI sits above the map.

## Cells and light

Select cells from zero, across then down. Pass seconds for loop and once modes. Respect holdLast. The four slices are left, top, right, bottom in source pixels. Keep corners fixed, stretch edges along their long axis and fill the centre. Use pack.panel(id,x,y,w,h,index). Use nearest filtering and integer coordinates.

Use love.graphics.setBlendMode("add", "alphamultiply") for heart_ready, tier_light, tier_master, rank_bells, spot_floor, spot_wall, fitted. Restore the caller’s blend mode afterwards. Paths in files are relative to this folder. Preview images are for inspection only. All player-facing text belongs to the game.

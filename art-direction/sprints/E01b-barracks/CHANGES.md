# E01b: barracks geometry revision (proposal; nothing in the game has changed)

Approved: campaign floor plan, east door, 32 px grid, 416 x 288 canvas, 1:1 art pixels shown at 2x, oblique projection, no extra bunks at tiers 2 and 3. Once a bunk is approved it becomes the perspective reference for all furniture.

## Bunks (`blockout/comparison_width_and_count.png`)
**Approved 2026-12-23: eight bunks, 44 x 50.**

| width x height | gap between paired bunks | captain (32 px wide) overlapped, each side |
|---|---|---|
| 40 x 48 | 24 px | 4 px |
| 44 x 50 | 20 px | 6 px |
| 48 x 52 | 16 px | 8 px |

Without the centre bunk the middle of the room opens, and the eight bunks match the eight memorial hooks: fallen defender n empties bunk n.

## Hall interaction with eight bunks
Bump the chimney breast at (15,79) from (15,80). It exists from tier 1 and holds the stove at tier 2. It costs no floor space. The ruined state keeps its heap at (16,82).

## Furnishings that stood in walkable cells
| piece | now |
|---|---|
| lockersW, lockersE | a small footlocker at the foot of each west or east bunk, inside its blocked cell; one reused drawing per project |
| chest_W, chest_E | removed as separate pieces; tier 3 improves the footlockers' finish |
| weapon_rack | west wall |
| also found: both tier 3 banners | west and east walls |

## North wall
The E01 layout had 21 overlapping pairs among pieces that can be present together. Now 0, checked by `tools/build.py`.
- Memorial rail along the bottom of the wall: eight fixed hooks.
- Bunk curtains moved off the wall onto the bunks, so no hook depends on whether curtains are fitted.
- Wall displays sit above the rail; stove, window, flag and alcove each have their own column.

## Door (`blockout/comparison_door.png`)
48 x 72 centred on the old position covers 8 px of anyone standing at (21,82). Flush at canvas x=384 covers none; it overhangs the canvas by 16 px. The transition cell (22,82) is unchanged.

## Window (`blockout/comparison_window.png`)
The opening stays at (17,79). Surrounds of 32 x 64, 48 x 72 and 64 x 80 all fit. 64 x 80 is the largest that fits without moving a hook.

## Worst case (`blockout/worst_case_8_bunks_3x.png`, `..._9_...`)
Everything fitted, all hooks hung, all bunks in the empty state, the captain and nine 04G figures. It is a stress test: in play, a fallen defender would not also be standing there. Figures in the top row cover the lower part of the hooks.

## Production changes this would need later (not made)
Remove one bunk cell; move the hall interaction; fix the eight hook positions; draw curtains and footlockers per bunk; a separate door piece; stop drawing the old bunk layers.

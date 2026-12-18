# SCYLD · The keep at war
## Pack B · Life inside the keep

Copy `art/keep5/` into the graphical project. Use the PNGs at 1× with nearest filtering. The keep camera supplies the 2× scale. The previews are for inspection only. No changes to saves or collision are needed.

```lua
local K = require("art.keep5.keep5")
local m = K.configure()
local t = love.timer.getTime()
K.draw("gw_stove_grand", t, x, y)
K.draw("bram_work", math.floor(t * 2.5) % 2, x + 32, y)
```

The optional LÖVE 11 module reads `manifest.json`. Paths are relative to this directory. `cell(id,i)` returns an image and a quad. `draw(id,age,x,y,sx,sy,angle,hold)` respects the pivot and takes seconds, or a zero-based index for select mode. `clear(id)` drops a cached strip. Read multirow sheets left to right, then top to bottom.

### Room images and 32 px cuts

The 20 regions have 30 views including adjoining floors and individual walls. `layout.rooms` gives each view’s top-left fortress tile, dimensions, zero-based atlas order and local light sources [x, y, radius, strength, cool]. All room art uses the existing overhead camera. Room images have no actors.

- `scene.png` shows one furnished state with open interior passages. `tiles.png` and `room.tmj` rebuild it exactly. The Tiled map uses one-based tile IDs. The PNG atlas has 16 columns with transparent padding at the end.
- `base.png` is the alternative for live project placement. This layer includes fixed furnishings and closed doors. Draw changing terrain, open doors, repairs, people and effects through the existing renderer. The furnished scene already includes its project imagery. Avoid drawing those pieces twice.
- For a continuous floor use `citadel`, `upper` or `town`. Each smaller room on that floor is a crop with the same coordinates. `loft` uses the runtime layout in `home.lua`. The new graphics do not replace collision, movement or interaction code.

```lua
-- tx and ty are world tile coordinates. x and y are the cell's screen corner.
local painted = K.roomCell("citadel", tx, ty, x, y)
-- For live restorations, draw the room base once at its world origin instead.
-- Advance distance by actual pixels travelled in the unscaled 32 px world.
K.walk("bram", "right", distance, actorX, actorY)
```

A full walk cycle covers 16 pixels. Keep a separate accumulated distance per resident. Use a sheet idle cell when stopped. At 24 pixels per second the 8-pose sequence runs at 12 fps. The jog strip is the four-pose alternative.

### Restorations

- `layout.restorations` indexes all 197 projects by their existing IDs. `at` and `mapSize` are tile coordinates and dimensions. `assets` lists the dedicated Round 5 pieces for that project. Where empty, keep the current room art. Shared effects list the projects they serve under `frames[id].restorationIds`. Each great work has a separate `clueAt`.
- Draw walkable `floor` pieces after the ground. Anchor `wall` pieces to the north wall. Draw freestanding objects in depth order with the residents. `footprint` describes the visible art. A 32 × 64 hall banner extends one cell above its one-cell hook tile. Repeat `kind_dummy` over the three cells of `strawMen`.
- `styleIds[1..3]` gives plain, fine and grand. Plain uses the base name. Fine and grand append `_fine` and `_grand`. Use the great work’s `ruin` ID until restoration. `gw_plans` belongs to `oldPlans`. For the 20 extra damaged projects use `ruin_` plus the project ID in `layout.ruinIds`.
- Draw `clue_glow` under an unread clue, then its glint loop. Replace both with `clue_read` on discovery. Use `fx_crew` and `fx_crew_2` for the two crews. Centre `gw_finish` at completion. Use `love.graphics.setBlendMode("add","alphamultiply")` for `gw_finish`, `clue_glow`, `fx_found` and `fx_restored`. Restore normal alpha afterwards.
- `memorial_hook` selects weapons in company order, indices 0–7. Place one candle, stone and hook per fallen hero. `keep_icon` has the ten interface selections in `frames.keep_icon.order`.

### Blanket dye

Use exact sRGB colour matches on the source texel before light or tint. The blanket uses `#565656`, `#797979`, `#a5a5a5` and `#cccccc` from shadow to highlight. Map those four values to the corresponding shades of the wall’s cloth. `layout.bunkColours[1..6]` supplies suggested ramps. Preserve alpha and leave the frame, pillow and trim unchanged. In a gamma-correct shader compare in sRGB or linearise the four keys before comparison.

### Residents

Each of the fourteen `people/<id>/` folders contains five PNGs. The figures follow the supplied captain's proportions. The cut follows the Round 5 specification. Only cells tagged `key` use exact green `#00ff00`. The loader removes the key before upload.

| File | Cut | Selection |
| --- | --- | --- |
| `sheet.png` | 128 × 128, four columns of 32 | 0–3 front, 4–7 right, 8–11 back. In each row use idle, step A, step B, crouch. Mirror right for left. |
| Last sheet row | 32 × 32 cells | 12 cheer, 13 hurt, 14 kneel, 15 fallen |
| `jog.png` | 128 × 32 | Right lead, pass, left lead, pass at 6 fps. Keep the baseline fixed. |
| `walk.png` | 256 × 96 | Eight poses each for front, right and back. Mirror right for left. |
| `work.png` | 64 × 32 | Two individual 32 px poses. Alternate at 2.5 fps when busy. |
| `portrait.png` | 512 × 512 | Unkeyed. Use the full square. |

`layout.people.order` gives the resident IDs. The captain leads the comparison row and each furniture row. The furniture rows progress from plain to grand. The painted faces and their work poses appear together in the portrait preview. The campaign description guides the new character treatments, including Wenna as the surgeon. The existing siege atlas is unchanged.

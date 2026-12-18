# SCYLD • The Outworks
## The seven watches

Copy the entire `art/siege3/` directory into the project. The pack adds 82 PNGs, one manifest and an optional LÖVE 11 module. All new PNG names begin with `watch_`. Nothing in the first two packs needs to be replaced.

The companion game already connects these assets in `main.lua`, `src/bells/board.lua`, `src/bells/scenery.lua` and `src/bells/scenebook.lua`. It retains the original resolver, encounter choices, sound definitions, portraits, soldiers and controls.

### Loading the pack

```lua
local art = require("art.siege3.watch")

-- During drawing, in the supplied game's 1184 × 806 logical space
local t = love.timer.getTime()
art.clock(round, t)
art.world(round, t, 0, 65, 1184, 741, 1)
art.header("The Outworks", t)
```

Use `art.reset()` on a new siege. The helper reads the manifest directly. Its `cell(id, index)` returns an image and quad. Its `draw(id, age, x, y, sx, sy, angle, hold)` uses seconds and respects the pivot. When drawing individual assets, the caller sets color and blend mode. The loader pages long strips to the graphics card's texture limit. Call `art.clear()` to empty the texture cache.

## Scenery

All four layers share a 1536 × 1024 origin. Select one suffix from `01` through `07` and draw sky, far, mid and stage in that order at (0, 0). The sky is opaque. Mountains, camp and wall use straight alpha. The back of the walk is near y = 740. Place feet between y = 748 and 861. The two braziers are centered at (77, 676) and (1459, 676).

| Round | Time | Landmark |
| --- | --- | --- |
| 1 | Nightfall | Violet ridges, warm western horizon |
| 2 | Night | High moon, icy river, bright fires |
| 3 | Deep night | Low moon, torchlit paving |
| 4 | Small hours | Moonless sky, mist between ridges |
| 5 | False dawn | Grey horizon, weakening embers |
| 6 | Blue hour | Rose cloud edges and pale snow |
| 7 | Dawn | Sun at the pass, gold rim light, long shadows |

For a dissolve, draw each complete scene to its own canvas, then overlay the incoming canvas at increasing opacity. This keeps the silhouette of the mountains solid. For slight parallax, overscan by a few pixels and shift far and mid separately. The two layers overlap in the mist. The game helper keeps the camera locked and scrolls the cloud layers.

The manifest's `scene.rounds` maps each moment to its six filenames by asset ID. `frames` holds cell size, count, fps, pivot, mode, blend and slice insets where applicable. `files` holds paths and full image dimensions. Index frames from zero. A select strip uses an explicit index. A once strip can hold its last frame. Nine-slice insets run left, top, right, bottom. Pixels are measured before scaling.

| Effect | Placement | Playback |
| --- | --- | --- |
| Twinkle | Over the sky at (0, 0) | Additive. Eight frames at 5 fps. Fade out by blue hour. |
| Cloud veils | Behind far at y = 222 and 137 | Repeat every 1024 px. Scroll at −5 and +12 px per second. Tints are in the manifest. |
| Campfires | Over mid at (0, 468) | Additive. Eight frames at 11 fps across 72 points. |
| Sunbeams | After stage and before the troops | Additive. Round 7 only. |
| Board grade | Above scenery, below cards and lettering | Normal alpha. Use a single plate at its supplied opacity. |
| Brazier | Center on a fire, slightly above the bowl | Additive. The 192 px cells include their round's warmth and radius. |

## Lettering and combat

```lua
local f = art.font("display")  -- also "gold", "body" and "shadow"
love.graphics.setFont(f)
love.graphics.setColor(1, 1, 1, 1)
love.graphics.print("The King’s Wall", 60, 80)

art.number(-3, false, true, 303, 304, 0.15, 1)
art.number(-6, true,  true, 881, 304, 0.15, 1)
art.number( 2, false, false, 120, 90, 0.15, 1)
```

The four original bitmap strips each contain 93 glyphs. The order in `fonts[id].glyphs` starts with a space. Preserve that first space when passing the string to `newImageFont`. Each opaque magenta key column is one pixel wide. These are the only separators in the pack. The white display and gold faces use 20 px capitals, compact small capitals for lowercase input, 2 px outlines and −2 px extra spacing. Body and shadow use mixed case with an 11 px ink area, a 14 px line cell and zero extra spacing. For other engines, `metrics` gives [start x, width] for each glyph.

The number helper takes signed amount, whether the target is the host, whether the display is large, x, y, seconds since hit and alpha. Set age to nil for a forecast. Indices 0–9 are digits. Indices 10, 11 and 12 are plus, minus and hyphen. Each color has two size strips, a matching slash backing and a six-frame burst. The punch and settle scales are in the manifest.

The wordless stamps play at 20 fps for eight frames and hold. Use broken for a destroyed enemy band, fallen for a lost hero and holds for a surviving side. All text stays outside the stamp images.

## Frames and panels

Use `art.ribbon(headline, champion, elapsed, duration)` for the two clash styles. Each has an eight-frame opening, a static stretchable center and an eight-frame exit. Keep text inside the static panel's text box. The breach drop takes ten frames and lands on its separate stretchable banner. Use `art.breach(elapsed, wallLine, retreatLine)` for the supplied board.

The tracker includes seven ready-made 280 × 40 states and three independent 36 × 36 pip strips. Index each by round minus one. The advance burst centers on the active pip. The 40 × 24 captain crown loops at 4 fps with a pause between glints.

The two test encounters in the preview demonstrate the artwork. Actual close-ups still depend on combat results and can be skipped with Space or a click.

# SCYLD · The Long Winter

Extract the ZIP at the game root so this folder sits beside `art/siege5/`. The pack supplies art and a LÖVE 11 loader. The campaign code controls the ten sieges, combat and rewards. No files outside `art/siege6/` are installed.

## Start here

```lua
local six = require("art.siege6.siege6")
local pack = six.configure()
local siege = 6
local s = six.stage(siege)
six.useStage(s) -- once on entry, outside love.draw
local unit = pack.layout.units.hounds
-- Inside love.draw
six.draw(unit.portrait, 0, 32, 32, 0.25)
six.draw(unit.icon, 0, 165, 32)
six.crowd("hounds", "left", "run", math.floor(t * 12), 240, 240, 3, s)
```

`configure()` reads the bundled manifest. You can also pass a decoded table. `spec(id)`, `frame(id, age, hold)`, `cell(id, index)`, `draw(id, age, x, y, sx, sy, angle, hold)` and `clear([id])` follow Round 5. Use seconds for loops and one-shots, a zero-based integer for selections and zero for stills. The loader applies the frame pivot, preserves the caller's tint and blend state, and uses nearest sampling. Files use straight RGBA8. All strips run left to right. Crowd sheets have four columns and nine rows.

## Cast

The rows below follow the portrait sheet. The fifth row supplies optional portraits for the five existing companies. Their existing figures and icons stay in service.

| 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|
| thralls | slingers | javelins | hounds | ladder_crew |
| ram_crew | pikes | raiders | torchbearers | drummers |
| bone_callers | sappers | riders | iron_coats | spear_maidens |
| netters | bear_handlers | banner_bearers | mantlets | ice_climbers |
| spears | axes | bows | shields | berserkers |

Look up `layout.units[id]` for the named frames. Use `portrait_<id>`, `unit_<id>` and `crowd_<id>` directly if preferred. Black Swerting has `portrait_swerting` and `leader_swerting`. The latter fits behind Round 4's leader frame. Draw the frame separately.

The 40 hero references and 15 enemy leader references are in `layout.heroes` and `layout.enemyHeroes`. Existing game-relative paths are external references. Keep the two-digit roster IDs as strings. The optional `hero_<nn>` figures are clan-dress stand-ins interpreted from the casting names. The local game build lacked the separate roster art, so compare likenesses when final casting is available. The 13 columns in `preview_heroes.png` follow 57, 59, 60, 62, 63, 56, 52, 53, 58, 24, 73, 75 and 76.

### Crowd motion

Only the 33 crowd sheets use opaque #00ff00 outside the silhouette. The loader clears that exact key. The baseline is row 30, with the bottom-center pivot at (16, 32). The bounding box can lift during a gallop. The following indices are zero-based.

| Facing | Walk row | Run row | Standing cell |
|---|---|---|---|
| Front | 0 | 4 | 32 |
| Right | 1 | 5 | 33 |
| Back | 2 | 6 | 34 |
| Left | 3 | 7 | 35 |

Use `six.pose(direction, action, phase)` for the linear cell. The phase wraps every four frames. To match position to gait, advance one phase per 3–4 source pixels of walking or 5–6 of running. `six.crowd(id, direction, action, phase, x, y, scale, stage, tilt)` accepts a unit slug or numeric leader ID. Optional stage 1–4 clips the snow to the actor. Omit it for dry clothing. The raw `host_<stage>` overlays are registered to the complete 128 × 288 atlas. Use the actor's same source quad and alpha mask on other clan sheets.

## Campaign and banners

Use `layout.campaign[siege]` for the ten-siege order. The earlier Black Swerting card moves to siege 10. The supplied Round 5 manifests list five earned banners and no named Swerting banner. The final entry uses the existing ending card and leaves final reward handling to the game.

| Siege | ID | Card |
|---|---|---|
| 6 | hounds | The hounds |
| 7 | dark | The long dark |
| 8 | rams | The rams |
| 9 | bones | The bone fires |

Each `card_<id>` uses the Round 5 plate with an empty 852 × 225 text area at (64, 731). Draw `card_riders` at (1070, 788) and `card_frame` at (0, 0) from Round 5. Titles in the reel are preview overlays. The sixteen `dawn_banner_<id>` frames play at 18 fps, then hold. `hall_banner_<id>` is the 32 × 64 still. Use `hall_banner_<id>_sway` for its six-frame 5 fps loop.

## Weather

Stages 1 through 4 cover sieges 1–2, 3–5, 6–8 and 9–10. The screen is 1536 × 1024. Every drift and the thaw use the existing wall's 1536 × 320 space. All snow stays on its own transparent layer. Draw the wall and dress normally. Stop the drift pass at collapse so snow cannot hang above the ruin.

```lua
-- Here wx and wy are the same top-left origin used by the wall renderer.
six.weather(s, "far", t, 0, 0, k)
-- Draw wall and dress here.
six.drift(s, wallNumber, wx, wy, k, thawTime)
-- Draw flags and braziers here.
six.weather(s, "mid", t, 0, 0, k)
-- Draw the host here.
six.weather(s, "wind", t, 0, 0, k)
six.weather(s, "near", t, 0, 0, k)
six.weather(s, "frost", t, 0, 0, k)
-- Draw board labels and controls last.
```

Leave `thawTime` nil until the end of stage 4. The three 12-frame depths play at 10, 12 and 16 fps. Wind plays eight frames at 16 fps in stages 3–4, and melt plays eight at 12 fps. `six.stageIcon(stage, x, y, k)` subtracts one for the four-cell selector.

The loader splits wide strips into texture pages based on the GPU limit. Call `six.useStage(s)` when the stage changes so prior weather pages can be reclaimed. A decoded snowfall strip is 72 MiB before paging. Load only the active stage and call `six.clear()` on scene exit.

## Board

`shelter` selects 0, 1 or 2. `undo_spent` preserves the 104 × 64 Outworks plate. For `weapon_<id>`, cell 0 is ally and cell 1 is enemy. The IDs are sling, javelin, net, torch, drum, hammer, staff and horn.

The eight `preview_*.png` sheets are for review only. Their backgrounds, prior wall art and frames do not ship as duplicate gameplay assets.

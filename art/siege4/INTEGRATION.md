# SCYLD · The Muster

Extract at the game root beside `art/siege3/`. The pack supplies art and timing. The game owns selection, availability, portraits and text. Keep the existing Outworks heart. The sword and both reference PNGs are unchanged. The sample counts and matchup hints in `preview.png` illustrate the layout.

## Coordinates and playback

Draw at 1536 × 1024. For the 1184 × 806 board, translate down 8⅓ logical pixels, then scale uniformly by 1184/1536. Apply the inverse to pointers. Frame boxes use local pixels. Layout positions are absolute, except the row's icon and type boxes, which are local to each row. Anchors ending in `At` use the named sprite's pivot. Card badge positions are centres. Arrays in Lua start at 1, sprite indices at 0.

```lua
local m = require("art.siege4.muster")
local pack = m.configure()                -- once on entry
local L = pack.layout
-- In love.draw, inside the origin transform
m.draw("muster_backdrop", 0, 0, 0)
m.draw("muster_window_snow", elapsed, 1209, 149)
m.panel("muster_report", 960, 92, 560, 762)
m.panel("muster_button_primary", 1143, 869, 354, 72, 0)
```

`cell(id,i)` returns image and quad. `draw` takes elapsed seconds or a selection index. `panel` takes a frame index last, including for animated strips. Use `m.frame(id,age)` to get it. Slice insets are left, top, right, bottom. Preserve the corners, stretch the edges and centre. Add the width change to a centred label's width. Shift pressed labels down 3 px.

## Back to front

1. Hall, window snow, table, hearth, sconce flames and glow. Place the flames at the wick positions at half scale. Centre each glow slightly above its wick. Use `love.graphics.setBlendMode("add", "alphamultiply")` for hearth, candle glow, champion aura, arrival peak, ready shimmer and horn. Restore `"alpha", "alphamultiply"` and white after each pass.
2. Header and roster. Use the title ribbon for both headings. Switch from the 4 × 2 grid to `compact` for 9–10 and `expanded` for 11–14. The latter omits the roster heading. Draw each portrait behind its frame at (16,14). The 152 × 152 matte is solid white. A rectangular scissor is equivalent. For shader clipping multiply portrait alpha by the matte's alpha in matching UVs.
3. Draw exactly one card state. Idle → hover → pick → picked. Click again for unpick → idle. Use the locked frame over a muted face and centre the reason at (92,90). Apply role and matchup badges after the frame. Look up the attack icon with `pack.weapons.byUnit[t] or 11`. Use the plain strip or the ally/enemy rim variants. The board can load `icons/weapon_<name>.png` directly.
4. Unroll the report at the panel bounds, then swap to the static panel. Draw the aura behind the champion. In its 240 × 240 window, draw the actual portrait, then either the veil or the reveal strip. Start reveal at cell 0, remove it after cell 11 and leave the portrait in place. Draw the frame on top. Show the name and Round 3 `watch_crown` at reveal. Use `layout.champion` for the 75% preview placement. The smaller leader has no crown.
5. Add troop rows, threat marks, seven arrival sockets, stacked ticks and the note. Threat cell 0 is empty. Select cell 1–3 for a compact count or repeat cell 1 across the threat box. Stack from the bottom up and pulse the busiest socket.
6. Draw rail, slots, count and buttons. For slot drop, clip the arriving portrait to the 76 × 76 box and add `portraitOffsets[i+1]` to its origin. Draw the strip on top. Swap to filled at cell 7. Use capacity-indexed origins and spacing, or draw eight places with excess slots capped. Enable the ready overlay when the count is positive.
7. On confirmation, play the horn and wipe. Switch scenes under the fully opaque twelfth gate cell. Remove the wipe or play its cells in reverse. The helper pages the 18,432-pixel strip before GPU upload. Warm it with `m.cell("muster_wipe",0)` during loading and clear the cache with `m.clear()` on exit.

Only PNGs in the manifest load at runtime. The preview and references are for review.

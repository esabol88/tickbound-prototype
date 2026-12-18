# SCYLD · The keep at war
## Pack A · The six walls

Copy `art/siege5/` alongside the earlier packs in the graphical project. The PNGs are straight RGBA at the 1536 × 1024 origin. The ledger uses the keep’s 1280 × 720 space. Previews are reference compositions only. The game supplies all lettering and numbers.

```lua
local S = require("art.siege5.siege5")
local m = S.configure()
-- After the original front rampart and before its fire
local k = 1184 / 1536
S.draw("wall2_dress", 0, 0, top, k)
if restored then S.colours(2,t,0,top,k) else S.draw("colours_bare",0,0,top,k) end
S.braziers(t,0,top,k)
```

The optional LÖVE 11 module reads the manifest and splits wide strips into texture pages. `cell(id,i)` returns an image and quad. `draw(id,age,x,y,sx,sy,angle,hold)` uses seconds or a zero-based selection. `panel(id,x,y,w,h,index)` draws a nine-slice. Edges are left, top, right, bottom. `clear(id)` frees the cache entry after use. Avoid keeping all long strips resident.

### On the board

1. Draw the keep with the original mountain gate transform. `keep_hall_lit` and `keep_hall_lit_flicker` share its 1084 × 1224 frame. Layer the earned `keep_banners_1` through `keep_banners_5` individually.
2. Draw rear before front. Each 1536 × 320 layer starts at the rampart’s own (0, 0). In `Sc.wall` the logical top is `rowY - 88`. Use `_rear` on corresponding rear IDs. Draw the rampart, `wallN_dress`, either `colours_bare` or `colours_N_up`, then beacon or tower windows, then `S.braziers`. Omit the previous shared banner call. Use `hotwalls` on the rear only.
3. For wall 1 choose `beacon_cold` or `beacon_lit` from `watchtower`. Place the lit glow at (1498, 75). For wall 4 use the four IDs in `layout.events` independently, in west-to-east order. Tower 1 uses the base ID, then `_2`, `_3` and `_4` before the optional rear suffix. Draw dark shutters or the lit window plus its glow.
4. Between the rear and front passes, draw wall 5’s yard at front top minus 119 origin pixels. Layer `yard_bare`, then restored `yard_ring` and `yard_straw`. Use `yard_lost` alone after the loss.

### Animation

Use `S.colours(n,t,x,y,k)` for the separate 48-frame tower flags and centre pennant at 24 fps. The original eight-frame combined strips remain available for the front and hazed rear. Choose one method per wall. `S.braziers` draws each 32-frame flame with its own time offset and additive light. For the faster beacon animation draw `beacon_cold`, then the glow, then `beacon_fire` at (1498, 93). This replaces the combined ten-frame lit loop. Coordinates are local to the strip and `k` is the board scale.

### When a wall falls

Stop the standing loops. Play the original Outworks `collapse/fall_00` through `fall_19` at 10 fps. Call `S.falling(n,age,x,y,k,coloursRestored)` after that image. Age starts at zero. The helper hides the baked tower decorations, draws the seven breaking masonry overlays on frames 1–7, plays the 16-frame cloth fire and fades the ruins in as the dust clears. Draw a restored `beacon_fall` or each lit `tower4_window_out` separately from the same clock. Fade shutters by 0.5 s. Finish with foreground dust. Hold `rampart_collapsed`, `wallN_ruin` and, where applicable, `colours_N_ruin`. The Outworks files stay in their original pack.

For a tunnel burial substitute `tunnel_bury` at the same top. Drop and clip the live host rank from left to right with the opening pit. Play `tunnel_bury_dust` above it at 14 fps. Frame 19 matches the collapsed rampart. Switch to the same ruin stack.

### Company and screens

- Set `love.graphics.setBlendMode("add","alphamultiply")` for `blend = "add"` only. This covers `watch_radiance`, beacon and tower glows, both hall light layers, brace shimmer and clang, tunnel dust and candle glow. Return to normal alpha after each pass.
- Overlay `braced_line_shimmer` on `braced_line`. Replace both with `braced_end` after round one. Card layers share the 128 × 160 origin. Replace the drill badge with its flourish or end animation and the promise loop with `promise_saved` when triggered. Choose `mended_1`, `mended_2` or `mended_3` for 1–2, 3–5 or 6+ HP.
- Swap scenes under the fully opaque frost on `card_open` frame 5. Draw the selected card, riders, game text and `card_frame`. Reuse the existing `muster_wipe` for `card_to_muster` and `gate_breach` for `keep_gate_breach`. Paths are in `layout.references`.
- Draw the grey portrait inside `portraitBox` under `muster_card_fallen`. Add the glow at (92, 114) and the flame at (92, 128). This pack’s `muster_reason` retains selections 0–3 and adds the candle at 4. Fill the wounded `barBox` by current HP divided by full HP. Perks 10–13 are reserved. The preview uses a separate portrait to show the memorial beside eight selected heroes. It adds no roster slot.
- `layout.dawn` positions the six rows and the earned banner. `layout.families.dawn_banner_earned` lists the five unrolls. End scenes use `end_thaw_meltwater` or `end_fell_smoke`. The roll supplies six `columnBoxes`.
- Place the ledger at (40, 22). Use dark ink on the parchment. `layout.ledger` gives absolute region, project and status boxes. Projects start at y 166 with a 21 px step. Right-align status inside x 850–1206. Draw `ledger_turn` over the right page at (640, 22) when changing regions.

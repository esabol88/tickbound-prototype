# SCYLD · The Unsung · Siege

Extract at the game root. Coordinates use the 1536 × 1024 board. PNGs use straight RGBA8. The manifest gives cell sizes, zero-based selection order, timing and pivots. Previews are reference images only.

```lua
local art = require("art.siege7.siege7")
art.legend("sorhwine", "card", x, y, clock, "hover", age)
art.legend("dunnmaw", "token", (leftPost + rightPost)/2 - 128, top, clock)
```

**Portraits.** Centre-crop to cover `portraitBox`. Draw portrait, frame, additive card shimmer, pulsing gem, then sigil. Use `gemAt` and `sigilAt` as local centres and the matching size fields. Select the sigil by `layout.heroes[id].sigil`. The helper draws this stack for card, rail and token. Add the name and stats in their boxes. Optional card states are `hover`, `pick`, `picked` and `unpick`. Use seconds since state entry for age and a continuous clock for shimmer and pulse. For a cut-scene, mask the square portrait to radius 105 at (128,128) and overlay the ring, gem and sigil.

**Two posts.** Reserve adjacent slots on one wall. Centre the whole wide piece on their midpoint and use the wide portrait. The 376 px card spans two 184 px cards and their 8 px gap. Rail and token widths are 192 and 256. Native local post centres are 92/284, 48/144 and 64/192 respectively. On a board with wider lane spacing keep the art centred between the actual posts. Use one shared health display. The keep sheet has four columns of 64 × 32 cells.

**Effects.** Use `setBlendMode("add","alphamultiply")` for both shimmers, bell_ring and unbending. Restore normal alpha afterwards. The keep glint also uses additive light. Expand the bell to three lane pitches or repeat across three centres. Repeat the swarm at those centres. Span two lanes with maul. Mirror Scrifa for left flight. Use the ally or enemy icon at index 0 or 1. Keep the lower third of each joining scene for the report.

**Loader.** `art.draw(id, age, x, y)` draws at the pivot. Supply a cell index for select mode. `art.cell(id, index)` returns a texture and quad, including on devices that need to split wide strips. The caller controls colour and blending for raw draws.

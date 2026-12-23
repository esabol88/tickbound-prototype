# E01: the campaign barracks, painted. Brief for ChatGPT

Route B: the playable campaign takes on painted rooms. You own all finished art and art direction. Claude Code prepares, implements, checks and captures.

## Keep
Campaign systems, the 32 px grid, the approved 04G figures, individual restoration projects, the painted siege screens. Erik approves all art.

## Gates
1. **Room geometry and scale** (now). The campaign floor plan and a 416 x 288 canvas are decided. Read `GEOMETRY.md` and recommend answers to what is still open: pixel density, projection, and tier bunks. No painting yet if you disagree with the proposal.
2. **One composed concept painting**, by you.
3. Only then, production assets.

## Canvas (proposal)
- 416 x 288 art px. 1 art px = 1 world px = 1 px of the 04G sheets. The game shows it at 2x.
- The room occupies y 64 to 287. y 0 to 95 is the north wall face.
- World mapping: `canvas = world - (320, 2464)`. Cell (tx,ty) starts at ((tx-10)*32, (ty-79)*32+64).
- Figures: 48 x 48 cells, feet anchored at (24,47), placed at (cell x + 16, cell y + 31). The captain stands about 44 px tall.
- Never scale one axis differently from the other. Never resample by a non-whole factor.

## Perspective (proposal)
Oblique top-down. Floor tiles stay square; verticals rise straight up at 1:1; no vanishing point; no side convergence. Object tops may be drawn at half depth. The footprint is the bottom of the object; height rises above it. The Blender bunk (`3_tiled_current/blender/`) is a silhouette target at 48 x 52, not a perspective or style reference: it was rendered with a 30 degree camera.

## Guides
`guides/01` to `10` are transparent 416 x 288 PNGs that stack exactly; `guides/preview/` shows each over the grid at 3x. `data/furnishing_manifest.json` has every item's cell, footprint, maximum envelope, anchor, sorting, dependency and reuse group. Envelopes are maxima, including anything that sticks out.

The manifest lists the room **as the game places things today**, including tier 2 and 3 pieces that sit in walkable cells. Gate 1 may move or drop them.

## The concept painting
- The barracks fully restored (tier 3, all seven projects, stove lit), evening.
- The guides' walls and east door, with the walkable floor left clear. Start with nine bunks on their cells. If that looks crowded, say so and propose a placement with fewer.
- May be delivered at 3x (1248 x 864) if every art pixel is a clean 3 x 3 block. It is a concept, not a production asset.
- Include no characters, or put 04G figures on a separate layer.
- Show how it will split under `LAYERS.md`: what is painted into the shell and what is its own piece.

## What must be independently restorable
See `data/restorable_features.csv`.

## Reuse
`data/scene_inventory.csv` sorts the 25 prototype scenes. It is preliminary: classed from file data and room shots, not inspected object by object. None is a direct drop-in at campaign scale.

## What is in the zip
`1_campaign_data/` room and restoration definitions · `2_painted_prototype/` the prototype barracks, all layers and placement · `3_tiled_current/` what the campaign draws now, the trial bunk and Blender blockouts · `4_figures_04G/` · `guides/` · `blockout/` · `captures/` four restoration states · `data/`

`placement.lua` is the prototype's placement file, converted from the original pack's JSON by the importer.

The trial bunk (48 x 52) is **not approved**.

# Environment proportion audit

Scale reference: the integrated 04G figures (branch `art/sprites-04g`). **1H** is one standing figure: 44 art px in the tile world, 132 canvas px in the painted fortress. On screen at 1280×720 that is 88 px in the tile world and 82 px in the painted fortress.

## Result

| world | PASS | BORDERLINE | FAIL | N/A | not verified |
|---|---|---|---|---|---|
| Painted fortress (title key n) | 207 | 35 | 4 | 29 | 10 |
| Tile world and campaign keep | 131 | 23 | 51 | 24 | 0 |

Counts are assets, not instances. N/A: flat thresholds, test-room pieces, empty brackets.

**Painted fortress: mostly convincing.** The faults are door openings (small sheds and the shuttered house clearly, keep and town arches marginally) and a set of oversized small props (helms, key rings, bottles, anvils).

**Tile world: the furniture is out of scale.** Most pieces were drawn one per 32 px cell, so doors, beds, bunks, shelves, stalls and trees are all shorter than a 44 px figure while skulls and books are large. Against the old figures (about 29 px) these cells were roughly head height; the 04G integration is what exposed them.

## Cause and choices for the tile world

- New art alone is not enough. A piece taller than one cell must be drawn anchored to its cell, upward, and sorted against figures: a renderer change (Claude Code).
- Footprints, collision and maps stay as they are. Where a proportional fix needs more width (stall, cart, tent), it is marked and would be a placement decision for Erik.
- Shrinking the figures back is not proposed: a non-integer reduction would resample approved art (decision D13).
- **Tile-world environment repainting is going ahead** (Erik chose tiled, 2026-12-23). Siege Mode (the Muster and the Three Bells board, `src/bells`): leave its painted art alone (backgrounds, walls, frames, interface). New portraits and character figures are fine. The older war board is going to be cut.

## Method and limits

- Painted: every object layer of all 25 scenes at top tier, photographed with two figures beside it; size = opaque bounds of the layer (one instance per family and scene). Judged by eye.
- Tiled: opaque bounds of the source cell, graded by target ranges per object type (in `assets.csv`, column problem), with a capture beside the object in the campaign keep where the object occurs there.
- Not covered: tiers 0 to 2 of each scene (same pieces, ruined), crypt and arena (hidden modes), menus and portraits. Restoration pieces never placed in the keep (bath house, mews, gatehouse, bell tower) are not graded.
- Painted entries marked NOT VERIFIED did not show in the capture.
- War board and close-ups: figures and wall art read correctly; the close-up parapet is low (about a quarter of a figure). Scenic, not graded per object.
- Seen in passing, not a proportion fault: the prologue road maps draw purple placeholder squares where tile art is missing.

## Recommended order (if and when art is commissioned)

1. Painted: shed and house doors (3 pieces), then arch openings with their facades.
2. Painted: the oversized small props.
3. Tile world, only if it stays: doors, beds and bunks, shelves, stalls, stands, trees and tents.

## Issues

Full data for every asset, including passes: [`assets.csv`](assets.csv). Overview sheets: [`sheets/`](sheets/).

### FAIL · painted (4)

| asset | source | now (art px → screen px) | ×H | recommend | correction | in a larger painting | picture |
|---|---|---|---|---|---|---|---|
| `painted/zone4_streets/pieces/cart_shed_all`<br>shed door is about three quarters of a figure | `art/painted/Scenes/zone4_streets/pieces/cart_shed_all.png` | 324x256 → 202x160 | 1.94 | door panel 1.25H (165 px); shed about 2.3H | artwork | no (separate layer) | [view](shots/painted__zone4_streets__pieces__cart_shed_all.jpg) |
| `painted/zone4_streets/pieces/shuttered_home_all`<br>two-storey house is only 2.5H and its door is under 0.8H | `art/painted/Scenes/zone4_streets/pieces/shuttered_home_all.png` | 488x332 → 305x208 | 2.52 | door 1.25H; two storeys at least 3.3H | artwork + placement | no (separate layer) | [view](shots/painted__zone4_streets__pieces__shuttered_home_all.jpg) |
| `painted/zone4_streets/pieces/woodshed_all`<br>shed door is about three quarters of a figure | `art/painted/Scenes/zone4_streets/pieces/woodshed_all.png` | 284x248 → 178x155 | 1.88 | door panel 1.25H (165 px); shed about 2.3H | artwork | no (separate layer) | [view](shots/painted__zone4_streets__pieces__woodshed_all.jpg) |
| `painted/zone5_drill/pieces/tower850_all`<br>tower door is about 0.6H | `art/painted/Scenes/zone5_drill/pieces/tower850_all.png` | 412x444 → 258x278 | 3.36 | door 1.25H (165 px) | artwork | no (separate layer) | [view](shots/painted__zone5_drill__pieces__tower850_all.jpg) |

### FAIL · tiled (51)

| asset | source | now (art px → screen px) | ×H | recommend | correction | in a larger painting | picture |
|---|---|---|---|---|---|---|---|
| `tiled/terrain/armour_stand`<br>man-sized stand: 32 px tall against a 44 px figure; wants 44-56 | `art/env32/Furnishings.png` | 20x32 → 40x64 | 0.73 | 24-32 wide x 48 | artwork + rendering | no | [view](shots/tiled__terrain__armour_stand.jpg) |
| `tiled/decor/banner`<br>hanging: 31 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 24x31 → 48x62 | 0.7 | 24x48 | artwork | no | [view](shots/tiled__decor__banner.jpg) |
| `tiled/decor/banner_torn`<br>hanging: 26 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 24x26 → 48x52 | 0.59 | 24x48 | artwork | no | [view](shots/tiled__decor__banner_torn.jpg) |
| `tiled/terrain/bed`<br>bed: 32 px tall against a 44 px figure; wants 48-70 | `art/env32/Furnishings.png` | 28x32 → 56x64 | 0.73 | length 52-58 px (two cells) | artwork | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__bed.jpg) |
| `tiled/terrain/bed_foot`<br>bed: 30 px tall against a 44 px figure; wants 48-70 | `art/env32/Furnishings.png` | 28x30 → 56x60 | 0.68 | length 52-58 px (two cells) | artwork | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__bed_foot.jpg) |
| `tiled/terrain/bookcase`<br>bookshelf: 32 px tall against a 44 px figure; wants 52-70 | `art/env32/Furnishings.png` | 29x32 → 58x64 | 0.73 | 32x58 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__bookcase.jpg) |
| `tiled/decor/books1`<br>small litter or wall item: 26 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 27x26 → 54x52 | 0.59 | about half the present size | artwork | no | [view](shots/tiled__decor__books1.jpg) |
| `tiled/terrain/bunk`<br>bunk bed: 32 px tall against a 44 px figure; wants 56-66 | `art/env32/Furnishings.png` | 30x32 → 60x64 | 0.73 | 32x60 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__bunk.jpg) |
| `tiled/terrain/cart`<br>cart: 26 px tall against a 44 px figure; wants 36-48 | `art/env32/Furnishings.png` | 32x26 → 64x52 | 0.59 | 56x40 | artwork + placement | no | [view](shots/tiled__terrain__cart.jpg) |
| `tiled/terrain/cold_hearth`<br>hearth: 32 px tall against a 44 px figure; wants 44-64 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 48x52 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__cold_hearth.jpg) |
| `tiled/terrain/cot`<br>bed: 26 px tall against a 44 px figure; wants 48-70 | `art/env32/Furnishings.png` | 32x26 → 64x52 | 0.59 | length 52-58 px (two cells) | artwork | no | [view](shots/tiled__terrain__cot.jpg) |
| `tiled/terrain/false_bookcase`<br>bookshelf: 32 px tall against a 44 px figure; wants 52-70 | `art/env32/Furnishings.png` | 29x32 → 58x64 | 0.73 | 32x58 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__false_bookcase.jpg) |
| `tiled/terrain/great_hearth`<br>hearth: 32 px tall against a 44 px figure; wants 44-64 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 48x52 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__great_hearth.png) (composite) |
| `tiled/terrain/great_hearth_e`<br>hearth: 32 px tall against a 44 px figure; wants 44-64 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 48x52 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__great_hearth_e.jpg) |
| `tiled/terrain/great_hearth_w`<br>hearth: 32 px tall against a 44 px figure; wants 44-64 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 48x52 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__great_hearth_w.jpg) |
| `tiled/decor/helm`<br>small litter or wall item: 27 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 24x27 → 48x54 | 0.61 | about half the present size | artwork | no | [view](shots/tiled__decor__helm.jpg) |
| `tiled/terrain/high_seat`<br>throne: 32 px tall against a 44 px figure; wants 44-60 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 32x52 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__high_seat.jpg) |
| `tiled/decor/maps`<br>small litter or wall item: 27 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 32x27 → 64x54 | 0.61 | about half the present size | artwork | no | [view](shots/tiled__decor__maps.jpg) |
| `tiled/terrain/market_stall`<br>market stall: 32 px tall against a 44 px figure; wants 68-84 | `art/env32/Furnishings.png` | 31x32 → 62x64 | 0.73 | 64x72 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__market_stall.jpg) |
| `tiled/terrain/pillar`<br>pillar: 32 px tall against a 44 px figure; wants 64-96 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 32x72 | artwork + rendering | no | [view](shots/tiled__terrain__pillar.jpg) |
| `tiled/terrain/practice_post`<br>man-sized stand: 32 px tall against a 44 px figure; wants 44-56 | `art/env32/Furnishings.png` | 27x32 → 54x64 | 0.73 | 24-32 wide x 48 | artwork + rendering | no | [view](shots/tiled__terrain__practice_post.jpg) |
| `tiled/decor/skull2`<br>small litter or wall item: 25 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 22x25 → 44x50 | 0.57 | about half the present size | artwork | no | [view](shots/tiled__decor__skull2.jpg) |
| `tiled/terrain/statue`<br>man-sized stand: 32 px tall against a 44 px figure; wants 44-56 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 24-32 wide x 48 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__statue.jpg) |
| `tiled/decor/sword`<br>small litter or wall item: 28 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 28x28 → 56x56 | 0.64 | about half the present size | artwork | no | [view](shots/tiled__decor__sword.jpg) |
| `tiled/terrain/weapon_rack`<br>weapon rack: 31 px tall against a 44 px figure; wants 44-56 | `art/env32/Furnishings.png` | 29x31 → 58x62 | 0.7 | 32x48 | artwork + rendering | no | [view](shots/tiled__terrain__weapon_rack.jpg) |
| `tiled/terrain/door_locked`<br>doorway: 32 px tall against a 44 px figure; wants 54-66 | `art/env32/World.png` | 32x32 → 64x64 | 0.73 | 32x56 or taller, drawn up over the wall above | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__door_locked.png) (composite) |
| `tiled/terrain/forge_fire`<br>hearth: 32 px tall against a 44 px figure; wants 44-64 | `art/env32/World.png` | 31x32 → 62x64 | 0.73 | 48x52 | artwork + rendering | no | [view](shots/tiled__terrain__forge_fire.jpg) |
| `tiled/terrain/gate`<br>doorway: 32 px tall against a 44 px figure; wants 54-66 | `art/env32/World.png` | 32x32 → 64x64 | 0.73 | 32x56 or taller, drawn up over the wall above | artwork + rendering | no | [view](shots/tiled__terrain__gate.jpg) |
| `tiled/terrain/oven`<br>hearth: 32 px tall against a 44 px figure; wants 44-64 | `art/env32/World.png` | 31x32 → 62x64 | 0.73 | 48x52 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__oven.jpg) |
| `tiled/terrain/pine`<br>tree: 32 px tall against a 44 px figure; wants 72-110 | `art/env32/World.png` | 27x32 → 54x64 | 0.73 | 48x80 | artwork + rendering | no | [view](shots/tiled__terrain__pine.jpg) |
| `tiled/terrain/sealed_door`<br>doorway: 32 px tall against a 44 px figure; wants 54-66 | `art/env32/World.png` | 30x32 → 60x64 | 0.73 | 32x56 or taller, drawn up over the wall above | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__sealed_door.jpg) |
| `tiled/terrain/tent`<br>tent: 30 px tall against a 44 px figure; wants 56-72 | `art/env32/World.png` | 32x30 → 64x60 | 0.68 | 64x60 | artwork + rendering | no | [view](shots/tiled__terrain__tent.jpg) |
| `tiled/terrain/door_closed`<br>doorway: 32 px tall against a 44 px figure; wants 54-66 | `art/tiles32/keep32.png` | 32x32 → 64x64 | 0.73 | 32x56 or taller, drawn up over the wall above | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__door_closed.jpg) |
| `tiled/hall/15-window`<br>window: 27 px tall against a 44 px figure; wants 36-52 | `art/keep8/halls/cellar/t3.png` | 22x27 → 44x54 | 0.61 | 24x40 on a taller wall | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__15-window.jpg) |
| `tiled/hall/16-window`<br>window: 27 px tall against a 44 px figure; wants 36-52 | `art/keep8/halls/cellar/t3.png` | 22x27 → 44x54 | 0.61 | 24x40 on a taller wall | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__16-window.jpg) |
| `tiled/hall/23-barrels`<br>three barrels in one cell, each about a third of a figure | `art/keep8/halls/battlements/t3.png` | 31x28 → 62x56 | 0.64 | barrel 20x30 each | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__23-barrels.jpg) |
| `tiled/hall/24-barrels`<br>three barrels in one cell, each about a third of a figure | `art/keep8/halls/battlements/t3.png` | 31x28 → 62x56 | 0.64 | barrel 20x30 each | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__24-barrels.jpg) |
| `tiled/hall/26-barrels`<br>three barrels in one cell, each about a third of a figure | `art/keep8/halls/kitchen/t3.png` | 31x28 → 62x56 | 0.64 | barrel 20x30 each | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__26-barrels.jpg) |
| `tiled/hall/27-bunk`<br>bunk bed: 29 px tall against a 44 px figure; wants 56-66 | `art/keep8/halls/barracks/t3.png` | 32x29 → 64x58 | 0.66 | 32x60 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__27-bunk.jpg) |
| `tiled/hall/31-armour_stand`<br>man-sized stand: 30 px tall against a 44 px figure; wants 44-56 | `art/keep8/halls/chapel/t3.png` | 17x30 → 34x60 | 0.68 | 24-32 wide x 48 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__31-armour_stand.jpg) |
| `tiled/hall/32-armour_stand`<br>man-sized stand: 30 px tall against a 44 px figure; wants 44-56 | `art/keep8/halls/hall/t3.png` | 17x30 → 34x60 | 0.68 | 24-32 wide x 48 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__32-armour_stand.jpg) |
| `tiled/hall/33-armour_stand`<br>man-sized stand: 30 px tall against a 44 px figure; wants 44-56 | `art/keep8/halls/hall/t3.png` | 17x30 → 34x60 | 0.68 | 24-32 wide x 48 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__33-armour_stand.jpg) |
| `tiled/hall/35-practice_dummy`<br>man-sized stand: 30 px tall against a 44 px figure; wants 44-56 | `art/keep8/halls/drill/t3.png` | 18x30 → 36x60 | 0.68 | 24-32 wide x 48 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__35-practice_dummy.jpg) |
| `tiled/hall/36-practice_dummy`<br>man-sized stand: 30 px tall against a 44 px figure; wants 44-56 | `art/keep8/halls/drill/t3.png` | 18x30 → 36x60 | 0.68 | 24-32 wide x 48 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__36-practice_dummy.jpg) |
| `tiled/hall/37-throne_chair`<br>throne: 30 px tall against a 44 px figure; wants 44-60 | `art/keep8/halls/hall/t3.png` | 20x30 → 40x60 | 0.68 | 32x52 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__37-throne_chair.jpg) |
| `tiled/hall/38-bookshelf`<br>bookshelf: 30 px tall against a 44 px figure; wants 52-70 | `art/keep8/halls/library/t3.png` | 25x30 → 50x60 | 0.68 | 32x58 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__38-bookshelf.jpg) |
| `tiled/hall/39-weapon_rack`<br>weapon rack: 31 px tall against a 44 px figure; wants 44-56 | `art/keep8/halls/barracks/t3.png` | 29x31 → 58x62 | 0.7 | 32x48 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__39-weapon_rack.jpg) |
| `tiled/hall/40-bed`<br>bed: 31 px tall against a 44 px figure; wants 48-70 | `art/keep8/halls/infirmary/t3.png` | 30x31 → 60x62 | 0.7 | length 52-58 px (two cells) | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__40-bed.jpg) |
| `tiled/hall/59-market_stall`<br>market stall: 51 px tall against a 44 px figure; wants 68-84 | `art/keep8/halls/square/t3.png` | 59x51 → 118x102 | 1.16 | 64x72 | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__59-market_stall.jpg) |
| `tiled/restoration/kind_dummy`<br>man-sized stand: 29 px tall against a 44 px figure; wants 44-56 | `art/keep5/furniture/kind_dummy.png` | 18x29 → 36x58 | 0.66 | 24-32 wide x 48 | artwork + rendering | no | [view](shots/tiled__restoration__kind_dummy.jpg) |
| `tiled/restoration/kind_bunk`<br>bunk bed: 29 px tall against a 44 px figure; wants 56-66 | `art/keep5/furniture/kind_bunk.png` | 32x29 → 64x58 | 0.66 | 32x60 | artwork + rendering | no | [view](shots/tiled__restoration__kind_bunk.jpg) |

### BORDERLINE · painted (35)

| asset | source | now (art px → screen px) | ×H | recommend | correction | in a larger painting | picture |
|---|---|---|---|---|---|---|---|
| `painted/keep_entrance/doors/link_5_open`<br>clear opening is about the height of a figure | `art/painted/Scenes/keep_entrance/doors/link_5_open.png` | 256x216 → 160x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__keep_entrance__doors__link_5_open.jpg) |
| `painted/keep_hall/pieces/brazier124_3`<br>standing brazier overtops a figure | `art/painted/Scenes/keep_hall/pieces/brazier124_3.png` | 112x164 → 70x102 | 1.24 | height 0.9H (119 px) | artwork | no (separate layer) | [view](shots/painted__keep_hall__pieces__brazier124_3.jpg) |
| `painted/keep_hall/doors/link_2_open`<br>clear opening is about the height of a figure | `art/painted/Scenes/keep_hall/doors/link_2_open.png` | 192x216 → 120x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__keep_hall__doors__link_2_open.jpg) |
| `painted/keep_hall/doors/link_3_open`<br>clear opening is about the height of a figure | `art/painted/Scenes/keep_hall/doors/link_3_open.png` | 192x216 → 120x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__keep_hall__doors__link_3_open.jpg) |
| `painted/keep_kitchen/pieces/barrel70_all`<br>single barrels read small | `art/painted/Scenes/keep_kitchen/pieces/barrel70_all.png` | 112x136 → 70x85 | 1.03 | each barrel 0.65H (86 px) | artwork | no (separate layer) | [view](shots/painted__keep_kitchen__pieces__barrel70_all.jpg) |
| `painted/keep_kitchen/pieces/crockery_23`<br>potion bottles are head sized | `art/painted/Scenes/keep_kitchen/pieces/crockery_23.png` | 108x92 → 68x58 | 0.7 | bottle height 0.4H (53 px) | artwork | no (separate layer) | [view](shots/painted__keep_kitchen__pieces__crockery_23.jpg) |
| `painted/keep_kitchen/pieces/pallet_all`<br>pallet is shorter than the person who sleeps on it | `art/painted/Scenes/keep_kitchen/pieces/pallet_all.png` | 164x140 → 102x88 | 1.06 | length 1.2H (158 px) | artwork | no (separate layer) | [view](shots/painted__keep_kitchen__pieces__pallet_all.jpg) |
| `painted/keep_quarters/pieces/bed_3`<br>four-poster canopy is head height, not above it | `art/painted/Scenes/keep_quarters/pieces/bed_3.png` | 196x228 → 122x142 | 1.73 | height 2.1H (277 px) | artwork | no (separate layer) | [view](shots/painted__keep_quarters__pieces__bed_3.jpg) |
| `painted/town_barracks/pieces/bunks0_all`<br>upper bunk sits low for a sleeper to get under | `art/painted/Scenes/town_barracks/pieces/bunks0_all.png` | 244x180 → 152x112 | 1.36 | height 1.6H (211 px) | artwork | no (separate layer) | [view](shots/painted__town_barracks__pieces__bunks0_all.jpg) |
| `painted/town_barracks/pieces/helm_all`<br>helm is as big as a torso | `art/painted/Scenes/town_barracks/pieces/helm_all.png` | 96x80 → 60x50 | 0.61 | height 0.4H (53 px) | artwork | no (separate layer) | [view](shots/painted__town_barracks__pieces__helm_all.jpg) |
| `painted/town_forge/pieces/anvil_3`<br>anvil face is at chest height | `art/painted/Scenes/town_forge/pieces/anvil_3.png` | 172x152 → 108x95 | 1.15 | block + anvil 0.75H (99 px) | artwork | no (separate layer) | [view](shots/painted__town_forge__pieces__anvil_3.jpg) |
| `painted/town_forge/pieces/anvil_east_3`<br>anvil face is at chest height | `art/painted/Scenes/town_forge/pieces/anvil_east_3.png` | 172x164 → 108x102 | 1.24 | block + anvil 0.75H (99 px) | artwork | no (separate layer) | [view](shots/painted__town_forge__pieces__anvil_east_3.jpg) |
| `painted/town_forge/pieces/grindstone_all`<br>grindstone frame overtops a figure | `art/painted/Scenes/town_forge/pieces/grindstone_all.png` | 220x184 → 138x115 | 1.39 | height 1.0H (132 px) | artwork | no (separate layer) | [view](shots/painted__town_forge__pieces__grindstone_all.jpg) |
| `painted/town_forge/pieces/helm_3`<br>helm is as big as a torso | `art/painted/Scenes/town_forge/pieces/helm_3.png` | 124x108 → 78x68 | 0.82 | height 0.4H (53 px) | artwork | no (separate layer) | [view](shots/painted__town_forge__pieces__helm_3.jpg) |
| `painted/town_forge/pieces/pallet_all`<br>pallet is shorter than the person who sleeps on it | `art/painted/Scenes/town_forge/pieces/pallet_all.png` | 180x136 → 112x85 | 1.03 | length 1.2H (158 px) | artwork | no (separate layer) | [view](shots/painted__town_forge__pieces__pallet_all.jpg) |
| `painted/town_infirmary/pieces/pallet_all`<br>pallet is shorter than the person who sleeps on it | `art/painted/Scenes/town_infirmary/pieces/pallet_all.png` | 172x128 → 108x80 | 0.97 | length 1.2H (158 px) | artwork | no (separate layer) | [view](shots/painted__town_infirmary__pieces__pallet_all.jpg) |
| `painted/town_infirmary/pieces/vials_3`<br>potion bottles are head sized | `art/painted/Scenes/town_infirmary/pieces/vials_3.png` | 100x108 → 62x68 | 0.82 | bottle height 0.4H (53 px) | artwork | no (separate layer) | [view](shots/painted__town_infirmary__pieces__vials_3.jpg) |
| `painted/town_joinery/pieces/saw_all`<br>saw horses are chest to head high | `art/painted/Scenes/town_joinery/pieces/saw_all.png` | 348x152 → 218x95 | 1.15 | height 0.6H (79 px) | artwork | no (separate layer) | [view](shots/painted__town_joinery__pieces__saw_all.jpg) |
| `painted/town_square/doors/link_12_open`<br>clear opening barely clears a head | `art/painted/Scenes/town_square/doors/link_12_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork (with the facade it sits on) | no (separate layer) | [view](shots/painted__town_square__doors__link_12_open.jpg) |
| `painted/town_square/doors/link_13_open`<br>clear opening barely clears a head | `art/painted/Scenes/town_square/doors/link_13_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork (with the facade it sits on) | no (separate layer) | [view](shots/painted__town_square__doors__link_13_open.jpg) |
| `painted/town_square/doors/link_14_open`<br>clear opening barely clears a head | `art/painted/Scenes/town_square/doors/link_14_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork (with the facade it sits on) | no (separate layer) | [view](shots/painted__town_square__doors__link_14_open.jpg) |
| `painted/town_square/doors/link_15_open`<br>clear opening barely clears a head | `art/painted/Scenes/town_square/doors/link_15_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork (with the facade it sits on) | no (separate layer) | [view](shots/painted__town_square__doors__link_15_open.jpg) |
| `painted/town_square/doors/link_16_open`<br>clear opening barely clears a head | `art/painted/Scenes/town_square/doors/link_16_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork (with the facade it sits on) | no (separate layer) | [view](shots/painted__town_square__doors__link_16_open.jpg) |
| `painted/town_square/pieces/pony_3`<br>pony reads as a foal | `art/painted/Scenes/town_square/pieces/pony_3.png` | 188x164 → 118x102 | 1.24 | height 1.4H (185 px) | artwork | no (separate layer) | [view](shots/painted__town_square__pieces__pony_3.jpg) |
| `painted/zone1_garrison/fronts/beacon_3`<br>door leaf barely clears a head | `art/painted/Scenes/zone1_garrison/fronts/beacon_3.png` | 448x512 → 280x320 | 3.88 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__zone1_garrison__fronts__beacon_3.jpg) |
| `painted/zone1_garrison/doors/link_25_open`<br>door leaf barely clears a head | `art/painted/Scenes/zone1_garrison/doors/link_25_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__zone1_garrison__doors__link_25_open.jpg) |
| `painted/zone1_garrison/doors/link_26_open`<br>door leaf barely clears a head | `art/painted/Scenes/zone1_garrison/doors/link_26_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__zone1_garrison__doors__link_26_open.jpg) |
| `painted/zone1_garrison/fronts/gatehouse_3`<br>door leaf barely clears a head | `art/painted/Scenes/zone1_garrison/fronts/gatehouse_3.png` | 420x452 → 262x282 | 3.42 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__zone1_garrison__fronts__gatehouse_3.jpg) |
| `painted/zone1_gatehouse/pieces/gaol_keys_3`<br>key ring is as big as a torso | `art/painted/Scenes/zone1_gatehouse/pieces/gaol_keys_3.png` | 88x108 → 55x68 | 0.82 | height 0.35H (46 px) | artwork | no (separate layer) | [view](shots/painted__zone1_gatehouse__pieces__gaol_keys_3.jpg) |
| `painted/zone4_streets/doors/link_23_open`<br>door leaf barely clears a head | `art/painted/Scenes/zone4_streets/doors/link_23_open.png` | 160x216 → 100x135 | 1.64 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__zone4_streets__doors__link_23_open.jpg) |
| `painted/zone4_streets/pieces/tower_all`<br>door leaf barely clears a head | `art/painted/Scenes/zone4_streets/pieces/tower_all.png` | 360x488 → 225x305 | 3.7 | clear opening 1.25H (about 165 px) | artwork | no (separate layer) | [view](shots/painted__zone4_streets__pieces__tower_all.jpg) |
| `painted/zone4_tower/pieces/basket_all`<br>fire basket reaches head height | `art/painted/Scenes/zone4_tower/pieces/basket_all.png` | 108x156 → 68x98 | 1.18 | height 0.9H (119 px) | artwork | no (separate layer) | [view](shots/painted__zone4_tower__pieces__basket_all.jpg) |
| `painted/zone5_drill/pieces/weapons_3`<br>racked weapons are toy sized | `art/painted/Scenes/zone5_drill/pieces/weapons_3.png` | 416x260 → 260x162 | 1.97 | weapons 1.0H (132 px) | artwork | no (separate layer) | [view](shots/painted__zone5_drill__pieces__weapons_3.jpg) |
| `painted/zone3_burned/base`<br>doorways and windows of the burned houses are under a figure in height | `art/painted/Scenes/zone3_burned/base_sound.png` | painted area |  | doorways 1.25H (165 px) | artwork | yes | [view](shots/painted__zone3_burned__base.jpg) |
| `painted/zone1_garrison/base`<br>door and tower openings painted into the wall are under a figure in height | `art/painted/Scenes/zone1_garrison/base_sound.png` | painted area |  | openings 1.25H (165 px) | artwork | yes | [view](shots/painted__zone1_garrison__base.jpg) |

### BORDERLINE · tiled (23)

| asset | source | now (art px → screen px) | ×H | recommend | correction | in a larger painting | picture |
|---|---|---|---|---|---|---|---|
| `tiled/terrain/barrels`<br>barrels: 32 px tall against a 44 px figure; wants 36-48 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | barrel 20x30 each | artwork | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__barrels.jpg) |
| `tiled/decor/books2`<br>small litter or wall item: 19 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 19x19 → 38x38 | 0.43 | about half the present size | artwork | no | [view](shots/tiled__decor__books2.jpg) |
| `tiled/terrain/memorial`<br>memorial or shrine: 32 px tall against a 44 px figure; wants 40-56 | `art/env32/Furnishings.png` | 29x32 → 58x64 | 0.73 | 32x48 | artwork + rendering | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__memorial.jpg) |
| `tiled/decor/skull1`<br>small litter or wall item: 21 px tall against a 44 px figure; wants 8-18 | `art/env32/Furnishings.png` | 18x21 → 36x42 | 0.48 | about half the present size | artwork | no | [view](shots/tiled__decor__skull1.jpg) |
| `tiled/decor/tapestry_l`<br>hanging: 32 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 24x48 | artwork | no | [view](shots/tiled__decor__tapestry_l.jpg) |
| `tiled/decor/tapestry_l_torn`<br>hanging: 28 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 32x28 → 64x56 | 0.64 | 24x48 | artwork | no | [view](shots/tiled__decor__tapestry_l_torn.png) (composite) |
| `tiled/decor/tapestry_m`<br>hanging: 32 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 24x48 | artwork | no | [view](shots/tiled__decor__tapestry_m.jpg) |
| `tiled/decor/tapestry_m_torn`<br>hanging: 28 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 32x28 → 64x56 | 0.64 | 24x48 | artwork | no | [view](shots/tiled__decor__tapestry_m_torn.png) (composite) |
| `tiled/decor/tapestry_r`<br>hanging: 32 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 32x32 → 64x64 | 0.73 | 24x48 | artwork | no | [view](shots/tiled__decor__tapestry_r.jpg) |
| `tiled/decor/tapestry_r_torn`<br>hanging: 28 px tall against a 44 px figure; wants 40-66 | `art/env32/Furnishings.png` | 32x28 → 64x56 | 0.64 | 24x48 | artwork | no | [view](shots/tiled__decor__tapestry_r_torn.jpg) |
| `tiled/terrain/well`<br>well: 32 px tall against a 44 px figure; wants 36-48 | `art/env32/Furnishings.png` | 30x32 → 60x64 | 0.73 | 40x40 | artwork | also painted into art/keep5/rooms/*/base.png | [view](shots/tiled__terrain__well.jpg) |
| `tiled/decor/window`<br>window: 32 px tall against a 44 px figure; wants 36-52 | `art/env32/Furnishings.png` | 25x32 → 50x64 | 0.73 | 24x40 on a taller wall | artwork + rendering | no | [view](shots/tiled__decor__window.jpg) |
| `tiled/terrain/shrine`<br>memorial or shrine: 32 px tall against a 44 px figure; wants 40-56 | `art/env32/World.png` | 26x32 → 52x64 | 0.73 | 32x48 | artwork + rendering | no | [view](shots/tiled__terrain__shrine.png) (composite) |
| `tiled/terrain/stash_pitch`<br>barrels: 32 px tall against a 44 px figure; wants 36-48 | `art/env32/World.png` | 32x32 → 64x64 | 0.73 | barrel 20x30 each | artwork | no | [view](shots/tiled__terrain__stash_pitch.png) (composite) |
| `tiled/hall/28-chest_and_barrels`<br>barrels beside the chest are about a third of a figure | `art/keep8/halls/cellar/t3.png` | 59x29 → 118x58 | 0.66 | barrel 20x30, chest 28x22 | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__28-chest_and_barrels.jpg) |
| `tiled/hall/29-chest_and_barrels`<br>barrels beside the chest are about a third of a figure | `art/keep8/halls/cellar/t3.png` | 59x29 → 118x58 | 0.66 | barrel 20x30, chest 28x22 | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__29-chest_and_barrels.jpg) |
| `tiled/hall/54-chest_and_barrels`<br>barrels beside the chest are about a third of a figure | `art/keep8/halls/cellar/t3.png` | 59x32 → 118x64 | 0.73 | barrel 20x30, chest 28x22 | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__54-chest_and_barrels.jpg) |
| `tiled/hall/55-chest_and_barrels`<br>barrels beside the chest are about a third of a figure | `art/keep8/halls/cellar/t3.png` | 59x32 → 118x64 | 0.73 | barrel 20x30, chest 28x22 | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__55-chest_and_barrels.jpg) |
| `tiled/hall/56-chest_and_barrels`<br>barrels beside the chest are about a third of a figure | `art/keep8/halls/cellar/t3.png` | 59x32 → 118x64 | 0.73 | barrel 20x30, chest 28x22 | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__56-chest_and_barrels.jpg) |
| `tiled/hall/57-bed`<br>bed: 46 px tall against a 44 px figure; wants 48-70 | `art/keep8/halls/infirmary/t3.png` | 30x46 → 60x92 | 1.05 | length 52-58 px (two cells) | artwork | yes (one picture per hall and tier) | [view](shots/tiled__hall__57-bed.jpg) |
| `tiled/hall/60-chapel_window_and_lectern`<br>window: 63 px tall against a 44 px figure; wants 36-52 | `art/keep8/halls/chapel/t3.png` | 32x63 → 64x126 | 1.43 | 24x40 on a taller wall | artwork + rendering | yes (one picture per hall and tier) | [view](shots/tiled__hall__60-chapel_window_and_lectern.jpg) |
| `tiled/restoration/kind_painting`<br>small litter or wall item: 20 px tall against a 44 px figure; wants 8-18 | `art/keep5/furniture/kind_painting.png` | 27x20 → 54x40 | 0.45 | about half the present size | artwork | no | [view](shots/tiled__restoration__kind_painting.jpg) |
| `tiled/architecture/wall_face`<br>walls are lower than the people in front of them; a top-down convention, but it now reads as a kerb | `art/env32/Walls.png` | 32x32 → 64x64 | 0.73 | 2-cell (64 px) faces on north walls | artwork + rendering | yes (room paintings) | [view](shots/tiled__architecture__wall_face.jpg) |

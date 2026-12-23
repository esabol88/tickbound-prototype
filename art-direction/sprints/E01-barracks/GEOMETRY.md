# Campaign and prototype geometry differ. Decided: the campaign floor plan.

| | campaign barracks | painted prototype |
|---|---|---|
| Room | 13 x 7 tiles (416 x 224 px); floor 11 x 5 tiles (352 x 160) | 2048 x 821 canvas = 512 x 205 art px; floor about 410 x 130 art px |
| Floor shape (width : depth) | 2.2 : 1 | 3.2 : 1 |
| Back wall | 32 px: shorter than the 44 px captain | about 75 art px: about 2.5 of its figures |
| Built for figures of | 44 px (04G) | about 29 px |
| Way in | one door, **east** wall (22,82) | one exit, **south** centre |
| Beds | 9 blocking cells: rows y=81 and y=84, plus one centre | 4 bunk stacks, 7 at tier 3 |
| Stove | north wall, left of centre (15,79) | north wall, centre |
| Windows | one (17,79) | two |
| Restoration | 3 hall tiers **and** 7 individual projects | 3 structure paintings by tier, plus decoration sets |
| Hiding place | outside the room (10,82) | inside |

## What follows
- Prototype paintings cannot be placed in the campaign room: the shape differs, and they would need non-uniform stretching. At 1:1 their objects are about two-thirds of the right size for the 04G captain.
- **Option A (proposed): keep the campaign floor plan**, and take the prototype's look (timber, windows, light). Collision, saves and door links are unchanged.
- **Option B: change the campaign map** towards the prototype (south door, wider room). It changes collision, neighbouring streets and saved positions.

## Problems in the current campaign room
1. Bunks are drawn from three sources: the map's 9 bunk cells, `art/keep5` base painting, and the `art/keep8` tier 2 and 3 layers.
2. The tier layers are offset from the map's bunk cells and put furniture in walkable cells, so figures walk through it.
3. A tier layer is one picture: its items cannot be restored or sorted one by one.

## Gate 1
Decided by Erik, 2026-12-23:
1. **Campaign floor plan:** its walls, east door and 32 px grid stay. Take the prototype's look, not its layout.
2. **64 px of extra back wall** (canvas 416 x 288).
3. **Bunk placement stays open** until the concept painting shows how crowded nine bunks look. Fewer bunks would change a few blocking cells, not the walls or door.

Still open, for ChatGPT to recommend and Erik to approve:
- 1 art px = 1 world px, shown 2x on screen.
- The projection in `BRIEF.md`.
- Whether tiers 2 and 3 still add bunks.

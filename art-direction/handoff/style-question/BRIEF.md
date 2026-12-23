# For the art director: should SCYLD look painted?

Erik, 2026-12-23: "the assets in painted style look SO MUCH BETTER than tile style."

This reopens the same day's decision to keep the fortress tiled. Tiled furniture repainting is paused until this is settled. **Do not draw anything yet: give a recommendation.**

## Look

`barracks.jpg`, `library.jpg`, `great-hall.jpg`: tiled above, painted below. The rooms share a purpose, not a floor plan. The pictures are screenshots at different zooms.

## Fixed

- The 04G figures stay.
- Siege Mode (Muster and Three Bells board) keeps its painted art.
- Erik approves all art.

## What the game has today

- **Tiled campaign:** the playable game, with sieges, saves, market, residents and a restoration ledger. Rooms are built on a 32 px grid, so layout changes are cheap. Some rooms already use painted backgrounds (`art/keep5`).
- **Painted mode:** a prototype. Each room is painted art with walk areas and four restoration tiers. No playable siege, no progress save, and the campaign systems are not connected. About 69 MB of art.

## Routes

| | What happens | Main cost |
|---|---|---|
| A. Painted becomes the game | Move campaign systems into painted mode | Large code job; every new room or state needs painting |
| B. Painted rooms inside the campaign | Keep campaign rules; draw each room as a painted scene | A painted scene per room and tier, matched to the campaign floor plan or the plan changed to match |
| C. Tiled, repainted | Redraw furniture in the painted manner, one object at a time | Cheapest; rooms may still look assembled rather than composed |

## Questions

1. What makes the painted rooms look better: composition, lighting, object depth, palette, scale, or something else? Rank them.
2. Which of those can tile objects achieve, and which need a whole painted room?
3. Which route do you recommend?
4. Name **one** room for a trial, and list exactly what you would need from Claude Code to paint it (floor plan, sizes, walk areas, layers).

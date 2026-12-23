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

## Required: a system for painting rooms

Erik: "We need a SYSTEM for painting rooms, one that eliminates as much rework as possible." **This is the main deliverable.**

The problem: each room needs its restoration states, and the art must match where the captain can walk. Painting a finished picture per room per state means repainting whenever anything moves.

Constraints:
- The campaign restores **individual items**, not only whole-room tiers. Each must be able to appear on its own.
- Walk areas, doors and interaction points come from game data. Art must fit them.
- The campaign barracks is 11 x 5 tiles (32 px each). The prototype's rooms are 2048 x 821 canvases. Claude Code will fix canvas size and pixel scale before anything is painted.

The painted prototype already splits a room into layers: three base paintings (ruin, sound, rebuilt), separate pieces, decorations, foreground, lights, and a data file for placement and walk areas. Start from that, and say what to keep or drop.

Claude Code's starting proposal, to be criticised and improved:

1. **Floor plan first.** Claude Code generates a guide image per room from game data: walls, doors, walk area, object slots, sizes. Painting happens over it.
2. **Shared kit.** Walls, floors, windows, doors, hearths and fire are painted once per material and reused.
3. **One shell per room.** Restoration and damage are transparent layers over it, never a repainted room.
4. **Objects painted once,** at one viewing angle and light direction, then reused between rooms.
5. **Light kept separate** from the shell and objects, so turning an item on or off never needs a repaint.
6. **Approval gates:** grey blockout, then shell, then objects, then states. Erik approves each before the next starts.
7. **Moving an object is a data edit,** not new art.
8. **Claude Code checks each delivery** (size, anchors, transparency, fit to the walk area) before Erik sees it in game.

The risk to solve: hand-composed light is part of why painted rooms look good, and splitting everything into reusable layers may lose it.

Deliver:
- the system, step by step, with who does what at each step;
- the layer list and file naming for one room;
- what is shared and what is per room;
- what causes rework under your system, and what each kind costs;
- how much of the existing painted art (25 scenes) can be reused.

## Questions

1. What makes the painted rooms look better: composition, lighting, object depth, palette, scale, or something else? Rank them.
2. Which of those can tile objects achieve, and which need a whole painted room?
3. Which route do you recommend?
4. Name **one** room to prove the system on, and list exactly what you need from Claude Code to start.

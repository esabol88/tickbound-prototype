# Proposed compositing order (bottom to top)

| # | layer | contents | changes with |
|---|---|---|---|
| 1 | shell | floor, walls, permanent openings, **permanent architectural light** painted in (corner shade, reveals) | ruined or repaired only |
| 2 | floor overlays | rugs, runner, damage, debris | projects, tier |
| 3 | wall pieces | stove, window glazing, curtains, flags, displays, lanterns, memorial hooks | projects, tier, fallen |
| 4 | contact shadows | one per object, delivered with it, drawn before any figure | follows its object |
| 5 | sorted | objects and figures, by the y of the line they stand on | every frame |
| 6 | foreground | side wall inner edges, door and frame, anything that must cover a figure | door state |
| 7 | night grade | one multiply tint | time of day |
| 8 | dynamic light | additive pools and window beams, one per source, only while the source exists; flicker | time, restoration |
| 9 | effects | fire, dust, snow | |

## Rules
- Paint no glow, beam or cast light from anything restorable into layer 1. It goes in layer 8.
- A contact shadow belongs to its object, never to the shell.
- Every restorable item is its own transparent file. No "tier" paintings.
- Sorted objects anchor at the bottom centre of their footprint.

## Engine status
The game does 1, 2, 3 and 5 partly today (`src/render.lua`, trial `src/tall.lua` for tall pieces). Per-item layers, separate shadows and per-source light are not built. Nothing is built until gate 1 passes.

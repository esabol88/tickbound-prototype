# Beorn: painted portrait with eyepatch

**Status:** ready. **Approval:** creative approval is Erik's; a delivered file is not approved by delivery.

## Identity

- Man, 30s-40s, broad; full dark beard; brown hooded cloak with brooch; great axe.
- CANONICAL (Erik, 2026-12-22): the eyepatch covers Beorn's anatomical LEFT eye, which is on the viewer's right when he faces the viewer. art/bells/71.png shows it correctly.
- Every view must keep that side: visible from the front and in a profile showing his left; no patch over an eye in a profile showing his right or from behind. Never mirror a frame to make another direction.

## Source files (originals stay unchanged)

- `A0192` art/keep5/people/axe/portrait.png
- `A0013` art/bells/71.png
- `A0193` art/keep5/people/axe/sheet.png

## Output

| deliverable | exact spec | deliver to | intended production path |
|---|---|---|---|
| painted portrait | PNG, 1254x1254, RGBA, transparent background, bust in three-quarter view, soft painted finish with visible grain and warm rim light (match the reference paintings). No text, frame or ground shadow. | `art-direction/incoming/beorn/painted.png` | `art/portraits/Beorn.png` |
| compact portrait with the patch | PNG, 512x512, opaque, flat dark teal ground exactly as in the reference, hard-edged pixel-cluster finish. Copy the approved painting's face, hair, clothing and facing; do not invent details. | `art-direction/incoming/beorn/compact.png` | `art/keep5/people/axe/portrait.png replacement` |
| walk sheet with the patch | Same size and layout as the source sheet (128x128, 32 px cells, pure #00FF00 ground, column 3 kneel). Change only the face. Feet on row 30. | `art-direction/incoming/beorn/sheet.png` | `art/keep5/people/axe/sheet.png replacement; walk.png and jog.png to follow once this is accepted` |

## In-game example

Runtime capture. The muster: his card is locked here (second row, fourth). His portrait itself was not captured in play.

![where it appears](examples/04-beorn.jpg)

Also replaces the war board's long-haired noble (roster 08).

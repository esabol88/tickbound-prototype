# Garmund: dark beard in the keep portrait and keep sprite

**Status:** ready. **Approval:** creative approval is Erik's; a delivered file is not approved by delivery.

## Identity

- Keep the dark beard of the painting. Nothing else changes.

## Source files (originals stay unchanged)

- `A4875` art/siege/heroes/Garmund.png
- `A0207` art/keep5/people/garm/portrait.png
- `A0208` art/keep5/people/garm/sheet.png

## Output

| deliverable | exact spec | deliver to | intended production path |
|---|---|---|---|
| compact portrait | PNG, 512x512, opaque, flat dark teal ground exactly as in the reference, hard-edged pixel-cluster finish. Copy the approved painting's face, hair, clothing and facing; do not invent details. | `art-direction/incoming/garmund/compact.png` | `art/keep5/people/garm/portrait.png replacement` |
| walk sheet | 128x128, 32 px cells, pure #00FF00 ground, identical poses; only the beard colour changes. Feet on row 30. | `art-direction/incoming/garmund/sheet.png` | `art/keep5/people/garm/sheet.png replacement` |

## In-game example

Runtime capture. The muster's dark-bearded Garmund (top left) is the colour to match. The grey portrait in the keep talk box was not captured for him.

![where it appears](examples/07-garmund.jpg)

walk.png, jog.png, work.png and residents/garm.png must follow once the sheet is accepted.

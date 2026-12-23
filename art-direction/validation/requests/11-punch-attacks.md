# Wenna and Brand: an attack that is a punch

**Status:** done. Delivered, approved 2026-12-23 and installed on `art/sprites-04g`. **Approval:** creative approval is Erik's; a delivered file is not approved by delivery.

## What is wrong

Erik, reviewing the motion: "Can they throw a punch instead of patty-cake?" In both sheets the two hands come up
together with fingers spread, and the contact frame (column 5) is an open hand. It reads as clapping.

## What is wanted

One arm strikes with a **closed fist**; the other stays back as a guard. Wind up, step in with the shoulder and hip,
full extension on column 5, recover. Characters, clothing and palette stay exactly as they are.

## Exact spec

PNG, 960x128: ten 96x64 cells, rows right then left (draw both, no mirroring), anchor (48,63), feet on row 62,
binary alpha. 12 fps, played as 0 1 2 3 3 4 5 6 6 7 8 9, contact on column 5.

| file | replaces (branch `art/sprites-04g`) | deliver to |
|---|---|---|
| Wenna | `art/chars48/attack/Wenna.png` | `art-direction/incoming/04G-punch/attack/Wenna.png` |
| Brand | `art/chars48/attack/Brand.png` | `art-direction/incoming/04G-punch/attack/Brand.png` |

## Now (right-facing row, columns 0-4 then 5-9, x4)

![Wenna](examples/11-wenna-attack.png)

![Brand](examples/11-brand-attack.png)

This is the pattern for every later bare-handed attack.

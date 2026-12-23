# 04G integration: exception list (branch art/sprites-04g, not merged, not deployed)

## Sheet approvals (motion review, 2026-12-23)
Erik approved 39 sheets (M1-M39 in `validation/data/decisions.v1.json`): walk, brace and hit for all ten, five front
sheets, and four attacks. Collapse v4 and the sword and axe attacks were approved earlier.

| id | returned | Erik's note |
|---|---|---|
| S4 | attack: Wenna, Brand | "Can they throw a punch instead of patty-cake?" (request 11 on `art/audit-proportions`) |

Both replacements (closed-fist punches, M40-M41) were approved on 2026-12-23 and are installed. No sheet is waiting for approval.

## What you will see
| id | exception |
|---|---|
| V1 | New figures are about 44 px tall, old ones 29 px. Obvious in the tile world (x1, taller than a tile) and wherever one of the ten stands among other people. |
| V2 | War board and close-ups use x2 / x3 to keep rank height, so the ten have finer pixels than their neighbours. |
| V3 | Working keepers and residents now stand and blink: 04G has no work poses, so the work animation is gone. |
| V4 | Upstairs push, reach and window poses are now plain standing. |
| V5 | Attack and collapse are side views only. Blows up or down show no attack. |
| V6 | No run sheets: the close-up charge is the walk played faster. |
| V7 | Osric carries no pike in 04G; the prologue still calls him a farmer with a pike. |
| V8 | Still old art: carrying Freawyn, the slumped captain at the prologue opening, 16 px menu faces, corpses, --old-board. |

## Behaviour changes (pictures only)
- Tile-world walk frames follow each step (4 per step) instead of an 8 fps clock. Movement speed is unchanged.
- A war-board company of one of the ten that breaks now fades over 84 frames, not 24, so the fall can be seen.
- Recovery plays on waking at the shrine. The game has no other get-up moment.

## Not verified
- War-board brace and collapse: wired, not seen in any capture.
- Underkeep and lift pictures (below_view, houseview): wired, not captured.
- Other window sizes, gamepad, a long hand-played session, the web build.
- All captures are scripted; combat, fall and get-up in the tile world were staged.
- Foot sliding while walking has not been judged.

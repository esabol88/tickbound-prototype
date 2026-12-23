# Common brief (all characters)

**Roles.** Erik approves art. ChatGPT creates and revises it. Claude Code audits, integrates, validates and tests; it never paints, redraws or recolours.

**Scale and style.** The ten integrated 04G characters on branch `art/sprites-04g` (`art/chars48/`) are the reference: about 44 px tall, about 2.2 heads, feet on the ground line.

## Sheets (same layout as `art/chars48/manifest.json`)

| sheet | size | cells | rows | frames and timing |
|---|---|---|---|---|
| directions | 432x192 | 48x48, anchor (24,47) | down, right, up, left | col 0 stand; 1-8 walk, 8 fps |
| brace | 384x192 | 48x48 | down, right, up, left | 8 cols, 6 fps, sequence 0 0 1 2 3 4 4 4 4 5 6 7, hold 4 |
| hit | 384x192 | 48x48 | down, right, up, left | 8 cols, 12 fps, sequence 1 2 2 3 4 5 5 6 7 |
| attack | 960x128 | 96x64, anchor (48,63) | right, left | 10 cols, contact col 5, 12 fps, sequence 0 1 2 3 3 4 5 6 6 7 8 9 |
| collapse | 960x128 | 96x64 | right, left | 10 cols; kneel 4, down 9 |
| rise | 960x128 | 96x64 | right, left | 10 cols; from down 0 1 2 2 3 4 5 5 5 5 5 5 6 6 7 8 9 |
| front | 768x144 | 48x48 | idle, march, brace | 16 / 8 / 8 frames, 8 fps (brace 6) |

## Rules

- **Siege Mode (the Muster and the Three Bells board, `src/bells`): leave its painted art alone (backgrounds, walls, frames, interface). New portraits and character figures are fine. The older war board is going to be cut.** (Erik, 2026-12-23) Do not draw for the older war board.
- Feet on row 46 of a 48 cell (row 62 of a 64-high cell). Binary alpha. No soft edges, no background colour.
- Draw right and left separately; nothing is mirrored by the game. Asymmetric details (scars, eyepatch, weapon hand) stay on the same anatomical side.
- No victory gestures.
- Do not make a character by recolouring another one.
- Upscaling or resampling existing art is not acceptable (decision D13).

## Before mass production

1. **Motion on the ten is approved** (2026-12-23). Copy the sheets on `art/sprites-04g`, including the Wenna and Brand punches.
2. **Pilot one character per batch** (first in each list), Erik approves, then the rest.
3. Open gaps in 04G itself: no work pose, attack and collapse are side views only, no run.

## Delivery

One PNG per character per sheet: `art-direction/incoming/04G-batch<N>/<sheet>/<id>.png`, ids as in `manifest.json`, plus `sheets.sha256`. Push to a branch; Claude Code validates and integrates it.

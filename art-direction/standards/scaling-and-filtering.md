# Aspect, scaling and filtering

- **[DIRECTED]** Preserve aspect ratios. Document unintended distortion and unsuitable filtering.
- **[PROPOSED]** Pixel art: nearest filtering, whole-number scale, equal in x and y.
- **[PROPOSED]** Paintings: linear filtering allowed, equal x and y, crop to fit.
- **[PROPOSED]** New art is authored at a size that reaches 1280x720 at 1x, 2x or 4x.

## Found (measured in Sprint 1; code unchanged)

| id | where | what | kind |
|---|---|---|---|
| X1 | `art/siege3/watch.lua` `M.world`: sky, mid, far, stage, grade, atmosphere | 0.6886 x 0.6464: squashed about 6% | distortion |
| X2 | `art/siege6/ui/undo_spent.png` | 0.72 x 0.59 | distortion |
| X3 | `art/siege3/ui/watch_header.png` | 0.69 x 0.91 | distortion |
| X4 | `art/siege5/dawn/dawn_row.png` | 0.65 x 0.90 | distortion |
| F1 | siege packs (`siege3`, `siege4`, `siege6`) | 0.6886x, nearest and linear mixed on one screen | filtering |
| F2 | `art/keep8ui`, `art/keepmap` | 0.667x nearest: one source pixel in three dropped | filtering |
| F3 | painted-map halls | 0.727x | filtering |
| F4 | `crowd`, `people32`, `beasts16`, `people16`, `env32` sprites | 2.4x, 2.9x, 3.46x, 1.79x, 4.47x: uneven pixel sizes | filtering |

Whether any distortion is intended cannot be told from code; none has a comment saying so.
Nine-slice stretching, the dialogue gradient, fog, glows and the damage-number slash are deliberate and
left out. Every draw with its scale and filter: `../inventory/draws.csv`.

## Approved direction (2026-12-22)

- **[DIRECTED D13]** Filtering by asset class; report final transforms including off-screen canvases; fractional scale is reported separately from distortion; documented nine-slices, transient effects and intentional perspective are exempt; no automatic resampling.

Where an older [PROPOSED] line above disagrees, this section holds.

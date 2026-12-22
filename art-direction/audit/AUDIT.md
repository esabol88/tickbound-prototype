# Audit 01: findings

Each finding is marked **Measured** (from files or the running game), **Observed** (visible in a
screenshot or sheet; a judgement by eye), or **Question** (an artistic decision nobody has made here).
Nothing has been redrawn, replaced or deleted.

## 1. Totals (Measured)

- 5,661 images (5,658 PNG, 3 JPG), 6 fonts, 1 video (`art/intro/intro.ogv`), 10 shader sites.
- 2,102 images were drawn during capture, 109 loaded but not drawn, 3,450 not seen at runtime.
  Of those not seen, 132 have no direct reference in any manifest or source file. Paths built from
  strings can hide a use, so treat the 132 as candidates to check, **not** as safe to remove
  (filter `usage_status` in `assets.csv`).
- 481 groups of pixel-identical files cover 1,826 files (about 16 MB of redundant copies). Most are
  inside `art/painted`, probably states that did not change. Some cross folders: `people32` and
  `tools/atlas_src`, `keep7` and `siege7` portraits.

## 2. Consistency

### C1. The same character has two portrait renderings (Observed, high)
See `same-character-comparison.png`. Garmund and Osric each
exist as a soft, finely shaded painting (`art/siege/heroes`, `art/portraits`) and as a hard-edged,
pixel-clustered, high-contrast portrait on teal (`art/keep5/people/*/portrait.png`, `art/bells/faces.png`).
They differ in more than finish:
- **Osric**: older, stubbled, closed smile in one; younger, freckled, toothy grin in the other.
- **Garmund**: dark beard in two versions, grey beard in the keep portrait; skin and helmet shading differ.
- **Correction (Sprint 2):** an earlier version called the keep archer Freawyn. The keep 'archer' is
  **Hrefna**; the third pair in the comparison image shows two different characters. Freawyn has no
  pixel-art portrait. See `../registry/CHARACTERS.md`.

Both kinds are drawn by the current game. Cuthred is the closest match across the two.
**Question:** which rendering is canonical, and what are each character's fixed traits?

### C2. At least four character-sprite families (Observed, high)
See `art-families-comparison.png`.

| family | where | look |
|---|---|---|
| 16px flat | `people16`, `folk16`, `beasts16`, `board16`, `hero/captain16` | few flat colours, very large head |
| 32px outlined chibi | `people32`, `hero/captain32`, `keep5`, `keep7`, `people8`, `roster` | dark outline, shaded |
| 32px slim figures | `crowd`, `siege6/units/*/crowd.png` | small head, longer body, little outline |
| code-tinted sprites | `src/render.lua` | 12x12 tone-keyed shapes recoloured by shader |

`board16/troops.png` and `board16/pass.png` also belong to the older look. The 16px sets are still
reachable (test modes, small views). **Question:** which proportion and outline rule applies to people?

### C3. Portrait families (Observed, medium)
Three backgrounds and finishes: cut-out soft paintings (`roster/portraits`, `bells/NN.png`), teal-ground
pixel portraits (`keep5`, `keep7`), and full snowy-night scenes (`siege6/units/*/portrait.png`).
The last may be deliberate (enemies are set apart), but no rule records that.

### C4. Painted HD scenes beside enlarged pixel art (Observed, high)
`screenshots/siege_closeup/closeup-2.jpg`: large-blocked sprites stand in front of a finely detailed
painted vista. The hero and the soldiers also read at different block sizes from the wall and sky.
`screenshots/board_play` and the prologue (16/32px tiles) are further looks again.

### C5. Several interface languages (Observed, medium)
- Gilded navy frames with ornament (`keep8ui`, siege HUD).
- Flat dark panels with a thin gold line (title menu, war board side panel, prologue message box).
- Plain flat buttons in keep pop-ups (`keep_survey`: market accounts, roll of honour).
- Cyan-edged tooltip on the muster screen.

### C6. Type (Measured)
Five families are loaded: Cinzel, Atkinson Hyperlegible, Noto Serif, Liberation Sans, plus siege
bitmap digits (`art/siege3/type`). Which screen uses which is in `inventory/fonts.csv`.

## 3. Scaling, blur, clipping, alignment

The window is 1280x720 by default and resizable (minimum 640x360).

### S1. Art authored at 1536x1024 or 1920x1080 is shrunk by uneven factors (Measured, high)
- Siege packs draw at **0.6886x** (a 3:2 design inside a 16:9 window, leaving bars of about 111px).
  Where the filter is `nearest`, pixel rows and columns are dropped unevenly; where it is `linear`,
  the art softens. The same siege screens mix both filters (`draws.csv`, `art/siege3`, `siege4`, `siege6`).
- Keep interface (`keep8ui`, `keepmap`) draws at **0.667x** with `nearest`: one in three source pixels
  is discarded. Painted-map halls draw at 0.727x.
- Sprites draw at **2.4x, 2.9x, 3.46x, 1.79x, 4.47x** in places (`crowd`, `people32`, `beasts16`,
  `people16`, `env32`), so one source pixel is sometimes 2 screen pixels wide and sometimes 3.

See `scaling-crops.png`. The effect is subtle in the large painted pieces and more visible on thin
lines, small icons and moving sprites.

### S2. The siege watch scene is squashed about 6% vertically (Measured, medium)
`art/siege3/watch.lua` (`M.world`) fits a 1536x1024 picture to a rectangle with x-scale 0.6886 and
y-scale 0.6464. This covers sky, mid, far, stage, grade and atmosphere layers.

### S3. Small non-uniform scalings (Measured, low)
`siege6/ui/undo_spent.png` (0.72 x 0.59), `siege3/ui/watch_header.png` (0.69 x 0.91),
`siege5/dawn/dawn_row.png` (0.65 x 0.90). **Excluded on purpose:** nine-slice button and frame
stretching, the plain gradient `dialogue/Panel.png`, fog, glows, and the slash behind damage numbers,
which is squash-and-stretch animation.

### S4. Other window sizes (Observed, medium)
Front screens were also captured at 1920x1080 and 1024x768 (`screenshots/size_*`). The splash crops to
fill; title and intro add blurred bands; pixel rooms sit in large black margins. The keep, painted
fortress and battles were **not** captured at other sizes, nor was the portrait (phone) layout.

### S5. Layout (Observed)
- **Chronicle** (`screenshots/front/09_chronicle.jpg`): the panel is left of centre and covers the live
  HUD, which shows through it.
- **War board** (`screens_tour/05_war_board.jpg`): the leftmost company sits against the window edge.
- **Empty "What comes" plate**: in `keep_survey` the muster screen shows an empty header bar on the
  right when there is no foe information.

### S6. Frames touching their cell edge (Measured, needs eyes)
Several `jog.png` and `work.png` strips (`people8`, `keep7`) have content on the side or top edge of
the 32px cell, so tools or hair may be cut. `frames_touching_side_or_top` in `assets.csv` lists them.
Feet are steady: no walk, jog or work strip varies by more than 1px in baseline.

## 4. Placeholders and unfinished art

- **Marked placeholder tiles (Measured).** `data/tiles.lua` declares `blank = "label"` for objects with
  no art (well, shrine, memorial, crack, thin ice, gallows, signpost, handcart and more); `src/render.lua`
  draws them as purple crossed squares. Some entries show real art in captures, so verify per screen.
- **Title wordmark (from the repository README):** set in a system font as a placeholder.
- **66 single-colour images (Measured)**, mostly light grades and masks, which are expected to be flat.
- The only file-name hit is `art/upper/HUD/strip_blank.png`, a blank strip meant to have text drawn on it.
  No key-colour check found placeholder images. That does not prove there are none.
- Green backgrounds in `keep5`/`siege6` sheets are colour keys declared by their manifests, not defects.

## 5. Not judged

Palette, proportions, outline weight, lighting direction, portrait framing and UI style are open.
This audit records differences; it does not set rules.

# SCYLD art direction

## Review 02 (current)

1. `decisions/DECISIONS.md` with `sprint2/boards/decisions/` - what needs your answer.
2. `../DESIGN.md` and `standards/` - the proposed constitution.
3. `registry/CHARACTERS.md` with `sprint2/boards/characters/` - who everyone is, and where pictures disagree.
4. `sprint2/boards/` - captain measurements, construction families, scale, competing styles.
5. `references/manifest.json` - proposed references; `approved_files` is empty until you say so.

Rebuild (after the Audit 01 capture below): `tools/boards.py`, `tools/measure.py`, `tools/studies.py WORKDIR`,
`tools/docs.py`, then `tools/package2.py OUT.zip`.

## Audit 01 (accepted baseline)

Start here if you are reviewing the art and have never seen this project.

**The game.** SCYLD is a LÖVE 11 / Lua game in the repository `tickbound-prototype`: a winter-fortress
siege defence with a walkable keep between battles. Audit 01 describes the code at commit `71ef99a`
plus nothing else: no artwork, game code or saves were changed to make it.

## Read in this order

1. `audit/AUDIT.md` - findings: consistency, scaling, placeholders, with evidence.
2. `contact-sheets/screens-*.jpg` - what the game looks like, screen by screen.
3. `audit/art-families-comparison.png`, `audit/same-character-comparison.png` - the clearest evidence.
4. `contact-sheets/<category>-NNN.jpg` - every distinct image, numbered.
5. `ART_STATUS.md` - what is done, what is open, what to decide next.
6. `audit/CODEBASE.md` - entry point, loaders, rendering, tools.
7. `audit/SCREENS.md` - how screenshots are captured and what was not reached.

## Data

| file | contents |
|---|---|
| `inventory/assets.json`, `assets.csv` | one row per image: size, mode, transparency, colour count, visible bounds, frame cell, how the code uses it, flags, hash |
| `inventory/draws.csv` | every (image, frame, scale, filter, code line) combination actually drawn during capture |
| `inventory/duplicates.csv` | groups of pixel-identical files |
| `inventory/fonts.csv`, `shaders.csv`, `procedural.csv` | fonts, shaders, graphics drawn by code |
| `inventory/summary.json` | totals |
| `contact-sheets/index.csv` | asset id to sheet |
| `screenshots/index.csv` | screenshot to the asset ids drawn in that frame |

## How to read the measurements

- **Asset ids** (`A0001`…) are sorted by path at this commit. They shift if files are added.
- **On the sheets**, a white id was drawn during a capture run and a salmon id was not. "Not seen" is
  **not** "unused": captures did not reach every state (see `audit/SCREENS.md`). `!` means see `flags`.
- **`cell_source`** is `drawn quad` (verified: the game cut that rectangle) or `declared` (a manifest or
  placement file says so). Images with neither have no frame size recorded.
- **Scale** is the scale onto the render target named beside it. A `canvas 640x360` draw is enlarged
  again when the canvas reaches the window (x2 at 1280x720).
- **`visible_colors`** counts distinct RGBA values with alpha > 0.
- Frame-alignment columns include poses such as kneeling and fallen, so a large range is not by itself
  a fault.

## Rebuild it

From the repository root (needs LÖVE 11, xvfb, LuaJIT, Python with Pillow and NumPy):

```bash
python3 art-direction/tools/capture.py /tmp/scyld-audit
```
```bash
python3 art-direction/tools/inventory.py /tmp/scyld-audit
```
```bash
python3 art-direction/tools/sheets.py /tmp/scyld-audit
```

Captures run on a temporary copy of the game with its own save folder.

## Not in scope

The separate `scyld` repository holds other `art/*` branches whose work is not wired into this game.
They were not audited.

## The archives

`tools/package.py` makes `SCYLD-Art-Audit-01.zip` (this folder; the three largest screenshot runs are
sampled, every fifth frame) and `SCYLD-Art-Sources-01-part*.zip` (the untouched `art/` and
`tools/atlas_src/` files and every other image, at the same paths the inventory uses, plus full-resolution PNG screenshots).

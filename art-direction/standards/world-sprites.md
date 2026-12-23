# World sprites

## The captain, measured (`art/upper/Actor/captain32.png`, A5402)

| measure | value | how |
|---|---|---|
| cell | 32x32 | sheet |
| visible size, front standing | 21 x 29 px | pixels |
| hair top / soles | row 3 / row 31 | pixels |
| head (hair top to chin) | 13 px, 45% of height, 2.2 heads tall | marked by eye, ±1 px |
| outline | 94% of edge pixels darker than value 48; commonest `#000402` | pixels |
| colours, one frame / whole sheet | 429 / 2978 | pixels |
| baseline, all 28 frames | row 31 | pixels |
| height across frames | 29-30 px | pixels |

The colour counts show shaded, many-tone rendering, not a small indexed palette.
Full tables: `../sprint2/measurements/`.

## Rules

- **[DIRECTED]** The captain is the reference for proportion, density, outline and construction; everyone
  shares a compatible system.
- **[PROPOSED]** Cell 32x32. Adult visible height 28-30 px, head about 13 px. Build varies by width, not by
  head size. Children and beasts are exceptions, stated per character.
- **[PROPOSED]** Closed near-black outline. Three-quarter shading with two or three tones per material.
- **[PROPOSED, D10]** One baseline for every sheet. Every other measured character stands on row 30, the
  captain on row 31.
- **[PROPOSED]** Walk sheets cover down, up, right, left with at least stand plus four steps, soles stable.
- **[PROPOSED]** Scale on screen by whole numbers only.

## Measured families

| family | visible h | outline dark share | fit with captain |
|---|---|---|---|
| people32 (8) | 29 | 1.00 | close |
| keep5 (14) | 28-29 | 0.84-0.99 | close |
| keep7 Unsung (7) | 28-30 | 0.50-0.88 | close in height, outline less closed |
| crowd (4 sampled) | 29, 14-16 wide | 0.68-0.86 | same height, much slimmer, smaller head |
| roster (5 sampled) | 30 | 1.00 | same head share, flat, 15-22 colours |

## Approved direction (2026-12-22)

- **[DIRECTED D9]** The captain / keepers construction is shared.
- **[DIRECTED D10]** Zero-based foot row 30 for grounded human frames. Test a reversible 1 px render offset before any migration; airborne and prone art is not shifted mechanically.
- **[DIRECTED D14]** The plain-caped in-game captain is the construction reference.

Where an older [PROPOSED] line above disagrees, this section holds.

## Working scale (2026-12-23)

- **[DIRECTED D16]** 48 px character frames draw at x3 on the painted fortress canvas (working scale). Accepted from an in-engine test on a throwaway copy; approves no art file and integrates nothing.
- Still open for 48 px frames: the foot-row rule (candidates: anchor 24,47 with feet on row 46), keeper facing, equipment changes, the upper floors, battles, other window sizes. D10's row 30 applies to 32 px frames only.

### Working defaults for 48 px frames (2026-12-23)

Set by Claude Code after Erik had no preference. Not creative directions; any can be changed.

- **[DEFAULT]** Anchor (24,47), feet on row 46, as delivered.
- **[DEFAULT]** Keepers keep the facing the game gives them today, using the matching row of the new sheet.
- **[DEFAULT]** Equipment stays as delivered and provisional (Osric has no spear, Garmund carries a shield); it is decided with each file's approval.
- Testing (walking in motion, upper floors, battles, other window sizes) is required before integration.

# SCYLD: master art direction

**Status: directions D1-D15 approved by the creative director on 2026-12-22. Approved files are listed in `art-direction/references/manifest.json`; none is integrated.**
Lines marked **[DIRECTED]** are approved direction. **[PROPOSED]** lines are recommendations and bind nothing
until approved. Measurements are from the code at commit `71ef99a`.

No "design bible" is in this repository, although `README.md` and `data/palette.lua` refer to one.
If one exists elsewhere it should be added here or retired.

## 1. Principles

1. **[DIRECTED]** Painted PS1-era character portraits establish the canonical visual identity of named characters.
2. **[DIRECTED]** Compact tactical portraits may be pixel art, but must show the same character as the painted portrait.
3. **[DIRECTED]** The original red-caped captain is the primary reference for world sprite proportions,
   pixel density, outlines and construction.
4. **[DIRECTED]** Named characters, villagers and soldiers share one compatible construction system.
5. **[DIRECTED]** The world grid is 32x32 px. Objects keep a believable physical scale beside the captain.
6. **[DIRECTED]** Distant backgrounds may be detailed pixel painting. Immediate environments, characters and
   interactables share one pixel density.
7. **[DIRECTED]** Painted portraiture is used selectively, for personality, dialogue and dramatic events.
8. **[DIRECTED]** Crimson defenders, near-black green attackers.
9. **[DIRECTED]** Aspect ratios are preserved; distortion and unsuitable filtering are documented.
10. **[DIRECTED]** No production art is replaced during Sprint 2.

## 2. Approved decisions (2026-12-22)

Full wording: `art-direction/validation/data/decisions.v1.json`. Choosing a direction approves no file.

| id | direction | current game |
|---|---|---|
| D1 | Painted portraits define faces | many characters have only a pixel portrait |
| D2 | Garmund is dark-bearded | keep portrait and sprite are grey |
| D3 | Osric is a young adult farmer, straw hat, understated smile; painting kept as likeness | painting reads older, pixel portraits grin |
| D4 | Wenna is the herbwoman | siege board shows a male surgeon |
| D5 | Halvar is the hooded gatekeeper | siege board shows an armoured captain |
| D6 | Hrefna and Beorn use keep identities; Beorn's eyepatch over his anatomical left eye | war board shows two other people |
| D7 | Brand gets his own portrait, matching the story | a roster face |
| D8 | Crimson defenders, near-black green clans; markings and silhouettes; no tint | blue defenders, red clans |
| D9 | One construction: captain and keepers | several families |
| D10 | Foot row 30; test a reversible 1 px offset first | captain on row 31 |
| D11 | Painted fortress sets immediate pixel density; keep distant vistas | mixed |
| D12 | Thin gold rules on deep navy; ornament only for ceremony; restrained portrait fade in dialogue; legible without hue | five interface languages |
| D13 | Filter by asset class; report final transforms; no automatic resampling | fractional and distorted draws |
| D14 | Plain-caped in-game captain is the construction reference | in use |
| D15 | One name, one face | five shared faces or figures |
| D16 | 48 px character frames at x3 on the painted fortress canvas (working scale, 2026-12-23) | 32 px frames at x4 |

## Ownership

Erik owns creative approval. ChatGPT creates and revises the art. Claude Code owns inspection, tooling,
reference packaging, runtime implementation and testing, and never generates, paints, redraws, recolours or
substitutes production art. Originals stay unchanged.

## Validation

`python3 art-direction/validation/artcheck check` (see `art-direction/validation/README.md`).

## 3. Standards

| file | covers |
|---|---|
| `art-direction/standards/portraits.md` | painted portraits, identity |
| `art-direction/standards/tactical-portraits.md` | compact pixel portraits |
| `art-direction/standards/world-sprites.md` | the captain, people, animation |
| `art-direction/standards/environments.md` | grid, objects, scale, architecture |
| `art-direction/standards/backgrounds.md` | distant scenery |
| `art-direction/standards/interface.md` | frames, type, panels |
| `art-direction/standards/factions.md` | colour and heraldry |
| `art-direction/standards/scaling-and-filtering.md` | aspect, scale factors, filters |

## 4. Working rules

- **One identity per name.** Before a new picture of a named character is made, the character needs an
  approved entry in the registry (`art-direction/registry/`).
- **References are cited by asset id and path** from `art-direction/references/manifest.json`.
  Only entries with status `approved` are binding.
- **Decisions are logged** in `art-direction/decisions/LOG.md`. A decision is never inferred from
  the fact that art exists.
- **Production art is not replaced** until a migration is separately agreed.

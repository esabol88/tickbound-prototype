# SCYLD: master art direction

**Status: proposed constitution, awaiting the creative director.** Lines marked **[DIRECTED]** are the
director's stated direction. Everything marked **[PROPOSED]** is a recommendation and binds nothing until
approved. Measurements are from the code at commit `71ef99a`.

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

## 2. Where the current game departs from the direction

| principle | what the game does now | decision |
|---|---|---|
| 1, 2 | Many characters have only a pixel portrait; some painted and pixel pictures are different people | D1-D7, D15 |
| 3, 4 | Several body constructions: captain family, roster chibi, slim crowd, 16 px | D9, D10, D14 |
| 6 | The quarters prototype and several siege walls have no consistent pixel grid | D11 |
| 8 | Keep soldiers are blue, the clans red and fur | D8 |
| 9 | 0.69x and 0.67x reductions of pixel-style art; one scene squashed about 6% | D13 |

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

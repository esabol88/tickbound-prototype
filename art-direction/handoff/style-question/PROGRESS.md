# What Claude Code has done so far (to 2026-12-23)

## Art foundations
- Audited the game's art (Sprint 1).
- Set down the artistic constitution and canonical references (Sprint 2; see `DESIGN.md`).
- Built the art validation tool, `python3 art-direction/validation/artcheck check` (Sprint 3).

## 04G characters
- Put the ten approved 48 px characters into the game, with new portraits for Wenna and Halvar.
- Erik has approved all their motion, including the redrawn Wenna and Brand punches.
- Fixed the walk cycle in painted rooms, which ran too slowly. Erik confirmed it in play.

## Inventory and planning
- Proportion audit of 514 assets. Painted: 4 fail, 35 borderline. Tiled: 51 fail, 23 borderline.
- 272 outstanding roster entries sorted into 210 identities. 159 need art (600 sheets), in seven batch briefs under `04g-production/`.
- Settled the open identity questions and new names (Old Wonred, Ordlaf, Wulfgar, Guthlaf).
- Dropped the 20 Host siege unit types. The older war board is to be cut.

## Environment trial (tiled barracks)
- The renderer can now draw tall furniture that figures pass in front of and behind.
- Built Blender grey blockouts to settle size and shape before painting. They are guides only, never game art.
- ChatGPT's first bunk (32 x 60) did not read as a bed: the requested size was wrong. The 48 x 52 revision does. It is not yet approved.

## Where it stands
- The new work is on a `playtest` branch that Erik runs from the desktop shortcut. It is not merged or released. All 142 tests passed at the last run.
- Art waiting on ChatGPT: four missing faces (request 10) and the character batches.
- Tiled furniture repainting is paused while this style question is open.

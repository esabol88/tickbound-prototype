# 04G production handoff

Everything ChatGPT needs for the next art sprint. Nothing here changes the game.

## Start here

1. [`briefs/00-common.md`](briefs/00-common.md): sheet spec, rules, delivery.
2. The batch brief you are working on (below).
3. [`manifest.json`](manifest.json): the same content, machine-readable.

## Character batches

| batch | brief | characters | sheets |
|---|---|---|---|
| 1 | [Hall soldiers and siege ranks](briefs/batch-1-hall-soldiers.md) | 17 | 110 |
| 2 | [Frequently encountered named characters](briefs/batch-2-named.md) | 19 | 79 |
| 3 | [Remaining recruitable characters](briefs/batch-3-recruits.md) | 26 | 182 |
| 4 | [Villagers, workers and civilians](briefs/batch-4-civilians.md) | 12 | 12 |
| 5 | [Enemy variants](briefs/batch-5-enemies.md) | 25 | 100 |
| 6 | [Rare and incidental characters](briefs/batch-6-rare.md) | 53 | 89 |
| 7 | [Creatures and nonhuman characters](briefs/batch-7-creatures.md) | 7 | 28 |
| | **total** | **159** | **600** |

The 272 outstanding roster entries are 210 identities: 159 need their own art, the rest reuse another figure, are not characters, or are the 20 Host siege unit types Erik dropped. The reference boards still show those 20; skip them.

- [`characters/identities.csv`](characters/identities.csv): one row per identity.
- [`characters/roster.csv`](characters/roster.csv): each of the 272 entries and the identity it belongs to.
- [`characters/boards/`](characters/boards/): current art of every identity.

## Environment

- [`audit/PROPORTIONS.md`](audit/PROPORTIONS.md): 514 assets. Painted: 4 fail, 35 borderline. Tiled: 51 fail, 23 borderline.
- [`briefs/environment.md`](briefs/environment.md): painted fixes. Tile-world repainting is going ahead, one requested batch at a time.
- [`audit/assets.csv`](audit/assets.csv), [`audit/sheets/`](audit/sheets/).

## Decisions Erik still owes

1. ~~Painted or tiled fortress~~ Decided: **tiled**. Siege Mode (the Muster and the Three Bells board, `src/bells`): leave its painted art alone (backgrounds, walls, frames, interface). New portraits and character figures are fine. The older war board is going to be cut.
2. ~~Approve the 04G motion~~ Done: all sheets approved, including the new Wenna and Brand punches.
3. Specs for creatures, riders and siege crews (7 characters are blocked on these).
4. Whether the militia ranks get 04G art or are replaced by the crowd figures.

Identity questions and new names are settled: [`characters/DECISIONS.md`](characters/DECISIONS.md). The renames are in the game on `art/sprites-04g`.

## Limits of this inventory

- Clothing and equipment are read from the current art, not from story text.
- Prominence is judged from where the code uses a figure, not from play statistics.
- Sheet needs follow from each character's role; a few may need fewer once their scenes are checked.
- Champions 1-6 and the Host pool units in the earlier roles table are under identity-mapping review and are not part of the 272.
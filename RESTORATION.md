# SCYLD · The Great Restoration
18 December 2026 · first milestone · Windows and LÖVE candidate for owner review


## What changed

The 65 restorations of the Winter Market are now 197, in 20 regions across five parts of the fortress. Each one is found on its own, in its place. The 65 originals keep their ids, positions and prices, so Winter Market saves still load.

| Part | Regions | Restorations |
| --- | --- | --- |
| The keep | Great hall, entrance hall, library, kitchen, stair tower, cellar stair | 23, 15, 14, 11, 10, 4 |
| The upper floors | Your quarters, war room, drying loft, battlements | 17, 14, 6, 15 |
| The town | Town square, barracks, infirmary, chapel, joinery, forge | 8, 7, 7, 6, 6, 6 |
| Below | The cellar | 7 |
| The walls | Drill yard, the six walls, north beacon | 7, 10, 4 |


## How a restoration is found

Each restoration is found in one of three ways. Until it is found, R does not offer it and the ledger shows it only as "Not yet found".

- **By sight.** The first time any of its tiles is seen. Most restorations work this way.
- **By a clue.** Each great work has a clue: a sheet of paper on the floor near where the work goes, for example a rusted grate under the barracks bunks. Walk into the clue to read it and find the work.
- **By holding the walls.** Five banners for the great hall arrive one by one, after each siege the walls hold.

Two rules apply to all three:

- A restoration inside a ruined room stays hidden until the room is repaired. This applies to the barracks, infirmary, chapel, joinery, forge and drill yard.
- A restoration between the walls is lost when the wall in front of it falls. It is no longer drawn, it cannot be fitted, and its effect stops. This applies to the drill yard, each wall's colours, the fourth wall's tower bunks and the north beacon.

A short message names each find, for example "Found 6 restorations · The barracks 6 of 7".


## The ledger

Press L, or the Ledger button, to open the ledger. It lists every region with how many of its restorations you have found and fitted. Choose a region to see each restoration's price, its state and where to look next.

The top line shows how much silver would finish everything you have found. Up and down arrows change the region. Point at a line to read its note. Esc or L closes the ledger.


## Great works

Seven new great works cost real resources and time. Each takes a watch to commission and the crew for one to three nights. Each has an effect on the war or on the keep.

| Great work | Where | Silver, timber, stone, nights | Effect |
| --- | --- | --- | --- |
| Stoves in the barracks | Barracks | 55, 2, 5, 2 | Everyone recovers 1 more HP before each siege |
| Wenna's apothecary | Infirmary | 70, 4, 1, 2 | Everyone recovers 2 more HP before each siege |
| The cistern | Middle cellar | 85, 1, 8, 3 | Everyone recovers 1 more HP before each siege |
| The great bellows | Forge | 95, 2, 7, 3 | The line is braced before every siege, at no cost |
| The sparring ring | Drill yard | 65, 6, 2, 2 | Drill lasts two rounds, while wall five stands |
| The masons' lodge | Joinery | 120, 6, 6, 3 | A second crew: two commissions can be under way at once |
| The keep's old plans | War room | 45, 2, 0, 1 | The ledger says where to look for everything not yet found |

The four big works of the Winter Market still work as before: the western hearth, the musicians' gallery, the great atlas and the old observatory.


## Late-winter surplus

The automated winter route ends with 501 silver unspent. At that point it has found 190 of the 197 restorations, and finishing them would cost 2,078 silver. Everything together costs 2,613 silver and 156 timber and stone. That is about four times the surplus, so a strong player now has choices to make late in the winter. The great works add a further limit: there is only one crew until the masons' lodge is built, and each night it works is a night it is not working on something else.


## Owner direction

- **Restorations.** Edit `data/renew.lua` to add, move or reprice restorations. The header of that file explains every field.
- **Regions.** Each `region(...)` line starts a region. Projects inherit the region's `need` (a repair) and `zone` (a wall).
- **Clues and hints.** A clue is a table, `{x, y, label, title, text}`. A `hint` says where to look once the old plans are restored.
- **Effects.** Great works take effect in `src/renew.lua` (`R.has`, `R.recovery`, `R.busy`) and `src/campaign.lua` (`H.forces`). The sparring ring's second round is in `src/bellwar.lua` (`W.power`).
- **Saves.** The game saves to `run.house.found` (what you have found) and `run.house.held` (sieges the walls have held), alongside the existing `design`, `placed` and `build` fields. A second crew uses `build2`.
- **Art.** New kinds reuse the furnishings atlas: trophy, painting, desk, lectern, stool, cauldron, bunk and dummy. A restoration never changes terrain, so floor work is always walkable.

The keep is now the campaign of the one Scyld game (README.md, "One game"); its save is `keep.lua` in the game's save folder. The first time, a campaign from the separate Great Restoration or Winter Market build carries on there. Those builds' own saves are never changed.


## Tests

- `lovec . --restore` runs only the Great Restoration checks.
- `lovec . --survey` runs everything: market, residents, decoration, restoration and the full winter.
- `lovec . --grid` prints the keep's tiles with every room repaired. Use it to place new restorations.

The restoration checks cover:

- Placement: every new tile is on a wall or open ground, and never on a job or a stop.
- Reachable clues, and that nothing blocks a step.
- Discovery by sight, by clue and by sieges held, including hidden ruins.
- All seven great works by their effects, including the ring lost with wall five.
- Two crews: two commissions at once, and a third refused.
- The ledger, by keys and clicks.
- Saves, including a converted Winter Market save.

Each region is photographed restored.


## Limitations

- Placement follows existing rooms. The bakehouse is still rubble, and the vault behind the sealed door has no restorations yet.
- Clues are only for great works. Other restorations are found by sight, so a quick walk through a room finds most of its work.
- The automated route has full map knowledge, so it finds by sight almost everything it passes. A real player finds less.
- New art reuses the furnishings atlas, so some pieces look like their neighbours. For example, the officers' rack and the weapon stands share art.
- No mobile build or production integration.


## Next action

Play one winter without tests. Note which great works you build, and when. Note whether the ledger sends you somewhere new. Then take the next step toward 300 to 500 restorations:

- Open the bakehouse and the vault.
- Restore the zones between the walls, where every piece is at risk in a siege.
- Give more restorations a clue, a resident who asks for them, or a small effect of their own.

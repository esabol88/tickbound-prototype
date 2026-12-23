# Trial: one tall bunk bed for the barracks

**Status:** ready. **Approval:** creative approval is Erik's; a delivered file is not approved by delivery.

## Why

The bunks are 32 px tall beside figures about 44 px tall. This is a one-piece trial to decide whether the tile
world is worth repainting. Do not draw other furniture yet.

## Deliverable

| item | spec |
|---|---|
| file | `art-direction/incoming/trial-barracks/bunk.png` |
| size | exactly **32x60**, transparent PNG, binary alpha |
| placement | stands on one 32x32 tile: bottom edge is the floor line, the top 28 px rise into the tile behind |
| scale | same pixel size as the 04G figures (`art/chars48/`, branch `art/sprites-04g`); no resampling of old art |
| view and style | as the current bunk: seen from the front and slightly above, two berths and a ladder, same outline and light |
| shadow | none painted outside the frame's footprint |

The room uses the one file for all nine bunks. A character standing behind a bunk is hidden up to about the chest,
so the top berth and its posts should read clearly with a figure behind them.

Current art: `art/env32/Furnishings.png`, 32x32 cell at (384,96). The same bunk is painted into
`art/keep5/rooms/town/base.png`; leave that file alone, the game paints floor over it.

![the barracks now](examples/12-barracks-now.png)

## How it will be judged

Claude Code places the file at `art/trial/barracks/bunk.png` on branch `art/trial-barracks` and captures the room.
Erik compares it with a painted room. The smaller bunks added by the barracks upgrade are outside this trial.

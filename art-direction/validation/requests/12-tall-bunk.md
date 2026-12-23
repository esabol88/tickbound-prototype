# Trial: one bunk bed for the barracks, revision 2 (48x52)

**Status:** ready (revision 2). **Approval:** creative approval is Erik's; a delivered file is not approved by delivery.

## Why

The bunks are 32 px tall beside figures about 44 px tall. This is a one-piece trial to decide whether the tile
world is worth repainting. Do not draw other furniture yet.

## What changed

Revision 1 (32x60, `art-direction/incoming/trial-barracks/bunk.png`) met its spec, but the spec was wrong: one tile
is too narrow for a bed beside a 44 px person, so it reads as a ladder rack. Keep that file and deliver a new one.

## Shape reference

A grey blockout, shown x8. Follow its **size, proportions and camera** (front view, tilted 30 degrees down). Do not
trace its flat shading or use it as art. Make the ladder contrast clearly with the bedding; in grey it nearly vanishes.

![blockout](examples/12-bunk-blockout.png)

![blockout in the room](examples/12-bunk-blockout-room.png)

## Deliverable

| item | spec |
|---|---|
| file | `art-direction/incoming/trial-barracks/bunk-48x52.png` |
| size | exactly **48x52**, transparent PNG, binary alpha |
| placement | centred on one 32x32 tile: 8 px spill on each side, bottom edge is the floor line, top 20 px rise into the tile behind |
| scale | same pixel size as the 04G figures (`art/chars48/`, branch `art/sprites-04g`); no resampling of old art |
| view and style | as the current bunk: seen from the front and slightly above, two berths and a ladder, same outline and light |
| shadow | none painted outside the frame's footprint |

The room uses the one file for all nine bunks. The top berth should read clearly with a figure standing behind.

Current art: `art/env32/Furnishings.png`, 32x32 cell at (384,96). The same bunk is painted into
`art/keep5/rooms/town/base.png`; leave that file alone, the game paints floor over it.

![the barracks now](examples/12-barracks-now.png)

## How it will be judged

Claude Code places the file at `art/trial/barracks/bunk.png` on branch `art/trial-barracks` and captures the room.
Erik compares it with a painted room. The smaller bunks added by the barracks upgrade are outside this trial.

# Immediate environments and objects

- **[DIRECTED]** 32x32 world grid. Believable scale beside the captain. Same pixel density as characters.
- **[PROPOSED, D11]** Reference: the painted fortress (`art/painted`), whose bases sit exactly on a 4 px grid,
  the same pixel size as the captain drawn at x4. One 32 px world tile is then 128 canvas px.
- **[PROPOSED]** Tile furnishings (`art/env32`) are drawn 1:1 with the captain and stay valid in tile rooms.
- **[PROPOSED]** Height guide, in multiples of the captain (29 px):

| object | proposed | env32 today |
|---|---|---|
| door opening | 1.5-2.0 | painted doors 1.41-1.86 (file height, frame included) |
| chair, stool, table | 0.4-0.7 | stool 1.07, table 0.97: too big |
| barrel, crate | 0.6-0.8 | 1.10: too big |
| closed chest | 0.4-0.6 | 0.69 |
| bed (seen from the foot) | about 1.0-1.3 long | 1.03 |
| wardrobe, bookcase | 1.3-1.8 | 1.03: small |
| sword, held or lying | 0.6-0.8 | loose sword icon 0.97: too big |

The "today" column is measured (`../sprint2/boards/scale-*.jpg`); the "proposed" column is judgement about
real-world proportion for a 2.2-head figure, and needs the director's eye more than arithmetic.
Env32 furnishings are close to one tile whatever the object is, which is the main scale fault.

- **[PROPOSED]** New objects are checked on a board beside the captain before they are accepted.
- **[PROPOSED]** One stone treatment per building. Today six appear (`style-architecture.jpg`).

## Approved direction (2026-12-22)

- **[DIRECTED D11]** The painted fortress sets the immediate environment's pixel density; distant painted vistas are preserved.

Where an older [PROPOSED] line above disagrees, this section holds.

# SCYLD · The People of the Keep


## What changed

The four daily periods still set the pace. The 14 residents include three people who need recruiting. Each partnership has its own work time, conversation, restoration preferences and a practical effect. All can progress without the captain once the relevant conditions are met. A voluntary action saves one dawn. Hearing the last conversation makes the discovery usable immediately. Local walks use the existing character sheets and occupancy map. Distant journeys, sleep, reload and floor changes resolve to scheduled positions. The social layer has no separate currency, checklist or relationship meter.

## Direction and tuning

Edit data/neighbours.lua for jobs, voices, stages, meeting coordinates, project duration, incidental speech and aftermath. Resident IDs and recruit flags stay compatible with data/home.lua. src/life.lua owns prerequisites, movement, services, consequences, and the run.house.life save fields. src/home.lua integrates at refresh, period change, and dawn. src/houseview.lua draws both speakers. src/renew.lua draws the small environmental changes. main.lua updates visible travel. The underlying campaign, wall combat and exploration systems are inherited.

| Pair | Trigger | Time | Result |
| --- | --- | --- | --- |
| Osric and Ealhstan | First night | Library at night | Passage between the north shelves in library and chapel |
| Bram and Hild | Joinery and forge | Forge in afternoon | Exchange two stone or timber for two of the other at the cart once daily |
| Hanna and Asta | Cartwright and range | Morning in kitchen | Late meal at the range until the company is fed for the next assault |
| Wenna and Rusk | Garden and infirmary | Afternoon on roof | Restore up to five expedition health daily in the infirmary |
| Garmund and Cuthred | Working drill yard before loss of fifth wall | Morning in yard | Join patrols west of the well and keystone |
| Pell and Halvar | Restore lift | Afternoon by cellar lift | Summon lift from chest in quarters |
| Hrefna and Beorn | Both recruited | Morning at east stairs | Swap weapons before descending |

One survivor can finish work already started at half speed while prerequisites hold. Completed benefits survive their makers. Death changes the other resident's lines, and after the lessons the register names the dead. The roster art is reused. No extra sprite work was required.

## Verification and next action

Run lovec . --folk for the targeted checks or lovec . --survey for the full suite. The tests use controlled state for recruitment, deaths, sight, inventory and later unlocks. The survey includes the existing restoration, six-wall, winter and expedition checks. The first library visit also runs via the real route queue from the captain's room. Reports and captures go to the QA identity.

The schedule is discrete. Short adjacent journeys can be followed. Offscreen activity advances at dawn, even when skipping time. The survivor dialogue has two stages. No phone build or production integration is included. Next, observe an unprompted first evening, record whether the player follows a resident and later changes their route, and tune cues and timing before expanding the population.

# Scyld prototype

A LÖVE 11 prototype of the tick-budget loop and poise combat from the **Game Systems Design Bible**
(Claude Doc: https://claude.ai/artifact/WcdQHzT2HPjg6yyqsTdeMV). Every number comes from `data/`; every rule
matches a section of the bible. When the two disagree, the bible wins: fix the code.

## Run

- Play: `love .` from this folder (LÖVE 11.4 or 11.5).
- Tests: `lovec . --test` (exit code 0 = all pass). Without LÖVE, run `luajit tests/check.lua` from this
  folder (any LuaJIT or Lua 5.1); it also exits with 0 when every test passes and 1 when any fails.

Title screen: **1** The Crypt (explore, find the iron key, clear every enemy), **2** Arena (waves; death ends the run) **3** Siege (hold two walls and a keep against three waves; **T** falls back between waves) or **4** War board (the pass seen from the side, six walls from the keep on the left to the plain on the right, with a killing ground in front of each wall after the first. Each company is drawn as a crowd of its men under its recruit's crest; the roster along the bottom shows each recruit's portrait, in the order their companies stand. Before a wave, drag a company or its card anywhere, and drag fittings between walls. During a wave, a company may step once a round to the slot next to it (outlined in blue), or swap with the company there, for 1 order. A round plays back one exchange at a time; Space shows the rest at once. Keys: arrows choose, Enter picks up and places, A uses a leader's ability, F cycles a wall's fitting, O uses it, Space starts the wave or ends the round) or **5** Campaign (three sieges on the war board, and the days between them, which you play on foot in the fortress. The fortress starts as a ruin: bump a heap of stone in a ruined room to see what it could become, and restore it with resources and, for some rooms, someone who knows the work (a smith, a herbwoman, an old sergeant, each found on a task). Restored rooms make things or help your companies. Your recruits wait in the great hall: bump one to send them and their company on a task; the screen fades and they are gone until it ends. Bump your bed to sleep and end the day. The host returns on a random day inside the window shown in the panel; the sentries see it 2 days before (3 with the watchtower), and riders call everyone home. A siege starts from the fortress as you left it, and its dead and wounded stay that way. If the keep falls, you walk through the burning rooms you built) or **6** the chronicle of every fortress held or lost (kept in the LÖVE save folder as `chronicle.lua`).
In game, press **F1** for the controls.

## Where each rule lives

| Bible section | Code | Data |
|---|---|---|
| Time model | `src/game.lua` (`tick`, `chargeTime`, `canAct`, `decide`) | `data/globals.lua` |
| World space | `src/world.lua`, `src/fov.lua` | `data/terrain.lua`, `maps/` |
| Movement | `src/actions.lua` (`tryMove`, step/nudge/open_door/swap), `src/game.lua` (`updateVisuals`) | `data/actions.lua` |
| Actors | `src/actor.lua`, `src/rules.lua` (stat curve, derived stats) | `data/actors.lua` |
| Actions | `src/actions.lua` (`perform`, shapes, primitives) | `data/actions.lua` |
| Combat resolution | `src/combat.lua` (`hit`: the 11 steps) | `data/items.lua` |
| Resources | `src/game.lua` (`playerRegen`), `src/combat.lua` (`applyDamage`) | `data/globals.lua` |
| Status effects | `src/status.lua` | `data/statuses.lua` |
| Perception | `src/perception.lua`, `src/world.lua` (light, view, memory) | |
| AI brains | `src/brains.lua`, `src/path.lua` | `brain` field in `data/actors.lua` |
| Data schemas | `src/data.lua` (load-time validation) | all of `data/` |
| Content recipes | `src/rules.lua` (`threat`, `spellBudget`, `itemValue`) | `data/encounters.lua` |
| Game modes | `modes/dungeon.lua`, `modes/arena.lua`, `modes/siege.lua`; war board: `src/board.lua`, `maps/war_slice.lua`, `data/recruits.lua`, `data/abilities.lua`, `data/war_events.lua`, `data/fittings.lua`, `data/war_host.lua`, `data/champions.lua`; campaign: `src/run.lua`, `modes/fortress.lua`, `maps/fortress.lua`, `data/resources.lua`, `data/tasks.lua`, `data/rooms.lua`, `data/folk.lua`, `data/recipes.lua`, `data/gear.lua` | |
| Art direction | `src/render.lua` (tone-key shader, light step, memory, effects) | `data/sprites.lua`, `data/palette.lua` |
| Audio direction | `src/sound.lua` | `data/sounds.lua` |

Only `main.lua`, `src/render.lua` and `src/sound.lua` call `love.*`. The rest runs headless, which is what the tests use.

## Add content

- **Creature:** a row in `data/actors.lua` (brain chosen by name), a sprite pair `name_1` / `name_2` in
  `data/sprites.lua`, then check its level with the threat test. Place it in a map or an encounter.
- **Spell or power:** a row in `data/actions.lua` built from effect primitives. The budget test fails if its energy
  cost is more than 5 away from the bible's spell budget.
- **Item:** a row in `data/items.lua`; the budget test checks its value.
- **Terrain:** a row in `data/terrain.lua` and a legend character in the map.
- **Map:** a file in `maps/` with `rows`, `legend`, `start`, `actors` and `items` (0-based coordinates).
- **Game mode:** a file in `modes/` with `map`, optional `globals` (only keys listed in `tunable`), and hooks
  `on_start`, `on_tick`, `on_kill`, `on_death`, `check_victory`.
- **Sprite art:** draw in `data/sprites.lua` with the tone keys, or drop a 12×12 PNG with the same name into
  `art/sprites/` (black outline, greys 85/170/255 for tones 1–3, transparent background).
  `art/sprite_sheet.png` previews every sprite recoloured.

`src/data.lua` refuses to start the game if a row is missing a field or names a sprite, ramp, status, action or
item that does not exist.

## Not in the prototype yet

Overworld scale and travel, towns, shops and dialogue trees, smell tracking, saving and loading, durability effects,
the turret/caster/swarm brains, and most of the 14 statuses' sources (all 14 have decay and display; bleeding,
poison, aflame, wet, stunned, grappled and rot have working sources and effects).

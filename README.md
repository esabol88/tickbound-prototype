# Scyld prototype

A LÖVE 11 prototype of the tick-budget loop and poise combat from the **Game Systems Design Bible**
(Claude Doc: https://claude.ai/artifact/WcdQHzT2HPjg6yyqsTdeMV). Every number comes from `data/`; every rule
matches a section of the bible. When the two disagree, the bible wins: fix the code.

## One game (18 December 2026)

The siege game and the keep game are now one game. The title menu has:

- **Continue**: the keep, as you left it. The first time, a campaign from the separate Great Restoration or
  Winter Market build carries on here. Their own saves are never changed.
- **Campaign**: the prologue (The road to the fortress), or Begin at the fortress. Both lead to the keep: the
  Winter Market and the Great Restoration (MILESTONE.md, RESTORATION.md, MARKET.md, PEOPLE.md), with its six
  sieges in thirty days.
- **Siege Mode**: the Three Bells siege on its own.

How the pieces fit:

- `src/keepgame.lua` runs the keep in this window with its own LÖVE callbacks. Its guide (Esc) has a Title
  button that saves and comes back. Its save is `keep.lua` in the game's save folder.
- The keep's sieges open on the Muster and are fought on the Three Bells board. `src/bells/rules.lua` holds the
  keep's campaign rules beside the Three Bells rules: each siege's own waves, wounds that carry, the fallen, the
  great works' bonuses (recovery, drill, the braced line), the tunnel and the promise. Those sieges keep the
  keep's tuning (flood −3, hot walls +1 HP), and the Muster takes its whole company of eight.
- The earlier fortress campaign (`modes/fortress.lua`) is off the menu and kept for its tests: key 9 starts one,
  key 8 continues one.
- The keep's checks run from here: `lovec . --survey` (everything), `--restore`, `--market`, `--folk`,
  `--decor`. They use their own save folder.

## Run

- Play: `love .` from this folder (LÖVE 11.4 or 11.5).
- Tests: `lovec . --test` (exit code 0 = all pass). Without LÖVE, run `luajit tests/check.lua` from this
  folder (any LuaJIT or Lua 5.1); it also exits with 0 when every test passes and 1 when any fails.
- Bot: `lovec . --bot [runs] [strategy]` plays whole campaigns headlessly (`tests/bot.lua`) and prints how each
  went: sieges held, walls lost, captains fallen, rooms and stores. Strategies: `idle`, `builder`, `gatherer`.
- Board pictures: `lovec . --boardshots <folder>` plays the war board test in real time and saves screenshots of
  each command phase and of rounds as they play, and of pointing at an order, a band and a drag (`tests/boardshots.lua`).
- Smoke: `lovec . --smoke` opens the game and draws every screen a few frames (`tests/smoke.lua`); exit 0 if
  nothing failed to draw.
- Browser and phone: every push builds the game for the web and puts it on GitHub Pages. `main` plays at
  https://esabol88.github.io/tickbound-prototype/ and any other branch at `.../b/<branch>/`. The link is in
  the summary of each run of the Web build workflow. Turn the phone sideways. A tap is a click; the buttons
  round the edge press Space, Enter, Esc and the other keys (Keys opens the rest, Arrows shows a pad).
  Build it yourself with `web/build.sh` (needs Node), then serve `web/dist` with any web server.
- Playtest by text (for a browser agent such as ChatGPT's, or a script): add `?playtest=1` to the web address.
  A panel beside the game shows the state as text (place, goal, a map, who is near, the open popup) and takes
  commands: `n`/`s`/`e`/`w` [count], `wait`, `choose <n>`, `type <text>`, `enter`, `esc`, `key <name>`, `help`.
  On the desktop, `lovec . --playtest` does the same through `playtest_in.txt` and `playtest_out.txt` in the
  save folder (`src/playtest.lua`). If a program cannot write to the save folder, give it its own:
  `lovec . --playtest-dir <folder>`. At start the game writes `playtest_ready.txt` there, naming the folder it
  listens in. Every answer starts with `SEQ <n>`, counting up, so a fresh answer is never confused with an old one.
  Cheaper commands: `choose <words>` picks the option whose label holds them; `go <name>` walks to someone and
  talks to them; `to <x> <y>` walks to a tile and steps into it; `fight` attacks the nearest enemy until none is
  in sight; `brief` makes every answer only the lines that changed (`state` still sends everything).
- Start the prologue at one chapter: `lovec . --chapter <1-5>` (with a fixed seed), for a short playtest of it.
  `tools/pt.sh <folder> "<commands>"` sends commands to a running `--playtest-dir` game and prints the answer.
- Replay a written playthrough: `lovec . --route tests/prologue_route.txt --chapter 1` plays the whole prologue,
  inn to day 1, through the same bridge, and exits 0 if it got there or 1 with the step that failed
  (`src/route.lua`). Run it after any change to the prologue: it costs nothing.

### Playtesting, cheapest first

1. **No tokens:** `lovec . --test` (the simulations) and the route above. They catch broken paths and balance.
2. **One read (a few thousand tokens):** `tools/playtest.sh transcript <1-5|all>` writes what a player saw and
   did to `playtests/transcript-<n>.txt`; the `playtest-reader` agent (`.claude/agents/`) reads it once and
   reports in 100 words. The default after any change.
3. **Every choice at once:** the `playtest-chooser` agent reads a transcript and its route, writes its own
   route with its choices, and `tools/playtest.sh replay <file> <n>` plays it. For duels and conversations.
   Garmund's duel draws the same luck whatever you answer, so a plan made from a transcript meets the same duel.
4. **Live, for new maps and systems only:** `tools/playtest.sh live <n>`, then the `playtest-player` agent,
   at most 8 turns, with `brief` answers.

### The web build

- It is LÖVE 11.4 compiled to WebAssembly by [love.js](https://github.com/Davidobot/love.js) (MIT), in its
  compatibility mode, so it runs on any host without special headers.
- It runs Lua 5.1, not LuaJIT. So no `goto`, and `load` takes a function, not a string. CI runs the tests
  under both, so a slip shows up there.
- It includes the Mini Medieval pack (CC BY 4.0, with attribution in `art/minimed/license.txt`). If the pack
  is absent, tiles fall back to a plain grey square (`Render:missingSheet`).
- Canvases ask for 8 bits a channel (`Render.newCanvas`). WebGL 1's default is 4, which bands the light.
- The chronicle saves in the browser, on that phone only.

## What's on the title screen

- **C Continue**: the campaign under way, saved each morning (only shown when there is one).
- **5 Campaign**: three sieges on the war board, and the days between them on foot in the fortress. It asks for
  your captain's name, then offers **P The road to the fortress** (the prologue, `modes/prologue.lua`: about half
  an hour, five chapters, ending in a one-wave siege) or **F Begin at the fortress** (skip it; nothing the campaign
  needs is lost). Art the prologue lacks is a purple placeholder square.
- **6 The chronicle**: every fortress held or lost, kept in the LÖVE save folder as `chronicle.lua`.
- **T Tests**: small modes that each test one system: **1** the Crypt (explore, find the iron key, clear every
  enemy), **2** the Arena (waves; death ends the run), **3** the Siege on foot (two walls and a keep, three waves;
  **T** falls back between waves), **4** the War board (one siege on its own).

In game, press **F1** for the controls.

### The campaign

- The fortress fills a mountain pass: the keep and the inner town behind the sixth wall, and the ground between
  the walls running north to the first. It starts as a ruin.
- Bump a heap of stone in a ruined room to see what it could become, and restore it with resources and, for some
  rooms, someone who knows the work (a smith, a herbwoman, an old sergeant, each found on a task). Restored rooms
  make things or help your companies.
- Your recruits wait in the great hall: bump one to send them and their company on a task; the screen fades and
  they are gone until it ends. Bump your bed to sleep and end the day. On the first day the side panel says what
  to try next.
- The host returns on a random day inside the window shown in the panel; the sentries see it 2 days before (3 with
  the watchtower), and riders call everyone home.
- A siege starts from the fortress as you left it, and its dead and wounded stay that way. Every wall the host
  takes stays lost for the rest of the run: on the board no one can stand on it and the next siege starts at the
  first wall still held; in the fortress its ground is scarred, the gate of the first held wall is barred, and the
  rooms behind it (the watchtower, the drill yard) and any hiding places there are lost with it.
- The fortress hides things: each run chooses which of its hiding places are real (`maps/fortress.lua` secrets,
  `data/finds.lua`).
- If the keep falls, you walk through the burning rooms you built.

### The war board

- **The picture.** The pass seen from the side: six walls from the keep on the left to the plain on the right,
  with a killing ground in front of each wall after the first. One figure stands for each unit: a company is its
  captain under the company's standard, a band one clan soldier (a champion's band its champion under a red
  flag). The roster along the bottom shows each recruit's portrait, in the order their companies stand; during a
  wave it shows only the companies at the wall under attack.
- **Strength** is a row of pips, not numbers. A blow takes 1 pip, or 2 with an edge. Each kind has an edge against
  one kind of foe: spears against the band on the ladders, archers against bowmen, pikes against hounds, axes
  against bands crossing the killing ground; the host's axemen against walls, its bowmen and hounds against anyone
  in the open. Armour turns edges aside; a champion's blows take a pip more; a forged weapon, or 3 days of drill,
  gives an edge against every foe.
- **Breaking.** A company that loses its last pip breaks, and its captain is carried off wounded; broken again
  before the end of the next siege, the captain dies (the infirmary heals wounds between sieges).
- **Seconds.** Before a wave a company may take another as its second (S): their pips add up, the second's order
  becomes its own (S during a wave), and both captains share its fate.
- **Moving.** Before a wave, drag a company or its card anywhere, and drag fittings between walls. During a wave, a
  company may step once a round to the place next to it, or swap with the company there, for 1 order. Holding a
  company (drag it, or Enter) makes the places it can take blink, and shows it, and any company it would swap
  with, where they would stand, with the round as it would then go. Enter or a click puts it down; Esc or the
  right button lets go.
- **Melee strikes only what is next to it.** On the walk only the company in the outer place (the vanguard)
  reaches the band on the ladders, and that band fights it back (axemen hack the wall instead), so rotate a fresh
  company into the outer place when the vanguard tires. On the killing ground only the company nearest the enemy
  fights.
- **Plan, then watch.** The rules have no rolls, so the board shows the round before you fight it
  (`Board:forecast`): pips it will take blink (on the units, the roster, the wall and the keep in the head), a
  company it will break says BREAKS, and each unit carries a chip with what it does (a sword, bow or axe and its
  blow; a ladder with the rounds until the band is up, or "!" when it gets up this round; a dash for a company
  with nothing to strike; a shield for a blow turned aside). Point at a unit for lines to what it strikes and
  what strikes it. Point at an order and the board shows the round with that order given, and the orders it
  would spend blink. An order that cannot be given says why on its card (Used, Need 2, No target), and a refused
  one says why on the board. Fight plays the round one action at a time, each with its caption, and goes on by
  itself (longer on a company breaking or a band on the wall); Space hurries it, Enter skips the round. A
  company that only waits gets no action of its own: its chip said so before the round.
- **Ladders.** Each ladder's place on the walk carries its number, and the band on that ladder stands under the
  same number at the foot of the wall.
- **Keys.** Arrows choose, Tab the next company (Shift: the one before), Enter picks up and places, A uses a
  captain's order, S its second's (before a wave: chooses a second), M mends the wall, F cycles a wall's
  fitting, O uses it, Space starts the wave or fights the round. Esc lets go of a held company, or skips a round
  playing; to leave a siege under way press Esc twice (R twice to restart). F5: sound on, effects only, off.
- **Sound.** Every action has its sound, made by the synth in `src/sound.lua` from `data/sounds.lua` (any entry
  can name a recording to use instead): the clash and the men falling in the cutaway, volleys, ladders, the axes
  on the wall, oil, the keep, a company breaking, the host's drums, the wind, and a horn when a wave starts and
  when it is beaten.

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
| Game modes | `modes/dungeon.lua`, `modes/arena.lua`, `modes/siege.lua`; war board: `src/board.lua`, `maps/war_slice.lua`, `data/recruits.lua`, `data/abilities.lua`, `data/war_events.lua`, `data/fittings.lua`, `data/war_host.lua`, `data/champions.lua`; campaign: `src/run.lua`, `modes/fortress.lua`, `maps/fortress.lua` (generated by `tools/genfort.py`), `data/finds.lua`, `data/resources.lua`, `data/tasks.lua`, `data/rooms.lua`, `data/folk.lua`, `data/recipes.lua`, `data/gear.lua`; beyond the fortress (the roads out of the gates, the delve below): `src/expedition.lua` (the maps), `modes/expedition.lua` (the mode while away), `src/run.lua` (`passWatches`) | `data/globals.lua` (`trip_*`, `delve_*`, `run_watches_per_day`) |
| Art direction | `src/render.lua` (world tiles and their light shader; tone-key shader for the war board, portraits and icons; light step, memory, effects), `src/render/panel.lua` (side panel, log), `src/render/menus.lua` (frames, popups, start menu), `src/render/board.lua` (the war board), `src/render/vista.lua` (the lookout from the battlements), `src/render/atmos.lua` (light pools, the grade for each setting, vignette, shadows, wall shade, floor marks, embers, smoke, dust, snow, breathing) | `data/tiles.lua` (world tiles from `art/minimed/`), `data/keepset16.lua` (the keep's furniture and set dressing, from `tools/drawkeep16.py`, with the props from `tools/drawprops16.py`; the map's `decor`), `art/hero/captain16.png` (the hero, hand-drawn by `tools/drawhero16.py`), `art/hero/captain32.png` (the hero at 32 px, cut by `tools/cuthero32.py`, his cape plain red; carrying Freawyn and wounded beside it, from `tools/cutpeople32.py`), `art/crowd/` (Erik's crowd: villagers, the keep's soldiers and the host's clansmen who walk and run, from `tools/importcrowd.py`, `data/crowd.lua`; the prologue's nameless, the fortress's residents, and the men in each company and band on the war board), `art/people32/` (the prologue's eight in the first captain's style, from SCYLD-Eight.zip by `tools/importeight.py`, sources in `tools/atlas_src/people/eight/`; `data/tiles.lua` `TL.drawn32`; the earlier finer sheets are kept in `tools/atlas_src/people/v2/`), `art/ui16/frames.png` (the interface frames and the recruit mark, from `tools/drawframes16.py`; the gold sheen and the diamond cursor are drawn in `src/render/menus.lua`), `art/board16/portraits.png` (every face in popups and on the war board, from `tools/drawportraits16.py`), `data/roster.lua` (the pool of characters to draw from: 73 people, each a 32 px sheet in `art/roster/` and a painted portrait in `art/roster/portraits/`, imported by `tools/importroster.py` from SCYLD-Roster-Complete.zip; the named people and the residents take their figures from it, and a person without their own painting shows their figure's portrait), `data/sprites.lua`, `data/palette.lua`, `art/fonts/` |
| Audio direction | `src/sound.lua` (synth, recordings, ambience; no music) | `data/sounds.lua`, `audio/` (from `tools/audio.py`) |

Only `main.lua`, `src/render.lua` (and `src/render/`) and `src/sound.lua` call `love.*`. The rest runs headless, which is what the tests use.

## Add content

- **Creature:** a row in `data/actors.lua` (brain chosen by name), a tile in `data/tiles.lua` `sprites` and a
  sprite pair `name_1` / `name_2` in `data/sprites.lua`, then check its level with the threat test. Place it in a
  map or an encounter.
- **Spell or power:** a row in `data/actions.lua` built from effect primitives. The budget test fails if its energy
  cost is more than 5 away from the bible's spell budget.
- **Item:** a row in `data/items.lua`; the budget test checks its value.
- **Terrain:** a row in `data/terrain.lua`, its tile in `data/tiles.lua` `terrain`, and a legend character in the map.
- **World tiles:** `data/tiles.lua` names a 16×16 cell (an entry's `hd`, or an entry on an `art/` sheet) in one of
  our own sheets, drawn at twice its size (`ZOOM` in `src/render.lua`). A test fails if anything would still be
  drawn from the old 8 px pack. Walls and the mountain are drawn from their neighbours (a border on top, a face where open ground lies
  south); objects stand on the ground next to them unless the tile says `on`. A tile with `blank` draws a marked
  placeholder: art we still have to make (the well, the shrine, the memorial, the crack, the key, the coat, the
  shield, the cold brazier).
- **Map:** a file in `maps/` with `rows`, `legend`, `start`, `actors` and `items` (0-based coordinates).
- **Game mode:** a file in `modes/` with `map`, optional `globals` (only keys listed in `tunable`), and hooks
  `on_start`, `on_tick`, `on_kill`, `on_death`, `check_victory`.
- **Sprite art:** draw in `data/sprites.lua` with the tone keys, or drop a 12×12 PNG with the same name into
  `art/sprites/` (black outline, greys 85/170/255 for tones 1–3, transparent background).
  `art/sprite_sheet.png` previews every sprite recoloured.

`src/data.lua` refuses to start the game if a row is missing a field or names a sprite, ramp, status, action or
item that does not exist.

## Credits

- Colours: Mini Medieval by VEXED (https://v3x3d.itch.io/), the paid pack the prototype started with. Its files
  are no longer in the repository (they were in its history before the overnight pass: keep the history out of
  any public copy); our art still uses its palette.
- All art is our own, the 16 px set, in Mini Medieval's colours,
  drawn as text grids by scripts: the hero (`tools/drawhero16.py`); the keep's floor, walls, door, bed and
  brazier (`tools/drawroom16.py`); the world's ground, walls, objects, items and resource icons, with
  grass edges that spill onto the ground beside them (`tools/drawtiles16.py`, which also writes
  `data/tiles16.lua`); the war board's walls, ground and keep in side view (`tools/drawboard16.py`), its
  soldiers (`tools/drawtroops16.py`), the captains' faces (`tools/drawportraits16.py`) and its interface icons
  (`tools/drawui16.py`); the start menu's wordmark and icons
  (`tools/drawtitle.py`; the wordmark is set in Bookman Old Style Bold from the system's fonts, a placeholder);
  the bellwarden, the steppe khan and the Uniter, from their pose sheets
  (`tools/drawfolk16.py`; not yet in the game); the captains, the folk, the host's
  warriors, the cultist and the lantern bearer, all on one body dressed per person (`tools/drawpeople16.py`);
  the hounds, the rat, the spitter and the stone sentry (`tools/drawbeasts16.py`); the woods beyond the gates,
  drawn as walls of pines (`tools/drawtiles16.py`). `tools/figure16.py` holds
  what the figures share, including the finishing pass every figure gets (outlines that take the colour they
  bound on the lit side, a rim of light along the top, a bob in the step and a dip into a blow).
- Fonts: [Atkinson Hyperlegible](https://github.com/googlefonts/atkinson-hyperlegible) by the Braille Institute of
  America, for everything you read, SIL Open Font License 1.1 (`art/fonts/AtkinsonHyperlegible-OFL.txt`);
  [Cinzel](https://github.com/NDISCOVER/Cinzel) by the Cinzel Project Authors, for headings, titles and the start
  menu, SIL Open Font License 1.1 (`art/fonts/Cinzel-OFL.txt`). Numbers in headings are set in Atkinson Bold,
  because Cinzel's 1 reads as a capital I.
- The interface look ("gilded night": ink windows, thin gold rules with diamond corners, a gold sheen on the
  chosen option) is our own drawing after the menus of HD-2D console RPGs; no art from any game is used.
- Siege voices (`audio/sfx/`, rendered by `tools/audio.py`), both CC0 from OpenGameArt:
  [Male Grunt/Yelling sounds](https://opengameart.org/content/male-gruntyelling-sounds) by HaelDB, and
  [Crowd Shouting/Speaking Ambience](https://opengameart.org/content/crowd-shoutingspeaking-ambience) by StarNinjas.
  The war drums are our own, synthesised by `tools/audio.py`.

## Not in the prototype yet

Overworld scale and travel, towns, shops and dialogue trees, smell tracking, saving and loading, durability effects,
the turret/caster/swarm brains, and most of the 14 statuses' sources (all 14 have decay and display; bleeding,
poison, aflame, wet, stunned, grappled and rot have working sources and effects).

The start menu's painting of the fortress at dusk (`art/title/backdrop.png`) is the owner's own, scaled to the
canvas with a 64-colour palette.

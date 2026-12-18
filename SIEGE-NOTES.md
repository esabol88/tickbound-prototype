# The Three Bells siege in the campaign (branch `siege-three-bells`)

The campaign's sieges now play on the Three Bells board ("Hold until dawn", SCYLD-Siege-Handoff.zip), in place of
the war board. The supplied resolver and board are ported as they were; everything else is adaptation to the
real game. Nothing on this branch is merged, pushed or published.

## What changed

| File | Change |
|---|---|
| `data/bells.lua` | The demo's `data/bellwar.lua`, unchanged: walls, spans, archetypes, traits, last words, formation, seven waves. |
| `src/bells/rules.lua` | The demo's `src/bellwar.lua`. Unchanged but for: `W.new` also takes `front` (first standing wall) and `form` (the heroes present, with recruit ids); `W.align`/`W.reinforce` exported for loading a save; the flood toggle and the pipes moved here from the board as `W.toggleFlood`/`W.knock` (same code). |
| `src/bells/board.lua` | The demo's `src/field.lua`. Unchanged but for its requires, a `B.saved()` call after the orders change and after a round, and the two buttons calling the moved actions. |
| `src/bells/host.lua` | Replaces the demo's `src/three.lua` stub: `B.r` is the run, `B.sfx` the game's sound, `B.after` the campaign's outcome hook. |
| `src/bells/campaign.lua` | New. Roster mapping, unlocks, the starting wall and formation (`Run:bellsState`), the result applied to the run (`Run:afterBells`), and a saved siege's migration (`Run.migrateBattle`). |
| `src/run.lua` | The end of a siege factored out of `afterSiege` into `Run:closeSiege(reached, fell)`, shared by both boards (old board unchanged: the campaign bot plays it as before). A saved siege is migrated on load. |
| `main.lua` | "Man the walls" opens the new board; while it is up it has update, draw, mouse and keys to itself; the run saves with the orders in hand (and on quit); Continue puts you back on the walls; `--old-board`, `--bells-fixture`, `--profile`, `--bells-verify`, `--bellsplay`; a Tests menu entry ("Three Bells siege", key 7). Also fixes a bug that was already there (see below). |
| `modes/fortress.lua` | One line: the bed's popup exported for the playthrough test. |
| `art/bells/` | The demo's art (portraits, walls). The fonts it uses were already in `art/fonts` (same files, licences included). |
| `tests/run.lua` | 14 new tests (below). |
| `tests/bellsplay.lua` | New: a campaign siege played through the real trigger; and the demo's `--verify` through the Tests-menu board. |

## How it maps onto the campaign

- **Heroes are the recruits who are actually here.** Garmund = `aldo`, Osric = `tam`, Ealhstan = `hesk`,
  Hrefna = `sella`, Cuthred = `cuthred`, Beorn = `bram`. Hrefna and Beorn come with recruiting them (the
  prototype's `sella`/`bram` unlocks). The dead and the absent are never seated. The prototype's surgeon and
  Halvar are no one in this game, so they appear only with `--bells-fixture reference`.
- **Recruits with no hero on this board sit the siege out**: Freawyn, Brand, Eormen, Eadburh. (Proposal 1.)
- **Unlocks the fortress has no counterpart for yet are off**: west stair, flood chain, warm walls, pipes.
  (Proposal 2.) `--bells-fixture stair,flood,firelit,knocked` turns them on for testing.
- **A later siege starts at the first wall still standing.** The prototype's formation is moved up by the walls
  already lost; a post off a narrower wall's span gives way to the nearest free post. The host's lanes line up
  with that wall, and the round's wave is spawned.
- **The result is applied once.** Heroes who fell die with their recruits and are cut into the stone. Walls lost
  are `front - 1` in all, and only newly lost walls (with the rooms behind them) change the run. "Lost" (front 7)
  loses the campaign. "Dawn" and "The captain fell" (Black Swerting killed: the defenders win) end the siege
  held, and the campaign goes on to the next siege or is won. The siege leaves the save in the same step.
- **Saving.** The orders in hand are written with the run after every order and every round, and on quit.
  `run.battleVersion = 1`; a save without it, or with damaged fields, is mended with safe defaults (or dropped,
  if nothing is left to keep). Quit during a round's playback: Continue gives back the orders from before the
  round, and Space plays the same round again. Quit with the result on screen: it is applied when you click
  "Walk the keep at dawn", once. Existing campaign saves (`SAVE_VERSION 1`) load as before.
- **Kept as it was**: the fortress, exploration, recruiting, stories, the prologue, campaign timing, upkeep and
  the three sieges. Not imported: the three-day limit, the compact hall, any duel system.

## Evidence

- **Parity with the supplied resolver**: the demo's `src/bellwar.lua` and ours, run side by side on random legal
  orders (6 unlock sets x 40 seeds): 240 sieges, 1,656 rounds, identical states and frames every round.
- **The demo's own check** (`lovec . --bells-verify`, through the Tests menu's board): "Baseline PASS",
  "All unlocks PASS Dawn", as `lovec demo --verify` prints.
- **Tests** (`lovec . --test`): 123 pass. New: the demo check; moves and swaps; the retreat lock and the stair;
  an empty wall cascading; arrows (bows and Hrefna); flank attacks with Cuthred's guard; healing (surgeon, warm
  walls); the enemy leader's death; simultaneous deaths with both last words; every unlock (Hrefna, Beorn, flood
  once, pipes); the roster mapping; a later siege from a lost wall; the result (fallen, newly lost walls, Lost,
  Dawn, captain fell); save and reload, and broken or newer saves.
- **Played through a real campaign siege** (`lovec . --profile bells --bellsplay <folder>`): a new campaign, the
  bed slept in until "The host is at the walls", "Man the walls", then the siege with the board's own clicks and
  keys: a move and Z undo; Tab; wall navigation by keys, wall numbers and "Back to the fighting"; a smaller
  window (clicks still land); save and Continue with orders in hand; quit mid-playback and Continue; every frame
  kind seen (Volley, Clash, Flank, Recovery, Flood, death, fall); the result; reload with the result pending
  (applied once, on the button); reload after it (nothing twice); then the next siege. Run with our real roster
  (lost: Garmund, Osric and Ealhstan fall, five walls lost, campaign lost), and with `--bells-fixture
  reference,stair,flood,firelit,knocked` (both sieges held by killing Black Swerting; the pipes and flood buttons
  clicked). Screenshots are in the evidence folder next to the build.
- **The old board** still works: `--old-board` makes "Man the walls" open it (played through the same trigger),
  the Tests menu still has it, and the campaign bot played nine campaigns on it without an error.
- **Smoke test** (`--smoke`): 28 screens draw without an error.

## Set pieces (added 2026-12-17, at Erik's request)

The supplied board had no cinematics; the old war board's are back on top of it, display only:

- **Company close-ups** (`src/bells/scenes.lua` picks, `src/bells/scenebook.lua` draws): before a Clash that
  decides something, the hero's company (their prologue figure, or a keep soldier, with crowd men) charges the
  host's band (crowd clansmen) on the old duel backdrop; men fall as the blow took them; each side's loss shown.
  Shown for the siege's first clash, a company broken, a hero killed, or a hero losing 40% at once; at most one
  set piece a round, and not two close-ups running unless someone died.
- **Champions clashing**: when a hero meets Sixfingers or Black Swerting, their painted portraits face each other
  (each turned as needed: the hero on the left looks right, the champion on the right looks left), with the old
  duel picture for what happened (blade clash, clean hit, counter, killing blow). Automatic, no choices. Shown the
  first time a hero meets that champion, and whenever either falls.
- **The round's line and a horn** as each wave comes up ("Round 3 · Axes and Sixfingers come up to The
  Gatehouse"); in round 1 it also tells the lines the campaign's stories set for this siege.
- Wall falls and hero deaths keep the board's own screens (the fall, the portrait with last words).
- Everything is read from the resolver's frames, so it shows what happened and changes nothing (the demo check
  still passes with every scene skipped). Space, Enter, Esc or a click skips a set piece.

## The board's layout (2026-12-17, after Erik's example UI)

- Full width, no side panel. The walls I to VI are a row of tiles along the foot of the field: lost walls
  crossed out, the front in gold with a marker, the wall in view in teal, a diamond for each hero standing on it.
  Click a tile (or Up/Down) to look along the walls.
- A bar along the bottom: the hint on the left; Flood and Pipes when you have them, Undo, **Preview** (was
  "Hits"; Tab) and End turn on the right. While a round plays, the bar says what is happening.
- Between the two walls in view: "Hold until dawn", the goal, and the forecast (who falls, walls lost).
- A skull beside anyone the forecast says will fall this round, ours or the host's, before you commit.
- Select a unit, or point at one, and a card opens beside it: portrait, attack and health, trait; for heroes the
  wall they hold, whether they have moved, where they can't go back to, hot walls; for everyone what the
  forecast says this round does to them.
- Arrows fly in a volley: the host's bows at the hero opposite, Hrefna's down her lane from the wall behind.
- Portraits on the board are drawn as painted; only the champions' clash turns them to face each other.

## Letting the art breathe (2026-12-17)

- No bottom bar and no standing hint: Undo, Preview and End turn sit in the bottom-right corner over the art
  (Flood and Pipes above them when you have them), with a word above when a round plays or an order is refused.
- The goal ("Hold until dawn", and how) is in the header's right corner; the forecast line is gone (skulls show
  who falls; a wall the forecast loses has a thin red outline on its tile).
- Posts show only while a hero is being placed, and only where they can go. No name plates (the card names
  everyone); attack and health as a sword and a heart.
- The host behind its front rank: rows of swaying silhouettes with spear points and a few banners.
- The company close-up runs in, strikes (a lunge and lean, a slash arc, sparks where the lines meet; the host a
  beat later), and the aftermath: the hit side knocked back a step and flashing, the dead toppling.

## Second clean-up pass (2026-12-17)

- Header: the round, the wall, and "Hold until dawn · 7 rounds, or kill Black Swerting". No wordmark.
- No wall numerals at the wall edges; the wall tiles show only while orders are given.
- No round banner. The only line the board puts up is what it can't show: the campaign's story lines for the
  siege, as it opens (nothing when there are none).
- Set pieces: one headline each (no wall names, tags, name boxes or closing line). No playback word in the corner
  and no "Click to continue" on the death screen.
- Attack and health use the game's own 16 px pixel icons (sword, heart) at 3x.
- The host's new ranks rise out of the horde into their posts, lane by lane, with a small overshoot and a puff of
  dust, at the siege's start and whenever a wave joins (ranks still standing stay put).

## The Outworks pack (2026-12-17)

From Erik's Scyld-Outworks.zip; what was used is in art/outworks (with the pack's manifest), drawn by
src/bells/scenery.lua at one scale (1184/1536):
- The field: the ground, the two ramparts in view (rear and front drawings), the banners stirring (16 frames), the
  braziers burning (flame, a pulsing glow that dims toward dawn, embers rising), three fog bands drifting, three
  depths of snow with a gust every 19 s, and the first grey light coming up round by round (the pack's curve).
- The host: the pack's three ranks of strips below the front wall, each drifting and swaying on its own, their torches
  lit; it surges a little as a wave rises into its posts and as a wall falls.
- A wall falling: the pack's 20-frame collapse where the wall stood, a shake, then the view eases back a wall over
  the rubble (the host stays put and covers it), then the word of it in a band between the rows. The fall frame
  takes 3.2 s (it was 1.3) and a click still skips it.
- Cards: the pack's frames, its 32 px sword, heart and skull (the skull beats slowly). A selected hero bobs; a blow
  stops play for 85 ms, flashes the portrait and pops its number up; the fallen go grey and shed ash.
- The header, the buttons and the wall tiles use the pack's plates.

Not used (on purpose, for now): the mountains, keep and gate (the gate would show only behind wall VI), the pack's
eight portraits (the board shows our roster), the split horde rows for the weapon wave, the single raider cutouts
and the separate gear, the static concept plate, the preview and the video. The demo's walls picture
(art/bells/walls.png) is no longer drawn. A new test switch, --bells-fall <folder>, photographs a wall coming down.

## Art round 2 (2026-12-17)

From Erik's SCYLD-Siege-Art-Round-2.zip, by its INTEGRATION.md: the pack in art/siege2, its loader as
src/bells/siege_art.lua (as supplied).
- Flood: the surge, the churn and the drain (3.2 s, its own clock; a click still skips it), a splash on each band of
  the host as the crest reaches its lane, the damage popping from that moment.
- Blows on the board: a slash, then an impact (a heavy hit on a kill, blood now and then), between the portrait and
  its frame. Healing: a glow. A kill on the board: the portrait burns to ash.
- Volleys: the pack's arrows and trails along the same paths, a thunk where they land.
- Targeting: for the unit selected or under the pointer, gold arrows to whoever it strikes this round, red from
  whoever strikes it, a bright skull arrow where the blow kills, dashed for bows. The resolver now notes who
  struck whom (frame.hits, display only: outcomes are unchanged; the demo check and the tests still pass).
- Close-ups: the rank and file use the company sheets (run, strike, hit, death; the dead fall prone), dust kicked up
  in the charge, the pack's impacts where the lines meet; the named heroes keep their own figures, with a slash.
- Champions: speed lines behind the portraits, a ring and the clash over the painting's point of contact.
- Outcomes: the death card's portrait burns away to ash; a win brings the sun up over the walls (the word of it
  waits 1.8 s, over a lighter veil); a loss shows the keep's gate giving way, the host at the wall, before the word
  of it (1.4 s). All three use the pack's panel.
- Posts: a lit standard where the selected hero can go. Hover cards, the story line: the pack's panels. Pipes: an
  echo running through the wall when they are knocked (cleared on undo).

## The Muster (2026-12-18)

From Erik's SCYLD-Siege-Art-Round-4-Muster.zip (art/siege4, its helper muster.lua as supplied plus one accessor,
M.manifest). The screen is src/bells/muster.lua; a new siege opens on it (main.lua startSiege, the standalone zip).
- Choose up to six (data/bells.lua cap: a new number to tune; the siege was balanced for eight). The company starts on
  the posts the campaign gave it, up to six; click a card to choose it or send it back.
- Walls from this screen (Erik): the posts of the first two standing walls, lane by lane as on the board (lanes off a
  wall's span are capped). Click a chosen hero's post, then another, to move or swap; right-click sends one back. The
  host's first troops show over the front wall's posts.
- The scroll bar (Erik): past eight recruits the company scrolls (wheel, drag the thumb, or click the track).
- What comes: the captain veiled then revealed, the sub-captain, the host by type with counts and threat (troops x
  attack: 1 under 12, 2 under 20, 3 from 20), the troops arriving each round and the largest wave.
- Matchups shown from the abilities: Garmund strong against Spears, Halvar against the captains, Hrefna weak against
  Shields. More pairings are Erik's to add.
- No title in the header (Erik): its cartouche shows how many are chosen.
- Muster closes the gates; the board opens behind them. Test runs and programmed playtests skip the Muster.
- Erik's notes (2026-12-18): any hero on any post of any standing wall, his call (a wall left empty falls when the
  host reaches it). Tabs for all six walls with how many stand on each; drag and drop (onto a post, or a wall's tab
  for its first free post; off the posts to send back), or click a hero then a post; double-click for the shown
  wall's first free post. Placed cards show their wall. The hover line repeats no ability. The 6 and 8 frame loops
  (the captain's embers, the Muster button's sheen, candles, hearth) now fade frame into frame.
- The main menu is cut to Continue, Campaign, Siege Mode (the Three Bells siege test) and Quit.
  The other test modes are off the menu but their title keys (1 to 4, 6, 0) still start them, for the smoke test.
- Erik: the Muster's loops still lagged. The frame rate was a steady 60; the pack's ember aura scatters its sparks
  afresh in each of its 8 frames, and its button sheen jumps 30 px a frame, so no blending can make them move. Both are
  drawn in code now (embers rising and swaying on their own clocks; one band of light gliding over the button), the
  aura's glow kept as one breathing frame. The strips are warmed on entry (the first use of one was a 0.1 s hitch).
- Walls falling one after another (no one holding the next): the resolver gives one fall for the lot; the board plays
  each wall's fall in turn, the later ones at twice the pace (board.lua cascade). Its banner shows only while
  defenders wait on a wall further in (Erik: before a loss it says nothing the fall does not): "No one holds <wall>",
  then "The host comes on to <wall>" at the wall they hold.
- The death's ash fades frame into frame and out as its last frame comes, so it no longer hangs at the end.
- Muster needs at least one hero on the front wall (Erik): until then the button is greyed, the header says which
  wall, and pressing Muster shows that wall's posts with its tab flashing.
- The weapon icons are on the board's cards too (rimmed teal for heroes, red for the host); my drawn bow is retired.

## Art round 3: the seven watches (2026-12-17)

From Erik's SCYLD-Siege-Art-Round-3.zip: art/siege3 with its own helper (art/siege3/watch.lua, as supplied).
- The close-ups, the champions' clash and the dawn after a win stand on the walk at the round's hour: nightfall,
  night, deep night, small hours, false dawn, blue hour, dawn (sky, far, mid, stage; stars, clouds, campfires; the sun
  and its beams in round 7). The troops' feet moved down onto its walk.
- The board takes the watch's light (one grade plate a round, cross-faded as the round turns) and its braziers' warmth.
- The header: the tracker (moon to sun), the wall's name in its cartouche, the goal in its plate.
- All lettering is the pack's bitmap faces (carved display and gold for titles, the body face with its shadow).
- Numbers are drawn: wound, host and heal colours, a slash behind, a punch-in. The close-ups show the blow's cost
  as a number and a stamp (broken, fallen, holds) in place of the words. Headlines sit in the ribbons (company,
  champion). A wall's fall drops the breach banner. The captain's crown is the pack's.

- Erik's notes on round 3 (2026-12-17): lettering back to Cinzel and Atkinson everywhere (the header, the
  ribbons, the breach banner, the cards); only the drawn damage numbers stay in the pack's style. The braziers are
  painted out of the seven stage images (the wall two merlons along copied over them) and their glow is off
  (art/siege3/watch.lua: M.braziers). The wall buttons' numerals are centred. Archers (Bows, Hrefna) show a bow, not
  a sword (art/outworks/icons/bow.png, drawn to match). On a loss the held wall crumbles first, then the gate breaks.

## A bug that was already there

`main.lua` called `startSiege()` from `handleResult` before the line that defined it, so it found a nil global:
"Man the walls" in a campaign could not start a siege. Fixed with a forward declaration, which both boards use.

## Known limitations

- **Balance.** With the starting garrison only Garmund, Osric and Ealhstan stand on this board, against waves
  tuned for six heroes. The prototype's baseline loses even with six; ours loses siege 1 every time unless
  Hrefna and Beorn are recruited and there are unlocks. Every siege of the campaign uses the same seven waves.
  The brief leaves later-siege balance to you.
- **Campaign systems the new siege does not read**: the keep's health, fittings, gear, drill, wounds, bonds,
  captain duels, the burned order, the leader's extra orders, and the story effects that thin the host or add
  lines to the board. They still work in camp; they simply have no effect on the Three Bells board.
- **Hero health does not carry between sieges.** Survivors keep their company's strength, and the next siege
  starts every hero at full health. Policy is yours to set (the brief says so).
- **No way to leave mid-siege** except closing the game, which saves. The prototype had none either.
- **Wall names** on the board are the prototype's (The Outworks, The Gatehouse, ...); the fortress's messages
  still say "the first wall", and so on.
- **The prologue's boards** (the outer wall, the ford flashback, Hunlaf's tabletop game) still use the old war
  board. They are part of the prologue's story, and the brief keeps the prologue.
- **Fonts and art**: Atkinson Hyperlegible and Cinzel are under the SIL OFL (licence files in `art/fonts`).
  Review the rights to the portraits and backgrounds before any public build.

## Proposals for your approval (not built)

1. **Seat the recruits who have no hero here**: Freawyn (an archer, close to Hrefna), Brand, Eormen, Eadburh.
   Each needs stats, a trait and last words.
2. **Earn the unlocks in the fortress**, e.g. restoring a room or finishing a story opens the west stair,
   rigs the flood chain, lights the furnace or primes the pipes.
3. **Balance for this campaign**: waves by siege (1 of 3, 2, 3), and a garrison sized to our starting roster.
4. **Carry hero wounds between sieges**, perhaps healed by the infirmary, as the old board's wounds were.
5. **Use the fortress's own wall names** on the board (or rename the fortress's walls to the prototype's).
6. **Bring back what the old board read from the campaign** where it matters (keep, fittings, story effects).
7. **Beorn's own portrait** (the one from the roster zip) in place of the prototype's stand-in.
8. **A pause or "leave to the title" key** on the board, saving as it goes.

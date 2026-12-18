# SCYLD: the text version

This zip holds the real game, **Scyld**. It is the same Lua code as the desktop game, running with no window. You play it by typing commands, and every command returns the screen as text.

**For ChatGPT, or any assistant with a Python sandbox:** run the game with `play.py`. Do not rewrite the game, summarise it, or invent its output. Every result must come from calling the game.

## Start (Python 3.9 to 3.14, Linux x86-64 or Windows)

```python
import zipfile, sys
zipfile.ZipFile("/mnt/data/SCYLD-Text.zip").extractall("/mnt/data")   # wherever the zip was uploaded
sys.path.insert(0, "/mnt/data/SCYLD-Text")
from play import Game
g = Game()            # continues the saved campaign, or starts one; Game(fresh=True) starts over
print(g.opening)      # the first screen
print(g("help"))      # every command returns the new screen as text
```

- Keep the same `g` object for the whole session. Do not create a new one for each move.
- Send one command per call: `print(g("1"))`, `print(g("e 3"))`, `print(g("fight"))`.
- `play.py` needs the `lupa` package (a Lua engine inside Python). If it is not installed, `play.py` unpacks the matching copy from `wheels/`. This needs no internet and no pip.
- The game saves itself into `SCYLD-Text/save/` (also type `save`). To keep a campaign between chats, download that folder, or the whole `SCYLD-Text` folder, and upload it next time.
- On a computer with a terminal, `python play.py` gives an interactive prompt.

## The game

You are the captain of a ruined mountain keep. The host of Black Swerting attacks on six fixed nights: days 5, 11, 17, 22, 26 and 30. Hold the keep through all six, until the thaw. In the last siege you can also win by killing Black Swerting.

- **The keep.** Walk the floors and talk to people (walk into them). Repair rooms: each repair costs timber, stone and one watch (a part of the day). Find and restore the 197 lost things of the keep with silver. Some of them, the great works, change the sieges. Keep the market supplied, and share suppers.
- **Time.** Walking and talking take no time. Work, the market and the watch menu (`wait`) move the day on: morning, afternoon, evening, night. Sleeping ends the day.
- **Sieges.** On a siege night you choose who defends and where (the Muster). Then you fight round by round on six walls, from the Outworks (wall 1) back to the Last Wall (wall 6). Only the front wall fights. Hold for the set number of rounds to see dawn. If every wall falls, the keep is lost. Dead defenders stay dead.
- **Below the keep.** Hidden ways (behind a library shelf, the cellar's salt stair, the well and others) lead down into small tactical rooms. Enemies show the tiles they will hit next, marked `!`. Step out of those tiles, then strike. Bring back one find or one person each trip.

## Commands

| Where | Command | What it does |
|---|---|---|
| Anywhere | `look` or `l` | Show the screen again |
| | `help` | The command list |
| | `save`, `new` | Save. Start a new campaign (replaces the save). |
| | `siege` | Siege Mode: one seven-round siege on its own. It does not touch the campaign. |
| The keep | `n` `s` `e` `w` [steps] | Walk. North is up on the map. Walk into a door to open it, into a person to talk, and into an object to use it. |
| | `go <x> <y>` | Walk to a tile you have seen |
| | `use <name>` | Walk to the nearest seen thing with that name and use it. For example: `use war table`, `use hanna`. |
| | `<number>` | Choose that option in the box on screen. A box must be answered before you walk. |
| | `wait` | The watch menu: next period, sleep, go to battle, reports, the market book |
| | `plan`, `travel <job>` | The repair jobs and where they are. Walk to one, for example `travel range`. |
| | `restore` | Restorations near you, then `pick <n>`, `style <1-3>`, `buy`, `close` |
| | `ledger`, `ledger <place>` | Everything found and restored, place by place |
| | `map` | A larger map around you |
| | `ride up` / `ride down` / `ride off` | Inside the great lift |
| The Muster | `place <hero> <wall> <lane>` | Post a defender. At least one must stand on the front wall. |
| | `remove <hero>`, `muster` | Stand a defender down. Close the gates and begin. |
| A siege | `move <hero> <wall> <lane>` | Move a defender (once a round), or swap with one who has not moved |
| | `undo` | Take back this round's orders |
| | `flood`, `pipes`, `tunnel` | Special orders, when the screen says they are ready |
| | `fight` | End the round. The screen first prints a forecast of what will happen. |
| Below the keep | `n` `s` `e` `w`, `wait`, `home`, `<number>` | Move or strike, stand still, climb back up from a safe room, answer a box |

## Reading the screen

- The first two lines are always the day, the time, where you are, your x and y, your silver, timber and stone, and the next siege.
- **The keep map:** `@` you, `p` a person or creature, `#` blocked, `.` open floor, `+` a door, `'` an open door, `=` a locked or bricked door. Capital letters are the things listed after the map.
- **The siege board** lists the enemies at the front wall by lane, then each wall with its defenders, their HP and attack, then a forecast for the round if you end it now.
- **Below the keep:** `1`-`9` enemies (listed with what each attack does), `!` tiles that will be hit when you next act, `&` you, standing on such a tile, `~` deep water.

## How to play it well with a person

Show the person the game's own text. Each turn, say what you see in a line or two, offer the choices, and let them decide, or play yourself if they ask you to. Before ending a siege round, read the forecast line. It says who will fall if you fight now.

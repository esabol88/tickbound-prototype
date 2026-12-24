# E01h in the game: for review (branch art/e01h-barracks, not merged)

The repaired barracks now uses the E01h art: eight stacks, chimney-breast interaction, 04G figures at 75%. `SCYLD_E01H=0` shows the old room.

## Checked (`probe.py`, `paths_test.lua`, `tests/check.lua`)
16 cells blocked, all 39 others reachable from the door. East passage clear. Chimney opens the hall from below only. Stove clue still at (13,83). Fitted finishes and the fallen survive save and reload; a captain saved where a stack now stands is moved off it. Restoration preview does not change the saved choice. 142 tests pass on LuaJIT and Lua 5.1. Art check: no new hard failures. Nothing new is written to saves.

**Cost:** 39 MB added to downloads. Texture memory in the same run: 43.0 MB against 37.5 MB.

**Not checked:** a real phone, a web build, movement or fire animation by eye, one of your own saves.

## Choices made where the handoff left room
1. Lamps and window light are on at dusk and night. The stove burns whenever fitted.
2. Display swords appear at hall tier 2, armour at tier 3.
3. Stack and hook order: Osric, Beorn, Cuthred, Hrefna, Garmund, Ealhstan, Halvar, Wenna.
4. A stack turns half transparent while somebody stands behind it.
5. From outside, the painted wall is cut at the wall's row, so the yard to the north stays visible.

## Art conflicts (ChatGPT)
- Memorial weapons do not match the defenders: no spear, bow, shield, satchel or banner. Only the sword (Osric) and axe (Beorn) fit.
- Stack 3, lit: Madder, Woad and Pine curtains all read nearly the same lilac (`captures/curtain-dyes.jpg`, lower row).
- Without glazing, stove or armour, their arches read as black holes.

## Game conflicts
- The top HUD panels cover part of the north wall.
- The restoration screen still marks lockers at their old floor cells, not at the bunks.
- Residents without 04G art keep their old size.

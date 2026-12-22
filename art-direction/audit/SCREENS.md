# Screenshot capture

`tools/capture.py` copies the game to a work folder, adds a tracer (`art_trace.lua`) that logs image
loads and draws, and runs it under a virtual display. Most runs reuse the game's own test flags.

| run | how | covers |
|---|---|---|
| front | scripted keys (`art_tour.lua`) | splash, intro film, title, campaign page, name entry, chronicle, 32px room, siege muster |
| screens_tour | the smoke test, with a screenshot per step | test modes, war board, prologue chapters, lookout, war table, captain card, delve |
| prologue_route | recorded route, a frame every 20 updates | prologue play |
| board_play | `--boardshots` | war board rounds and clashes |
| siege_muster, winter, closeup, fall, arrows | `--bells-*` | first siege: muster, board, close-ups, wall fall |
| keep_survey | `--survey` | keep rooms, pop-ups, muster, map, restoration |
| painted | `--painted-check` | painted fortress rooms, UI, map |
| quarters | `--quarters-check` | quarters prototype |
| size_1920x1080, size_1024x768 | front tour in other window sizes | front screens only |

The published set drops near-identical frames. It was run on Linux with software rendering; colours
and filtering on real hardware should be close but were not checked.

## Not reached automatically

- Sieges two to six on the siege board, and their dawn and result screens.
- Campaign end: final victory and final defeat.
- Art for later progress: most `keep8` decorations, trophies, scars and hearts; `keep7` newcomers;
  `siege7` join cards; most higher restoration cards and decorations in the painted fortress
  (the large majority of `art/painted` card and decor files were never drawn).
- Screens that depend on an existing save (for example a chronicle with entries).
- Mouse hover states other than the ones the test scripts trigger.
- The portrait (phone) layout and the web build.
- Keep, painted fortress and battles at window sizes other than 1280x720.

Known capture artefact: in `screens_tour`, some later prologue chapters show a dialogue box left open
from an earlier step.

## Suggested next step for coverage

Write save-state fixtures (one per siege and one "everything restored") and a tour that loads each,
opens each screen and calls `captureScreenshot`. That would reach most of the list above without
changing the game.

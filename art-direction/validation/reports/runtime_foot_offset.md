# Captain 1 px lift: runtime result (Linux, software GL, LOVE 11.5)

Three captures each of `painted`, `quarters`, `screens_tour` (two unpatched, one lifted) with a fixed clock and seeds.
Numbers per run are in `runtime_foot_offset.json`.

| run | frames | unstable between unpatched runs | stable and changed by the lift |
|---|---|---|---|
| painted | 138 | 18 | 115 (113 in a box under 200 px; 2 explained below) |
| quarters | 25 | 0 | 22 |
| screens_tour | 28 | 0 | 21 |

- **The two wide differences are not the lift.** `q_wall_barred` also showed a leftover message. `src/painted.lua`'s
  check walks the hall actions with `pairs`, whose order varies between processes. An instrumented pair at lift 0
  and 1 logged identical clocks and scenes at all 69 screenshots; the message text differed at 4 of them
  (and at lift 0 was a different message from the lifted captures). 
- **Game check reports:** identical in `painted` (22 lines) and `quarters` (17 lines). This covers walking, doors,
  blocked ground and hall actions. `screens_tour` writes no report.
- **Occlusion (looked at):** captain behind the chapel cross, the beacon basket and the unrolling map stays behind.
  Footprint boxes in the quarters debug view did not move.
- **Alternate sheets:** every grounded captain sheet ends on row 31 with its top at row 1 or lower
  (`captain_headroom.json`), so a later 1 px move inside the cell would not clip.
- **Not covered:** `captain_carry32` was not drawn in any capture. The wounded/prone sheet is deliberately not
  lifted. Scaled draws in `below_view.lua`, `houseview.lua` and the menus are not patched. No web, Windows,
  macOS, real GPU or phone run. Ground shadows were not moved; Erik should judge contact by eye (strip 2).

**Verdict:** the render offset is safe in what was tested. It has not been applied to the game.

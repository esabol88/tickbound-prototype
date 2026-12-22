# SCYLD 04D • Wall Watch movement pilot

Candidate review only. Open SCYLD-Frame-Review.html offline. Compare the Captain, Beorn and Osric with the original crimson watch and forest-green guard. The preview uses synchronized 8-pose studies. The film uses the four-step Captain and eight-step keeper cycles at a shared pace over painted scene composites. Neither is a LÖVE capture. Captain and keeper timing differ in the engine.

## Claude Code after Erik approves individual files

Use manifest.csv for paths, counts, ground and SHA-256. Prefix upper/, hero/ and keep5/ paths with art/ to find existing targets. Never substitute the preview sheets. Preserve originals and test lookups by mode. 04D takes precedence only for approved overlaps with 04C. Retain neutral cell 12 on every human. No game mechanics changes.

- upper/Actor/captain32.png (A5402) has 7 columns and front, back, right, left rows. In painted.lua column 0 stands and columns 1–4 walk at 9 fps. Check distance per cycle for sliding. hero/captain32.png uses three rows with no left, plus lunge and hurt at 5 and 6. Match the stride clock in render.lua. Check the extra side lunge reach against hitboxes without changing gameplay.
- hero/captain_carry32.png carries Freawyn. Columns 5 and 6 reuse step A and idle. Compare overlap on turn and against doorways. hero/captain_wounded32.png has four stages per row. Test the prologue seated and slumped states, especially the fixed frame at zero-based column 1 row 2. Some holds use similar poses.
- keep5/people/axe (Beorn A0193) and osric use sheet.png with idle, step A, step B, crouch in each front, right and back row. Last row is neutral, hurt, kneel, fallen. walk.png has 8 poses in each of three rows at 16 px per cycle, 12 fps at 24 px/s. jog.png has 4 right-facing frames. work.png has two poses for wood splitting or tending straw. Test the live 1.6 fps and manifest 2.5 fps. Key exact #00ff00 before nearest sampling.
- left/axe/poses.png, walk.png and jog.png are additional proposed files. Map to art/keep5/people/axe/left/ only after approval. For Beorn facing left use these strips unflipped, with the same column as the right-facing action. Do not mirror Beorn or his work. His left eye is covered facing the viewer and in the left-facing profile. Test at native scale. The patch can merge with his dark hood. Right-facing profile has an exposed eye.
- Test at native and 4× in the hall, outside, exploration, inn, battle and handoffs. Check return to idle, clearance, gait, cape, axe haft, straw pile, person being carried and fallen silhouettes. Capture matched before and after frames. Keep source and transform findings separate. Run the production validator after integration and report any regression. No rollout to other units before review.

## Verification

12 existing-layout candidate files, 3 new direction strips and 3 comparison sheets. 290 frame slots including repeated holds and comparison frames. Reopened PNG data matched the source pixels after keying. Each visible mask has one eight-connected component, clear top and side margins and last occupied row 30. Earlier sword, kneel and fallen variants failed those checks and were corrected. These checks cannot establish gait quality or final placement. Review the eight-frame study separately from the actual runtime cadence.

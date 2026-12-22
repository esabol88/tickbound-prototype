# SCYLD 04G • Animation review and developer handoff
Open SCYLD-Review.html locally in a browser. All images are embedded. SCYLD-Reel.gif shows Captain, Beorn and Garmund. The full sequence is a visual inspection loop with no combat logic. The last pose resets to the first. Individual actions allow close inspection. The arrows step at 24 Hz so holds repeat. The anchor guide marks the draw origin.

## LÖVE integration notes
Use manifest.json with sprites/{action}/{name}.png and zero-based indices. Use cell or frame for cell size, anchor or footAnchor for the origin. Front idle, march and brace share one 16-column sheet with only 16, 8 and 8 used cells respectively. Front brace uses the same timing as brace. Use directions for world walking. Side attacks, collapse and rise use 96×64 canvas space, with actor scale unchanged. Keep world movement, facing, collision and draw order separate. No mirroring. Use nearest filtering at integer scale.

Attack 5 is contact or arrow release. Avoid double arrow rendering. Attack stance differs from world idle. Treat the hit tint as baked in. Hold collapse 4 on one knee, 9 down. Enter rise 0 from down or 5 from kneeling. Finish at 9 and return to idle. No victory action. Recovery sleeves differ from idle and remain deferred. This is a review package, not blanket approval. No production files changed. Test equipment swaps and fractional canvas scaling in LÖVE before integration.

## Source
Art branch art/production-04 at e693c55. Inputs are 04G-motion and motion-B, directions, brace, hit, attack, collapse v4 and rise v2. Run sha256sum -c sheets.sha256 here. Rebuild via node pack.cjs in the sibling directory structure. node verify.cjs checks source rectangles using a simulated canvas and exports preview frames to /tmp.

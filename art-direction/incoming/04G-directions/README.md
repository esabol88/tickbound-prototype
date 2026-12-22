# SCYLD 04G • Four-way walk review

Ten candidate sheets, based on 8f11751. Original artwork and previous motion sheets stay intact. Review SCYLD-Directions.gif (2×), Gameplay-1x.gif, SCYLD-Turns.png and the 3× MP4. These previews composite the sprites over the game's sound-state town square. No LÖVE integration yet.

From left, top row Spear Watch, Captain, Beorn, Osric, Clan Sword Guard. Lower row Wenna, Hrefna, Brand, Halvar, Garmund. Each group walks a square route starting downward, then right, up and left. Preview paths reset deterministically. A single stance holds between directions. No interpolated turning frames. 

## Claude Code handoff after approval

Use manifest.json for the new layout. Each transparent sheet is 432×192. Nine columns of 48×48. Zero-based rows down, right, up, left. Column 0 standing. Play 1–8 on loop at 8 fps during walking and reset on stop. Convert facing codes using the manifest, with flip false in every direction. Draw at foot anchor (24,47) with nearest filtering and integer scaling. Preserve logical tile occupancy, hitboxes, depth order and shadow position. No release scale chosen.
 
Add a dedicated layout branch in Render:heroTile before legacy flip and stride selection. Do not replace 32px slot calculations globally. For close-ups in src/bells/scenebook.lua bypass the fixed 32px quad, mirrored row and 16/32 origin for 04G actors. Keep movement and combat separate. These sheets contain no running, attacks, wounds, carry actions or additional directional idle cycles. Preserve existing front blink and brace assets separately.

Beorn shows the patch in the left-facing profile and the uncovered eye facing right. Compare Garmund's near and far shield, Hrefna's bow, Beorn’s axe and the Clan Guard's sword clearance. Check the profile-to-front change in width and the one-pixel bob. The sword rides higher in profile. Test travel speed against planted boots, especially through direction reversals. Ask for matched keep, town, prologue and siege captures at 2× and 3× before adoption.

## Validation

Run node test.cjs from this directory with pngjs and the sibling 04G-motion and 04G-motion-B folders. Tests check dimensions, binary alpha, connected silhouette, frame margins, sole row 46, and exact front frame pixels. checks.txt records unique walk images by direction and decoded RGBA hashes. Repeated passing poses and holds are intentional. Verify encoded files with sha256sum -c sheets.sha256.

Source art in sources/A.png and B.png is intermediate. Run node extract.cjs then node build.cjs for the final pixel edits and animation. The approved fronts come directly from the existing motion files. Use bash board.sh and node preview.cjs in the repo to rebuild previews. Requires ImageMagick, DejaVu fonts and FFmpeg.

## Revision 3

Spear Watch now carries the spear at his hip in all 18 profile cells. See Spear-Watch.gif for both walk loops.

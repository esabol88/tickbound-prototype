# 04G • Collapse
Ten side-view siege candidates. Rows face right then left. Columns start at zero. Use 96×64 transparent cells at the same scale as the 48px actors, anchored at (48,63). No mirroring. Keep collision and depth at the original standing position.

Play 0–4 once and hold 4 for kneeling. Continue 5–9 to fall or play the entire sequence at 12 fps. Hold 9 until the game changes state. The preview pauses on both poses and resets to compare profiles. No get-up sequence. The first cell matches directions v3 idle, so switch from an equipped attack through exploration idle. No new dropped equipment layer.

Holds.png shows kneel then down for each facing. First group is Spear Watch, Captain, Beorn, Osric, Clan Sword Guard. Second is Wenna, Hrefna, Brand, Halvar, Garmund. The previews use the town square backdrop. No in-engine testing.

Rebuild from this directory in the repository with node build.cjs and node preview.cjs using pngjs, ImageMagick and ffmpeg. Check exports with sha256sum -c sheets.sha256.

## Revision 2
Rear heel planted at local x = ±12 from kneeling onward. The hips move forward over tucked knees. Timing, anchor and cell dimensions are unchanged. Run node test.cjs for the export checks.

## Revision 3
Frames 6–9 use a continuous folded garment and tucked legs. See fold.cjs for the custom pixel pattern and character palettes. First six frames, timing and dimensions unchanged.

## Revision 4
Controlled back contour through frames 6–9. Run node profile.cjs sheets for a check of the upper silhouette at local x -12 through +5 in both orientations. No timing changes.

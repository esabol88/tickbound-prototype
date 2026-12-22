# SCYLD 04G • Recovery review

Recovery only. Stop on column 9 or switch to the normal idle pose. No celebration follows.

Each 960×128 PNG has ten 96×64 cells per row. Right above left. No flips. Anchor (48,63) at original scale. Use nearest sampling. Playback in manifest.json uses zero-based indices.

Rise 0 matches approved collapse v4 frame 9. Rise 5 matches the kneeling hold at collapse 4. Rise 9 matches stand. A character can pause on 5 or start there to stand. The rise reuses the fall geometry with different hand placement, head motion and timing.

Top row in the preview shows Spear Watch, Captain, Beorn, Osric and Clan Sword Guard. Below are Wenna, Hrefna, Brand, Halvar and Garmund. The scene uses the town square backdrop. No engine integration or runtime testing.
Rebuild in the art branch beside 04G-collapse and 04G-directions with Node, pngjs, ImageMagick and ffmpeg. Run node rise.cjs, node test.cjs and node preview.cjs. Check files with sha256sum -c sheets.sha256.

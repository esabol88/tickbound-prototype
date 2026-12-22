# SCYLD 04G • Recovery and victory review

Use the two folders independently. The preview plays them together for review. No automatic revival or celebration is implied.

Each 960×128 PNG has ten 96×64 cells per row. Right above left. No flips. Anchor (48,63) at original scale. Use nearest sampling. Playback in manifest.json uses zero-based indices.

Rise 0 matches approved collapse v4 frame 9. Rise 5 matches the kneeling hold at collapse 4. Rise 9 matches stand. A character can pause on 5 or start there to stand. The rise reuses the fall geometry with different hand placement, head motion and timing.
Victory starts and ends at stand. Hold 5 for a sustained pose. Spear Watch lifts his spear, the clan guard raises his sword, Wenna, Brand and Halvar bring a hand to the chest and the others raise a fist.

Top row in the preview shows Spear Watch, Captain, Beorn, Osric and Clan Sword Guard. Below are Wenna, Hrefna, Brand, Halvar and Garmund. The scene uses the town square backdrop. No engine integration or runtime testing.
Rebuild in the art branch beside 04G-collapse and 04G-directions with Node, pngjs, ImageMagick and ffmpeg. Run node rise.cjs, node victory.cjs, node test.cjs and node preview.cjs. Check files with sha256sum -c sheets.sha256.

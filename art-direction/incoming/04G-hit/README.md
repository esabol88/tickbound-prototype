# 04G • Hit and recovery
Ten review sheets of 384×192 pixels. Use manifest.json for a 0.75 second one-shot starting on impact. Column 0 is idle. Column 1 includes a warm hit tint. Avoid a second flash. Columns 2–3 recoil, 4–6 settle, 7 restores idle. Use nearest sampling and no flips. Hold the actor position fixed.

The preview cycles down, right, up and left with pauses for comparison. Top row Spear Watch, Captain, Beorn, Osric, Clan Sword Guard. Bottom row Wenna, Hrefna, Brand, Halvar, Garmund. Recoil.png shows column 2 in the same order across all ten columns.

These poses use row offsets from the v3 standing pixels. No gameplay changes. Rebuild in the repository with node build.cjs then node preview.cjs using pngjs, ImageMagick and ffmpeg. Build asserts connected silhouettes, clear edges, stationary bottom six rows of alpha, and pixel-exact opening and closing stances.

# 04G • Front motion B
Front motion approved by Erik on 2026-12-22. Runtime integration pending. The five approved standing images are untouched. Each named PNG is a 768×144 sheet of 48×48 RGBA cells. Draw with nearest sampling. Anchor (24,47). No runtime scale selected.
- Row 0 idle at 8 fps. Loop 0–15, start three frames apart. Blink on 12.
- Row 1 march at 8 fps. Loop 0–7. World translation separate, here 32 display px/s at 4×.
- Row 2 brace once at 6 fps. Play 0 0 1 2 3 4 4 4 4 5 6 7. Return to idle.
Rows 1 and 2 have eight unused transparent slots each. Proof and Native show rest, blink, opposite steps and guard. GIF and MP4 show 2 seconds idle, 4 seconds march, 2 seconds brace over town_square/base_sound. The cut back to the start resets position. Check short strides and the readability of the brace under the shield. These are preview composites, not engine tests.
Run node build.cjs with pngjs from this folder beside 04G-roster. stands.sha256 locks inputs only. Run bash proof.sh and bash preview.sh with ImageMagick, DejaVu and FFmpeg inside the repository. Compare against 04G-motion before integration. Do not replace 32px sheets or mirror asymmetric gear.

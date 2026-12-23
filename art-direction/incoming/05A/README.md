# 05A • Defender infantry review
Five crowd identities from src/bells/scenebook.lua. Spear Veteran, Shield Sentry, Shield Guard, Sword Recruit and Sword Captain, in that order. Do not substitute the crowd captain for Halvar. The 04G Spear Watch and player Captain flank the five columns on Scale.png. Blades.png shows the player Captain, recruit and sword captain. Shared geometry uses 16 pixels from guard to tip and a 24 degree ready angle in profile.

Use only the PNGs under walk, hit and collapse as candidate runtime sheets. No combat attacks, integration or scale change. Source.png and Base.png are intermediate art and retain the superseded weapon designs. The animated preview uses a town square composite. Pending visual approval. The shared collapse uses simplified grounded shields. No engine testing.

Run turn.cjs, walk.cjs, hit.cjs, collapse.cjs, test.cjs, compare.cjs and preview.cjs in that order with Node and pngjs, ImageMagick and ffmpeg inside the production art branch. Requires 04G-directions, 04G-collapse, 04G-attack and the game background.

## Revision 2
Rear grips now sit beside the hip. Both swords point in the direction of travel with the sleeve over the hilt. Same blade geometry. Only rear walk, stance and hit rows changed. Run bash rear.sh for the detail loop.

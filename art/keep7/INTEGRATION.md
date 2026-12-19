# SCYLD · The Unsung · Keep

Extract at the game root. All world art uses the existing 32 px grid and nearest filtering. Each folder also includes a copy of the unframed siege portrait. The game can ignore all preview files.

```lua
local art = require("art.keep7.keep7")
art.walk("sorhwine", footX, footY, "right", distanceInPixels)
art.draw("clue_grate_bowl", empty and 1 or 0, tileX * 32, tileY * 32)
```

**People.** Key exactly #00FF00 to transparent before sampling the people strips. The loader handles this. Use 70% opacity for Wyrdwyn, including her work poses. Each sheet has four columns and four rows. The first three rows face front, right and back, with idle, step A, step B and crouch across. The fourth holds cheer, hurt, kneel and fallen. Mirror right to go left. Read cells across first from zero.

**Two tiles.** Cut Dunnmaw’s 256 × 128 sheet at (column × 64, row × 32) with 64 × 32 cells. Keep the full figure centred on the seam between two adjacent tiles. Other people have 32 × 32 cells. The four-cell jog faces right. Use the two work selections in manifest order. The extra walk sheet gives eight phases per direction. Advance by one phase per two pixels travelled. The walk helper anchors at the feet and handles tint, mirroring and opacity.

**Clues.** Place from the upper left using each footprint. The grate takes 2 × 2 tiles, the eyrie 2 × 1 and the hung bell 1 × 2. Select the prisoner looking up or the empty bowl with index 1. Loop fire and bees. Use additive blend with straight alpha for legend_glint only after the first clue, above an undiscovered clue in the same chain. Restore normal blending. Props use straight RGBA without a green key.

**Siege.** Centre the wide portrait and frame across the two posts. Draw the portrait, frame, additive card shimmer, gem and hero sigil in order. The wide card, rail and token span 376, 192 and 256 pixels. Both shimmers, bell_ring and unbending use additive light.

"""Assemble art/tiles32/keep32.png from Erik's SCYLD-32x32 Atlas.
Erik's own original art (created 2026-12-13); no third-party license needed.
Run: python tools/assembleroom32.py"""
import sys
from PIL import Image

ATLAS_SRC = sys.argv[1] if len(sys.argv) > 1 else "tools/atlas_src/Atlas.png"
OUT = sys.argv[2] if len(sys.argv) > 2 else "art/tiles32/keep32.png"
COLS_IN, SZ = 10, 32

# Atlas tile names in row-major order (from Index.json)
NAMES = [
    "Captain","Pilgrim","Ranger","Guard","Draught","Loaf","Books","Chest","Candle","Sconce",
    "Armour_0_0","Armour_0_1","Bed_0_0","Bed_0_1","Shelves_0_0","Shelves_1_0","Shelves_2_0","Shelves_0_1","Shelves_1_1","Shelves_2_1",
    "Hearth_0_0","Hearth_0_1","Tapestry_0_0","Tapestry_1_0","Tapestry_2_0","Rug_0_0","Rug_1_0","Rug_2_0","Rug_0_1","Rug_1_1",
    "Rug_2_1","Rug_0_2","Rug_1_2","Rug_2_2","Brazier_0_0","Brazier_0_1","Banner_0_0","Banner_0_1","Gate_0_0","Gate_1_0",
    "Gate_0_1","Gate_1_1","Niche_0_0","Niche_1_0","Niche_0_1","Niche_1_1","Door","CryptFire_0_0","CryptFire_0_1","Keep0",
    "Keep1","Keep2","Keep3","Crypt0","Crypt1","Crypt2","Crypt3","Pass0","Pass1","Pass2",
    "Pass3","Moss_0_0","Moss_1_0","Moss_2_0","Battlement_0_0","Battlement_0_1","Brick","Stone","CryptTop_0_0","CryptTop_0_1",
    "CryptBase","Black",
]
INDEX = {n: i for i, n in enumerate(NAMES)}

def get(atlas, name):
    i = INDEX[name]; c, r = i % COLS_IN, i // COLS_IN
    return atlas.crop((c*SZ, r*SZ, (c+1)*SZ, (r+1)*SZ))

def put(out, tile, col, row):
    out.paste(tile, (col*SZ, row*SZ))

atlas = Image.open(ATLAS_SRC)
# Output: 10 cols × 7 rows = 320×224 px
out = Image.new("RGBA", (10*SZ, 7*SZ), (0, 0, 0, 0))

# Row 0: floor vary=4 (cols 0-3), wall vary=2 (cols 4-5), door (6), candle (7), brazier body/base (8-9)
for i, n in enumerate(["Keep0","Keep1","Keep2","Keep3"]):
    put(out, get(atlas, n), i, 0)
put(out, get(atlas, "Brick"), 4, 0)
put(out, get(atlas, "Brick"), 5, 0)  # vary=2 pulls both col 4 and 5
put(out, get(atlas, "Door"), 6, 0)
put(out, get(atlas, "Candle"), 7, 0)
put(out, get(atlas, "Brazier_0_0"), 8, 0)
# col 9 row 0 intentionally left transparent (Brazier_0_1 is the bowl, placed at row 1 col 8)

# Row 1: bed top/bot, armour top/bot, chest, sconce, books; brazier bowl at col 8 (above=true pairs with flame at row 0 col 8)
for i, n in enumerate(["Bed_0_0","Bed_0_1","Armour_0_0","Armour_0_1","Chest","Sconce","Books"]):
    put(out, get(atlas, n), i, 1)
put(out, get(atlas, "Brazier_0_1"), 8, 1)

# Row 2: hearth top, hearth bottom, tapestry left/mid/right, banner top, banner bottom
for i, n in enumerate(["Hearth_0_0","Hearth_0_1","Tapestry_0_0","Tapestry_1_0","Tapestry_2_0","Banner_0_0","Banner_0_1"]):
    put(out, get(atlas, n), i, 2)

# Row 3: shelves top left/mid/right, shelves bottom left/mid/right
for i, n in enumerate(["Shelves_0_0","Shelves_1_0","Shelves_2_0","Shelves_0_1","Shelves_1_1","Shelves_2_1"]):
    put(out, get(atlas, n), i, 3)

# Rows 4-6: rug 3×3 grid (rx=col offset, ry=row offset)
for ry in range(3):
    for rx in range(3):
        put(out, get(atlas, f"Rug_{rx}_{ry}"), rx, 4 + ry)

out.save(OUT)
print(f"wrote {OUT}  ({out.width}×{out.height}px)")

"""Headless preview: render room32 layout from keep32.png tiles.
Outputs a comparison image: room render (left) + tile sheet (right).
Run: python tools/preview_room32.py"""
from PIL import Image, ImageDraw, ImageFont
import sys, os

SHEET = "art/tiles32/keep32.png"
ATLAS = "tools/atlas_src/Atlas.png"
SZ = 32
SCALE = 2  # output 2× for visibility

sheet = Image.open(SHEET).convert("RGBA")
atlas = Image.open(ATLAS).convert("RGBA")

def tile(img, col, row):
    t = img.crop((col*SZ, row*SZ, (col+1)*SZ, (row+1)*SZ))
    return t.resize((SZ*SCALE, SZ*SCALE), Image.NEAREST)

# Room layout (from room32.lua)
ROWS = [
    "###############",
    "###############",
    "######ghiABC#j#",
    "#####n.l.DEF.k#",
    "#####o.m...G..#",
    "#####.........#",
    "#####.p..RST..#",
    "#####q...UVW..#",
    "#####....XYZ..#",
    "#####.........#",
    "#####*.......*#",
]

# Map char → (sheet_col, sheet_row) from tiles.lua hd32 entries
# above=true tiles: brazier bowl (*) draws flame one tile north
LEGEND = {
    "#": (4, 0),   # wall face = Brick
    ".": (0, 0),   # floor = Keep0
    "g": (2, 2), "h": (3, 2), "i": (4, 2),   # tapestry
    "A": (0, 3), "B": (1, 3), "C": (2, 3),   # shelf top
    "D": (3, 3), "E": (4, 3), "F": (5, 3),   # shelf bot
    "j": (0, 2), "k": (1, 2),                # hearth top/bot
    "n": (2, 1), "o": (3, 1),                # armour top/bot
    "l": (0, 1), "m": (1, 1),                # bed top/bot
    "G": (6, 1),                              # books
    "p": (7, 0),                              # candle
    "q": (4, 1),                              # chest
    "*": (8, 1),                              # brazier bowl (above=true → flame at (8,0) one row north)
    "R": (0, 4), "S": (1, 4), "T": (2, 4),  # rug top
    "U": (0, 5), "V": (1, 5), "W": (2, 5),  # rug mid
    "X": (0, 6), "Y": (1, 6), "Z": (2, 6),  # rug bot
}
FLAME = (8, 0)  # brazier flame tile (above=true)

W, H = len(ROWS[0]), len(ROWS)
room_w, room_h = W * SZ * SCALE, H * SZ * SCALE

room_img = Image.new("RGBA", (room_w, room_h), (20, 15, 25, 255))

FLOOR_VARY = 4  # Keep0-3 at keep32 cols 0-3, row 0
for ry, row in enumerate(ROWS):
    for cx, ch in enumerate(row):
        sc, sr = LEGEND.get(ch, (0, 0))
        # For non-wall: draw floor first under props, with vary=4 variation
        if ch not in "#":
            fv = (cx * 7 + ry * 3) % FLOOR_VARY  # deterministic variation
            room_img.paste(tile(sheet, fv, 0), (cx*SZ*SCALE, ry*SZ*SCALE))
        t = tile(sheet, sc, sr)
        room_img.alpha_composite(t, (cx*SZ*SCALE, ry*SZ*SCALE))

        # brazier: draw flame one tile to the NORTH (above=true)
        if ch == "*" and ry > 0:
            flame = tile(sheet, FLAME[0], FLAME[1])
            room_img.alpha_composite(flame, (cx*SZ*SCALE, (ry-1)*SZ*SCALE))

# Draw grid overlay for reference
draw = ImageDraw.Draw(room_img)
for cx in range(W+1):
    draw.line([(cx*SZ*SCALE, 0), (cx*SZ*SCALE, room_h)], fill=(80,80,80,100), width=1)
for ry in range(H+1):
    draw.line([(0, ry*SZ*SCALE), (room_w, ry*SZ*SCALE)], fill=(80,80,80,100), width=1)

# Sheet panel: keep32.png at 2× scale
sheet_rows, sheet_cols = sheet.height // SZ, sheet.width // SZ
sheet_panel = sheet.resize((sheet.width*SCALE, sheet.height*SCALE), Image.NEAREST)

# Atlas panel: full Atlas at 2× scale
atlas_panel = atlas.resize((atlas.width*SCALE, atlas.height*SCALE), Image.NEAREST)

# Compose: room | keep32 sheet | atlas (vertically stacked in right column)
right_w = max(sheet_panel.width, atlas_panel.width)
right_h = sheet_panel.height + 8 + atlas_panel.height

total_w = room_w + 16 + right_w
total_h = max(room_h, right_h)

out = Image.new("RGB", (total_w, total_h + 24), (10, 10, 10))

# Labels
draw2 = ImageDraw.Draw(out)
draw2.text((4, 4), "ROOM RENDER (keep32.png, 2x)", fill=(220, 200, 160))
draw2.text((room_w + 20, 4), "keep32.png sheet", fill=(160, 200, 220))
draw2.text((room_w + 20, sheet_panel.height + 36), "Atlas.png (original)", fill=(160, 220, 160))

out.paste(room_img.convert("RGB"), (0, 24))
out.paste(sheet_panel.convert("RGB"), (room_w + 16, 24))
out.paste(atlas_panel.convert("RGB"), (room_w + 16, 24 + sheet_panel.height + 8))

OUT = "tools/preview_room32.png"
out.save(OUT)
print(f"wrote {OUT}  ({out.width}×{out.height})")

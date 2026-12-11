"""The hero (the captain) at 16x16, in Mini Medieval's colours. A trial beside the 8x8 hero (tools/drawhero.py).
Rows: 0 facing down, 1 facing up, 2 facing right (left mirrored). Columns: 0 idle, 1-4 walk, 5 lunge, 6 hurt.
Run: python tools/drawhero16.py out.png"""
import os
import sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # figure16, beside this file
from figure16 import dip, finish

PAL = {
    "o": "181229",  # outline: a step off the pack's night blue, which the loader makes transparent
    "H": "534664", "h": "2a2942", "d": "2a2942",   # hair, its dark strands, its shadow
    "S": "ebb85b", "s": "c78539", "e": "181229",   # skin, shade, eyes
    "C": "b74132", "c": "7a2849", "k": "e67146",   # cloak, fold, light
    "V": "a15c34", "v": "764032", "g": "fff1a9",   # vest, its shade, buckle
    "W": "aea47e", "w": "6f6e72",                # linen sleeves, shade
    "T": "534664", "t": "2a2942",                # trousers, shade
    "B": "a15c34", "b": "764032",                # boots, shade
}

FRONT = [
    "....oo.oo.o.....",
    "...oHHoHHoHo....",
    "..oHHhHHHhHdo...",
    "..oHhdSHHSdhHo..",
    "..odSSSSSSSSdo..",
    "..odSeSSSSeSdo..",
    "...oSSSSSSSSo...",
    "..ocosSSSSsoco..",
    ".oCcoWVVVVWocCo.",
    ".oCcWwVvvVwWcCo.",
    ".oCcSWvgvvWScCo.",
    ".oCcoTTTTTTocco.",
    ".occoTTttTTocco.",
    "..ooTTo..oTToo..",
    "...oBBo..oBBo...",
    "...obbo..obbo...",
]
BACK = [
    "....oo.oo.o.....",
    "...oHHoHHoHo....",
    "..oHHhHHHhHdo...",
    "..oHhHHhHHHhHo..",
    "..odHHhHHhHHdo..",
    "..odHhHHHHHHdo..",
    "...odHHHHHHdo...",
    "..ocodddddddco..",
    ".oCCkCCCCCCkCCo.",
    ".oCCcCCCCCCcCCo.",
    ".oSCcCCcCCCcCSo.",
    ".oCCcCCcCCCcCCo.",
    ".occcCCcCCCccco.",
    "..oooTTo.oTTooo.",
    "...oBBo..oBBo...",
    "...obbo..obbo...",
]
RIGHT = [
    ".....oo.oo......",
    "....oHHoHHo.....",
    "...oHHhHHHHo....",
    "..oHhHHHHhHSo...",
    "..oHHdHHSSSSo...",
    "..odHHdSSSeSo...",
    "...odHdSSSSSSo..",
    "...ocddosSSSo...",
    "..oCCcoWVVWo....",
    ".oCCCcWwVvWo....",
    ".oCCCcoSgvVo....",
    ".oCCCcoTTTTo....",
    ".occcco TTTo....".replace(" ", "o"),
    "..ooooTToTTo....",
    "....oBBo.oBBo...",
    "....obbbooBbbo..",
]

def lift(grid, x0, x1):
    """One leg raised a pixel: columns x0..x1 of the bottom rows move up one row."""
    g = [list(l) for l in grid]
    for y in range(12, 15):
        for x in range(x0, x1 + 1):
            g[y][x] = grid[y + 1][x]
    for x in range(x0, x1 + 1):
        g[15][x] = "."
    return ["".join(l) for l in g]

def shift(grid, dx, rows):
    """Rows moved sideways by dx (the upper body leaning)."""
    g = list(grid)
    for y in rows:
        l = grid[y]
        g[y] = ("." * dx + l[:16 - dx]) if dx > 0 else (l[-dx:] + "." * -dx)
    return g

def paint(grid, marks):
    g = [list(l) for l in grid]
    for (x, y), ch in marks.items():
        g[y][x] = ch
    return ["".join(l) for l in g]

def swing(grid, left, right):
    """Arms: the hand on each side up (row 9) or down (row 10)."""
    return grid  # the cloak hides most of it at this size; the legs carry the walk

def front_frames():
    walk_a = lift(FRONT, 9, 12)
    walk_c = lift(FRONT, 3, 6)
    lunge = paint(FRONT, {(0, 9): "o", (0, 10): "o", (1, 9): "S", (15, 9): "o", (15, 10): "o", (14, 9): "S",
                          (1, 10): "o", (14, 10): "o"})
    hurt = paint(shift(FRONT, 1, range(0, 11)), {(6, 5): "s", (11, 5): "s"})  # knocked aside, eyes shut
    return [FRONT, walk_a, dip(FRONT), walk_c, dip(FRONT), dip(lunge), hurt]

def back_frames():
    walk_a = lift(BACK, 9, 12)
    walk_c = lift(BACK, 3, 6)
    lunge = paint(BACK, {(0, 9): "o", (0, 10): "o", (1, 9): "S", (15, 9): "o", (15, 10): "o", (14, 9): "S",
                         (1, 10): "o", (14, 10): "o"})
    hurt = shift(BACK, 1, range(0, 11))
    return [BACK, walk_a, dip(BACK), walk_c, dip(BACK), dip(lunge), hurt]

R_STRIDE = [
    ".oCCCcoTTTTo....",
    ".occccoTTtTTo...",
    "..oooTTo.oTTo...",
    "...oBBo..oBBo...",
    "..obbbo..obbbo..",
]
R_PASS = [
    ".oCCCcoTTTTo....",
    ".occccoTTTo.....",
    "..ooooTTTo......",
    ".....oBBBo......",
    ".....obbbbo.....",
]

def right_frames():
    stride = RIGHT[:11] + R_STRIDE
    passing = RIGHT[:11] + R_PASS
    lunge = paint(shift(RIGHT, 1, range(0, 11)), {(13, 9): "S", (14, 9): "S", (15, 9): "o", (13, 8): "o",
                                                    (14, 8): "o", (13, 10): "o", (14, 10): "o"})
    lunge = dip(lunge[:11] + R_STRIDE)
    hurt = paint(shift(RIGHT, -1, range(0, 11)), {(9, 5): "s"})
    return [RIGHT, dip(stride), passing, dip(stride), passing, lunge, hurt]

def put(img, grid, col, row):
    px = img.load()
    assert len(grid) == 16 and all(len(l) == 16 for l in grid), [len(l) for l in grid]
    for y, line in enumerate(grid):
        for x, ch in enumerate(line):
            if ch != ".":
                h = PAL[ch]
                px[col * 16 + x, row * 16 + y] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def build():
    img = Image.new("RGBA", (16 * 7, 16 * 3), (0, 0, 0, 0))
    for r, frames in enumerate([front_frames(), back_frames(), right_frames()]):
        for c, g in enumerate(frames):
            put(img, g, c, r)
    return finish(img)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/hero/captain16.png"
    build().save(out)
    print("wrote", out)

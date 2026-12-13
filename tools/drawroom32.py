"""The keep's room at 32x32: same palette and structure as the 16 px tiles, but each tile has twice
the resolution so the viewport stays the same (ZOOM=4, k=32/32=1 instead of k=16/16=2).
Writes art/tiles32/keep.png, 32 px cells:
  row 0: floor 0-3 (variants), wall face 4-5, door 6, bed 7, flame 8-9 (above the brazier)
  row 1: brazier 8-9 (two frames; the flame is the cell above)
Run: python tools/drawroom32.py [out.png]"""
import random
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

# --- palette identical to the 16 px tiles so the two reads match ---
FLOOR_MORTAR = rgb("57525e")
FLOOR_STONES = [rgb("6c6770"), rgb("716b70"), rgb("67636e")]
FLOOR_FLECK  = rgb("605b67")
FLOOR_EDGE   = rgb("77727a")

# 32 px stone layouts (coordinates 0-31).  The joints run on the right and
# bottom of each stone; edge stones carry no joint on the boundary, so the
# pattern seems to continue into the next cell.
FLOOR_LAYOUTS = [
    [(0, 0, 18, 20), (19, 0, 31, 10), (19, 11, 31, 31), (0, 21, 18, 31)],
    [(0, 0, 10, 31), (11, 0, 31, 16), (11, 17, 31, 31)],
    [(0, 0, 31, 12), (0, 13, 15, 31), (16, 13, 31, 31)],
    [(0, 0, 22, 24), (23, 0, 31, 31), (0, 25, 22, 31)],
]

def floor(seed, layout):
    r = random.Random(seed)
    g = [[None] * 32 for _ in range(32)]
    for x0, y0, x1, y1 in layout:
        shade = r.choice(FLOOR_STONES)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g[y][x] = shade
        for x in range(x0, x1 + 1):
            if y0 > 0:  g[y0][x] = FLOOR_EDGE
            if y1 < 31: g[y1][x] = FLOOR_MORTAR
        if x1 < 31:
            for y in range(y0, y1 + 1): g[y][x1] = FLOOR_MORTAR
        for _ in range(4):
            fx, fy = r.randrange(x0, x1 + 1), r.randrange(y0, y1 + 1)
            if g[fy][fx] == shade: g[fy][fx] = FLOOR_FLECK
    return g

# --- wall face: four courses of dressed stone (3 at 16 px) ---
WALL = {"m": rgb("2a2942"), "A": rgb("534664"), "a": rgb("4a3f5a"),
        "L": rgb("6f6e72"), "d": rgb("1f1d33")}

def wall_face(seed):
    r = random.Random(seed)
    g = [[None] * 32 for _ in range(32)]
    # four courses, each 6 px tall; mortar rows at 6, 13, 20; shadow from row 27
    courses = []
    for i in range(4):
        y0 = i * 7
        y1 = y0 + 5
        xj = 3 + r.randrange(26)   # joint at least 3 px from edges
        courses.append((y0, y1, xj))
    for idx, (y0, y1, xj) in enumerate(courses):
        for y in range(y0, y1 + 1):
            for x in range(32):
                g[y][x] = WALL["A"] if (x < xj) == (idx % 2 == 0) else WALL["a"]
        for x in range(32): g[y0][x] = WALL["L"]  # highlight along top
        for y in range(y0, y1 + 1): g[y][xj] = WALL["m"]
        g[y0][xj] = WALL["m"]
        mortar_y = y1 + 1
        if mortar_y < 27:
            for x in range(32): g[mortar_y][x] = WALL["m"]
    for x in range(32):
        for y in range(27, 32): g[y][x] = WALL["d"]
    return g

# --- hand-drawn 32 px tiles (the 16 px originals scaled 2x) ---
PAL = {
    "o": "181229", "F": "6f6e72", "f": "534664",
    "W": "a15c34", "w": "764032", "x": "402e2b",
    "g": "ebb85b", "G": "fff1a9",
    "R": "b74132", "r": "7a2849", "k": "e67146",
    "P": "fff1a9", "p": "aea47e",
    "Y": "ebb85b", "y": "e67146", "Z": "fff1a9", "c": "b74132",
}

def scale2x(rows16):
    """Scale a list of 16-char strings to 32-char strings at 2× resolution."""
    out = []
    for row in rows16:
        doubled = "".join(ch * 2 for ch in row)
        out.append(doubled)
        out.append(doubled)
    return out

DOOR_16 = [
    "oFFFFFFFFFFFFFFo",
    "oFooooooooooooFo",
    "oFoWwWWwWWwWWoFo",
    "oFoWwWWwWWwWWoFo",
    "oFofffffffffffFo",
    "oFoWwWWwWWwWWoFo",
    "oFoWwWWwWWwWWoFo",
    "oFoWwWWwWgGwWoFo",
    "oFoWwWWwWggwWoFo",
    "oFoWwWWwWWwWWoFo",
    "oFofffffffffffFo",
    "oFoWwWWwWWwWWoFo",
    "oFoWwWWwWWwWWoFo",
    "oFoxwxxwxxwxxoFo",
    "oFooooooooooooFo",
    "offffffffffffffo",
]

BED_16 = [
    "................",
    "..oooooooooooo..",
    "..oWWWWWWWWWWo..",
    "..owwwwwwwwwwo..",
    "..oxPPPPPPPPxo..",
    "..oxPPPPPPppxo..",
    "..oxppppppppxo..",
    "..oxkRRRRRRRxo..",
    "..oxRRRRRRRrxo..",
    "..oxRRRrRRRRxo..",
    "..oxRRRRRRRrxo..",
    "..oxRrRRRRRRxo..",
    "..oxrrrrrrrrxo..",
    "..oWWWWWWWWWWo..",
    "..owoooooooowo..",
    "..oo........oo..",
]

BRAZIER_16 = [
    [
        "..oooooooooooo..",
        ".oyYcyYcYyccYyo.",
        ".ocyccyccycyyco.",
        ".oFFFFFFFFFFFFo.",
        "..ofFFFFFFFFfo..",
        "...offffffffo...",
        "....oooffooo....",
        "......offo......",
        "......oFFo......",
        "......offo......",
        ".....offffo.....",
        "....oFo..oFo....",
        "...oFo....oFo...",
        "...oo......oo...",
        "................",
        "................",
    ],
]
BRAZIER_16.append([l.replace("yYcyYcYycc", "cyYcyYcYyc") for l in BRAZIER_16[0]])

FLAME_16 = [
    [
        "................",
        "................",
        "................",
        "................",
        "................",
        ".......y........",
        "......yy........",
        "......yYy...y...",
        ".....yYYy..yy...",
        "...y.yYZYy.yy...",
        "...yyYZZYyyYy...",
        "..yYYYZZZYYYy...",
        "..yYZZZZZZZYYy..",
        ".yYYZZZZZZZZYy..",
        ".yYYYZZZZZZYYYy.",
        "..yyYYYYYYYYyy..",
    ],
    [
        "................",
        "................",
        "................",
        "................",
        "................",
        "........y.......",
        "........yy......",
        "...y...yYy......",
        "...yy..yYYy.....",
        "...yy.yYZYy.y...",
        "...yYyyYZZYyy...",
        "...yYYYZZZYYYy..",
        "..yYYZZZZZZZYy..",
        "..yYZZZZZZZZYYy.",
        ".yYYYZZZZZZYYYy.",
        "..yyYYYYYYYYyy..",
    ],
]

DOOR   = scale2x(DOOR_16)
BED    = scale2x(BED_16)
BRAZIER = [scale2x(f) for f in BRAZIER_16]
FLAME   = [scale2x(f) for f in FLAME_16]

def grid_px(rows):
    return [[rgb(PAL[ch]) if ch != "." else None for ch in line] for line in rows]

def put(img, g, col, row):
    px = img.load()
    sz = len(g)
    assert sz == 32 and all(len(l) == 32 for l in g), f"bad size: {sz}×{len(g[0])}"
    for y in range(32):
        for x in range(32):
            if g[y][x]:
                px[col * 32 + x, row * 32 + y] = g[y][x]

def build():
    img = Image.new("RGBA", (32 * 10, 32 * 2), (0, 0, 0, 0))
    for i, layout in enumerate(FLOOR_LAYOUTS):
        put(img, floor(10 + i, layout), i, 0)
    put(img, wall_face(1), 4, 0)
    put(img, wall_face(2), 5, 0)
    put(img, grid_px(DOOR),  6, 0)
    put(img, grid_px(BED),   7, 0)
    for k in range(2):
        put(img, grid_px(FLAME[k]),   8 + k, 0)
        put(img, grid_px(BRAZIER[k]), 8 + k, 1)
    return img

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/tiles32/keep.png"
    build().save(out)
    print("wrote", out)

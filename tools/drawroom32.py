"""The keep's room at 32x32: warm brownish-grey flagstones, dark warm stone walls, golden brazier,
to match the keep reference look. ZOOM stays at 4 (k=1 for 32px art; same viewport as 16px tiles).
Writes art/tiles32/keep.png, 32 px cells:
  row 0: floor 0-3 (variants), wall face 4-5, door 6, bed 7, flame 8-9 (above the brazier)
  row 1: brazier 8-9 (two frames; the flame is the cell above)
Run: python tools/drawroom32.py [out.png]"""
import random
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

# --- warm keep palette ---
# Floor: big flagstones, brownish-grey (not the cool purple-grey of the 16 px sheet).
FLOOR_MORTAR = rgb("1e1c18")
FLOOR_STONES = [rgb("504540"), rgb("574d47"), rgb("453e38")]
FLOOR_FLECK  = rgb("3c3630")
FLOOR_EDGE   = rgb("655a52")   # top-edge highlight: stone catches light from above
FLOOR_CRACK  = rgb("181412")   # faint chisel crack through larger stones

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
        # chisel crack on larger stones
        if (x1 - x0) >= 8 and (y1 - y0) >= 6 and r.random() < 0.6:
            cx, cy = r.randint(x0 + 2, x1 - 2), r.randint(y0 + 2, y1 - 2)
            dx = r.choice([-1, 0, 1])
            dy = r.choice([-1, 1]) if dx == 0 else r.choice([-1, 0, 1])
            for i in range(r.randint(2, 5)):
                nx, ny = cx + dx * i, cy + dy * i
                if x0 <= nx <= x1 and y0 <= ny <= y1:
                    g[ny][nx] = FLOOR_CRACK
    return g

# --- wall face: four courses of dressed warm stone ---
WALL = {
    "m": rgb("141210"),   # near-black warm mortar
    "A": rgb("3c3830"),   # warm dark stone
    "a": rgb("343028"),   # slightly darker warm stone
    "L": rgb("4e4640"),   # warm top-course highlight
    "d": rgb("0e0c0a"),   # deep base shadow
}

def wall_face(seed):
    r = random.Random(seed)
    g = [[None] * 32 for _ in range(32)]
    courses = []
    for i in range(4):
        y0 = i * 7
        y1 = y0 + 5
        xj = 3 + r.randrange(26)
        courses.append((y0, y1, xj))
    for idx, (y0, y1, xj) in enumerate(courses):
        for y in range(y0, y1 + 1):
            for x in range(32):
                g[y][x] = WALL["A"] if (x < xj) == (idx % 2 == 0) else WALL["a"]
        for x in range(32): g[y0][x] = WALL["L"]
        for y in range(y0, y1 + 1): g[y][xj] = WALL["m"]
        g[y0][xj] = WALL["m"]
        mortar_y = y1 + 1
        if mortar_y < 27:
            for x in range(32): g[mortar_y][x] = WALL["m"]
    for x in range(32):
        for y in range(27, 32): g[y][x] = WALL["d"]
    return g

# --- hand-drawn tile art ---
PAL = {
    "o": "181229", "F": "6f6e72", "f": "534664",         # outline; iron, its shade
    "W": "a15c34", "w": "764032", "x": "402e2b",         # wood, shade, deep shade
    "g": "ebb85b", "G": "fff1a9",                        # gold (brazier): medium, bright
    "B": "7a4c10", "b": "523008",                        # gold shadow, deep shadow
    "R": "b74132", "r": "7a2849", "k": "e67146",         # blanket, fold, light
    "P": "fff1a9", "p": "aea47e",                        # pillow, its shade
    "Y": "ebb85b", "y": "e67146", "Z": "fff1a9", "c": "b74132",
}

def scale2x(rows16):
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

# Golden bowl brazier: warm brass/gold bowl on three legs, coals visible inside.
# Original design; The Keep reference shows wide gold cauldrons with fire.
BRAZIER_GOLD_16 = [
    [
        "..oooooooooooo..",   # rim outline
        ".oyYcyYcYyccYyo.",   # coals (frame 0)
        ".ocyccyccycyyco.",   # coals inner glow
        ".oggggggggggggo.",   # bowl inside surface (medium gold)
        "..oBgggggggggBo.",   # bowl outer upper (B = shadowed gold)
        "...oBBBBBBBBBoo.",   # bowl outer
        "....oooBBooo....",   # bowl narrowing to stem
        "......oBBo......",   # stem
        "......oggo......",   # stem highlight
        "......oBBo......",   # stem
        ".....oBBBBo.....",   # base flare
        "....ogo..ogo....",   # three legs: two front visible
        "...ogo....ogo...",
        "...oo......oo...",
        "................",
        "................",
    ],
]
BRAZIER_GOLD_16.append([l.replace("yYcyYcYycc", "cyYcyYcYyc") for l in BRAZIER_GOLD_16[0]])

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

DOOR    = scale2x(DOOR_16)
BED     = scale2x(BED_16)
BRAZIER = [scale2x(f) for f in BRAZIER_GOLD_16]
FLAME   = [scale2x(f) for f in FLAME_16]

def grid_px(rows):
    return [[rgb(PAL[ch]) if ch != "." else None for ch in line] for line in rows]

def put(img, g, col, row):
    px = img.load()
    assert len(g) == 32 and all(len(l) == 32 for l in g), \
        f"bad grid at ({col},{row}): {len(g)} rows, first row {len(g[0]) if g else '?'} wide"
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

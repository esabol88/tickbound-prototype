"""The keep's room at 16x16: a trial beside the 8x8 Mini Medieval tiles (F4 in game shows it with the 16 px hero).
Floor and wall stone are patterns made here; the door, bed and brazier are drawn by hand, pixel by pixel.
Writes art/tiles16/keep.png, 16 px cells:
  row 0: floor 0-3 (variants), wall face 4-5, door 6, bed 7, flame 8-9 (above the brazier)
  row 1: brazier 8-9 (two frames; the flame is the cell above)
Run: python tools/drawroom16.py [out.png]"""
import random
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

# Floor: big flagstones, kept quiet so figures stand out on them (low contrast, no bright edges).
FLOOR_MORTAR = rgb("57525e")
FLOOR_STONES = [rgb("6c6770"), rgb("716b70"), rgb("67636e")]
FLOOR_FLECK = rgb("605b67")
FLOOR_EDGE = rgb("77727a")   # a faint light on the top edge of each stone

# Each variant is a few large stones: rectangles (x0, y0, x1, y1) that fill the cell. Joints run along the
# right and bottom edges of each stone; stones on the cell's right or bottom edge carry no joint there, so
# stones seem to run on into the next cell and the joints never line up into stripes.
FLOOR_LAYOUTS = [
    [(0, 0, 9, 10), (10, 0, 15, 5), (10, 6, 15, 15), (0, 11, 9, 15)],
    [(0, 0, 5, 15), (6, 0, 15, 8), (6, 9, 15, 15)],
    [(0, 0, 15, 6), (0, 7, 7, 15), (8, 7, 15, 15)],
    [(0, 0, 11, 12), (12, 0, 15, 15), (0, 13, 11, 15)],
]

def floor(seed, layout):
    r = random.Random(seed)
    g = [[None] * 16 for _ in range(16)]
    for x0, y0, x1, y1 in layout:
        shade = r.choice(FLOOR_STONES)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g[y][x] = shade
        for x in range(x0, x1 + 1):
            if y0 > 0: g[y0][x] = FLOOR_EDGE
            if y1 < 15: g[y1][x] = FLOOR_MORTAR
        if x1 < 15:
            for y in range(y0, y1 + 1): g[y][x1] = FLOOR_MORTAR
        for _ in range(2):
            fx, fy = r.randrange(x0, x1 + 1), r.randrange(y0, y1 + 1)
            if g[fy][fx] == shade: g[fy][fx] = FLOOR_FLECK
    return g

# Wall face: courses of dressed stone, darker toward the floor.
WALL = {"m": rgb("2a2942"), "A": rgb("534664"), "a": rgb("4a3f5a"), "L": rgb("6f6e72"), "d": rgb("1f1d33")}

def wall_face(seed):
    r = random.Random(seed)
    g = [[None] * 16 for _ in range(16)]
    rows = [(0, 3, 3 + r.randrange(4)), (5, 8, 9 + r.randrange(4)), (10, 13, 2 + r.randrange(5))]
    for y0, y1, xj in rows:
        for y in range(y0, y1 + 1):
            for x in range(16):
                g[y][x] = WALL["A"] if (x < xj) == (y0 % 2 == 0) else WALL["a"]
        for x in range(16):
            g[y0][x] = WALL["L"]          # light along the top of each course
        for y in range(y0, y1 + 1):
            g[y][xj] = WALL["m"]
        g[y0][xj] = WALL["m"]
    for x in range(16):
        g[4][x] = WALL["m"]
        g[9][x] = WALL["m"]
        g[14][x] = WALL["d"]              # the wall's foot, in shadow
        g[15][x] = WALL["d"]
    return g

PAL = {
    "o": "181229", "F": "6f6e72", "f": "534664",             # outline; iron, its shade
    "W": "a15c34", "w": "764032", "x": "402e2b",             # wood, its shade, deep shade
    "g": "ebb85b", "G": "fff1a9",                            # brass, its shine
    "R": "b74132", "r": "7a2849", "k": "e67146",             # blanket, fold, light
    "P": "fff1a9", "p": "aea47e",                            # pillow, its shade
    "Y": "ebb85b", "y": "e67146", "Z": "fff1a9", "c": "b74132",  # flame: yellow, orange, white heart, coal
}

DOOR = [  # planks under iron bands, in a stone frame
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
BED = [  # seen from above and a little south: headboard, pillow, red blanket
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
BRAZIER = [  # an iron bowl of coals on three legs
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
BRAZIER.append([l.replace("yYcyYcYycc", "cyYcyYcYyc") for l in BRAZIER[0]])  # the coals flicker
FLAME = [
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

def grid_px(grid):
    return [[rgb(PAL[ch]) if ch != "." else None for ch in line] for line in grid]

def put(img, g, col, row):
    px = img.load()
    assert len(g) == 16 and all(len(l) == 16 for l in g)
    for y in range(16):
        for x in range(16):
            if g[y][x]:
                px[col * 16 + x, row * 16 + y] = g[y][x]

def build():
    img = Image.new("RGBA", (16 * 10, 16 * 2), (0, 0, 0, 0))
    for i, layout in enumerate(FLOOR_LAYOUTS):
        put(img, floor(10 + i, layout), i, 0)
    put(img, wall_face(1), 4, 0)
    put(img, wall_face(2), 5, 0)
    put(img, grid_px(DOOR), 6, 0)
    put(img, grid_px(BED), 7, 0)
    for k in range(2):
        put(img, grid_px(FLAME[k]), 8 + k, 0)
        put(img, grid_px(BRAZIER[k]), 8 + k, 1)
    return img

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/tiles16/keep.png"
    build().save(out)
    print("wrote", out)

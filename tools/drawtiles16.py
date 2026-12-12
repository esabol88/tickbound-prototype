"""The world's tiles at 16x16, in Mini Medieval's colours: ground and walls made as patterns, objects and items
drawn by hand as text grids. Writes art/tiles16/world.png and data/tiles16.lua (where each tile sits, read by
data/tiles.lua). The keep's own pieces are in tools/drawroom16.py.
Run: python tools/drawtiles16.py [png] [lua]"""
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import drawroom16 as room

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def blank():
    return [[None] * 16 for _ in range(16)]

def speckle(g, r, colour, n, size=1, ys=(0, 16)):
    for _ in range(n):
        x, y = r.randrange(16), r.randrange(*ys)
        for dx in range(size):
            g[y][(x + dx) % 16] = colour

def fill(colour):
    return [[colour] * 16 for _ in range(16)]

# ---------------------------------------------------------------------------------------------------------
# Ground: quiet, so figures stand out. Every pattern wraps at the cell's edges, so cells tile without seams.
# ---------------------------------------------------------------------------------------------------------
def grass(seed, weeds=False):
    r = random.Random(seed)
    g = fill(rgb("56642e"))
    speckle(g, r, rgb("4c5a29"), 18)
    for _ in range(6):  # tufts: a blade or two, light on top
        x, y = r.randrange(16), r.randrange(1, 16)
        g[y][x] = rgb("7e9432"); g[y - 1][x] = rgb("7e9432")
        g[y][(x + 1) % 16] = rgb("677a30")
    if weeds:
        for _ in range(3):
            x, y = r.randrange(1, 15), r.randrange(3, 16)
            for k in range(3): g[y - k][x] = rgb("7e9432")
            g[y - 2][x - 1] = rgb("7e9432"); g[y - 3][x + 1] = rgb("7e9432")
        for _ in range(2):
            x, y = r.randrange(16), r.randrange(16)
            g[y][x] = rgb("c9c03d")
    return g

def deco(g, seed, kind):
    """A small thing on the ground, so a field of one ground has places you can tell apart: flowers, a stone,
    a twig or root, tracks in the snow, a puddle. Kept off the cell's edges so it never meets its neighbour."""
    r = random.Random(seed)
    x, y = r.randrange(4, 11), r.randrange(4, 11)
    def put(dx, dy, c): g[y + dy][x + dx] = rgb(c)
    if kind == "flowers":
        for _ in range(r.choice((2, 3))):
            cx, cy = r.randrange(-3, 4), r.randrange(-3, 4)
            petal = r.choice(("e67a84", "fff1a9", "c9c03d"))
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)): put(cx + dx, cy + dy, petal)
            put(cx, cy, "ebb85b" if petal != "c9c03d" else "e67146")
    elif kind == "stone":
        for dx in range(3): put(dx - 1, -1, "8c8a86"); put(dx - 1, 0, "6f6e72"); put(dx - 1, 1, "534664")
        put(-2, 0, "534664"); put(2, 0, "534664"); put(-1, -1, "aea47e")
    elif kind == "twig":
        for k in range(5): put(k - 2, (k // 2) - 1, "764032")
        put(-2, -2, "402e2b"); put(2, 1, "402e2b"); put(0, 1, "a15c34")
    elif kind == "tracks":
        for k in range(3):
            put(-3 + k * 3, -2 + k * 2, "aea47e"); put(-2 + k * 3, -2 + k * 2, "aea47e")
    elif kind == "puddle":
        for dx in range(-2, 3): put(dx, 0, "24505f")
        for dx in range(-1, 2): put(dx, -1, "24505f"); put(dx, 1, "24505f")
        put(-1, -1, "2a7d75"); put(0, -1, "6dba79")
    return g

def gravel(seed):
    r = random.Random(seed)
    g = fill(rgb("5e5862"))
    speckle(g, r, rgb("55505b"), 20)
    for _ in range(9):  # pebbles: light top, dark underside
        x, y = r.randrange(16), r.randrange(15)
        w = r.choice((1, 2))
        for dx in range(w):
            g[y][(x + dx) % 16] = rgb("6f6a72")
            g[y + 1][(x + dx) % 16] = rgb("4a4552")
    return g

def road(seed):
    r = random.Random(seed)
    g = fill(rgb("6e4a34"))
    speckle(g, r, rgb("65432f"), 24)
    speckle(g, r, rgb("7a5439"), 14)
    for _ in range(4):
        x, y = r.randrange(16), r.randrange(15)
        g[y][x] = rgb("7d7470"); g[y + 1][x] = rgb("4f3a2c")
    return g

def water(seed):
    r = random.Random(seed)
    g = fill(rgb("24505f"))
    speckle(g, r, rgb("214a58"), 20)
    for _ in range(4):  # ripples: short light strokes
        x, y = r.randrange(16), r.randrange(16)
        for dx in range(r.choice((2, 3))):
            g[y][(x + dx) % 16] = rgb("2a7d75")
    g[r.randrange(16)][r.randrange(16)] = rgb("6f9e93")
    return g

def swamp(seed):
    r = random.Random(seed)
    g = fill(rgb("3c4a2c"))
    speckle(g, r, rgb("35422a"), 20)
    for _ in range(3):  # pools
        x, y = r.randrange(16), r.randrange(16)
        for dy in range(2):
            for dx in range(r.choice((3, 4))):
                g[(y + dy) % 16][(x + dx) % 16] = rgb("24505f")
    for _ in range(4):  # reeds
        x, y = r.randrange(16), r.randrange(3, 16)
        for k in range(3): g[y - k][x] = rgb("7e9432")
    return g

# Scatter: drawn over gravel, so clear around the pieces.
def rubble(seed, planks=False, stones=5):
    r = random.Random(seed)
    g = blank()
    for _ in range(stones):
        x, y = r.randrange(1, 13), r.randrange(2, 13)
        w, h = r.choice((2, 3)), r.choice((2, 2, 3))
        for dy in range(h):
            for dx in range(w):
                g[y + dy][x + dx] = rgb("6f6e72") if dy == 0 else rgb("534664")
        for dx in range(w): g[y + h][x + dx] = rgb("2a2942")
    if planks:
        for _ in range(2):
            x, y = r.randrange(1, 8), r.randrange(3, 13)
            for dx in range(6):
                g[y][x + dx] = rgb("a15c34"); g[y + 1][x + dx] = rgb("764032")
    return g

def ash(seed, patches=4):
    r = random.Random(seed)
    g = blank()
    for _ in range(patches):
        x, y = r.randrange(1, 12), r.randrange(1, 13)
        for dy in range(r.choice((2, 3))):
            for dx in range(r.choice((3, 4, 5))):
                g[y + dy][x + dx] = r.choice((rgb("3b3644"), rgb("443e4c"), rgb("2a2942")))
    g[r.randrange(4, 12)][r.randrange(4, 12)] = rgb("e67146")
    return g

def fringe(seed, side):
    """Grass spilling over the edge of the next cell: ragged, 1-4 px deep along `side` (n, e, s, w), clear
    elsewhere. The renderer lays it on ground beside grass, so grass meets stone without a square edge."""
    r = random.Random(seed)
    g = blank()
    for i in range(16):
        depth = r.choice((1, 1, 2, 2, 3, 4))
        for k in range(depth):
            colour = rgb("56642e") if k < depth - 1 else rgb("4c5a29")
            if k == depth - 1 and r.random() < 0.3: colour = rgb("7e9432")
            x, y = {"n": (i, k), "s": (i, 15 - k), "w": (k, i), "e": (15 - k, i)}[side]
            g[y][x] = colour
    return g

# ---------------------------------------------------------------------------------------------------------
# Walls
# ---------------------------------------------------------------------------------------------------------
CASTLE = {"m": rgb("2a2942"), "A": rgb("6f6e72"), "a": rgb("66636c"), "L": rgb("8c8a86"), "d": rgb("3a3550"),
          "o": rgb("181229")}

def castle_face(end):
    """The face of a curtain wall: big blocks under a row of merlons. end: -1 left end, 0 middle, 1 right end."""
    g = blank()
    for y in range(16):
        for x in range(16):
            g[y][x] = CASTLE["A"]
    for x in range(16):  # merlons and the gaps between them
        if x % 8 in (5, 6, 7):
            for y in range(0, 3): g[y][x] = None
        else:
            g[0][x] = CASTLE["L"]
    for y0, joint in ((3, (3, 11)), (8, (7, 15)), (13, (3, 11))):
        for x in range(16): g[y0][x] = CASTLE["m"]
        for j in joint:
            for y in range(y0 + 1, min(16, y0 + 5)): g[y][j] = CASTLE["m"]
        for x in range(16):
            if y0 + 1 < 16 and g[y0 + 1][x] != CASTLE["m"]: g[y0 + 1][x] = CASTLE["L"]
    for x in range(16): g[15][x] = CASTLE["d"]
    if end == -1:
        for y in range(16):
            if g[y][0]: g[y][0] = CASTLE["o"]
    if end == 1:
        for y in range(16):
            if g[y][15]: g[y][15] = CASTLE["o"]
    return g

def castle_top(end):
    """The wall walk seen from above: flagstones, with a lip along the far edge."""
    g = fill(rgb("534664"))
    for x in range(16):
        g[0][x] = CASTLE["L"]; g[1][x] = CASTLE["A"]
        g[8][x] = CASTLE["m"]
    for y in range(2, 16):
        g[y][5 if y < 8 else 11] = CASTLE["m"]
    if end == -1:
        for y in range(16): g[y][0] = CASTLE["o"]
    if end == 1:
        for y in range(16): g[y][15] = CASTLE["o"]
    return g

def rock(seed, depth):
    """Cave rock: depth 1 is the face you can see, 2 is deeper and darker."""
    r = random.Random(seed)
    base = rgb("4a4155") if depth == 1 else rgb("312b42")
    g = fill(base)
    light, dark = (rgb("5c5266"), rgb("2a2942")) if depth == 1 else (rgb("3b3450"), rgb("231f36"))
    for _ in range(5):  # facets: a light edge over a dark seam
        x, y = r.randrange(16), r.randrange(1, 15)
        for dx in range(r.choice((3, 4, 5))):
            g[y][(x + dx) % 16] = light
            g[y + 1][(x + dx) % 16] = dark
    speckle(g, r, dark, 10)
    return g

def loose_wall(seed):
    g = room.wall_face(seed)
    r = random.Random(seed)
    for _ in range(3):  # stones standing proud, and cracks
        x, y = r.randrange(1, 12), r.choice((1, 6, 11))
        for dx in range(3):
            g[y][x + dx] = rgb("8c8a86"); g[y + 1][x + dx] = rgb("6f6e72"); g[y + 2][x + dx] = rgb("6f6e72")
    for y in range(2, 13):
        g[y][8 + (y % 3) - 1] = rgb("181229")
    return g

def bricked_wall():
    g = room.wall_face(7)
    for y in range(2, 14):  # an arch filled with newer, lighter brick
        half = 5 if y > 4 else 3 + (y - 2)
        for x in range(8 - half, 8 + half):
            g[y][x] = rgb("8a6a55") if (x + (y // 2) * 2) % 4 else rgb("5e4a42")
        if y % 2 == 0:
            for x in range(8 - half, 8 + half): g[y][x] = rgb("5e4a42")
    for y in range(2, 14):
        half = 5 if y > 4 else 3 + (y - 2)
        g[y][8 - half - 1] = rgb("181229"); g[y][8 + half] = rgb("181229")
    for x in range(5, 11): g[1][x] = rgb("181229")
    return g

# ---------------------------------------------------------------------------------------------------------
# Objects and items, by hand. '.' is clear; letters from PAL.
# ---------------------------------------------------------------------------------------------------------
PAL = dict(room.PAL)
PAL.update({
    "o": "181229",
    "I": "534664", "i": "2a2942", "N": "6f6e72", "n": "8c8a86",   # iron dark, darker; stone, light stone
    "K": "aea47e", "q": "fff1a9",                                 # bone / pale, highlight
    "M": "c23753", "u": "e67a84", "z": "3a1b40",                  # arcane glow, its light, deep violet
    "E": "56642e", "j": "7e9432",                                 # green (straw, moss), light
    "D": "24505f", "l": "2a7d75",                                 # water
    "A": "c9c03d",                                                # straw yellow
})

def lock(grid):
    g = [list(l) for l in grid]
    for (x, y), ch in {(7, 7): "o", (8, 7): "o", (6, 8): "o", (7, 8): "g", (8, 8): "g", (9, 8): "o",
                       (6, 9): "o", (7, 9): "g", (8, 9): "x", (9, 9): "o", (7, 10): "o", (8, 10): "o",
                       (7, 6): "F", (8, 6): "F"}.items():
        g[y][x] = ch
    return ["".join(l) for l in g]

SEALED = [  # black iron, riveted, with a violet glimmer in its seams
    "oNNNNNNNNNNNNNNo",
    "oNooooooooooooNo",
    "oNoiiiiIiiiiioNo",
    "oNoiNiiIiiiNioNo",
    "oNoiiiiIiiiiioNo",
    "oNoIIIIMIIIIIoNo",
    "oNoiiiiIiiiiioNo",
    "oNoiiiizziiiioNo",
    "oNoiiiizMiiiioNo",
    "oNoiiiiIiiiiioNo",
    "oNoIIIIIIIMIIoNo",
    "oNoiNiiIiiiNioNo",
    "oNoiiiiIiiiiioNo",
    "oNoiiiiIiiiiioNo",
    "oNooooooooooooNo",
    "oIIIIIIIIIIIIIIo",
]
GATE = [  # a portcullis over the road: iron bars, the road showing between
    "oooooooooooooooo",
    "oNNNNNNNNNNNNNNo",
    "ooIooIooIooIooIo",
    ".oIo.oIo.oIo.oI.",
    ".oIo.oIo.oIo.oI.",
    "oooooooooooooooo",
    "oIIIIIIIIIIIIIIo",
    "ooIooIooIooIooIo",
    ".oIo.oIo.oIo.oI.",
    ".oIo.oIo.oIo.oI.",
    "oooooooooooooooo",
    "oIIIIIIIIIIIIIIo",
    "ooIooIooIooIooIo",
    ".oIo.oIo.oIo.oI.",
    ".oIo.oIo.oIo.oI.",
    ".oNo.oNo.oNo.oN.",
]
BUNK = [  # a narrow bunk, grey blanket
    "................",
    "...oooooooooo...",
    "...oWWWWWWWWo...",
    "...owwwwwwwwo...",
    "...oxKKKKKKxo...",
    "...oxKKKKKpxo...",
    "...oxppppppxo...",
    "...oxNNNNNNxo...",
    "...oxNNNNNIxo...",
    "...oxNNINNNxo...",
    "...oxNNNNNIxo...",
    "...oxNINNNNxo...",
    "...oxIIIIIIxo...",
    "...oWWWWWWWWo...",
    "...owoooooowo...",
    "...oo......oo...",
]
COT = [  # canvas slung on a low frame
    "................",
    "................",
    "....oooooooo....",
    "...oWoooooooWo..",
    "...oKKKKKKKKo...",
    "...oKKKKKKKpo...",
    "...oKpKKKKKKo...",
    "...oKKKKKKKpo...",
    "...oKKKKpKKKo...",
    "...oKKKKKKKKo...",
    "...oKKpKKKKpo...",
    "...oKKKKKKKKo...",
    "...oWoooooooWo..",
    "....wo.....ow...",
    "....oo.....oo...",
    "................",
]
WORKBENCH = [  # a heavy table with a saw, a hammer and shavings
    "................",
    "................",
    "..oooooooooooo..",
    ".oWWWWWWWWWWWWo.",
    ".oWNNNNNoWWgWWo.",
    ".oWWWWWWWWWxWWo.",
    ".oWWKWWWWWWxWWo.",
    ".owwwwwwwwwwwwo.",
    ".oooooooooooooo.",
    "..oWo......oWo..",
    "..owo......owo..",
    "..owo......owo..",
    "..owo.KK...owo..",
    "..oxo......oxo..",
    "..ooo......ooo..",
    "................",
]
POST = [  # a straw man on a post, for drill
    "......oooo......",
    ".....oAAAAo.....",
    ".....oAjAAo.....",
    "......oAAo......",
    "..ooooooooooooo.",
    "..oAAAAWWAAAAAo.",
    "..oooooWWooooo..",
    "......oAAo......",
    "......oAjAo.....",
    "......oAAAo.....",
    "......oWWo......",
    "......oWWo......",
    "......owwo......",
    ".....owwwwo.....",
    "....oxxxxxxo....",
    "....oooooooo....",
]
BOOKCASE = [
    "oooooooooooooooo",
    "oWWWWWWWWWWWWWWo",
    "oWoooooooooooooW",
    "oWoRuDKgCRlKAoWo".replace("C", "R"),
    "oWoRuDKgRRlKAoWo",
    "oWoRrDKgRclKjoWo".replace("c", "r"),
    "oWwwwwwwwwwwwwWo",
    "oWoooooooooooooW",
    "oWoKAlRgDuRKoWWo",
    "oWoKAlRgDuRKoWWo",
    "oWoKAlrgDuRKoWWo",
    "oWwwwwwwwwwwwwWo",
    "oWoooooooooooooW",
    "oWogRKDoooooooWo",
    "oWwwwwwwwwwwwwWo",
    "oxxxxxxxxxxxxxxo",
]
BARRELS = [
    "................",
    "...oooo.........",
    "..oWWWWo..oooo..",
    ".oIIIIIIooWWWWo.",
    ".oWWWwWWoIIIIIIo",
    ".oWWWwWWoWWWwWWo",
    ".oWWWwWWoWWWwWWo",
    ".oIIIIIIoWWWwWWo",
    ".oWWWwWWoIIIIIIo",
    ".oWWWwWWoWWWwWWo",
    ".oWWWwWWoWWWwWWo",
    ".oIIIIIIoWWWwWWo",
    ".owwwwwwoIIIIIIo",
    "..oooooo.owwwwwo",
    "..........oooooo",
    "................",
]
HEAP = [  # a mound of fallen stone
    "................",
    "................",
    "................",
    "......oooo......",
    ".....onnNNo.....",
    "...ooNNNNINoo...",
    "..onnNIoNNNnNo..",
    "..oNNNNNNnnNIo..",
    ".onNINnnNNINNNo.",
    ".oNNNNNNNINNNIo.",
    "onnNIoNNnnNNNNNo",
    "oNNNNNNINNNoINIo",
    "oNINNnnNNNINNNNo",
    "oIIIIIIIIIIIIIIo",
    ".oooooooooooooo.",
    "................",
]
WELL = [  # a ring of stones round dark water, a beam and a bucket
    "..oooooooooooo..",
    "..oWWWWWWWWWWo..",
    "..oowoooooowoo..",
    "...ow......wo...",
    "...ow..oo..wo...",
    "..oowooWWoowoo..",
    ".onnNNNoWoNNnno.",
    "onNNoooooooNNNNo",
    "oNNoDDDDDDDoNNIo",
    "oNNoDDlDDDDoNNNo",
    "onNoDDDDDlDoNnNo",
    "oNNoooooooooNNIo",
    "oNNNNnnNNNNNNNNo",
    "oIIIIIIIIIIIIIIo",
    ".oooooooooooooo.",
    "................",
]
def _small_stair(down):
    """One tile: a short flight between two rails, a ball-capped post at the foot of each (after the keep's
    stairwells, tools/drawkeep16.py stair). Down: a well whose steps darken northward under a dark lintel.
    Up: steps lightening toward the top, where a pale landing shows."""
    g = [["o"] * 16 for _ in range(16)]
    def r(x0, y0, x1, y1, c):
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1): g[yy][xx] = c
    steps = ["z", "i", "I", "N", "n"] if down else ["q", "K", "n", "N", "I"]   # nearest the top first
    for k, col in enumerate(steps):
        y0 = 1 + k * 3
        r(3, y0, 12, y0 + 1, col)
        r(3, y0 + 2, 12, y0 + 2, "o" if down else ("N" if k < 2 else "i"))
        if not down: r(3, y0, 12, y0, "q" if k < 2 else "K")
    if down:  # the well's walls: a pixel of each inner face, two at the deep end
        for y in range(1, 15):
            d = 2 if y < 7 else 1 if y < 12 else 0
            if d: r(3, y, 2 + d, y, "I"); r(13 - d, y, 12, y, "i")
        r(3, 0, 12, 0, "o")
    else:
        r(3, 0, 12, 0, "q")
    for x0, lit in ((0, True), (13, False)):  # the rails, and a ball on a post at the foot of each
        r(x0, 0, x0 + 2, 15, "o"); r(x0 + 1, 0, x0 + 1, 15, "K" if lit else "N")
        r(x0 + 1, 13, x0 + 1, 14, "n" if lit else "I")
        g[10][x0 + 1] = "q" if lit else "K"; g[11][x0 + 1] = "n" if lit else "N"
        g[9][x0 + 1] = "o"; g[12][x0 + 1] = "o"
    return ["".join(row) for row in g]
STAIRS_DOWN = _small_stair(True)
STAIRS_UP = _small_stair(False)
CRACK = [  # a split in the rock, dark inside
    "................",
    "........oo......",
    ".......oio......",
    ".......oio......",
    "......oiio......",
    "......oiiio.....",
    ".....oiiiio.....",
    ".....oiiiiio....",
    "......oiiiio....",
    "......oiiio.....",
    ".....oiiio......",
    ".....oiio.......",
    "......oio.......",
    "......oo........",
    "................",
    "................",
]
CACHE = [  # a small iron-bound chest
    "................",
    "................",
    "................",
    "................",
    "...oooooooooo...",
    "..oWWWWWWWWWWo..",
    "..oIwwwwwwwwIo..",
    "..oooooooooooo..",
    "..oWWWWggWWWWo..",
    "..oIWWWgxWWWIo..",
    "..oWWWWWWWWWWo..",
    "..oIwwwwwwwwIo..",
    "..oxxxxxxxxxxo..",
    "...oooooooooo...",
    "................",
    "................",
]
WEB = [
    "o.......o.......",
    ".K.....K........",
    "..K...K.........",
    "...KKKKKK.......",
    "..KK.K..K.......",
    ".K.K.K.K........",
    "K..KKKKK........",
    "...K.K.K........",
    "..K..K..K.......",
    ".K...K...K......",
    "K....K....K.....",
    ".....K..........",
    "................",
    "................",
    "................",
    "................",
]
SHRINE = [  # a stone plinth holding a violet flame
    "................",
    "......u.........",
    ".....uMu........",
    ".....MuMu.......",
    "....uMMMu.......",
    "....oMuMMo......",
    "...ozMMMMzo.....",
    "..ooooooooooo...",
    "..onnnnnnnnno...",
    "..oNNNNNNNNNo...",
    "...oNNzzzNNo....",
    "...oNNNNNNNo....",
    "...oNNNNNNNo....",
    "..oIIIIIIIIIo...",
    "..ooooooooooo...",
    "................",
]
MEMORIAL = [  # a standing stone cut with lines of names
    "................",
    ".....oooooo.....",
    "....oKKKKKKo....",
    "...oKqqKKKKKo...",
    "...oKKKKKKKKo...",
    "...oKpppppKKo...",
    "...oKKKKKKKpo...",
    "...oKppppKKKo...",
    "...oKKKKKKKpo...",
    "...oKpppppKKo...",
    "...oKKKKKKKpo...",
    "...oKppKpppKo...",
    "...opKKKKKKpo...",
    "..oIIIIIIIIIIo..",
    "..oooooooooooo..",
    "................",
]
COLD_BRAZIER = [l.replace("y", "N").replace("Y", "n").replace("c", "I") for l in room.BRAZIER[0]]
HEARTH = [  # a stone hearth, ash in it
    "................",
    "..oooooooooooo..",
    "..onnnnnnnnnno..",
    "..oNNNNNNNNNNo..",
    "..oNNooooooNNo..",
    "..oNoiiiiiioNo..",
    "..oNoiiiiiioNo..",
    "..oNoiiiiiioNo..",
    "..oNoiiiiiioNo..",
    "..oNoiNNINioNo..",
    "..oNoNIINNNoNo..",
    "..oNNNNNNNNNNo..",
    "..oIIIIIIIIIIo..",
    "..oooooooooooo..",
    "................",
    "................",
]
def forge(frame):
    g = [list(l) for l in HEARTH]
    flame = {0: [(6, 7), (7, 6), (8, 7), (9, 6), (7, 8), (8, 8), (6, 8), (9, 8)],
             1: [(6, 6), (7, 7), (8, 6), (9, 7), (7, 8), (8, 8), (6, 8), (9, 8)]}[frame]
    for x, y in flame: g[y][x] = "Y"
    for x in range(5, 11): g[9][x] = "y"
    g[8][7] = "Z"
    return ["".join(l) for l in g]
PIT = [  # the signal fire's stone ring and logs (its flame is the cell above)
    "................",
    "....oooooooo....",
    "..oonnNNNNnnoo..",
    ".onNNcyYyYcyNNo.",
    ".oNcYYZZZZYYcNo.",
    ".oNWWcYZZYcWWNo.",
    ".oNwWWcyycWWwNo.",
    ".oNNwwWWWWwwNNo.",
    "..oNNNNNNNNNNo..",
    "...oIIIIIIIIo...",
    "....oooooooo....",
    "................",
    "................",
    "................",
    "................",
    "................",
]
# Items, small and central.
POTION = [
    "................", "................", "................", "......oooo......", ".......KK.......",
    "......oNNo......", ".....oRRRRo.....", "....oRkRRRRo....", "....oRRRRRRo....", "....oRRRRrRo....",
    ".....orrrro.....", "......oooo......", "................", "................", "................",
    "................",
]
RATION = [
    "................", "................", "................", "................", "....oooooooo....",
    "...oSSSSSSsSo...", "..oSGSSSSSSssSo.".replace("G", "S")[:16], "..osSSSSSSSSsso.", "..oKKKKKKKKKKKo.",
    "..oKpKKKKKKpKKo.", "..oKKKKKKKKKKKo.", "...oooooooooooo.", "................", "................",
    "................", "................",
]
KEY = [
    "................", "................", "................", "................", "...ooo..........",
    "..oNnNo.........", "..oN.Nooooooooo.", "..oN.NNNNNNNNNNo", "..oNnNoooooNoNo.", "...ooo.....oNoo.",
    "...........ooo..", "................", "................", "................", "................",
    "................",
]
BLADE = [
    "................", "..............oo", ".............oqo", "............oqNo", "...........oqNo.",
    "..........oqNo..", ".........oqNo...", "........oqNo....", "...o...oqNo.....", "...ogooqNo......",
    "....ogqNo.......", "....oxgo........", "...oxooGo.......".replace("G", "g"), "..oxo..oo.......",
    "..oo............", "................",
]
AXE = [
    "................", "................", "........ooo.....", ".......oNnNo....", "......oNnNNNo...",
    "......oNNWoNo...", ".......ooWooo...", "........oWo.....", ".......oWo......", "......oWo.......",
    ".....oWo........", "....oWo.........", "...owo..........", "..oxo...........", "..oo............",
    "................",
]
SHIELD = [
    "................", "................", "....oooooooo....", "...oWWWWWWWWo...", "..oWRRRRRRRRWo..",
    "..oWRRRRgRRRWo..", "..oWRRRggRRRWo..", "..oWRRggggRRWo..", "..oWRRRggRRRWo..", "...oWRRgRRRWo...",
    "...oWRRRRRRWo...", "....oWRRRRWo....", ".....oWRRWo.....", "......oWWo......", ".......oo.......",
    "................",
]
COAT = [  # a mail coat
    "................", "................", "....oo....oo....", "...oNNo..oNNo...", "..oNnNNooNNnNo..",
    ".oNNNNNNNNNNNNo.", ".oNnoNNNNNNonNo.", ".oNNoNnNNnNoNNo.", "..oo.NNNNNN.oo..".replace(".", "o", 1)[:16],
    "....oNnNNnNo....", "....oNNNNNNo....", "....oNnNNnNo....", "....oNNNNNNo....", "....oIIIIIIo....",
    ".....oooooo.....", "................",
]
CORPSE = [  # someone fallen, face down, in a dark cloak
    "................", "................", "................", "................", "................",
    "................", "...ooo..........", "..oHHHooooooo...", ".oHHHoiiiiiiioo.", ".oSHoIiIIIIiiiBo",
    "..oooiiIiiiIiiBo", "....oRiiiiiiooo.", "...oRRRoooooo...", "....ooo.........", "................",
    "................",
]
PAL.update({"H": "2a2942", "S": "c78539", "s": "a15c34", "B": "764032"})

# Resource icons for the interface.
LOGS = [
    "................", "................", "................", "....oooooooooo..", "...oVVVVVVVVVoWo",
    "...oVwVVVVVVVoxo", "..ooooooooooooo.", ".oVVVVVVVVVoWo..", ".oVVVwVVVVVoxo..", ".ooooooooooooo..",
    "....oVVVVVVVVVoW", "....oVVwVVVVVox".ljust(16, "o")[:16], "....ooooooooooo.", "................",
    "................", "................",
]
PAL.update({"V": "a15c34"})
STONES = [
    "................", "................", "................", "................", "......oooo......",
    ".....onnNNo.....", "....onNNNNIo....", "..oooNNNNNIooo..", ".onnNoIIIIIonNo.", ".oNNNNo..oNNNIo.",
    ".oNNNIo..oNNIIo.", ".oIIIIo..oIIIo..", "..oooo....ooo...", "................", "................",
    "................",
]
INGOT = [
    "................", "................", "................", "................", "................",
    "......oooooooo..", ".....onnnnnnNo..", "....onnnnnnNNo..", "...onnnnnnNNo...", "..oooooooooNo...",
    "..oNNNNNNNoNo...", "..oNNNNNNNoo....", "..oIIIIIIIo.....", "...ooooooo......", "................",
    "................",
]
PITCHPOT = [
    "................", "................", "................", ".....oooooo.....", "....oiiiiiio....",
    "...oiiNiiiiio...", "...ooooooooo....".ljust(16, ".")[:16], "...oIIIIIIIIo...", "..oIiiiiiiiiIo..",
    "..oIiiiiiiiiIo..", "..oIiNiiiiiiIo..", "..oIiiiiiiiiIo..", "...oIIIIIIIIo...", "....oooooooo....",
    "................", "................",
]

# ---------------------------------------------------------------------------------------------------------
# Beyond the gates (src/expedition.lua): snow on the north road, a trail of packed earth, pines, boulders, the
# host's tents and fires, and things worth carrying home.
# ---------------------------------------------------------------------------------------------------------
def snow(seed):
    r = random.Random(seed)
    g = fill(rgb("dacea4"))
    speckle(g, r, rgb("d2c69c"), 22)
    for _ in range(4):  # drifts: a pale crest over a soft shadow
        x, y = r.randrange(16), r.randrange(1, 15)
        for dx in range(r.choice((3, 4, 5))):
            g[y][(x + dx) % 16] = rgb("fff1a9")
            g[y + 1][(x + dx) % 16] = rgb("aea47e")
    return g

def trail(seed):
    r = random.Random(seed)
    g = fill(rgb("764032"))
    speckle(g, r, rgb("6e3a2f"), 26)
    for _ in range(5):  # pebbles
        x, y = r.randrange(16), r.randrange(15)
        g[y][x] = rgb("a15c34"); g[y + 1][x] = rgb("402e2b")
    return g

PAL.update({"t": "24505f"})  # the pines' shadow side
PINE = [
    ".......oo.......",
    "......ojto......",
    ".....ojEEto.....",
    "....ojEEEtto....",
    "...ojjEEEEtto...",
    "..ojEEEEEEttto..",
    "..ooojEEEttooo..",
    "..ojjEEEEEEtto..",
    ".ojEEEEEEEEttto.",
    "oojEEEEEEEEEttoo",
    "ojEEEEEEEEEEttto",
    "ottEEEEEEEttttto",
    ".oooooooooooooo.",
    "......owxo......",
    "......owxo......",
    ".....oooooo.....",
]
# The forest beyond the gates, drawn as walls are (src/render.lua, wall style "forest"): a mass of pine tops seen
# from above, darker deeper in, and a face of trunks under low boughs where open ground lies to the south.
# The tops sit two to a row in rows offset like bricks and wrap at the cell's edges, so the mass has no seams.
CONE = [  # one pine top, 8 wide: l light side, m middle, s shadow side
    "...ls...",
    "..llms..",
    "..lmms..",
    ".llmmss.",
    ".lmmmms.",
    "llmmmmss",
    "lmmmmmms",
    "lmmmmmss",
    "lmmmmsss",
    ".mmmsss.",
]
FOREST = {
    "green": {"l": "7e9432", "m": "56642e", "s": "24505f", "bg": "2a2942", "cap": None},
    "deep": {"l": "56642e", "m": "24505f", "s": "2a2942", "bg": "181229", "cap": None},
    "snow": {"l": "7e9432", "m": "56642e", "s": "24505f", "bg": "2a2942", "cap": ("fff1a9", "dacea4")},
    "snow_deep": {"l": "56642e", "m": "24505f", "s": "2a2942", "bg": "181229", "cap": ("dacea4", "aea47e")},
}

def _cone(g, pal, x0, y0, r, wrap=True, cut=16):
    for dy, line in enumerate(CONE):
        y = y0 + dy
        if wrap: y %= 16
        elif y < 0 or y >= cut: continue
        for dx, ch in enumerate(line):
            if ch == ".": continue
            c = pal[ch]
            if pal["cap"] and dy < 4 and ch != "s": c = pal["cap"][0] if ch == "l" or dy < 2 else pal["cap"][1]
            elif ch == "m" and r.random() < 0.08: c = pal["l"]
            g[y][(x0 + dx) % 16] = rgb(c)

def _clear(g, bg, rows=range(0), cols=range(0)):
    for y in rows:
        for x in cols:
            if g[y][x] == rgb(bg): g[y][x] = None

def canopy(seed, kind, edge=False, mask=0):
    """The forest's top. edge: open ground to the north, so the tips stand against it. mask: 2 open to the west,
    4 to the east; the dark between the trees clears on those sides too."""
    pal, r = FOREST[kind], random.Random(seed)
    g = fill(rgb(pal["bg"]))
    sh = r.randrange(0, 3)
    for y0, xs in ((-8, (4 + sh, 12 + sh)), (0, (0 + sh, 8 + sh)), (8, (4 + sh, 12 + sh))):
        if edge and y0 < 0: continue
        for x0 in xs: _cone(g, pal, x0, y0, r)
    if edge: _clear(g, pal["bg"], range(6), range(16))  # the ground shows between the tips
    if mask & 2: _clear(g, pal["bg"], range(16), range(4))
    if mask & 4: _clear(g, pal["bg"], range(16), range(12, 16))
    return g

def forest_face(seed, kind, mask=0):
    """The forest's edge seen from the open ground to its south: boughs over trunks, the ground between them."""
    pal, r = FOREST[kind], random.Random(seed)
    g = fill(rgb(pal["bg"]))
    sh = r.randrange(0, 3)
    for x0 in (4 + sh, 12 + sh): _cone(g, pal, x0, -8, r)
    for x0 in (0 + sh, 8 + sh): _cone(g, pal, x0, 1, r, wrap=False, cut=12)
    for y in range(11, 16):
        for x in range(16): g[y][x] = None
    for x0 in (0 + sh, 8 + sh):  # the trunks, and the boughs' undersides over them
        for dx in range(1, 7): g[11][(x0 + dx) % 16] = rgb(pal["s"])
        for y in range(11, 15):
            g[y][(x0 + 3) % 16] = rgb("764032"); g[y][(x0 + 4) % 16] = rgb("402e2b")
        g[15][(x0 + 2) % 16] = rgb("181229"); g[15][(x0 + 3) % 16] = rgb("181229"); g[15][(x0 + 4) % 16] = rgb("181229")
    for x in range(16):  # the shade under the boughs
        if g[12][x] is None: g[12][x] = rgb(pal["bg"])
    if mask & 2: _clear(g, pal["bg"], range(16), range(4))
    if mask & 4: _clear(g, pal["bg"], range(16), range(12, 16))
    return g

BOULDER = [
    "................",
    "................",
    "................",
    "................",
    ".....oooooo.....",
    "...oonnnNNNoo...",
    "..onnnNNNNNNIo..",
    "..onNNNNNNNNIo..",
    ".onnNNNNNNNNIIo.",
    ".onNNNNNNNNIIIo.",
    ".oNNNNNNNNIIIIo.",
    ".oNNNNNNIIIIIIo.",
    "..oIIIIIIIIIIo..",
    "...oooooooooo...",
    "................",
    "................",
]
TENT = [  # hides on a frame, the door flap open and dark inside, a red rag at the peak
    "........R.......",
    ".......oRR......",
    "......oKKo......",
    ".....oKKpKo.....",
    "....oKKKppKo....",
    "....oKKopppo....",
    "...oKKKoxpppo...",
    "...oKKoxxoppo...",
    "..oKKKoxxxoppo..",
    "..oKKoxxxxoppo..",
    ".oKKKoxxxxxoppo.",
    ".oKKoxxxxxxoppo.",
    "oKKKoxxxxxxxoppo",
    "oooooooooooooooo",
    "................",
    "................",
]
def campfire(frame):
    flame = [
        ["........y.......", ".......yY.......", ".......YYy......", "......yYZYy.....", ".....yYZZZYy....",
         ".....yYZZZYy...."],
        [".......y........", ".......Yy.......", "......yYY.......", ".....yYZYy......", ".....yYZZZYy....",
         "......yYZZYy...."],
    ][frame]
    return ["................", "................", "................"] + flame + [
        "...ooyYYZYYyoo..",
        "..onWWcyyycWWno.",
        "..oNwWWccWWwNo..",
        "..oNNwwWWwwNNo..",
        "...oNNNNNNNNo...",
        "....oooooooo....",
        "................",
    ]

def pile(kind):
    """Stacked pieces, three over two over one: log ends (wood) or dressed blocks (stone)."""
    g = blank()
    o = rgb("181229")
    if kind == "wood":
        face, ring, bark = rgb("c78539"), rgb("a15c34"), rgb("764032")
    else:
        face, ring, bark = rgb("8c8a86"), rgb("6f6e72"), rgb("534664")
    def piece(x, y):  # 5 wide, 4 tall, outlined; its top-left at (x, y)
        for dy in range(4):
            for dx in range(5):
                edge = dx in (0, 4) or dy in (0, 3)
                corner = dx in (0, 4) and dy in (0, 3)
                if kind == "wood" and corner:
                    continue
                c = o if edge else (face if (dx, dy) != (2, 2) else ring)
                if not edge and kind == "stone" and dy == 2: c = bark
                if not edge and kind == "wood" and dx == 3: c = ring
                g[y + dy][x + dx] = c
    for x in (1, 5, 9):
        piece(x + 1, 11)
    for x in (3, 7):
        piece(x + 1, 8)
    piece(6, 5)
    for x in range(1, 15):  # its shadow on the ground
        if g[15][x] is None and g[14][x] is not None: g[15][x] = o
    return g

def grid(rows):
    rows = [r.ljust(16, ".")[:16] for r in rows]
    assert len(rows) == 16, len(rows)
    return [[rgb(PAL[ch]) if ch != "." else None for ch in line] for line in rows]

# ---------------------------------------------------------------------------------------------------------
# The sheet: one entry per tile, in order. kind: terrain, sprites, icons or faces (walls, read by the renderer).
# ---------------------------------------------------------------------------------------------------------
def entries():
    E = []
    def add(kind, name, cells, **fields):
        E.append((kind, name, cells, fields))
    # The signal fire: its pit, with the flame in the cell above (two frames; the flame cells sit one row up).
    add("terrain", "signal_fire", [grid(PIT), grid(PIT)], frames=2, above=True,
        above_cells=[grid(room.FLAME[0]), grid(room.FLAME[1])])
    # Ground in eight variants: six plain and two with something on them, so a field rarely shows a repeat.
    add("terrain", "grass", [grass(s) for s in range(4)] + [grass(200 + s) for s in range(2)]
        + [deco(grass(4), 210, "flowers"), deco(grass(5), 211, "stone")], vary=8, ground=True)
    add("terrain", "weeds", [grass(10 + s, True) for s in range(6)]
        + [deco(grass(16, True), 212, "flowers"), deco(grass(17, True), 213, "twig")], vary=8, ground=True)
    add("terrain", "gravel", [gravel(20 + s) for s in range(6)]
        + [deco(gravel(26), 214, "stone"), deco(gravel(27), 215, "twig")], vary=8, ground=True)
    add("terrain", "road", [road(30 + s) for s in range(2)], vary=2, ground=True)
    add("terrain", "water", [water(40)], ground=True)
    add("terrain", "swamp", [swamp(50)], ground=True)
    # Scatter in four variants, one nearly bare, so a floor of it never shows a repeat.
    add("terrain", "rubble", [rubble(60), rubble(63, stones=3), rubble(64, stones=1), rubble(65, stones=4)],
        vary=4, ground=True)
    add("terrain", "debris", [rubble(61, True), rubble(66, stones=1), rubble(67, True, 2), rubble(68, stones=2)],
        vary=4, ground=True)
    add("terrain", "ash", [ash(62), ash(69, 2), ash(70, 1), ash(71, 3)], vary=4, ground=True)
    add("terrain", "door_locked", [grid(lock(room.DOOR))])
    add("terrain", "sealed_door", [grid(SEALED)])
    add("terrain", "gate", [grid(GATE)])
    add("terrain", "bunk", [grid(BUNK)])
    add("terrain", "cot", [grid(COT)])
    add("terrain", "workbench", [grid(WORKBENCH)])
    add("terrain", "practice_post", [grid(POST)])
    add("terrain", "bookcase", [grid(BOOKCASE)])
    add("terrain", "false_bookcase", [grid(BOOKCASE)])
    add("terrain", "barrels", [grid(BARRELS)])
    add("terrain", "heap", [grid(HEAP)])
    add("terrain", "choked", [grid(HEAP)])
    add("terrain", "well", [grid(WELL)])
    add("terrain", "stairs_down", [grid(STAIRS_DOWN)])
    add("terrain", "stairs_up", [grid(STAIRS_UP)])
    add("terrain", "crack", [grid(CRACK)])
    add("terrain", "cache", [grid(CACHE)])
    add("terrain", "web", [grid(WEB)])
    add("terrain", "shrine", [grid(SHRINE)])
    add("terrain", "memorial", [grid(MEMORIAL)])
    add("terrain", "cold_brazier", [grid(COLD_BRAZIER)])
    add("terrain", "cold_hearth", [grid(HEARTH)])
    add("terrain", "forge_fire", [grid(forge(0)), grid(forge(1))], frames=2)
    add("terrain", "fire", [grid(room.FLAME[0]), grid(room.FLAME[1])], frames=2)
    add("sprites", "potion", [grid(POTION)])
    add("sprites", "ration", [grid(RATION)])
    add("sprites", "key", [grid(KEY)])
    add("sprites", "i_blade", [grid(BLADE)])
    add("sprites", "i_axe", [grid(AXE)])
    add("sprites", "i_shield", [grid(SHIELD)])
    add("sprites", "i_coat", [grid(COAT)])
    add("sprites", "corpse", [grid(CORPSE)])
    add("icons", "wood", [grid(LOGS)])
    add("icons", "stone", [grid(STONES)])
    add("icons", "iron", [grid(INGOT)])
    add("icons", "pitch", [grid(PITCHPOT)])
    add("terrain", "snow", [snow(100 + s) for s in range(6)] + [deco(snow(106), 216, "tracks"), deco(snow(107), 217, "twig")],
        vary=8, ground=True, tone=0.95, flat=0.35)
    add("terrain", "trail", [trail(110 + s) for s in range(6)] + [deco(trail(116), 218, "puddle"), deco(trail(117), 219, "stone")],
        vary=8, ground=True)
    add("terrain", "pine", [grid(PINE)])
    add("terrain", "boulder", [grid(BOULDER)])
    add("terrain", "tent", [grid(TENT)])
    add("terrain", "campfire", [grid(campfire(0)), grid(campfire(1))], frames=2)
    add("terrain", "stash_wood", [pile("wood")])
    add("terrain", "stash_stone", [pile("stone")])
    add("terrain", "stash_iron", [grid(CACHE)])
    add("terrain", "stash_pitch", [grid(BARRELS)])
    add("faces", "castle", [castle_face(-1), castle_face(0), castle_face(1)], middle=1)
    add("faces", "castle_top", [castle_top(-1), castle_top(0), castle_top(1)], middle=1)
    add("faces", "rock1", [rock(70, 1), rock(71, 1)], vary=2)
    add("faces", "rock2", [rock(72, 2), rock(73, 2)], vary=2)
    for kind in ("green", "snow"):
        deep = kind == "green" and "deep" or "snow_deep"
        sfx = "" if kind == "green" else "_snow"
        # By the sides open to the ground: 1 north, 2 west, 4 east (faces have ground to the south already).
        for m in range(8):
            if m & 1: continue
            add("faces", "forest_face%d%s" % (m, sfx), [forest_face(120 + s, kind, m) for s in range(3)], vary=3)
        for m in range(8):
            add("faces", "forest%d%s" % (m, sfx), [canopy(130 + s, kind, m & 1 == 1, m) for s in range(3)], vary=3)
        add("faces", "forest_deep" + sfx, [canopy(150 + s, deep) for s in range(3)], vary=3)
    add("faces", "loose_stone", [loose_wall(80)])
    add("faces", "bricked_door", [bricked_wall()])
    for k, side in enumerate("nesw"):
        add("faces", "fringe_" + side, [fringe(90 + k, side)])
    add("terrain", "keep_stair", [grid(keep_stair(False))])
    add("terrain", "keep_stair_down", [grid(keep_stair(True))])
    add("terrain", "war_table", [grid(war_table())])
    return E

# The keep's stair, seen from above. Upstairs it is a stairwell cut in the floor behind a wooden rail, its
# steps going down away from you and darkening; on the ground floor the same steps rise into the wall, lighter
# toward the top.
def keep_stair(down):
    steps = ["i", "o", "I", "i", "N", "I", "n", "N", "K", "n", "q", "K"]   # tread, riser: deepest first
    if not down:
        steps = ["q", "K", "K", "n", "n", "N", "N", "I", "I", "i", "i", "o"]
    rows = ["oBSSSSSSSSSSSSBo", "oSoooooooooooooSo"[:16]] if down else ["oSo" + "q" * 10 + "oSo", "oSo" + "K" * 10 + "oSo"]
    rows += ["oSo" + c * 10 + "oSo" for c in steps]
    rows += ["oBo" + ("q" if down else "i") * 10 + "oBo", "ooo" + "." * 10 + "ooo"]
    return rows

# The war table, seen from above: oak boards with a map of the fortress pinned on it, and markers on the map.
def war_table():
    g = [["."] * 16 for _ in range(16)]
    def r(x0, y0, x1, y1, c):
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1): g[yy][xx] = c
    r(1, 2, 14, 12, "o")
    r(2, 3, 13, 11, "S"); r(2, 11, 13, 11, "s")
    for yy in (5, 8): r(2, yy, 13, yy, "s")               # the joins between the boards
    r(3, 4, 12, 10, "o"); r(4, 4, 11, 9, "K"); r(4, 10, 11, 10, "n")  # the map, curling at its foot
    for yy in (5, 7): r(5, yy, 10, yy, "N")               # walls drawn across the pass
    g[6][7] = "M"; g[8][9] = "D"; g[6][5] = "D"           # markers: the host red, the companies blue
    r(2, 12, 3, 14, "o"); r(12, 12, 13, 14, "o")          # legs
    g[13][2] = g[13][13] = "B"
    return ["".join(row) for row in g]

COLS = 16

def build():
    E = entries()
    # Place each entry's cells left to right in rows of COLS; an entry with cells above it takes two rows.
    placed, col, row = [], 0, 1  # row 0 is kept for flames above row 1
    for kind, name, cells, fields in E:
        if col + len(cells) > COLS:
            col, row = 0, row + (2 if row == 1 else 1)
        placed.append((kind, name, cells, fields, col, row))
        col += len(cells)
    rows = row + 1
    img = Image.new("RGBA", (16 * COLS, 16 * rows), (0, 0, 0, 0))
    px = img.load()
    def put(g, c, r):
        for y in range(16):
            for x in range(16):
                if g[y][x]:
                    px[c * 16 + x, r * 16 + y] = g[y][x]
    for kind, name, cells, fields, c0, r0 in placed:
        if fields.get("above_cells"):
            assert r0 == 1, name + " must sit in row 1, under the row of flames"
        for k, g in enumerate(cells):
            put(g, c0 + k, r0)
        for k, g in enumerate(fields.get("above_cells", [])):
            put(g, c0 + k, r0 - 1)
    return img, placed

def lua(placed):
    out = ["-- Written by tools/drawtiles16.py: where each 16 px tile sits in art/tiles16/world.png (16 px cells).",
           "-- data/tiles.lua gives each one to its tile as hd; faces are walls, read by src/render.lua.",
           "return {"]
    groups = {}
    for kind, name, cells, fields, c, r in placed:
        f = {k: v for k, v in fields.items() if k != "above_cells"}
        if "middle" in f: c += f.pop("middle")
        extra = "".join(", %s = %s" % (k, ("true" if v is True else v)) for k, v in sorted(f.items()))
        groups.setdefault(kind, []).append("    %s = { %d, %d%s }," % (name, c, r, extra))
    for kind in ("terrain", "sprites", "icons", "faces"):
        out.append("  %s = {" % kind)
        out.extend(groups.get(kind, []))
        out.append("  },")
    out.append("}")
    return "\n".join(out) + "\n"

if __name__ == "__main__":
    png = sys.argv[1] if len(sys.argv) > 1 else "art/tiles16/world.png"
    lpath = sys.argv[2] if len(sys.argv) > 2 else "data/tiles16.lua"
    img, placed = build()
    img.save(png)
    open(lpath, "w", encoding="utf-8", newline="\n").write(lua(placed))
    print("wrote", png, "and", lpath, "-", len(placed), "tiles")

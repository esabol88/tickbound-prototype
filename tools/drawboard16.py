"""The war board's scenery at 16x16, in Mini Medieval's colours. The board shows the pass from the side, so its
walls and ground are drawn in cross-section, not from above like the world's tiles. Each piece is one 16x16
cell; the renderer repeats them (src/render.lua, drawPass) at the board's scale of 2.
Writes art/board16/pass.png. The order of PIECES is the order the renderer reads (BOARD_PIECES there).
Run: python tools/drawboard16.py [png]"""
import os
import random
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

O = rgb("181229")                      # outline (never 120e23: the loader makes that clear)
# The board's stone is a step darker than the world's walls: it fills much of the view and must sit behind the
# companies on it.
STONE = {"m": rgb("2a2942"), "A": rgb("57525e"), "L": rgb("6f6e72"), "d": rgb("534664"), "D": rgb("3a3550")}
GRASS = {"G": rgb("56642e"), "g": rgb("4c5a29"), "t": rgb("7e9432"), "s": rgb("677a30")}
EARTH = {"E": rgb("402e2b"), "e": rgb("2a2942"), "r": rgb("534664"), "c": rgb("764032")}
WOOD = {"W": rgb("764032"), "w": rgb("402e2b"), "l": rgb("a15c34")}

def blank():
    return [[None] * 16 for _ in range(16)]

def fill(c):
    return [[c] * 16 for _ in range(16)]

def ashlar(dark=False):
    """Courses of dressed stone in side view: a mortar line every 4 rows, joints staggered, each block lit along
    its top and shaded along its foot. Wraps at the cell's edges, so it repeats without seams."""
    face, light, foot = (STONE["D"], STONE["d"], STONE["m"]) if dark else (STONE["A"], STONE["L"], STONE["d"])
    g = fill(face)
    for course in range(4):
        y0 = course * 4
        for x in range(16): g[y0][x] = STONE["m"] if not dark else rgb("2a2942")
        for x in range(16): g[y0 + 1][x] = light
        for x in range(16): g[y0 + 3][x] = foot
        for j in ((3, 11) if course % 2 == 0 else (7, 15)):
            for y in range(y0 + 1, y0 + 4): g[y][j] = STONE["m"] if not dark else rgb("2a2942")
    return g

def coping():
    """The top of a wall: the walk's flagstones seen edge-on, a lit lip, then the first course below."""
    g = ashlar()
    for x in range(16):
        g[0][x] = rgb("8c8a86"); g[1][x] = STONE["L"]; g[2][x] = STONE["A"]; g[3][x] = STONE["m"]
    for x in (5, 13): g[1][x] = STONE["A"]
    return g

def merlon():
    """The parapet on the wall's outer edge, seen from the side: one tall block with a cap. Right-aligned."""
    g = blank()
    for y in range(2, 16):
        for x in range(8, 16): g[y][x] = STONE["A"]
        g[y][8] = O; g[y][15] = O
    for x in range(8, 16): g[1][x] = O; g[2][x] = STONE["L"]; g[3][x] = STONE["L"]
    for x in range(9, 15): g[8][x] = STONE["m"]
    g[8][12] = STONE["m"]
    for y in range(9, 16): g[y][12] = STONE["m"] if y < 12 else STONE["A"]
    for y in range(4, 8): g[y][14] = STONE["d"]
    return g

def lip():
    """A low kerb on the walk's inner edge, so a company stands between two edges. Left-aligned."""
    g = blank()
    for y in range(10, 16):
        for x in range(0, 4): g[y][x] = STONE["A"]
        g[y][0] = O; g[y][3] = O
    for x in range(0, 4): g[9][x] = O
    for x in range(1, 3): g[10][x] = STONE["L"]
    return g

def broken():
    """The top of a wall the host broke: the coping gone, a jagged edge of stone, a rubble cap."""
    g = ashlar()
    r = random.Random(7)
    edge = [3, 4, 6, 7, 6, 5, 3, 2, 3, 5, 8, 9, 7, 5, 4, 3]
    for x in range(16):
        for y in range(edge[x]): g[y][x] = None
        g[edge[x]][x] = O
        if edge[x] + 1 < 16: g[edge[x] + 1][x] = STONE["L"]
    for _ in range(3):
        x = r.randrange(1, 15)
        y = edge[x] - 1
        if y >= 0: g[y][x] = STONE["d"]; g[y][x - 1] = O
    return g

def grass_top(seed):
    """The ground's surface in cross-section: grass blades over the edge, turf, a ragged line into the earth."""
    r = random.Random(seed)
    g = earth(seed + 100)
    for x in range(16):
        depth = r.choice((4, 5, 5, 6))
        for y in range(2, 2 + depth): g[y][x] = GRASS["G"] if y > 2 else GRASS["s"]
        g[2 + depth][x] = GRASS["g"]
        if r.random() < 0.35: g[3 + depth][x] = GRASS["g"]
        g[0][x] = None; g[1][x] = None
    for _ in range(6):  # blades standing above the line, light at the tip
        x = r.randrange(16)
        g[1][x] = GRASS["t"]
        if r.random() < 0.5: g[0][x] = GRASS["t"]
    for _ in range(5):
        x, y = r.randrange(16), r.randrange(3, 6)
        g[y][x] = GRASS["g"]
    return g

def earth(seed):
    """Earth under the turf: dark, with a few stones, quiet so nothing on it is lost."""
    r = random.Random(seed)
    g = fill(EARTH["E"])
    for _ in range(14):
        x, y = r.randrange(16), r.randrange(16)
        g[y][x] = EARTH["e"]
    for _ in range(3):  # a stone: two pixels lit along the top
        x, y = r.randrange(15), r.randrange(1, 16)
        g[y][x] = EARTH["r"]; g[y][x + 1] = EARTH["r"]; g[y - 1][x] = rgb("57525e")
    if r.random() < 0.5:
        x, y = r.randrange(16), r.randrange(16)
        g[y][x] = EARTH["c"]
    return g

def keep_window():
    """The keep's stone with an arrow slit, lit from inside."""
    g = ashlar(dark=True)
    for y in range(3, 14):
        for x in range(6, 10): g[y][x] = O
    for y in range(4, 13):
        g[y][7] = rgb("c78539"); g[y][8] = rgb("ebb85b") if 5 < y < 11 else rgb("c78539")
    for x in range(5, 11): g[14][x] = rgb("8c8a86")
    return g

def keep_top():
    """The keep's battlements: two merlons on a cap, against the sky."""
    g = blank()
    for x in range(16):
        g[8][x] = O
        for y in range(9, 16): g[y][x] = STONE["D"]
        g[9][x] = STONE["A"]
    for x0 in (1, 9):
        for y in range(1, 9):
            for x in range(x0, x0 + 6): g[y][x] = STONE["D"]
            g[y][x0] = O; g[y][x0 + 5] = O
        for x in range(x0, x0 + 6): g[0][x] = O
        for x in range(x0 + 1, x0 + 5): g[1][x] = STONE["A"]
    for y in range(12, 16): g[y][7] = rgb("2a2942")
    return g

def stake(seed):
    """A range stake on the killing ground: a sharpened post with a rag tied on, stuck at a lean."""
    g = blank()
    for y in range(4, 16):
        x = 7 + (y < 9)
        g[y][x] = WOOD["W"]; g[y][x + 1] = WOOD["w"]
        g[y][x - 1] = O; g[y][x + 2] = O
    g[3][8] = O; g[3][9] = O; g[2][8] = O
    for x in range(9, 13):
        for y in (6, 7): g[y][x] = rgb("aea47e")
    g[8][11] = rgb("aea47e"); g[5][9] = O; g[5][10] = O; g[8][12] = O
    return g

def banner():
    """The host's banner on a lost wall: a maroon flag with a gold mark on a pole."""
    g = blank()
    for y in range(0, 16): g[y][3] = WOOD["W"]; g[y][2] = O; g[y][4] = O if y > 9 else None
    g[0][3] = rgb("ebb85b")
    for y in range(1, 9):
        for x in range(4, 14 - (y > 6) * (y - 6) * 2):
            g[y][x] = rgb("7a2849")
        g[y][min(15, 14 - (y > 6) * (y - 6) * 2)] = O
    for x in range(4, 15): g[0][x] = O
    for y in (3, 4): g[y][8] = rgb("ebb85b"); g[y][9] = rgb("ebb85b")
    g[5][8] = rgb("c78539")
    return g

PIECES = [
    ("stone", ashlar()), ("coping", coping()), ("merlon", merlon()), ("lip", lip()), ("broken", broken()),
    ("grass1", grass_top(1)), ("grass2", grass_top(2)), ("grass3", grass_top(3)),
    ("earth1", earth(11)), ("earth2", earth(12)),
    ("keep", ashlar(dark=True)), ("keep_window", keep_window()), ("keep_top", keep_top()),
    ("stake", stake(1)), ("banner", banner()),
]

def build():
    im = Image.new("RGBA", (16 * len(PIECES), 16), (0, 0, 0, 0))
    for i, (_, g) in enumerate(PIECES):
        for y in range(16):
            for x in range(16):
                if g[y][x]: im.putpixel((i * 16 + x, y), g[y][x])
    return im

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "board16", "pass.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    build().save(out)
    print("wrote", out, "-", ", ".join(n for n, _ in PIECES))

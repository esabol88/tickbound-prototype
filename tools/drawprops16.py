"""The fortress's props at 16x16, drawn into the keep sheet by tools/drawkeep16.py: barrels, crates, sacks, a
chest, bunks and cots, the workbench, the practice post, the well, the memorial, the war table, the hearth.

How they are drawn, all alike, so they sit together:
  - seen from above and in front (three-quarter view): a lit top surface, then the front face under it;
  - light from the upper left: a light edge on the left and the top, shade on the right and underneath;
  - each material in three or four steps (wood, iron, stone, cloth), grain and seams in the darker step;
  - one dark outline round the whole shape (181229), added last.
Variants (vary = n) so a storeroom does not look stamped out."""
import math
import random
from drawkeep16 import Canvas, HEX, COL

HEX.update({"C": "c78539", "A": "dacea4", "G": "4c5a29"})
for k in ("C", "A", "G"):
    COL[k] = tuple(int(HEX[k][i:i + 2], 16) for i in (0, 2, 4)) + (255,)

WOOD = ("C", "W", "w", "x")   # light, base, shade, dark
IRON = ("L", "n", "S", "d")
STONE = ("H", "L", "n", "S")


def strip(cells):
    """A canvas n cells wide, from n single-cell canvases (the variants of one piece)."""
    out = Canvas(len(cells), 1)
    for v, cell in enumerate(cells):
        for y in range(16):
            for x in range(16): out.p[y][v * 16 + x] = cell.p[y][x]
    return out


# ---------------------------------------------------------------------------------------------------------
# Barrels
# ---------------------------------------------------------------------------------------------------------
def barrel(c, cx, top, hw, h, seed=0):
    """An upright barrel: a round lid in a dark iron rim, staves bulging at the middle and drawing in at each
    end, two iron hoops, lit from the left."""
    rim = max(1, hw // 2)
    y0 = top + rim
    for y in range(h):
        t = (y + 0.5) / h * 2 - 1   # -1 at the top, 1 at the bottom
        w = hw + (1 if abs(t) < 0.5 else 0) - (1 if y == h - 1 else 0)
        for x in range(cx - w, cx + w + 1):
            u = (x - (cx - w) + 0.5) / (2 * w + 1)
            col = "C" if u < 0.22 else "W" if u < 0.58 else "w" if u < 0.86 else "x"
            if abs(u - 0.42) < 0.06 or abs(u - 0.72) < 0.05: col = {"C": "W", "W": "w", "w": "x", "x": "x"}[col]
            c.px(x, y0 + y, col)
        if y in (1, h - 3):   # hoops
            for x in range(cx - w, cx + w + 1):
                u = (x - (cx - w) + 0.5) / (2 * w + 1)
                c.px(x, y0 + y, "L" if u < 0.25 else "n" if u < 0.7 else "S")
    for y in range(-rim, rim + 1):   # the lid: an ellipse, its rim dark, its planks lit from the upper left
        span = int(round(hw * math.sqrt(max(0.0, 1 - (y / (rim + 0.6)) ** 2))))
        for x in range(cx - span, cx + span + 1):
            edge = abs(x - cx) == span or abs(y) == rim
            if edge: col = "S" if (x > cx or y > 0) else "n"
            else: col = "C" if (x < cx and y <= 0) else "W"
            c.px(x, y0 + y, col)
    if hw >= 3: c.px(cx + 1, y0, "w")   # the bung


def barrel_side(c, cx, cy, rr, length):
    """A barrel on its side, its round end toward you."""
    for x in range(cx, cx + length):   # the body running back to the right, behind the end
        for y in range(cy - rr, cy + rr + 1):
            u = (y - (cy - rr)) / (2 * rr)
            c.px(x, y, WOOD[0] if u < 0.25 else WOOD[1] if u < 0.65 else WOOD[2])
        if (x - cx) % 4 == 2:
            for y in range(cy - rr, cy + rr + 1): c.px(x, y, IRON[1])
    for y in range(-rr, rr + 1):   # the end: rings of planks
        span = int(round(math.sqrt(max(0, rr * rr - y * y))))
        for x in range(-span, span + 1):
            d = math.sqrt(x * x + y * y)
            col = IRON[2] if d > rr - 0.8 else WOOD[2] if d > rr - 2 else (WOOD[0] if x + y < 0 else WOOD[1])
            c.px(cx + x, cy + y, col)
    c.px(cx, cy, WOOD[3])


def barrels(v):
    c = Canvas()
    if v == 0:   # a pair, one a little behind the other
        barrel(c, 11, 2, 3, 10, 1); barrel(c, 5, 4, 3, 10, 2)
    elif v == 1:   # a big one and a keg
        barrel(c, 6, 1, 5, 12, 3); barrel(c, 13, 8, 2, 6, 4)
    else:   # one upright, one rolled on its side in front
        barrel(c, 10, 0, 4, 9, 5); barrel_side(c, 5, 11, 3, 8)
    c.outline()
    return c


# ---------------------------------------------------------------------------------------------------------
# Crates and sacks
# ---------------------------------------------------------------------------------------------------------
def box3q(c, x0, y0, x1, y1, depth, lid=True, straw=False):
    """A plank box in three-quarter view: its lid (depth rows, lit) over its front face."""
    if lid:
        c.rect(x0, y0, x1, y0 + depth - 1, WOOD[0])
        for y in range(y0 + 1, y0 + depth, 2): c.rect(x0 + 1, y, x1 - 1, y, WOOD[1])
        c.rect(x0, y0, x1, y0, "A")
    else:   # open: the dark inside, straw packed in it
        c.rect(x0, y0, x1, y0 + depth - 1, WOOD[2])
        c.rect(x0 + 1, y0 + 1, x1 - 1, y0 + depth - 1, "x")
        if straw:
            r = random.Random(x0 * 7 + y0)
            for _ in range((x1 - x0) * depth):
                c.px(r.randrange(x0 + 1, x1), r.randrange(y0 + 1, y0 + depth), r.choice("yHgy"))
    fy = y0 + depth
    c.rect(x0, fy, x1, y1, WOOD[1])
    for y in range(fy + 2, y1, 3): c.rect(x0 + 1, y, x1 - 1, y, WOOD[2])   # plank seams
    c.rect(x0, fy, x0, y1, WOOD[0]); c.rect(x1, fy, x1, y1, WOOD[3])          # lit and shaded corner posts
    c.rect(x0 + 1, fy, x0 + 1, y1, WOOD[2]); c.rect(x1 - 1, fy, x1 - 1, y1, WOOD[2])
    c.line(x0 + 2, y1 - 1, x1 - 2, fy + 1, WOOD[2])                          # the brace
    c.rect(x0, fy, x1, fy, WOOD[3])                                          # the lid's shadow line
    for x in (x0 + 1, x1 - 1):
        c.px(x, fy + 1, IRON[0]); c.px(x, y1 - 1, IRON[0])                    # nails


def crate(v):
    c = Canvas()
    if v == 0: box3q(c, 2, 3, 13, 14, 4)
    elif v == 1: box3q(c, 2, 4, 13, 14, 4, lid=False, straw=True)   # opened, straw packed in it
    else: box3q(c, 4, 1, 12, 7, 3); box3q(c, 1, 7, 14, 15, 3)   # two stacked
    c.outline()
    return c


def sacks(v):
    """Grain sacks: lumpy burlap, tied at the neck."""
    c = Canvas()
    def sack(cx, base, hw, h):
        for y in range(h):
            t = y / h
            w = int(round(hw * (0.45 + 0.55 * math.sin(min(1, t * 1.3) * math.pi / 2))))
            for x in range(cx - w, cx + w + 1):
                u = (x - (cx - w)) / max(1, 2 * w)
                c.px(x, base - h + y, "A" if u < 0.25 and t > 0.2 else "H" if u < 0.7 else "L")
        c.rect(cx - 1, base - h, cx + 1, base - h, "x"); c.px(cx, base - h - 1, "H"); c.px(cx + 1, base - h - 2, "H")
        c.px(cx + 1, base - h + h // 2, "L"); c.px(cx - 2, base - 2, "L")
    if v == 0: sack(10, 14, 4, 10); sack(5, 15, 4, 9)
    else: sack(8, 14, 5, 11); c.rect(3, 14, 6, 15, "y"); c.px(12, 15, "y")   # one split, its grain spilled
    c.outline()
    return c


# ---------------------------------------------------------------------------------------------------------
# Furniture of the barracks and yards
# ---------------------------------------------------------------------------------------------------------
def chest(open_=True):
    c = Canvas()
    if open_:   # the lid thrown back against the wall, the inside empty and dark
        c.rect(2, 1, 13, 4, WOOD[1]); c.rect(2, 1, 13, 1, WOOD[0]); c.rect(2, 4, 13, 4, WOOD[3])
        for x in (4, 11): c.rect(x, 1, x, 4, IRON[1])
        c.rect(2, 5, 13, 7, "x"); c.rect(3, 6, 12, 7, "o")
    else:
        c.rect(2, 3, 13, 7, WOOD[0]); c.rect(2, 3, 13, 3, "A")
        for x in (4, 11): c.rect(x, 3, x, 7, IRON[0])
    c.rect(2, 8, 13, 14, WOOD[1])
    c.rect(2, 8, 13, 8, WOOD[3]); c.rect(2, 11, 13, 11, WOOD[2])
    c.rect(2, 8, 2, 14, WOOD[0]); c.rect(13, 8, 13, 14, WOOD[3])
    for x in (4, 11): c.rect(x, 8, x, 14, IRON[1]); c.px(x, 9, IRON[0])
    c.rect(7, 9, 8, 11, "g"); c.px(7, 9, "h"); c.px(8, 11, "C")   # the lock
    c.outline()
    return c


def bunk(cot=False):
    """A soldier's bed: a plank frame, a straw tick, a grey blanket kicked back, a flat pillow. The cot: canvas on
    a low frame."""
    c = Canvas()
    x0, x1 = (3, 12)
    c.rect(x0, 0, x1, 15, WOOD[2]); c.rect(x0, 0, x0, 15, WOOD[1]); c.rect(x1, 0, x1, 15, WOOD[3])
    if not cot:
        c.rect(x0, 0, x1, 1, WOOD[0]); c.rect(x0, 14, x1, 15, WOOD[1]); c.rect(x0, 15, x1, 15, WOOD[3])
    c.rect(x0 + 1, 2, x1 - 1, 13, "H")                        # the straw tick, or the canvas
    c.rect(x1 - 1, 2, x1 - 1, 13, "L")
    c.rect(x0 + 2, 2, x1 - 2, 4, "A"); c.rect(x0 + 2, 4, x1 - 2, 4, "H")   # the pillow
    blanket = ("n", "L", "S") if not cot else ("E", "e", "G")
    c.rect(x0 + 1, 7, x1 - 1, 13, blanket[0])
    c.rect(x0 + 1, 7, x1 - 1, 7, blanket[1]); c.rect(x0 + 1, 8, x1 - 1, 8, blanket[2])   # its turned-back edge
    for y in (10, 12): c.px(x0 + 3, y, blanket[2]); c.px(x0 + 6, y + 1, blanket[2])        # rumples
    c.px(x0 + 2, 9, blanket[1])
    c.outline()
    return c


def workbench():
    """A heavy bench: a scarred plank top, a vise at one end, a mallet and chisels left on it, shavings below."""
    c = Canvas()
    c.rect(1, 4, 14, 8, WOOD[0]); c.rect(1, 4, 14, 4, "A")
    for y in (6, 8): c.rect(2, y, 13, y, WOOD[1])
    c.px(5, 5, WOOD[2]); c.px(10, 7, WOOD[2])
    c.rect(1, 9, 14, 10, WOOD[2]); c.rect(1, 10, 14, 10, WOOD[3])               # the apron, in shade
    for x in (2, 13): c.rect(x, 11, x + 1, 15, WOOD[1]); c.px(x + 1, 11, WOOD[3])  # legs
    c.rect(2, 13, 13, 13, WOOD[2])                                               # the stretcher
    c.rect(11, 2, 14, 4, IRON[1]); c.rect(11, 2, 14, 2, IRON[0]); c.px(12, 1, IRON[2]); c.px(13, 1, IRON[2])   # vise
    c.rect(3, 5, 7, 5, WOOD[3]); c.rect(3, 4, 4, 6, "x")                          # the mallet
    c.px(9, 5, IRON[0]); c.px(10, 5, IRON[1]); c.px(9, 6, IRON[0]); c.px(10, 6, WOOD[2])   # chisels
    for x, y in ((5, 15), (8, 14), (10, 15)): c.px(x, y, "y")                     # shavings
    c.outline()
    return c


def practice_post():
    """A straw man on a post: a sack for a head, a padded body tied once at the waist, hacked about."""
    c = Canvas()
    c.rect(7, 2, 8, 15, "w"); c.rect(7, 2, 7, 15, "W")                          # the post
    c.rect(1, 6, 14, 7, "W"); c.rect(1, 6, 14, 6, "C"); c.rect(1, 7, 14, 7, "w")   # the cross-arm
    c.rect(5, 1, 10, 4, "H"); c.rect(5, 1, 6, 2, "A"); c.rect(10, 1, 10, 4, "L")   # the sack head
    c.px(6, 3, "x"); c.px(9, 3, "x"); c.px(5, 0, "H"); c.px(10, 0, "H")           # its face, its ears of cloth
    c.rect(4, 8, 11, 13, "H"); c.rect(4, 8, 5, 13, "A"); c.rect(10, 8, 11, 13, "L")   # the padded body
    c.rect(4, 11, 11, 11, "x")                                                   # the rope at the waist
    c.line(6, 9, 9, 10, "L"); c.px(8, 12, "S")                                   # cuts
    c.px(3, 9, "g"); c.px(12, 12, "g"); c.px(12, 8, "g")                         # straw coming out
    c.rect(5, 14, 10, 15, "n"); c.rect(5, 14, 10, 14, "L")                      # its stone foot
    c.outline()
    return c


def well():
    """A stone ring, dark water, a little roof on two posts, a bucket on its rope."""
    c = Canvas()
    c.rect(2, 7, 13, 15, STONE[1])
    for y in (10, 13): c.rect(2, y, 13, y, STONE[2])
    for x, y in ((5, 8), (10, 9), (4, 11), (8, 12), (11, 14), (6, 14)): c.px(x, y, STONE[3])
    c.rect(2, 7, 2, 15, STONE[0]); c.rect(13, 7, 13, 15, STONE[3])
    c.rect(3, 5, 12, 8, STONE[0]); c.rect(4, 6, 11, 8, "d"); c.rect(5, 7, 10, 8, "B")   # the rim and the water
    c.px(6, 7, "b")
    c.rect(2, 1, 2, 7, WOOD[1]); c.rect(13, 1, 13, 7, WOOD[2])                  # posts
    c.rect(1, 0, 14, 1, WOOD[0]); c.rect(1, 1, 14, 1, WOOD[2])                  # the roof beam
    c.rect(3, 2, 12, 2, WOOD[3])                                                # the windlass
    c.rect(8, 3, 8, 4, "x"); c.rect(7, 4, 9, 6, WOOD[1]); c.px(7, 4, IRON[0])   # rope, bucket
    c.outline()
    return c


def memorial():
    """A standing stone with names cut in it, a carved laurel, candles and a few flowers at its foot."""
    c = Canvas()
    c.rect(3, 1, 12, 13, STONE[1]); c.rect(3, 1, 12, 1, STONE[0]); c.rect(3, 1, 3, 13, STONE[0])
    c.rect(12, 2, 12, 13, STONE[3]); c.rect(4, 0, 11, 0, STONE[1])
    c.px(6, 3, STONE[3]); c.px(9, 3, STONE[3]); c.px(7, 4, STONE[3]); c.px(8, 4, STONE[3])   # the laurel
    for y in (6, 8, 10, 12):                                                       # the names
        for x in range(5, 11):
            if (x * 3 + y) % 5: c.px(x, y, STONE[3])
    c.rect(1, 14, 14, 15, STONE[2]); c.rect(1, 14, 14, 14, STONE[1])            # the step
    c.px(2, 13, "A"); c.px(2, 12, "g"); c.px(13, 13, "A"); c.px(13, 12, "g")    # candles
    c.px(5, 14, "u"); c.px(6, 14, "c"); c.px(10, 14, "y")                       # flowers
    c.outline()
    return c


def war_table():
    """The war table: a map of the pass pinned on it, the walls marked, carved markers standing on it, a candle."""
    c = Canvas()
    c.rect(0, 2, 15, 10, WOOD[1]); c.rect(0, 2, 15, 2, WOOD[0])
    c.rect(2, 3, 13, 9, "A"); c.rect(2, 9, 13, 9, "H"); c.rect(13, 3, 13, 9, "H")   # the map
    for k, y in enumerate((4, 5, 6, 7, 8)): c.rect(6 - (k % 2), y, 9 + (k % 2), y, "H")   # the valley
    for y in (4, 6, 8): c.rect(5, y, 10, y, "w")                                  # the walls drawn across it
    c.rect(7, 3, 8, 9, "C")                                                       # the road
    c.px(4, 5, "B"); c.px(4, 4, "b"); c.px(11, 7, "R"); c.px(11, 6, "c"); c.px(9, 4, "R")   # markers
    c.px(14, 3, "g"); c.px(14, 2, "h")                                            # a candle
    c.rect(0, 11, 15, 12, WOOD[2]); c.rect(0, 12, 15, 12, WOOD[3])
    for x in (1, 13): c.rect(x, 13, x + 1, 15, WOOD[1]); c.px(x + 1, 13, WOOD[3])
    c.outline()
    return c


def hearth():
    """A great stone hearth, cold: an arched mouth, old ash and the black ends of logs, a lintel stone."""
    c = Canvas()
    c.rect(0, 1, 15, 15, STONE[1])
    for y in (4, 8, 12): c.rect(0, y, 15, y, STONE[2])
    for y0, xs in ((1, (5, 11)), (5, (3, 13)), (9, (2, 14)), (13, (4, 12))):
        for x in xs: c.rect(x, y0, x, y0 + 2, STONE[2])
    c.rect(0, 0, 15, 2, STONE[0]); c.rect(0, 2, 15, 2, STONE[3])                 # the lintel
    for y in range(5, 15):                                                       # the mouth
        half = 5 if y >= 7 else (3 if y == 5 else 4)
        c.rect(8 - half, y, 7 + half, y, "o")
        c.px(8 - half - 1, y, STONE[0]); c.px(7 + half + 1, y, STONE[3])
    c.rect(3, 13, 12, 14, "s"); c.rect(4, 12, 11, 12, "d")                       # ash
    c.rect(4, 12, 9, 12, "x"); c.px(4, 12, "w"); c.rect(7, 11, 11, 11, "x"); c.px(11, 11, "S")   # logs
    c.outline()
    return c


def cells(c):
    """The single-cell canvases of a canvas n cells wide, left to right (a piece that spans several tiles)."""
    out = []
    for v in range(len(c.p[0]) // 16):
        cell = Canvas()
        for y in range(16):
            for x in range(16): cell.p[y][x] = c.p[y][v * 16 + x]
        out.append(cell)
    return out


def war_table_wide():
    """The war table, three tiles long: the whole pass on a map pinned to it, the six walls marked across the
    valley, the road up the middle, carved markers for the companies and the host, candles at both ends."""
    c = Canvas(3, 1)
    W = 48
    c.rect(0, 2, W - 1, 10, WOOD[1]); c.rect(0, 2, W - 1, 2, WOOD[0])
    c.rect(2, 3, W - 3, 9, "A"); c.rect(2, 9, W - 3, 9, "H"); c.rect(W - 3, 3, W - 3, 9, "H")   # the map
    for x in range(4, W - 4):                                                         # the valley, left to right
        half = 2 + (x * 7 % 5 == 0)
        c.rect(x, 6 - half, x, 6 + half, "H")
    for x in range(4, W - 4): c.px(x, 6, "C")                                         # the road
    for k in range(6): c.rect(8 + k * 6, 3, 8 + k * 6, 9, "w")                        # the six walls
    c.rect(4, 4, 6, 8, "w"); c.px(5, 6, "W")                                          # the keep
    for x, y, col in ((10, 5, "B"), (16, 7, "B"), (22, 5, "B"), (11, 4, "b"), (17, 6, "b")):   # the companies
        c.px(x, y, col)
    for x, y in ((37, 5), (40, 7), (42, 4), (39, 6), (43, 7)): c.px(x, y, "R")         # the host
    c.px(38, 4, "c"); c.px(41, 6, "c")
    c.rect(28, 7, 31, 8, "x")                                                         # a dagger pinning it
    for x in (1, W - 2): c.px(x, 3, "g"); c.px(x, 2, "h")                             # candles
    c.rect(0, 11, W - 1, 12, WOOD[2]); c.rect(0, 12, W - 1, 12, WOOD[3])
    for x in (1, 23, W - 3): c.rect(x, 13, x + 1, 15, WOOD[1]); c.px(x + 1, 13, WOOD[3])
    c.outline()
    return c


def great_hearth():
    """The kitchen's great hearth, three tiles wide and cold: a broad arched mouth under a lintel of one long
    stone, old ash, the black ends of logs, an iron crane with a pot still hanging from it."""
    c = Canvas(3, 1)
    W = 48
    c.rect(0, 1, W - 1, 15, STONE[1])
    for y in (4, 8, 12): c.rect(0, y, W - 1, y, STONE[2])
    for y0, step in ((1, 7), (5, 9), (9, 8), (13, 7)):
        for x in range(3 + y0 % 4, W - 2, step): c.rect(x, y0, x, y0 + 2, STONE[2])
    c.rect(0, 0, W - 1, 2, STONE[0]); c.rect(0, 2, W - 1, 2, STONE[3])               # the lintel
    for y in range(5, 15):                                                            # the mouth
        half = 16 if y >= 8 else (12 if y == 5 else 14 if y == 6 else 15)
        c.rect(24 - half, y, 23 + half, y, "o")
        c.px(24 - half - 1, y, STONE[0]); c.px(23 + half + 1, y, STONE[3])
    c.rect(10, 13, 37, 14, "s"); c.rect(12, 12, 35, 12, "d")                          # ash
    c.rect(13, 12, 20, 12, "x"); c.px(13, 12, "w"); c.rect(24, 11, 31, 11, "x"); c.px(31, 11, "S")   # logs
    c.rect(17, 11, 22, 11, "x"); c.px(22, 11, "S")
    c.rect(11, 5, 11, 12, IRON[2]); c.rect(11, 6, 22, 6, IRON[2])                     # the crane
    c.rect(22, 7, 22, 8, IRON[3])
    c.rect(19, 9, 25, 11, IRON[3]); c.rect(20, 9, 24, 9, IRON[1]); c.rect(19, 9, 19, 11, IRON[2])   # the pot
    c.outline()
    return c


def roof_flags(v):
    """The keep's roof: big flags of pale stone open to the sky, joints dark with old rain, moss in the joints
    and a crack here and there. Three variants, so the roof does not look stamped out."""
    rnd = random.Random(40 + v)
    c = Canvas()
    c.rect(0, 0, 15, 15, "t")
    rows = ((0, 7, 0 if v != 1 else 5), (8, 15, 9 if v != 2 else 3))   # two courses of flags, joints staggered
    for y0, y1, off in rows:
        c.rect(0, y1, 15, y1, "f")                                       # the bed joint under the course
        for x in (off % 16, (off + 8) % 16):
            c.rect(x, y0, x, y1, "f")                                    # head joints
        for y in range(y0, y1):
            for x in range(16):
                if c.get(x, y) == COL["t"]:
                    r = rnd.random()
                    if r < 0.10: c.px(x, y, "p")
                    elif r < 0.16: c.px(x, y, "F")
        c.rect(0, y0, 15, y0, "F") if y0 else None                       # a lit top edge on each course
    if v == 0:                                                           # moss in a joint
        for x in range(3, 7): c.px(x, 15, "E")
        c.px(4, 14, "E"); c.px(5, 14, "e")
    if v == 2:                                                           # a crack across one flag
        for x, y in ((2, 2), (3, 3), (4, 3), (5, 4), (6, 5), (7, 5)): c.px(x, y, "f")
    return c


def cobbles(v):
    """The street and the market: rounded setts in rows, each lit on its upper left, dark between them, worn in
    the middle of the way; grass in a gap now and then. Three variants."""
    rnd = random.Random(70 + v)
    c = Canvas()
    c.rect(0, 0, 15, 15, "s")                                            # the joints
    for row in range(4):
        y0 = row * 4
        off = (row % 2) * 2 + (v % 2)
        x = -off
        while x < 16:
            w = 3 + (rnd.random() < 0.35)
            for yy in range(y0, y0 + 3):
                for xx in range(max(0, x), min(16, x + w)):
                    lit = yy == y0 or xx == max(0, x)
                    dark = yy == y0 + 2 or xx == x + w - 1
                    c.px(xx, yy, "L" if lit and not dark else ("F" if dark and not lit else "n"))
            x += w + 1
    for _ in range(2 + v):                                               # chipped and worn setts
        c.px(rnd.randrange(16), rnd.randrange(16), "p")
    if v == 2:                                                           # grass in a gap
        c.px(5, 7, "E"); c.px(6, 7, "e"); c.px(6, 6, "E")
    return c


def market_stall():
    """A market stall left standing: a striped awning on two poles, a counter of planks, an empty basket."""
    c = Canvas()
    for x in range(1, 15):                                               # the awning, red and cream stripes
        col = "R" if (x // 2) % 2 == 0 else "A"
        c.rect(x, 1, x, 4, col)
        c.px(x, 5, "r" if col == "R" else "H")                           # its scalloped edge, in shade
    c.rect(1, 1, 14, 1, "u")                                             # light along the top
    c.rect(2, 6, 2, 13, WOOD[3]); c.rect(13, 6, 13, 13, WOOD[3])         # the poles
    c.rect(1, 9, 14, 10, WOOD[0]); c.rect(1, 11, 14, 12, WOOD[2])        # the counter
    for x in (4, 8, 12): c.px(x, 11, WOOD[3])
    c.rect(5, 7, 8, 8, WOOD[1]); c.rect(6, 7, 7, 7, WOOD[3])             # an empty basket
    c.px(11, 8, "y")                                                     # a dropped turnip
    c.rect(1, 13, 14, 14, WOOD[3])
    c.outline()
    return c


def cart():
    """A handcart tipped on one broken wheel, its load long gone."""
    c = Canvas()
    c.rect(2, 4, 12, 9, WOOD[1]); c.rect(2, 4, 12, 4, WOOD[0]); c.rect(2, 9, 12, 9, WOOD[2])   # the bed
    for x in (5, 8, 11): c.rect(x, 5, x, 8, WOOD[2])
    c.line(12, 6, 15, 3, WOOD[3]); c.line(12, 8, 15, 5, WOOD[3])        # the handles
    for a in range(24):                                                  # the good wheel
        t = a / 24 * 2 * math.pi
        c.px(int(round(5 + 3.4 * math.cos(t))), int(round(11 + 3.4 * math.sin(t))), WOOD[3])
    c.px(5, 11, IRON[1]); c.line(3, 11, 7, 11, WOOD[2]); c.line(5, 9, 5, 13, WOOD[2])
    c.line(10, 12, 13, 14, WOOD[3]); c.line(11, 14, 14, 12, WOOD[2])     # the broken one, in pieces
    c.outline()
    return c


def entries(terrain, decor):
    terrain("barrels", strip([barrels(v) for v in range(3)]), vary=3)
    terrain("crate", strip([crate(v) for v in range(3)]), vary=3)
    terrain("chest_open", chest(True))
    terrain("chest", chest(False))
    terrain("bunk", bunk())
    terrain("cot", bunk(True))
    terrain("workbench", workbench())
    terrain("practice_post", practice_post())
    terrain("well", well())
    terrain("memorial", memorial())
    wt = cells(war_table_wide())
    terrain("war_table_w", wt[0]); terrain("war_table", wt[1]); terrain("war_table_e", wt[2])
    terrain("cold_hearth", hearth())
    gh = cells(great_hearth())
    terrain("great_hearth_w", gh[0]); terrain("great_hearth", gh[1]); terrain("great_hearth_e", gh[2])
    decor("sacks", sacks(0)); decor("sacks2", sacks(1))
    terrain("cobbles", strip([cobbles(v) for v in range(3)]), vary=3, ground=True)
    terrain("market_stall", market_stall())
    terrain("cart", cart())
    terrain("roof_flags", strip([roof_flags(v) for v in range(3)]), vary=3, ground=True)

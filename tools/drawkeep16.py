"""The keep at its best and at its worst, 16x16: the furniture of a great hall and the wreck of it.

Writes art/tiles16/keepset.png and data/keepset16.lua. Two kinds of piece:
  * terrain: a tile's 16 px art (data/tiles.lua gives it to the terrain id as hd). `above` pieces have a second
    cell drawn one tile up (a pillar's capital, the back of the high seat); `run` pieces have four cells, picked
    by whether the same tile lies north and south (single, top end, middle, bottom end: a long table).
  * decor: set dressing with no rules of its own (maps/fortress.lua decor, drawn by src/render.lua over the
    tile): bones, rugs, tapestries, cracks, and the stair flights, which are w x h cells.
Our own drawings in Mini Medieval's colours. The house's arms, on the banners and the great tapestry: a pale
tower on a blue field within a gold border.
Run: python tools/drawkeep16.py [png] [lua]"""
import random
import sys
from PIL import Image

HEX = {
    "o": "181229", "d": "2a2942", "m": "3a3550", "s": "4a3f5a", "S": "534664", "n": "6f6e72", "L": "8c8a86",
    "H": "aea47e", "h": "fff1a9", "W": "a15c34", "w": "764032", "x": "402e2b", "g": "ebb85b", "k": "e67146",
    "R": "b74132", "r": "7a2849", "v": "3a1b40", "B": "24505f", "b": "2a7d75", "E": "56642e", "e": "7e9432",
    "y": "c9c03d", "c": "c23753", "u": "e67a84", "F": "6c6770", "f": "57525e", "p": "605b67", "q": "4b3a3e",
    "t": "77727a",
}
COL = {k: (int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16), 255) for k, v in HEX.items()}


class Canvas:
    def __init__(self, w=1, h=1):
        self.w, self.h = 16 * w, 16 * h
        self.p = [[None] * self.w for _ in range(self.h)]

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[y][x] = COL[c] if c else None

    def get(self, x, y):
        return self.p[y][x] if 0 <= x < self.w and 0 <= y < self.h else None

    def put(self, x, y, s):
        """A run of colours from (x, y) rightward; '.' leaves the pixel, ' ' clears it."""
        for i, ch in enumerate(s):
            if ch == " ": self.px(x + i, y, None)
            elif ch != ".": self.px(x + i, y, ch)

    def rows(self, x, y, rows):
        for j, s in enumerate(rows): self.put(x, y + j, s)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): self.px(x, y, c)

    def box(self, x0, y0, x1, y1, c, edge="o"):
        self.rect(x0, y0, x1, y1, edge); self.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, c)

    def line(self, x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for k in range(n + 1):
            self.px(round(x0 + (x1 - x0) * k / n), round(y0 + (y1 - y0) * k / n), c)

    def outline(self, c="o"):
        """Ring every drawn shape with the outline colour, on clear pixels beside it (4 neighbours)."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.p[y][x] is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        q = self.get(x + dx, y + dy)
                        if q is not None and q != COL[c]:
                            add.append((x, y)); break
        for x, y in add: self.px(x, y, c)

    def cells(self):
        out = []
        for cy in range(self.h // 16):
            for cx in range(self.w // 16):
                out.append([[self.p[cy * 16 + y][cx * 16 + x] for x in range(16)] for y in range(16)])
        return out  # row by row


# ---------------------------------------------------------------------------------------------------------
# Architecture
# ---------------------------------------------------------------------------------------------------------
def walltop(seed):
    """The top of a wall seen from above: capstones, darker than the face below them."""
    r = random.Random(seed)
    c = Canvas()
    c.rect(0, 0, 15, 15, "m")
    for y0 in (0, 5, 10):
        j = r.randrange(2, 13)
        c.rect(0, y0, 15, y0, "d")
        c.rect(0, y0 + 1, 15, y0 + 1, "s")
        for y in range(y0, min(16, y0 + 5)): c.px(j, y, "d")
        for _ in range(3): c.px(r.randrange(16), r.randrange(y0 + 2, min(16, y0 + 5)), "s")
    c.rect(0, 15, 15, 15, "S")  # the lip, catching light where it turns down into the face
    return c


def face_overlay(kind, seed):
    """Damage on a wall face, drawn over it: cracks, a missing stone, a hole."""
    r = random.Random(seed)
    c = Canvas()
    if kind == "crack":
        x, y = r.randrange(4, 12), r.randrange(0, 3)
        while y < 14:
            c.px(x, y, "o"); c.px(x + 1, y, "d")
            y += 1
            x += r.choice((-1, 0, 0, 1))
            if r.random() < 0.2:  # a branch
                bx = x
                for k in range(r.randrange(2, 4)):
                    bx += r.choice((-1, 1)); c.px(bx, y + k, "o")
    elif kind == "chipped":  # corners knocked off the stones
        for _ in range(4):
            x, y = r.randrange(1, 14), r.choice((0, 5, 10))
            c.rect(x, y, x + 1, y + 1, "d"); c.px(x + 2, y, "o")
    elif kind == "hole":  # a stone fallen out: dark behind, the broken edge lit
        x0, y0 = r.randrange(3, 8), r.choice((5, 10))
        c.rect(x0, y0, x0 + 6, y0 + 3, "o")
        c.rect(x0 + 1, y0 + 1, x0 + 5, y0 + 3, "v")
        c.put(x0, y0 + 4, "LLnnnLL")
        c.px(x0 + 2, y0 + 3, "d")
    return c


def stair(down):
    """A flight two tiles wide and three long, running north into a doorway in the wall above it (2 x 4 cells).
    After stairwells in older console RPGs: a dressed-stone frame in the wall, a balustrade along each side with
    a ball-capped newel post at the foot.
    Up: risers face you, each step lighter toward the light of the floor above, the top steps rising on through
    the doorway. Down: a well sunk in the floor; its side walls deepen and the steps darken as they go north,
    running on under the lintel into the dark."""
    c = Canvas(2, 4)
    W = 32
    # The wall row: coursed stone, and a frame of dressed stone round the opening (x 8-23, y 4-15).
    c.rect(0, 0, W - 1, 15, "S")
    for y0 in (0, 5, 10):
        c.rect(0, y0, W - 1, y0, "L")
        c.rect(0, y0 + 4, W - 1, y0 + 4, "d")
    c.rect(0, 0, W - 1, 0, "n")
    c.rect(4, 0, 27, 15, "o")                          # the frame's outline
    c.rect(5, 1, 26, 3, "H"); c.rect(5, 1, 26, 1, "h"); c.rect(5, 3, 26, 3, "L")   # the lintel
    c.put(14, 1, "oHHo"); c.put(14, 2, "oLLo")         # its keystone
    for x0 in (5, 23):                                 # the jambs
        c.rect(x0, 4, x0 + 3, 15, "L")
        c.rect(x0, 4, x0, 15, "h" if x0 == 5 else "H")
        c.rect(x0 + 3, 4, x0 + 3, 15, "n")
        for y in (7, 11): c.rect(x0, y, x0 + 3, y, "n")
    c.rect(8, 4, 23, 15, "o")                          # the opening
    if not down:  # the flight climbs on through it, toward warm light
        for k, (col, nose) in enumerate((("g", "h"), ("H", "h"), ("L", "H"), ("n", "L"))):
            y0 = 4 + k * 3
            c.rect(8, y0, 23, y0 + 1, col); c.rect(8, y0, 23, y0, nose); c.rect(8, y0 + 2, 23, y0 + 2, "s")
        c.rect(8, 4, 23, 4, "h")
    else:         # the last steps, going down into black
        c.rect(8, 13, 23, 13, "v"); c.rect(8, 10, 23, 10, "o"); c.rect(9, 14, 22, 14, "d")
    # The flight: rows 16-63, steps between the balustrades (x 5-26), eight steps of six rows.
    top, steps = 16, 8
    for k in range(steps):  # k = 0 nearest the doorway
        y0 = top + k * 6
        if not down:
            tread = ["H", "H", "L", "L", "t", "n", "n", "S"][k]
            riser = ["n", "n", "S", "S", "S", "s", "s", "s"][k]
            c.rect(5, y0, 26, y0 + 3, tread)
            c.rect(5, y0, 26, y0, "h" if k < 3 else "L")   # the lit nose of each step
            c.rect(5, y0 + 4, 26, y0 + 5, riser)
            c.rect(5, y0 + 5, 26, y0 + 5, "d")
        else:
            tread = ["o", "v", "d", "d", "m", "s", "S", "n"][k]
            c.rect(5, y0, 26, y0 + 5, tread)
            c.rect(5, y0 + 5, 26, y0 + 5, ["o", "o", "v", "d", "d", "m", "s", "L"][k])  # the next nose down
            c.rect(5, y0, 26, y0, "o" if k < 4 else "d")
    if down:  # the well's side walls: their inner faces show more of themselves the deeper the steps go
        for y in range(top, 64):
            depth = max(0, (62 - y) * 9 // 46)
            if depth:
                c.rect(5, y, 4 + depth, y, "S"); c.px(4 + depth, y, "o")        # west face, catching light
                c.rect(27 - depth, y, 26, y, "m"); c.px(27 - depth, y, "o")     # east face, in shadow
                if y % 4 == 0:
                    c.rect(5, y, 3 + depth, y, "s"); c.rect(28 - depth, y, 26, y, "d")  # the courses
    # The balustrades: a coping lit on top, square posts along it, and at the foot a newel post with a ball.
    for x0, lit in ((0, True), (27, False)):
        c.rect(x0, top, x0 + 4, 63, "o")
        c.rect(x0 + 1, top, x0 + 3, 63, "L" if lit else "n")
        c.rect(x0 + 1, top, x0 + 1, 63, "h" if lit else "H")
        c.rect(x0 + 3, top, x0 + 3, 63, "n" if lit else "S")
        for y in (top + 10, top + 21):           # posts along the rail: a little square cap
            c.rect(x0, y, x0 + 4, y + 4, "o"); c.rect(x0 + 1, y + 1, x0 + 3, y + 3, "H" if lit else "n")
            c.px(x0 + 1, y + 1, "h" if lit else "H")
    for bx, lit in ((0, True), (26, False)):     # the newel posts, a pixel wider than the rail
        c.rect(bx, 50, bx + 5, 63, "o")
        c.rect(bx + 1, 53, bx + 4, 62, "L" if lit else "n"); c.rect(bx + 1, 53, bx + 1, 62, "h" if lit else "H")
        c.rect(bx + 4, 53, bx + 4, 62, "n" if lit else "S"); c.rect(bx + 1, 56, bx + 4, 56, "o")
        c.rect(bx + 1, 51, bx + 4, 52, "o")      # the collar
        c.rows(bx, 44, [".oooo.", "ohhHLo", "ohHLno", "oHLnno", "oLnnso", ".oooo."] if lit else
                       [".oooo.", "oHHLno", "oHLnno", "oLnnso", "onsssо".replace("о", "o"), ".oooo."])
        c.rect(bx + 1, 50, bx + 4, 50, "d")      # the ball's shadow on the collar
    c.rect(0, 63, 31, 63, "o")
    if down:
        c.rect(5, 62, 26, 62, "L")  # the top step's edge, where the floor ends
    return c


def dais_lip():
    """The front edge of the dais: the floor steps down here."""
    c = Canvas()
    c.rect(0, 11, 15, 11, "h")
    c.rect(0, 12, 15, 14, "n")
    c.rect(0, 15, 15, 15, "d")
    for x in (3, 9, 14): c.px(x, 13, "S")
    return c


def dais(seed):
    """The dais: big pale flags, finer than the hall floor."""
    r = random.Random(seed)
    c = Canvas()
    c.rect(0, 0, 15, 15, "t")
    for y in (0, 8):
        c.rect(0, y, 15, y, "n")
        j = r.randrange(3, 13)
        for yy in range(y, y + 8): c.px(j, yy, "n")
        c.rect(0, y + 1, 15, y + 1, "L")
    for _ in range(4): c.px(r.randrange(16), r.randrange(16), "F")
    return c


# ---------------------------------------------------------------------------------------------------------
# Furniture of a great house (terrain)
# ---------------------------------------------------------------------------------------------------------
SHAFT = "oLLtnnnSso"


def pillar(broken=False):
    """A round column: the capital in the cell above, the shaft and its base here. Broken: a stump, one drum
    fallen beside it."""
    c = Canvas(1, 2)  # rows 0-15: one tile up; rows 16-31: the tile itself
    top = 8 if not broken else 21
    if not broken:
        c.put(1, 1, "oooooooooooooo")
        c.put(1, 2, "oHHHHLLLLLLtno")
        c.put(1, 3, "oLLLtttnnnnSSo")
        c.put(1, 4, "osSSSSSSSSSsdo")
        c.put(2, 5, "oooooooooooo")
        c.put(2, 6, "oHLLtnnnnSSo")
        c.put(2, 7, "oooooooooooo")
    for y in range(top, 27): c.put(3, y, SHAFT)
    if not broken:
        c.put(3, 9, "oHLLttnSso")
        c.put(3, 10, "oSSSSSSsdo")
    else:
        c.put(3, 20, "o.oo.ooo.o")
        c.put(3, 21, "oHLtHLtnSo")
        c.rows(9, 22, ["oooooo", "oLLtno", "oLtnSo", "otnSso", "oooooo"])
    c.put(2, 27, "oooooooooooo")
    c.put(2, 28, "oHLLLtnnnSSo")
    c.put(1, 29, "oooooooooooooo")
    c.put(1, 30, "oLLLLLttnnnSSo")
    c.put(1, 31, "osSSSSSSSSSsdo")
    return c


def high_seat():
    """The lord's seat: a tall carved back in dark oak, gold finials, the house's blue on the cushion."""
    c = Canvas(1, 2)
    c.rows(0, 4, [
        "..og........go..",
        "..ogo......ogo..",
        "..owoooooooowo..",
        "..owWWWWWWWWwo..",
        "..owBBBBBBBBwo..",
        "..owBgggggBBwo..",
        "..owBghhgBBBwo..",
        "..owBghhgBBBwo..",
        "..owBgHHgBBBwo..",
        "..owBgggggBBwo..",
        "..owBBBBBBBBwo..",
        "..owBBBBBBBBwo..",
    ])
    c.rows(0, 16, [
        "..owBBBBBBBBwo..",
        ".oowWWWWWWWWwoo.",
        ".oWwxxxxxxxxwWo.",
        ".oWoBBBBBBBBoWo.",
        ".oWoBbbbbbbBoWo.",
        ".oWoBBBBBBBBoWo.",
        ".oWobBBBBBBboWo.",
        ".oWWoooooooowWo.",
        ".ogWWWWWWWWWWgo.",
        ".owwwwwwwwwwwwo.",
        ".oxwo......owxo.",
        ".oxxo......oxxo.",
        "..oo........oo..",
        "................",
        "................",
        "................",
    ])
    return c


def statue(broken=False):
    """A knight in stone on a plinth, leaning on a sword: one of the house's dead, carved for the hall."""
    c = Canvas(1, 2)
    fig = [
        "......oooo......",
        ".....oLLtno.....",
        ".....oLoono.....",   # the helm's slit
        ".....onnnSo.....",
        "....oooLnooo....",
        "...oLLLLtnnSo...",
        "..oLLtLLtnnSSo..",
        "..oLtoLLtnnoSo..",
        "..oLto.HH..oSo..",
        "..ono.oLLo.oso..",
        "..oo..oLLo..oo..",
        "......oLno......",
        ".....oLLtno.....",
        ".....oLtnSo.....",
        ".....oLtnSo.....",
        ".....oLtnSo.....",
        ".....oLonSo.....",
        ".....oLonSo.....",
        ".....oooooo.....",
    ]
    if broken:  # only the legs left standing; the rest of it lies in pieces at its foot
        fig = ["................"] * 12 + fig[12:]
    c.rows(0, 7, fig)
    c.rows(0, 26, [
        "...oooooooooo...",
        "..oHHLLLLLtnno..",
        "..oLLLLtttnnSo..",
        "..oSSSSSSSSssd..",
        "..oLLLtttnnnSo..",
        "..oooooooooooo..",
    ])
    if broken:
        c.rows(10, 27, ["ooo", "oLo", "ooo"])
    return c


def bookcase(kind):
    """A tall oak case against the wall, its shelves seen from the front."""
    r = random.Random({"full": 3, "half": 4, "bare": 5}[kind])
    c = Canvas()
    c.box(0, 0, 15, 15, "w")
    c.rect(1, 1, 14, 1, "W")
    c.rect(1, 15, 14, 15, "x")
    BOOK = ["R", "r", "B", "b", "E", "e", "g", "H", "w", "c", "S"]
    for y0 in (2, 7, 12):  # three shelves: the dark back, books, the shelf board
        c.rect(2, y0, 13, y0 + 3, "x")
        c.rect(1, y0 + 4, 14, y0 + 4, "W")
        x = 2
        fill = {"full": 1.0, "half": 0.55, "bare": 0.2}[kind]
        while x <= 13:
            wdt = r.choice((1, 1, 2))
            if r.random() < fill:
                h = r.choice((3, 3, 4, 2)) if y0 < 12 else r.choice((2, 3))
                col = r.choice(BOOK)
                for dx in range(wdt):
                    if x + dx <= 13:
                        c.rect(x + dx, y0 + 4 - h, x + dx, y0 + 3, col)
                        c.px(x + dx, y0 + 4 - h, "h" if col in "Hg" else "H" if r.random() < 0.3 else col)
            elif r.random() < 0.3 and kind != "full":  # a book fallen flat
                c.rect(x, y0 + 3, min(13, x + 2), y0 + 3, r.choice(BOOK))
                x += 2
            x += wdt
    if kind == "bare":  # a web in the top corner
        c.rows(10, 2, ["...H", "..H.", ".H.H", "H.H."])
    return c


def bed(part):
    """The lord's bed, two tiles long: a carved headboard, white linen, a blanket in the house's blue."""
    c = Canvas()
    if part == "head":
        c.rows(0, 0, [
            ".oo..........oo.",
            ".ogoooooooooogo.",
            ".owWWWWWWWWWWwo.",
            ".owgWWWWWWWWgwo.",
            ".owWWWWWWWWWWwo.",
            ".oxxxxxxxxxxxxo.",
            ".oWohhhhoohhhoW.",
            ".oWohhhHoohhHoWo",
            ".oWoHHHHooHHHoWo",
            ".oWooooooooooo Wo",
            ".oWBBBBBBBBBBBWo",
            ".oWgggggggggggWo",
            ".oWBBBBBBBBBBBWo",
            ".oWBbBBBBBBBBBWo",
            ".oWBBBBBBBBBBBWo",
            ".oWBBBBBBBBbBBWo",
        ])
    else:
        c.rows(0, 0, [
            ".oWBBBBBBBBBBBWo",
            ".oWBBBBbBBBBBBWo",
            ".oWBBBBBBBBBBBWo",
            ".oWBBBBBBBBBBBWo",
            ".oWBBbBBBBBBBBWo",
            ".oWBBBBBBBBBBBWo",
            ".oWgggggggggggWo",
            ".oWBBBBBBBBBBBWo",
            ".oWbBbBbBbBbBbWo",
            ".ooooooooooooooo",
            ".owWWWWWWWWWWwo.",
            ".owgWWWWWWWWgwo.",
            ".oxwwwwwwwwwwxo.",
            ".oxo........oxo.",
            ".oo..........oo.",
            "................",
        ])
    return c


def long_table(variant, broken=False):
    """A trestle table running north and south, oak boards seen from above. variant 0 single, 1 the north end,
    2 middle, 3 the south end."""
    c = Canvas()
    y0 = 2 if variant in (0, 1) else 0
    y1 = 13 if variant in (0, 3) else 15
    c.rect(2, y0, 13, y1, "W")
    for x in (5, 9): c.rect(x, y0, x, y1, "w")    # the joins between the boards
    c.rect(2, y0, 2, y1, "o"); c.rect(13, y0, 13, y1, "o")
    c.rect(3, y0, 3, y1, "k")                       # the lit edge
    c.rect(12, y0, 12, y1, "x")
    if variant in (0, 1): c.rect(2, y0, 13, y0, "o"); c.rect(3, y0 + 1, 12, y0 + 1, "k")
    if variant in (0, 3):
        c.rect(2, y1, 13, y1, "o"); c.rect(3, y1 - 1, 12, y1 - 1, "x")
        c.rect(3, y1 + 1, 4, y1 + 2, "o"); c.rect(11, y1 + 1, 12, y1 + 2, "o")   # legs
    # A linen runner down the middle, stained and frayed.
    ry0 = y0 + 2 if variant in (0, 1) else y0
    ry1 = y1 - 2 if variant in (0, 3) else y1
    c.rect(6, ry0, 9, ry1, "H"); c.rect(6, ry0, 6, ry1, "h")
    if variant in (0, 1): c.rect(6, ry0, 9, ry0, "h")
    if variant in (0, 3):
        for x in (6, 8): c.px(x, ry1 + 1, "H")
    r = random.Random(variant * 7 + 1)
    if not broken:  # what was left on it: a pewter plate, a cup, a candle stub
        y = r.randrange(max(y0 + 3, 3), min(y1 - 4, 11))
        c.rows(4 if variant % 2 else 8, y, [".oo.", "onLo", "oLno", ".oo."])
        y2 = (y + 6) % 12 + 2
        c.rows(9 if variant % 2 else 4, y2, ["oo", "go", "oo"] if variant != 2 else ["oho", "oHo", "ooo"])
    return c


def table_broken():
    """A trestle table split in two, one end down on the floor."""
    c = Canvas()
    c.rows(0, 1, [
        "..oooooooooo....",
        "..okWWwWWWWo....",
        "..okWWwWWWWo....",
        "..okWWwWWWxo....",
        "..okWWwWWWxo....",
        "..okWWwWWxo.....",
        "..okWWwWWxo.....",
        "..ooooooxo......",
        "......oo........",
        "....oooooooooo..",
        "...owWWwWWWWwxo.",
        "..owWWwWWWWwxo..",
        ".owWWwWWWWwxo...",
        ".oooooooooooo...",
        "..oo......oo....",
    ])
    return c


def bench_broken():
    c = Canvas()
    c.rows(0, 4, [
        "..oooooooo......",
        "..okWWWWWo......",
        "..owwwwwwo......",
        "..oo..ooooooo...",
        "......okWWWWWo..",
        "......owwwwwwwo.",
        ".......oo...oo..",
        "........o....o..",
    ])
    return c


def weapon_rack(fallen=False):
    """An oak rack of spears and swords against the wall; fallen, its arms spilled across the floor."""
    c = Canvas()
    if not fallen:
        for x, top, kind in ((3, 0, "spear"), (6, 2, "sword"), (9, 0, "spear"), (12, 3, "sword")):
            if kind == "spear":
                c.rows(x - 1, top, [".o.", "oLo", "oLo", "ono"])
                c.rect(x, top + 4, x, 13, "W")
                c.px(x + 1, top + 4, "o")
            else:
                c.rows(x - 1, top, [".o.", "oLo", "oLo", "oLo", "oLo", "ono", "ogo", "ogo"])
                c.rect(x, top + 8, x, 12, "w")
        c.rect(1, 6, 14, 7, "W"); c.rect(1, 6, 14, 6, "k"); c.rect(1, 8, 14, 8, "o"); c.rect(1, 5, 14, 5, "o")
        c.rect(1, 12, 14, 13, "W"); c.rect(1, 12, 14, 12, "k"); c.rect(1, 14, 14, 14, "o")
        c.rect(1, 5, 1, 14, "o"); c.rect(14, 5, 14, 14, "o")
        c.rect(0, 15, 15, 15, "o")
    else:
        c.rows(0, 7, [
            "oooooooooooooo..",
            "okWWWWWWWWWWWo..",
            "owwwwwwwwwwwwo..",
            "oooooooooooooo..",
        ])
        c.line(2, 2, 12, 6, "W"); c.line(3, 2, 13, 6, "o"); c.rows(0, 1, ["oLo", "Lo."])
        c.line(4, 13, 14, 10, "n"); c.line(4, 14, 14, 11, "o"); c.px(3, 13, "g"); c.px(2, 14, "g")
        c.line(9, 12, 15, 14, "W")
    return c


def armour_stand():
    """A mail coat and an open helm on a wooden stand, gone to rust."""
    c = Canvas()
    c.rows(0, 0, [
        "......oooo......",
        ".....onnnLo.....",
        ".....onoonо.....".replace("о", "o"),
        ".....oSSSso.....",
        "......owwo......",
        "...oooonnoooo...",
        "..onkLnLnLnkSo..",
        "..onLnkLnLnLSo..",
        "..oonLnLnkLnoo..",
        "...onLnLnLnSo...",
        "...okLnLnLkSo...",
        "...onLnLnLnSo...",
        "....oooWwooo....",
        "......oWo.......",
        "....oooWwooo....",
        "....oxxxxxxo....",
    ])
    return c


def lectern():
    c = Canvas()
    c.rows(0, 2, [
        "...oooooooooo...",
        "..ohhhHohhhhHo..",
        "..ohHhHohHhhHo..",
        "..oHHHHoHHHHHo..",
        "..owwwwwwwwwwo..",
        "...oooWWwooo....",
        "......oWwo......",
        "......oWwo......",
        "......oWwo......",
        "....oooWwooo....",
        "....oxxxxxxo....",
        "....oooooooo....",
    ])
    return c


def crate():
    c = Canvas()
    c.box(2, 3, 13, 14, "W")
    c.rect(3, 4, 12, 4, "k")
    for y in (7, 11): c.rect(3, y, 12, y, "w")
    c.line(3, 13, 12, 5, "w")
    c.rect(3, 13, 12, 13, "x")
    return c


def brazier_tipped():
    """A brazier knocked over long ago, its coals spilled cold across the floor."""
    c = Canvas()
    c.rows(0, 5, [
        ".......oooo.....",
        "....oooFFFFo....",
        "...oFFfffFFo.o..",
        "..oFfmmmmfFFoFo.",
        "..oFfmsmmfFoooFo",
        "..oFfmmmmfFo..oo",
        "...oFFffFFo.....",
        "....ooooooso....",
        "....smsdmssmd...",
        "......sdms.m....",
    ])
    c.rows(5, 6, ["n"]); c.rows(4, 7, ["n"])
    return c


def chest_open():
    c = Canvas()
    c.rows(0, 3, [
        "..oooooooooooo..",
        "..owWWWWWWWWwo..",
        "..oxxxxxxxxxxo..",
        "..oooooooooooo..",
        "..oWWWgWWgWWWo..",
        "..ovvvvvvvvvvo..",
        "..oWWWWWWWWWWo..",
        "..ogWWWWWWWWgo..",
        "..owwwwwwwwwwo..",
        "..oooooooooooo..",
    ])
    return c


def bookcase_toppled():
    """A case pulled down on its face, books burst out from under it."""
    c = Canvas()
    c.rows(0, 3, [
        ".oooooooooooooo.",
        ".owWWWWWWWWWWwo.",
        ".owWwWWwWWwWWwo.",
        ".owWWWWWWWWWWwo.",
        ".owwwwwwwwwwwwo.",
        ".oooooooooooooo.",
    ])
    for x, y, col in ((2, 10, "R"), (5, 11, "B"), (9, 10, "E"), (12, 11, "H"), (3, 13, "r"), (8, 13, "g")):
        c.rows(x, y, ["ooo", "o" + col + "o", "ooo"])
    return c


# ---------------------------------------------------------------------------------------------------------
# Set dressing (decor)
# ---------------------------------------------------------------------------------------------------------
def bones(seed):
    r = random.Random(seed)
    c = Canvas()
    for _ in range(3):  # long bones: a shaft with knuckled ends
        x, y = r.randrange(3, 10), r.randrange(4, 12)
        dx = r.choice((4, 5, 6))
        up = r.choice((-2, -1, 0, 1, 2))
        c.line(x, y, x + dx, y + up, "H")
        c.px(x - 1, y, "h"); c.px(x, y - 1, "h"); c.px(x + dx + 1, y + up, "H"); c.px(x + dx, y + up + 1, "H")
    c.outline()
    return c


def skull(seed):
    r = random.Random(seed)
    c = Canvas()
    x, y = r.randrange(4, 8), r.randrange(5, 8)
    c.rows(x, y, [
        ".ooooo.",
        "ohhhhHo",
        "ohhhhHo",
        "ooHhooH",
        "ooHhooo",
        ".oHHHo.",
        ".oHoHo.",
        "..ooo..",
    ])
    if r.random() < 0.6:  # a bone beside it
        c.line(x - 3, y + 9, x + 2, y + 7, "H")
        c.outline()
    return c


def ribs():
    c = Canvas()
    c.rect(4, 6, 11, 6, "H")
    for x in (5, 7, 9, 11):
        c.line(x, 6, x - 1, 10, "H"); c.px(x - 2, 11, "H")
    c.rows(1, 4, ["hH"]); c.rows(12, 9, ["hH"])
    c.outline()
    return c


def helm():
    c = Canvas()
    c.rows(4, 6, [
        "..ooooo.",
        ".onLLnSo",
        "onLLnnSo",
        "onoooooo",
        "oSnkSSso",
        ".ooooooo",
    ])
    return c


def shield(seed):
    """A round shield face up, the house's blue and a gold boss, hacked."""
    c = Canvas()
    x0, y0 = 3, 4
    c.rows(x0, y0, [
        "...oooooo...",
        ".ooBBBBBBoo.",
        ".oBBBBBBBBo.",
        "oBBBBggBBBBo",
        "oBBBghhgBBBo",
        "oBBBgggg BBo",
        "oBBBBggBBBBo",
        ".oBBBBBBB o.",
        ".ooBBBBBBoo.",
        "...oooooo...",
    ])
    c.px(x0 + 9, y0 + 5, "o"); c.px(x0 + 9, y0 + 7, "o"); c.px(x0 + 8, y0 + 6, "o")  # the hack, through to nothing
    return c


def sword(seed):
    c = Canvas()
    c.line(3, 12, 11, 4, "n")
    c.line(4, 12, 12, 4, "q")   # rust along the blade
    c.line(2, 10, 5, 13, "g")
    c.line(1, 13, 2, 14, "w")
    c.outline()
    return c


def papers(seed):
    r = random.Random(seed)
    c = Canvas()
    for _ in range(3):
        x, y = r.randrange(2, 10), r.randrange(2, 10)
        c.rect(x, y, x + 3, y + 2, "h"); c.rect(x, y + 3, x + 3, y + 3, "H")
        c.px(x + 1, y + 1, "S"); c.px(x + 2, y + 1, "S")
    c.outline()
    return c


def books(seed):
    r = random.Random(seed)
    c = Canvas()
    for col in r.sample(["R", "B", "E", "r", "g"], 3):
        x, y = r.randrange(2, 10), r.randrange(3, 11)
        c.rect(x, y, x + 3, y + 2, col); c.rect(x, y + 2, x + 3, y + 2, "h")
    c.outline()
    return c


def shards(seed):
    r = random.Random(seed)
    c = Canvas()
    for _ in range(5):
        x, y = r.randrange(3, 12), r.randrange(4, 12)
        c.px(x, y, "W"); c.px(x + 1, y, "k" if r.random() < 0.5 else "W"); c.px(x, y + 1, "w")
    c.outline()
    return c


def straw(seed):
    r = random.Random(seed)
    c = Canvas()
    for _ in range(9):
        x, y = r.randrange(2, 13), r.randrange(3, 13)
        c.line(x, y, x + r.choice((2, 3)), y + r.choice((-1, 0, 1)), r.choice(("y", "y", "e", "H")))
    return c


def stain(seed):
    r = random.Random(seed)
    c = Canvas()
    cx, cy = r.randrange(6, 10), r.randrange(6, 10)
    for y in range(16):
        for x in range(16):
            d = ((x - cx) ** 2 + ((y - cy) * 1.4) ** 2) ** 0.5
            if d < 4.5 + r.random() * 1.5: c.px(x, y, "q")
    return c


def cloth(seed):
    c = Canvas()
    c.rows(3, 6, [
        "..RRRr....",
        ".RRrRRRr..",
        "RRRRrRRRRr",
        ".rRRR.RRr.",
        "...rr..r..",
    ])
    c.outline()
    return c


def candle():
    c = Canvas()
    c.rows(6, 7, [".h..", "ohho", "oHHo", "oHHo", "hhhHH"])
    c.outline()
    return c


def cobweb(side):
    c = Canvas()
    rows = ["HHHHHH", "H.H..H", "H..HH.", "HH.H..", "H.H...", "HH....", "H....."]
    for j, s in enumerate(rows):
        for i, ch in enumerate(s):
            if ch == "H":
                c.px(i if side == "w" else 15 - i, j, "H")
    return c


def rug(part, torn=False, seed=0):
    """The hall's runner and rugs: wine red, a gold band inside a dark border. part: nine-slice cell, nw .. se."""
    c = Canvas()
    c.rect(0, 0, 15, 15, "R")
    r = random.Random(seed + 3)
    for _ in range(8): c.px(r.randrange(16), r.randrange(16), "r")
    n, s, w, e = "n" in part, "s" in part, "w" in part[-1:] or part in ("w", "nw", "sw"), part in ("e", "ne", "se")
    w = part in ("w", "nw", "sw")
    if n: c.rect(0, 0, 15, 1, "o"); c.rect(0, 2, 15, 2, "r"); c.rect(0, 4, 15, 4, "g")
    if s: c.rect(0, 14, 15, 15, "o"); c.rect(0, 13, 15, 13, "r"); c.rect(0, 11, 15, 11, "g")
    if w: c.rect(0, 0, 1, 15, "o"); c.rect(2, 0, 2, 15, "r"); c.rect(4, 0, 4, 15, "g")
    if e: c.rect(14, 0, 15, 15, "o"); c.rect(13, 0, 13, 15, "r"); c.rect(11, 0, 11, 15, "g")
    if n and w: c.rect(4, 4, 15, 4, "g"); c.rect(4, 4, 4, 15, "g")
    if n and e: c.rect(0, 4, 11, 4, "g"); c.rect(11, 4, 11, 15, "g")
    if s and w: c.rect(4, 0, 4, 11, "g"); c.rect(4, 11, 15, 11, "g")
    if s and e: c.rect(11, 0, 11, 11, "g"); c.rect(0, 11, 11, 11, "g")
    if part == "c":  # the device woven in the middle: a lozenge
        c.rows(5, 4, ["...g...", "..grg..", ".grRrg.", "grRgRrg", ".grRrg.", "..grg..", "...g..."])
    if s and not torn:  # a fringe
        for x in range(1, 15, 2): c.px(x, 15, "H")
    if torn:  # worn through, and a ragged hole showing the floor
        for y in range(16):
            for x in range(16):
                d = ((x - 9) ** 2 + (y - 9) ** 2) ** 0.5
                if d < 4 + r.random() * 2.5: c.px(x, y, None)
                elif d < 6.5 and r.random() < 0.4: c.px(x, y, "r")
    return c


def tapestry(part, torn=False):
    """The great tapestry behind the high seat (3 cells wide, on the wall face): red, a gold border, the house's
    arms on blue in the middle. part: l, m, r."""
    c = Canvas()
    c.rect(0, 1, 15, 1, "o"); c.rect(0, 0, 15, 0, "d")         # the rod
    c.rect(0, 2, 15, 13, "R")
    c.rect(0, 2, 15, 2, "g"); c.rect(0, 12, 15, 12, "g")
    if part == "l": c.rect(0, 1, 0, 14, "o"); c.rect(1, 2, 1, 12, "g"); c.px(0, 0, "g"); c.px(1, 0, "g")
    if part == "r": c.rect(15, 1, 15, 14, "o"); c.rect(14, 2, 14, 12, "g"); c.px(15, 0, "g"); c.px(14, 0, "g")
    if part == "m":
        c.rect(3, 3, 12, 11, "g"); c.rect(4, 4, 11, 11, "B")
        c.rows(5, 5, ["h.hh.h", "hhhhhh", ".hHHh.", ".hhhh.", ".hoohh", ".hoohh"])  # the tower
    else:
        for x in range(2 if part == "l" else 0, 14 if part == "r" else 16, 4):  # a running pattern of leaves
            c.rows(x, 6, [".e.", "eEe", ".E."])
    c.rect(0, 13, 15, 13, "r")
    for x in range(16):  # the fringe
        if x % 2 == 0: c.px(x, 14, "g")
    if torn:
        r = random.Random({"l": 1, "m": 2, "r": 3}[part])
        for x in range(16):  # the bottom rotted away unevenly, a rent up through it
            cut = 14 - r.choice((0, 0, 1, 2, 3, 4))
            for y in range(cut, 15): c.px(x, y, None)
        x = 4 if part != "m" else 13
        for y in range(6, 15):
            c.px(x + (y % 2), y, None); c.px(x + 1 + (y % 2), y, None)
    return c


def banner(torn=False):
    """A banner of the house hanging from a pole: the pale tower on blue, a swallowtail end."""
    c = Canvas()
    c.rect(1, 0, 14, 0, "o"); c.rect(2, 0, 13, 0, "W"); c.px(1, 0, "g"); c.px(14, 0, "g")
    c.rect(3, 1, 12, 12, "B")
    c.rect(3, 1, 3, 12, "g"); c.rect(12, 1, 12, 12, "g")
    c.rows(5, 3, ["h.hh.h", "hhhhhh", ".hHHh.", ".hhhh.", ".hooh.", ".hooh."])
    c.rows(3, 13, ["gBBBBgBBBBgB", ".gBBg..gBBg.", "..gg....gg.."])
    c.outline()
    if torn:
        for y in range(7, 16):
            for x in range(16):
                if (x + y * 3) % 5 == 0 or y > 11 and x % 3: c.px(x, y, None)
        c.rect(7, 2, 7, 9, None) if False else None
    return c


def sconce():
    c = Canvas()
    c.rows(5, 3, ["..oo..", ".oHHo.", "oHhhHo", ".oHHo.", "..oo..", "..oF..", "oFFFo.", ".oFo..", "..o..."])
    return c


def shield_mount():
    """A shield of the house over two crossed spears, hung on the wall."""
    c = Canvas()
    c.line(1, 14, 14, 1, "W"); c.line(1, 1, 14, 14, "W")
    c.rows(0, 0, ["oL"]); c.rows(14, 0, ["Lo"])
    c.rows(4, 3, [
        "oooooooo",
        "oBBggBBo",
        "oBBggBBo",
        "ogggghgo",
        "oBBggBBo",
        ".oBggBo.",
        "..oBBo..",
        "...oo...",
    ])
    return c


def maps_pinned():
    c = Canvas()
    for x0, y0 in ((1, 2), (8, 4)):
        c.box(x0, y0, x0 + 6, y0 + 7, "H")
        c.line(x0 + 1, y0 + 2, x0 + 5, y0 + 3, "w"); c.line(x0 + 2, y0 + 5, x0 + 5, y0 + 5, "w")
        c.px(x0 + 3, y0 + 1, "R"); c.px(x0 + 4, y0 + 4, "B")
        c.px(x0 + 3, y0, "g")
    return c


def pans():
    c = Canvas()
    c.rect(1, 2, 14, 2, "o")
    for x, sz in ((2, 4), (8, 5)):
        c.px(x + sz // 2, 3, "o"); c.px(x + sz // 2, 4, "n")
        c.box(x, 5, x + sz, 5 + sz, "s"); c.rect(x + 1, 6, x + sz - 1, 6, "n")
    c.rows(13, 4, ["o", "W", "W", "n", "n"])
    return c


def window():
    """An arrow slit, a sliver of grey sky."""
    c = Canvas()
    c.rect(6, 2, 9, 13, "o"); c.rect(7, 3, 8, 12, "n"); c.rect(7, 3, 7, 12, "L")
    c.rect(5, 13, 10, 13, "L")
    return c


def chimney():
    """The hearth's hood on the kitchen wall: soot climbing the stone."""
    c = Canvas()
    for y in range(16):
        w = 3 + y // 3
        c.rect(8 - w, y, 7 + w, y, "d" if y < 12 else "o")
    c.rect(1, 12, 14, 13, "S"); c.rect(1, 12, 14, 12, "L"); c.rect(1, 14, 14, 15, "o")
    return c


# ---------------------------------------------------------------------------------------------------------
# The sheet
# ---------------------------------------------------------------------------------------------------------
def entries():
    T, D = [], []
    def terrain(name, canvas, **f): T.append((name, canvas, f))
    def decor(name, canvas, **f): D.append((name, canvas, f))
    terrain("pillar", pillar(), above=True)
    terrain("pillar_broken", pillar(True), above=True)
    terrain("high_seat", high_seat(), above=True)
    terrain("statue", statue(), above=True)
    terrain("statue_broken", statue(True), above=True)
    tab = Canvas(4, 1)
    for v in range(4):
        cell = long_table(v)
        for y in range(16):
            for x in range(16): tab.p[y][v * 16 + x] = cell.p[y][x]
    terrain("long_table", tab, run=True)
    terrain("table_broken", table_broken())
    terrain("bench_broken", bench_broken())
    terrain("weapon_rack", weapon_rack())
    terrain("rack_fallen", weapon_rack(True))
    terrain("armour_stand", armour_stand())
    terrain("lectern", lectern())
    terrain("brazier_tipped", brazier_tipped())
    terrain("bookcase_toppled", bookcase_toppled())
    bc = Canvas(3, 1)
    for v, kind in enumerate(("full", "half", "bare")):
        cell = bookcase(kind)
        for y in range(16):
            for x in range(16): bc.p[y][v * 16 + x] = cell.p[y][x]
    terrain("bookcase", bc, vary=3)
    terrain("false_bookcase", bookcase("half"))
    terrain("bed", bed("head"))
    terrain("bed_foot", bed("foot"))
    dz = Canvas(2, 1)
    for v in range(2):
        cell = dais(40 + v)
        for y in range(16):
            for x in range(16): dz.p[y][v * 16 + x] = cell.p[y][x]
    terrain("dais", dz, vary=2, ground=True)
    import drawprops16  # barrels, crates, sacks, chests, bunks, the yard's furniture (tools/drawprops16.py)
    drawprops16.entries(terrain, decor)
    # Decor.
    decor("walltop", walltop(1)); decor("walltop2", walltop(2)); decor("walltop3", walltop(3))
    for k, (kind, seed) in enumerate((("crack", 1), ("crack", 2), ("chipped", 3), ("hole", 4), ("crack", 5), ("hole", 6))):
        decor("damage%d" % (k + 1), face_overlay(kind, seed))
    decor("stair_up", stair(False), w=2, h=4)
    decor("stair_down", stair(True), w=2, h=4)
    decor("dais_lip", dais_lip())
    for k in range(3): decor("bones%d" % (k + 1), bones(10 + k))
    for k in range(2): decor("skull%d" % (k + 1), skull(20 + k))
    decor("ribs", ribs()); decor("helm", helm()); decor("shield", shield(1)); decor("sword", sword(1))
    for k in range(2): decor("papers%d" % (k + 1), papers(30 + k))
    for k in range(2): decor("books%d" % (k + 1), books(40 + k))
    decor("shards", shards(50)); decor("straw", straw(60)); decor("straw2", straw(61))
    for k in range(2): decor("stain%d" % (k + 1), stain(70 + k))
    decor("cloth", cloth(1)); decor("candle", candle())
    decor("cobweb_w", cobweb("w")); decor("cobweb_e", cobweb("e"))
    for part in ("nw", "n", "ne", "w", "c", "e", "sw", "s", "se"): decor("rug_" + part, rug(part))
    decor("rug_torn", rug("c", True, 5)); decor("rug_torn2", rug("w", True, 9)); decor("rug_s_torn", rug("s", True, 7))
    for part in "lmr":
        decor("tapestry_" + part, tapestry(part))
        decor("tapestry_" + part + "_torn", tapestry(part, True))
    decor("banner", banner()); decor("banner_torn", banner(True))
    decor("sconce", sconce()); decor("shield_mount", shield_mount()); decor("maps", maps_pinned())
    decor("pans", pans()); decor("window", window()); decor("chimney", chimney())
    return T, D


COLS = 16


def build():
    T, D = entries()
    placed = []          # (group, name, col, row, fields)
    # Row 0 holds the cells above row 1's pieces; `above` pieces go in row 1, the rest pack after.
    col, row = 0, 1
    cells_at = {}        # (col, row) -> cell
    for name, cv, f in T:
        cells = cv.cells()
        if f.get("above"):
            assert row == 1, name
            cells_at[(col, 0)] = cells[0]; cells_at[(col, 1)] = cells[1]
            placed.append(("terrain", name, col, 1, f)); col += 1
    col, row = 0, 2
    def place(group, name, cv, f):
        nonlocal col, row
        w, h = f.get("w", cv.w // 16), f.get("h", cv.h // 16)
        if col + w > COLS: col, row = 0, row + rowh[0]; rowh[0] = 1
        for j in range(h):
            for i in range(w):
                cells_at[(col + i, row + j)] = cv.cells()[j * w + i]
        placed.append((group, name, col, row, f))
        col += w
        rowh[0] = max(rowh[0], h)
    rowh = [1]
    for name, cv, f in T:
        if not f.get("above"): place("terrain", name, cv, f)
    col, row = 0, row + rowh[0]; rowh[0] = 1
    for name, cv, f in D: place("decor", name, cv, f)
    rows = max(r for (_, r) in cells_at) + 1
    img = Image.new("RGBA", (16 * COLS, 16 * rows), (0, 0, 0, 0))
    px = img.load()
    for (c, r), g in cells_at.items():
        for y in range(16):
            for x in range(16):
                if g[y][x]: px[c * 16 + x, r * 16 + y] = g[y][x]
    return img, placed


def lua(placed):
    out = ["-- Written by tools/drawkeep16.py: where each piece sits in art/tiles16/keepset.png (16 px cells).",
           "-- terrain: hd art for these terrain ids (data/tiles.lua); decor: set dressing (src/render.lua).",
           "return {"]
    for group in ("terrain", "decor"):
        out.append("  %s = {" % group)
        for g, name, c, r, f in placed:
            if g != group: continue
            extra = "".join(", %s = %s" % (k, "true" if v is True else v) for k, v in sorted(f.items()))
            out.append("    %s = { %d, %d%s }," % (name, c, r, extra))
        out.append("  },")
    out.append("}")
    return "\n".join(out) + "\n"


if __name__ == "__main__":
    png = sys.argv[1] if len(sys.argv) > 1 else "art/tiles16/keepset.png"
    lpath = sys.argv[2] if len(sys.argv) > 2 else "data/keepset16.lua"
    img, placed = build()
    img.save(png)
    open(lpath, "w", encoding="utf-8", newline="\n").write(lua(placed))
    print("wrote", png, "and", lpath, "-", len(placed), "pieces")

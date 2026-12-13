# Generates maps/fortress.lua: the fortress in its pass, north (the enemy) at the top.
# Usage (from the project root): python tools/genfort.py maps/fortress.lua   (or --preview to print it)
import sys, random

W, H = 180, 116
CX0 = 77   # the cellar's west wall: far enough east of the keep that the two never share a screen
FX0 = 108   # the keep's first floor: your quarters and the war room (a pocket, like the cellar)
TX0 = 154  # the keep's battlements
CX = 34
g = [["^"] * W for _ in range(H)]

def put(x, y, c):
    if 0 <= x < W and 0 <= y < H: g[y][x] = c

def fill(x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1): put(x, y, c)

def box(x0, y0, x1, y1, inner=".", wall="#"):
    fill(x0, y0, x1, y1, wall); fill(x0 + 1, y0 + 1, x1 - 1, y1 - 1, inner)

# Half-width of the pass, by row (linear between anchors). The pass narrows to the fourth wall.
ANCH = [(0, 31), (6, 29), (22, 26), (36, 23), (48, 16), (50, 11), (61, 12), (62, 14), (75, 15), (76, 17),
        (79, 24), (95, 24), (96, 20), (110, 20), (111, 4), (115, 4)]
def half(y):
    for (ya, ha), (yb, hb) in zip(ANCH, ANCH[1:]):
        if ya <= y <= yb: return round(ha + (hb - ha) * (y - ya) / (yb - ya)) if yb > ya else ha
    return ANCH[-1][1]
def L(y): return CX - half(y)
def R(y): return CX + half(y)

# The ground. North of the first wall: grass. Between walls: gravel with tufts of grass, a cobbled street
# up the middle. The tufts are scattered by a fixed seed, so the map is the same every time.
tufts = random.Random(7)
for y in range(H):
    for x in range(L(y), R(y) + 1):
        g[y][x] = '"' if (y < 6 or tufts.random() < 0.16) else ":"
for y in range(8, 96): fill(CX - 1, y, CX + 1, y, "=")      # the street, gate to gate
for y in range(111, H): fill(CX - 2, y, CX + 2, y, "=")     # the road south

# The six walls (rows), each two thick, with a gate tunnel in the middle and braziers on the inner face.
WALLS = [6, 22, 36, 50, 62, 76]
for i, wy in enumerate(WALLS):
    for y in (wy, wy + 1):
        fill(L(y), y, R(y), y, "#")
    if i == 0: fill(CX - 1, wy, CX + 1, wy, "G")
    else: fill(CX - 1, wy, CX + 1, wy, "=")
    fill(CX - 1, wy + 1, CX + 1, wy + 1, "=")
    for x in range(L(wy + 2) + 4, R(wy + 2) - 2, 9):
        if abs(x - CX) > 3: put(x, wy + 2, "*")

# Zone 1, behind the first wall: the old garrison. A ruined mess hall; the broken watchtower in the east.
box(10, 11, 24, 17, inner="%")
for x, y in [(14, 11), (19, 11), (24, 14), (10, 15)]: put(x, y, "%")   # gaps in its walls
fill(12, 13, 13, 13, "x"); put(21, 15, "x")
box(49, 8, 58, 13, inner=".")           # watchtower (room)
put(49, 11, "+")
for x in range(12, 57, 3): put(x, 20, ",") # the old ditch, choked with weeds

# Zone 2: the well cave cut into the west rock; foundations of the old lower town.
fill(L(29) - 5, 27, L(29), 31, ".")
put(L(29) - 4, 29, "w")
for (x0, y0) in [(20, 26), (40, 27), (46, 31), (16, 31)]:
    for x in range(x0, x0 + 6): put(x, y0, "%")
    for x in range(x0, x0 + 6, 2): put(x, y0 + 3, "%")
    put(x0, y0 + 1, "%"); put(x0, y0 + 2, "%"); put(x0 + 5, y0 + 1, "%")

# Zone 3: the burned quarter. Ruined houses.
for (x0, y0, x1, y1) in [(15, 39, 22, 44), (24, 40, 30, 45), (38, 39, 45, 44), (46, 41, 53, 46)]:
    box(x0, y0, x1, y1, inner="%")
    put((x0 + x1) // 2, y1, "%")
    put(x0, y0 + 2, ":") if x0 > 20 else None

# Zone 4: the empty streets. Two rows of houses either side of the street.
for x0 in (24, 29):
    box(x0, 53, x0 + 4, 57); put(x0 + 2, 57, "+")
for x0 in (37, 42):
    box(x0, 53, x0 + 4, 57); put(x0 + 2, 57, "+")
box(23, 59, 28, 61); put(25, 59, "+")   # sheds, a lane's width behind the houses
box(40, 59, 45, 61); put(42, 59, "+")

# Zone 5: the drill yard (room) and a few houses.
fill(26, 65, 42, 72, ":")
for (x0, x1) in [(21, 25), (43, 47)]:
    box(x0, 66, x1, 71); put(x0 + 2 if x0 < CX else x0 + 2, 66, "+")

# Behind the sixth wall: the inner town. Barracks, infirmary, chapel, workshop, forge; the market square.
box(10, 79, 22, 85, inner=".")    # barracks
put(22, 82, "+")
box(10, 87, 22, 94, inner=".")    # infirmary
put(22, 90, "+")
box(24, 79, 31, 84, inner=".")    # chapel
put(28, 84, "+")
box(37, 79, 44, 84, inner=".")    # an empty house: the bakehouse (room), once someone can bake
put(40, 84, "+")
box(46, 79, 58, 85, inner=".")    # workshop
put(46, 82, "+")
box(46, 87, 58, 94, inner=".")    # forge
put(46, 90, "+")
fill(24, 86, 44, 94, "=")         # the market square
put(CX, 90, "w")
for (x, y) in [(25, 87), (43, 87), (25, 93), (43, 93)]: put(x, y, "*")

# The Keep, wall to wall across the pass (bible: The keep). Its front faces south, away from the enemy: the
# south gate opens into the entrance hall, and a long runner leads north through an arch into the great hall,
# down its nave between two rows of pillars to the dais and the high seat, under the house's banners and its
# great tapestry. The north wall is two stones thick; two doors in it open onto the market square. The wings:
# the library (north-west) and the kitchen (south-west); the stair tower (north-east), its stair recessed into the
# north wall, and the cellar stair (south-east), its arch standing out from the wall.
DECOR = []
def dec(name, x, y, ruin=None): DECOR.append((name, x, y, ruin))
def flight(kind, x, y, jut=False):
    """A stair two wide, recessed into the masonry and met from below (Erik's Recessed set, art/env32/Stairs32.png):
    its arch at (x, y) in the wall, drawn as a 2 x 2 piece over the wall course above it. Where the wall is one
    stone thick with a room behind it (jut), the arch stands one tile out from the wall, to the south, instead."""
    piece = "alcove_down" if kind in ("Y", ">") else "alcove_up"
    if jut:
        put(x, y, "#"); put(x + 1, y, "#")
        put(x, y + 1, kind); put(x + 1, y + 1, kind)
        dec(piece, x, y)
    else:
        put(x, y, kind); put(x + 1, y, kind)
        dec(piece, x, y - 1)

box(14, 95, 54, 110, inner=".")
fill(15, 96, 53, 96, "#")                             # the north wall's second course
for x in (25, 43): put(x, 95, "."); put(x, 96, "+")   # the doors onto the square
for y in range(97, 110): put(23, y, "#"); put(45, y, "#")
fill(15, 104, 22, 104, "#"); fill(46, 104, 53, 104, "#")
fill(24, 105, 44, 105, "#")
fill(CX - 1, 105, CX + 1, 105, ".")                   # the arch from the entrance hall into the great hall
for (x, y) in [(23, 100), (45, 100), (23, 107), (45, 107)]: put(x, y, "+")
fill(CX - 1, 110, CX + 1, 110, "G")                   # the south gate

# The great hall: the dais and the high seat, the nave, the pillars, tables down the aisles.
fill(29, 97, 39, 99, "_")
put(CX, 98, "H")
for x in (31, 37): put(x, 98, "*")
for x in range(29, 40): dec("dais_lip", x, 99)
for y in (100, 102, 104):
    put(27, y, "I"); put(41, y, "I")
put(41, 102, "i")                                      # one pillar down
for y in range(99, 102): put(25, y, "t")
put(25, 103, "u")
for y in range(99, 104): put(43, y, "t")
put(26, 104, "n"); put(42, 99, "n")
for (x, y) in [(24, 101), (44, 101)]: put(x, y, "*")
put(24, 104, "z")                                      # an overturned brazier
dec("tapestry_l", 33, 96); dec("tapestry_m", 34, 96); dec("tapestry_r_torn", 35, 96)
for x in (29, 39): dec("banner", x, 96)
for x in (27, 41): dec("window", x, 96)
dec("banner_torn", 31, 96); dec("sconce", 37, 96)
dec("cobweb_w", 24, 96); dec("cobweb_e", 44, 96)
dec("shards", 26, 100); dec("cloth", 36, 99); dec("helm", 42, 104); dec("stain1", 38, 104); dec("papers2", 30, 103)
# The runner, from the dais to the south gate.
for y in range(100, 110):
    row = "n" if y == 100 else ("s" if y == 109 else "")
    for dx, side in ((-1, "w"), (0, ""), (1, "e")):
        part = (row + side) or "c"
        dec("rug_" + part, CX + dx, y)
DECOR[:] = [d for d in DECOR if not (d[0] == "rug_c" and d[2] in (103,)) and not (d[0] == "rug_w" and d[2] == 106)
            and not (d[0] == "rug_s" and d[2] == 109)]
dec("rug_torn", CX, 103); dec("rug_torn2", CX - 1, 106); dec("rug_s_torn", CX, 109)

# The library: cases along the walls (the west one may hide a stair), a lectern, a case pulled down.
for y in range(97, 103): put(15, y, "L")
for x in range(16, 23): put(x, 97, "L")
put(18, 100, "l"); put(21, 102, "q")
dec("books1", 17, 99); dec("papers1", 20, 99); dec("papers2", 21, 100); dec("books2", 19, 102); dec("candle", 17, 100)
dec("cobweb_w", 15, 96); dec("cobweb_e", 22, 96)

# The stair tower: the keep stair climbing into the north wall, stone knights either side of its foot.
flight("Z", 51, 96)
put(50, 99, "A"); put(53, 99, "a")
for (x, y, c) in [(47, 97, "R"), (48, 97, "r"), (49, 97, "R"), (46, 102, "k"), (47, 103, "k"), (51, 103, "C"),
                  (52, 103, "C"), (53, 103, "o")]:
    put(x, y, c)
put(47, 100, "*")
dec("shield_mount", 47, 96); dec("shield_mount", 49, 96); dec("sconce", 53, 96); dec("sword", 48, 98)
dec("cobweb_w", 46, 96)

# The kitchen: a great hearth under its hood, the scullery table, stores.
put(17, 105, "Q"); put(18, 105, "J"); put(19, 105, "W")   # the great hearth, three tiles wide
for (x, y, c) in [(15, 105, "o"), (15, 106, "o"), (22, 109, "o"), (21, 105, "C"), (22, 105, "C"), (19, 107, "t"),
                  (19, 108, "t"), (15, 109, "h")]:
    put(x, y, c)
dec("chimney", 18, 104); dec("pans", 16, 104); dec("pans", 21, 104)
dec("sacks", 16, 105); dec("straw", 16, 108); dec("shards", 20, 106); dec("stain2", 21, 108); dec("bones3", 17, 109)

# The entrance hall: the house's shields over the arch, racks by the gate, and the last stand at the gate.
for (x, y, c) in [(24, 106, "k"), (25, 106, "R"), (43, 106, "r"), (44, 106, "k"), (28, 107, "I"), (40, 107, "I"),
                  (26, 109, "n")]:
    put(x, y, c)
put(24, 109, "*"); put(44, 109, "*")
for x in (26, 42): dec("shield_mount", x, 105)
for x in (29, 39): dec("sconce", x, 105)
for x in (31, 37): dec("banner_torn", x, 105)
for (n, x, y) in [("bones1", 30, 108), ("skull1", 31, 109), ("helm", 29, 109), ("shield", 38, 108),
                  ("sword", 40, 109), ("stain1", 36, 108), ("bones2", 27, 107), ("skull2", 42, 108)]:
    dec(n, x, y)

# The cellar stair: an arch out from the wall, going down; stores about it.
flight(">", 51, 104, jut=True)
for (x, y, c) in [(46, 105, "o"), (47, 105, "o"), (46, 106, "C"), (53, 109, "C"), (53, 108, "C"), (49, 109, "h")]:
    put(x, y, c)
put(48, 108, "*")
dec("sacks2", 47, 106); dec("straw", 48, 106); dec("cobweb_w", 46, 104); dec("cobweb_e", 53, 104); dec("sconce", 48, 104)

# The keep's first floor, up the keep stair: your quarters (west) and the war room (east), with the war table.
box(FX0, 95, FX0 + 24, 106, inner=".")
fill(FX0 + 1, 96, FX0 + 23, 96, "#")
for y in range(97, 106): put(FX0 + 10, y, "#")
put(FX0 + 10, 101, "+")
put(FX0 + 3, 97, "B"); put(FX0 + 3, 98, "f")            # your bed
for x in (FX0 + 6, FX0 + 7): put(x, 97, "L")              # your books
put(FX0 + 9, 97, "j")                                   # a hearth
put(FX0 + 1, 97, "k")                                   # your father's harness, or someone's
put(FX0 + 1, 104, "*"); put(FX0 + 9, 104, "*")
put(FX0 + 1, 101, "h")
dec("tapestry_l", FX0 + 2, 96); dec("tapestry_m", FX0 + 3, 96); dec("tapestry_r", FX0 + 4, 96)
dec("window", FX0 + 8, 96); dec("chimney", FX0 + 9, 96)
for dx in range(3):
    for dy in range(3):
        dec("rug_" + ({0: "n", 1: "", 2: "s"}[dy] + {0: "w", 1: "", 2: "e"}[dx] or "c"), FX0 + 5 + dx, 100 + dy)
dec("books1", FX0 + 7, 98); dec("candle", FX0 + 2, 100)
flight("Y", FX0 + 21, 96)                               # the stair down to the hall
flight("Z", FX0 + 18, 96)                               # and beside it, the stair up to the roof
put(FX0 + 15, 101, "U"); put(FX0 + 16, 101, "T"); put(FX0 + 17, 101, "V")   # the war table, three tiles long
for (x, y) in [(FX0 + 11, 97), (FX0 + 11, 105), (FX0 + 23, 105)]: put(x, y, "*")
for x in range(FX0 + 13, FX0 + 18): put(x, 97, "L")       # maps and muster rolls
put(FX0 + 12, 105, "R")
for dx in range(3):
    for dy in range(3):
        dec("rug_" + ({0: "n", 1: "", 2: "s"}[dy] + {0: "w", 1: "", 2: "e"}[dx] or "c"), FX0 + 15 + dx, 100 + dy)
dec("maps", FX0 + 12, 96); dec("banner", FX0 + 20, 96); dec("shield_mount", FX0 + 11, 96)
dec("papers1", FX0 + 14, 103); dec("papers2", FX0 + 18, 99)

# The battlements, at the top of the stair: the keep's roof behind its parapet, looking north down the pass.
box(TX0, 94, TX0 + 20, 106, inner="-")   # flagged: the roof is open to the sky
flight("Y", TX0 + 17, 94)
for (x, y) in [(TX0 + 1, 95), (TX0 + 1, 105), (TX0 + 19, 105), (TX0 + 10, 95)]: put(x, y, "*")
for (x, y) in [(TX0 + 4, 104), (TX0 + 5, 104), (TX0 + 15, 104)]: put(x, y, "o")   # arrows and pitch, ready
put(TX0 + 6, 104, "C")
dec("straw", TX0 + 8, 100); dec("shards", TX0 + 13, 102)
dec("stain1", TX0 + 4, 97); dec("stain2", TX0 + 15, 99); dec("straw2", TX0 + 11, 104); dec("cloth", TX0 + 3, 101)
dec("shield", TX0 + 17, 103); dec("helm", TX0 + 6, 96); dec("bones1", TX0 + 18, 97)   # the last watch kept here

# The cellar under the Keep: a separate pocket in the east rock, reached by the stair (modes/fortress.lua).
box(CX0, 97, CX0 + 11, 110, inner=".")    # cellar hall
box(CX0, 89, CX0 + 11, 97, inner=".")     # storeroom
put(CX0 + 5, 97, "+")
box(CX0, 84, CX0 + 11, 89, inner=".")     # the vault behind the sealed door
put(CX0 + 5, 89, "D")
flight("<", CX0 + 8, 97, jut=True)       # the stair up to the keep, set into the storeroom's wall
for (x, y) in [(2, 91), (3, 91), (9, 91), (9, 92), (1, 95), (8, 96), (9, 96), (3, 101)]: put(CX0 + x, y, "o")
for (x, y) in [(1, 105), (2, 105), (10, 109)]: put(CX0 + x, y, "C")
put(CX0 + 11, 104, "v")             # a crack in the rock. Nothing points to it.
dec("cobweb_w", CX0 + 1, 97); dec("cobweb_e", CX0 + 10, 89); dec("bones2", CX0 + 4, 106)
dec("skull1", CX0 + 9, 108); dec("straw", CX0 + 6, 92); dec("sacks", CX0 + 3, 105); dec("sacks2", CX0 + 4, 91); dec("stain2", CX0 + 5, 103)

# Furniture of the rooms as restored (modes/fortress.lua ruins them until they are).
FURN = {"S": [(54, 10)], "P": [(30, 68), (37, 68), (30, 71), (37, 71)],
        "b": [(12, 81), (14, 81), (18, 81), (20, 81), (12, 84), (14, 84), (18, 84), (20, 84), (16, 82)],
        "c": [(12, 89), (14, 89), (12, 92), (14, 92), (16, 90)],
        "M": [(27, 81)], "*": [(25, 80), (30, 80), (57, 88)], "K": [(52, 82), (49, 80)], "F": [(52, 90)], "O": [(40, 81)]}
for ch, pts in FURN.items():
    for (x, y) in pts: put(x, y, ch)

# Secret candidates: (id, kind, tell, opens, cache, pocket rect). The pocket is carved into the art; the
# tell is drawn as plain wall (or a plain bookcase) unless the run chooses this candidate.
CANDS = []
def cand(cid, kind, tell, pocket, cache, opens=()):
    (px0, py0, px1, py1) = pocket
    fill(px0, py0, px1, py1, ".")
    CANDS.append((cid, kind, tell, list(opens), cache, pocket))

ly = 14; cand("old_sally", "loose", (L(ly) - 1, ly), (L(ly) - 5, 13, L(ly) - 2, 15), (L(ly) - 4, 14))
put(L(ly) - 1, ly, "^")
wx = L(29) - 5
cand("cistern", "choked", (wx - 1, 29), (wx - 5, 28, wx - 2, 30), (wx - 4, 29))
put(wx - 1, 29, "^")
cand("burned_cellar", "bricked", (53, 45), (55, 44, 57, 46), (56, 45), opens=[(54, 45)])
put(53, 45, "#")
cand("house_cellar", "bricked", (46, 55), (48, 54, 50, 56), (49, 55), opens=[(47, 55)])
put(46, 55, "#")
ry = 69; cand("yard_hollow", "loose", (R(ry) + 1, ry), (R(ry) + 2, 68, R(ry) + 4, 70), (R(ry) + 3, 69))
put(R(ry) + 1, ry, "^")
cand("barracks_hide", "loose", (10, 82), (6, 81, 8, 83), (7, 82), opens=[(9, 82)])
cand("library_stair", "bookcase", (15, 100), (9, 99, 12, 101), (10, 100), opens=[(14, 100), (13, 100)])
cand("kitchen_chute", "choked", (18, 110), (16, 111, 20, 113), (18, 112))
put(18, 110, "#")
cand("cellar_cell", "loose", (CX0, 101), (CX0 - 3, 100, CX0 - 2, 102), (CX0 - 3, 101), opens=[(CX0 - 1, 101)])

# What the dead left in the streets, wall by wall, from sieges long ago: only on open ground.
for (n, x, y) in [("skull1", 31, 12), ("bones1", 37, 26), ("helm", 30, 33), ("shield", 38, 47), ("bones2", 31, 56),
                  ("sword", 36, 66), ("skull2", 30, 74), ("bones3", 38, 15), ("helm", 37, 41), ("ribs", 30, 59)]:
    if g[y][x] in ':"=,': dec(n, x, y)
# The town as its people left it: stalls in the market, carts and stores along the streets (only on open ground,
# never in the street itself).
def town(c, x, y):
    if g[y][x] in ':",=' and not (32 <= x <= 36): put(x, y, c)
for (c, x, y) in [("m", 26, 88), ("m", 28, 88), ("m", 40, 88), ("m", 42, 88), ("m", 26, 92), ("m", 42, 92),
                  ("y", 30, 93), ("o", 25, 91), ("C", 43, 90), ("y", 39, 58), ("C", 30, 58), ("o", 25, 65),
                  ("y", 40, 73), ("C", 28, 74), ("o", 44, 78)]:
    town(c, x, y)
for (n, x, y) in [("sacks", 29, 88), ("sacks2", 41, 92), ("straw", 27, 90), ("shards", 39, 91), ("straw2", 31, 60),
                  ("sacks", 38, 60), ("cloth", 29, 66), ("shards", 41, 67), ("straw", 26, 73), ("stain1", 38, 75)]:
    if g[y][x] in ':",=': dec(n, x, y)
# And in the ruined rooms, until each is restored.
for (n, x, y, room) in [("helm", 13, 83, "barracks"), ("shield", 19, 80, "barracks"), ("cloth", 13, 91, "infirmary"),
                        ("shards", 19, 92, "infirmary"), ("candle", 26, 82, "chapel"), ("books1", 29, 81, "chapel"),
                        ("shards", 50, 83, "workshop"), ("straw", 55, 81, "workshop"), ("sword", 49, 89, "forge"),
                        ("shards", 41, 82, "bakehouse"), ("straw", 39, 83, "bakehouse")]:
    dec(n, x, y, room)

rows = ["".join(r) for r in g]
if "--preview" in sys.argv:
    for i, r in enumerate(rows): print("%3d %s" % (i, r))
    sys.exit()

ZONES = [("North of the walls", 0, 5)]
names = ["Behind the first wall", "Behind the second wall", "Behind the third wall", "Behind the fourth wall",
         "Behind the fifth wall"]
for i in range(5):
    ZONES.append((names[i], WALLS[i] + 2, WALLS[i + 1] - 1))
ZONES.append(("The inner town", 78, 95))
ZONES.append(("The keep", 96, 110))

def lua_pt(p): return "{ %d, %d }" % p
out = []
out.append("""-- The fortress between sieges (bible: Run structure > The fortress grows; The fortress in the pass).
-- Generated by tools/genfort.py: edit that and regenerate. 180 x 116 tiles, north (the enemy) at the top.
-- The pass climbs south through six walls, each a step higher than the last, and narrows to the fourth.
-- Zone k lies behind wall k (the war board's walls, maps/war_slice.lua). Behind the sixth wall: the inner
-- town and the keep, the heart of the fortress. The cellar is a pocket in the east rock, reached by the
-- keep's stair. Rows show every room restored; rooms lists the ones that start as ruins (modes/fortress.lua).
-- secrets: hiding places. Each run chooses some of them (modes/fortress.lua); the rest stay plain wall.
-- Placements use 0-based (x, y), origin top left.
return {
  name = "The Fortress",
  ambient_light = 1,
  rows = [[""")
out.extend(rows)
out.append("""]],
  legend = {
    ["^"] = "rock", ["#"] = "wall", ["."] = "floor", ["+"] = "door_closed", ["*"] = "brazier", [":"] = "gravel",
    ['"'] = "grass", [","] = "weeds", ["="] = "cobbles", ["%"] = "rubble", ["x"] = "debris", ["G"] = "gate", ["B"] = "bed",
    ["L"] = "bookcase", ["w"] = "well", [">"] = "stairs_down", ["<"] = "stairs_up", ["o"] = "barrels",
    ["D"] = "sealed_door", ["v"] = "crack", ["S"] = "signal_fire", ["P"] = "practice_post", ["b"] = "bunk",
    ["c"] = "cot", ["M"] = "memorial", ["K"] = "workbench", ["F"] = "forge_fire", ["O"] = "oven",
    ["Z"] = "keep_stair", ["Y"] = "keep_stair_down", ["T"] = "war_table",
    ["I"] = "pillar", ["i"] = "pillar_broken", ["H"] = "high_seat", ["A"] = "statue", ["a"] = "statue_broken",
    ["t"] = "long_table", ["u"] = "table_broken", ["n"] = "bench_broken", ["R"] = "weapon_rack", ["r"] = "rack_fallen",
    ["k"] = "armour_stand", ["l"] = "lectern", ["C"] = "crate", ["z"] = "brazier_tipped", ["h"] = "chest_open",
    ["q"] = "bookcase_toppled", ["f"] = "bed_foot", ["_"] = "dais", ["/"] = "steps", ["j"] = "cold_hearth", ["-"] = "roof_flags", ["m"] = "market_stall", ["y"] = "cart",
    ["Q"] = "great_hearth_w", ["J"] = "great_hearth", ["W"] = "great_hearth_e", ["U"] = "war_table_w", ["V"] = "war_table_e",
  },
  start = { @FIRST3@, 99 },
  -- The keep stair (bible: The keep's storeys): arches recessed into the wall (Erik's Recessed set), met from
  -- below, one flight each way: up from the great hall; down and up on the first floor; down from the
  -- battlements. Bump an arch (at: its west half) and you go: no question asked. You arrive in front of the
  -- arch that leads back.
  keep_stair = {
    { name = "the first floor", go = "up", at = { 51, 96 }, arrive = { @FIRST21@, 97 } },
    { name = "the great hall", go = "down", at = { @FIRST21@, 96 }, arrive = { 51, 97 } },
    { name = "the battlements", go = "up", at = { @FIRST18@, 96 }, arrive = { @TOP17@, 95 } },
    { name = "the first floor", go = "down", at = { @TOP17@, 94 }, arrive = { @FIRST18@, 97 } },
  },
  -- The upper floors: pockets of the map, like the cellar (Fortress.where names them).
  floors = {
    { "The keep, first floor", @FIRST0@, 95, @FIRST24@, 106 },
    { "The battlements", @TOP0@, 94, @TOP20@, 106 },
  },
  -- The cellar stair and the cellar's stair up: where each one puts you.
  stairs = { down = { 51, 105 }, down_to = { @CELL8@, 99 }, up = { @CELL8@, 98 }, up_to = { 51, 106 } },
  -- Set dressing, drawn over the tiles (data/tiles.lua decor): { piece, x, y [, ruin = the room it goes with] }.
  decor = {
@DECOR@
  },
  -- The walls' outer rows, north to south, and the gate tunnel's columns (barred when the wall before
  -- it is lost).
  walls = { @WALLS@ },
  gate = { @GATE@ },
  -- Zones, north to south: { name, y0, y1 }. Zone k + 1 (1-based) lies behind wall k.
  zones = {""")
for (n, a, b) in ZONES: out.append('    { "%s", %d, %d },' % (n, a, b))
out.append("""  },
  cellar = { @CELL0@, 84, @CELL11@, 110 },
  -- Where recruits and folk wait in the great hall, in the order they joined.
  hall = { { 31, 100 }, { 37, 100 }, { 29, 100 }, { 39, 100 }, { 31, 102 }, { 37, 102 }, { 29, 102 }, { 39, 102 },
           { 31, 104 }, { 37, 104 }, { 29, 104 }, { 39, 104 }, { 30, 103 }, { 38, 103 }, { 32, 101 } },
  -- Rooms (data/rooms.lua): the tiles ruined until it is restored (x0, y0, x1, y1), the heap you bump to
  -- restore it, and where its folk works once it is.
  rooms = {
    watchtower = { rect = { 50, 9, 57, 12 }, site = { 54, 10 } },
    drill_yard = { rect = { 26, 65, 42, 72 }, site = { 30, 68 }, worker = { 31, 69 } },
    barracks = { rect = { 11, 80, 21, 84 }, site = { 16, 82 } },
    infirmary = { rect = { 11, 88, 21, 93 }, site = { 16, 90 }, worker = { 17, 91 } },
    chapel = { rect = { 25, 80, 30, 83 }, site = { 27, 81 } },
    workshop = { rect = { 47, 80, 57, 84 }, site = { 52, 82 } },
    forge = { rect = { 47, 88, 57, 93 }, site = { 52, 90 }, worker = { 53, 91 } },
    bakehouse = { rect = { 38, 80, 43, 83 }, site = { 40, 81 }, worker = { 41, 82 } },
  },
  -- The keep's ground floor, chamber by chamber, for the war table's plan: { name, x0, y0, x1, y1, what }.
  keep_rooms = {
    { "The library", 15, 97, 22, 103, "Shelves of old books, most of them mouldering." },
    { "The great hall", 24, 97, 44, 104, "The high seat on its dais, under the banners. Your captains wait here." },
    { "The stair tower", 46, 97, 53, 103, "The keep stair: up to your quarters, the war room and the battlements." },
    { "The kitchen", 15, 105, 22, 109, "A great cold hearth, pans on the wall, a scullery table." },
    { "The entrance hall", 24, 106, 44, 109, "The south gate opens from here onto the road home." },
    { "The cellar stair", 46, 105, 53, 109, "Down to the cellar, under the keep." },
  },
  -- The pass's outline: { x0, x1 } for rows 0 to 110 (index y + 1), for the war table's plan.
  outline = { @OUTLINE@ },
  -- Places a story can send the player to (data/stories.lua { on = "go", place = id }): bump the tile.
  places = { cave_well = { @CAVEWELL@ }, square_well = { %d, 90 } },
  secrets = {""" % CX)
for (cid, kind, tell, opens, cache, pocket) in CANDS:
    out.append('    %s = { kind = "%s", tell = %s, cache = %s, opens = { %s } },' % (
        cid, kind, lua_pt(tell), lua_pt(cache), ", ".join(lua_pt(p) for p in opens)))
out.append("""  },
  vault = { door = { @CELL5@, 89 }, cache = { @CELL5@, 86 } },
  crack = { @CELL11@, 104 },
  actors = {},
  items = {},
}""")
text = "\n".join(out) + "\n"
for k, dx in (("@CELL0@", 0), ("@CELL1@", 1), ("@CELL5@", 5), ("@CELL8@", 8), ("@CELL11@", 11)): text = text.replace(k, str(CX0 + dx))
text = text.replace("@CAVEWELL@", "%d, 29" % (L(29) - 4))
for k, dx in (("@FIRST0@", 0), ("@FIRST3@", 3), ("@FIRST18@", 18), ("@FIRST21@", 21), ("@FIRST24@", 24)): text = text.replace(k, str(FX0 + dx))
for k, dx in (("@TOP0@", 0), ("@TOP17@", 17), ("@TOP20@", 20)): text = text.replace(k, str(TX0 + dx))
text = text.replace("@DECOR@", "\n".join('    { "%s", %d, %d%s },' % (n, x, y, ', ruin = "%s"' % r if r else "")
                                         for (n, x, y, r) in DECOR))
# The pass's outline, row by row, for the war table's plan (only what lies inside it is drawn: never a hiding place).
text = text.replace("@OUTLINE@", ", ".join("{ %d, %d }" % (L(y), R(y)) for y in range(0, 111)))
text = text.replace("@WALLS@", ", ".join(str(w) for w in WALLS)).replace("@GATE@", "%d, %d" % (CX - 1, CX + 1))
open(sys.argv[1], "w", newline="\n").write(text)
print("wrote", sys.argv[1], W, "x", H)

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

# The Keep, wall to wall across the pass. Library, great hall, quarters; kitchen, south hall, the stair down.
box(14, 96, 54, 110, inner=".")
fill(CX - 1, 96, CX + 1, 96, ".")                    # the north door, into the great hall
for x in range(15, 54): put(x, 103, "#"); put(x, 105, "#")
for y in range(97, 103): put(23, y, "#"); put(45, y, "#")
for y in range(106, 110): put(23, y, "#"); put(45, y, "#")
for x in (19, CX, 49): put(x, 103, "+"); put(x if x != 19 else 18, 105, "+")
fill(CX - 1, 110, CX + 1, 110, "G")                  # the south gate
for y in range(97, 103):
    if y != 100: put(15, y, "L")
for x in range(16, 23, 2): put(x, 97, "L")
put(15, 100, "L")
put(53, 97, "Z")   # the keep stair, in the north-east corner: up to the first floor and the battlements
for (x, y) in [(25, 97), (43, 97), (25, 102), (43, 102)]: put(x, y, "*")
put(51, 107, ">")
for (x, y) in [(16, 106), (17, 106), (21, 109)]: put(x, y, "o")

# The keep's first floor, up the keep stair: your quarters (west) and the war room (east), with the war table.
box(FX0, 96, FX0 + 24, 106, inner=".")
for y in range(97, 106): put(FX0 + 10, y, "#")
put(FX0 + 10, 101, "+")
put(FX0 + 2, 98, "B")                                   # your bed
for (x, y) in [(FX0 + 1, 105), (FX0 + 9, 97)]: put(x, y, "*")
for x in range(FX0 + 5, FX0 + 9, 2): put(x, 97, "L")      # your books
put(FX0 + 1, 103, "o")
put(FX0 + 23, 97, "Y")                                  # the stairwell: down to the hall, up to the roof
put(FX0 + 16, 101, "T")                                 # the war table
for (x, y) in [(FX0 + 11, 97), (FX0 + 11, 105), (FX0 + 23, 105)]: put(x, y, "*")
for x in range(FX0 + 13, FX0 + 20, 2): put(x, 97, "L")    # maps and muster rolls

# The battlements, at the top of the stair: the keep's roof behind its parapet, looking north down the pass.
box(TX0, 94, TX0 + 20, 106, inner="=")   # paved: the roof is open to the sky
put(TX0 + 19, 95, "Y")
for (x, y) in [(TX0 + 1, 95), (TX0 + 1, 105), (TX0 + 19, 105), (TX0 + 10, 95)]: put(x, y, "*")
for (x, y) in [(TX0 + 4, 104), (TX0 + 5, 104), (TX0 + 15, 104)]: put(x, y, "o")   # arrows and pitch, ready

# The cellar under the Keep: a separate pocket in the east rock, reached by the stair (modes/fortress.lua).
box(CX0, 97, CX0 + 11, 110, inner=".")    # cellar hall
box(CX0, 89, CX0 + 11, 97, inner=".")     # storeroom
put(CX0 + 5, 97, "+")
box(CX0, 84, CX0 + 11, 89, inner=".")     # the vault behind the sealed door
put(CX0 + 5, 89, "D")
put(CX0 + 1, 108, "<")
for (x, y) in [(2, 91), (3, 91), (9, 91), (9, 92), (1, 95), (8, 99), (9, 99), (3, 101)]: put(CX0 + x, y, "o")
put(CX0 + 11, 104, "v")             # a crack in the rock. Nothing points to it.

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
    ['"'] = "grass", [","] = "weeds", ["="] = "road", ["%"] = "rubble", ["x"] = "debris", ["G"] = "gate", ["B"] = "bed",
    ["L"] = "bookcase", ["w"] = "well", [">"] = "stairs_down", ["<"] = "stairs_up", ["o"] = "barrels",
    ["D"] = "sealed_door", ["v"] = "crack", ["S"] = "signal_fire", ["P"] = "practice_post", ["b"] = "bunk",
    ["c"] = "cot", ["M"] = "memorial", ["K"] = "workbench", ["F"] = "forge_fire", ["O"] = "oven",
    ["Z"] = "keep_stair", ["Y"] = "keep_stair_down", ["T"] = "war_table",
  },
  start = { @FIRST3@, 99 },
  -- The keep stair (bible: The keep's storeys): bump it on any floor to go to another; arrive beside it.
  keep_stair = {
    { name = "the great hall", at = { 53, 97 }, arrive = { 52, 98 } },
    { name = "your quarters and the war room", at = { @FIRST23@, 97 }, arrive = { @FIRST22@, 98 } },
    { name = "the battlements", at = { @TOP19@, 95 }, arrive = { @TOP18@, 96 } },
  },
  -- The upper floors: pockets of the map, like the cellar (Fortress.where names them).
  floors = {
    { "The keep, first floor", @FIRST0@, 96, @FIRST24@, 106 },
    { "The battlements", @TOP0@, 94, @TOP20@, 106 },
  },
  -- The keep's stair and the cellar's: where each one puts you.
  stairs = { down = { 51, 107 }, down_to = { @CELL1@, 108 }, up = { @CELL1@, 108 }, up_to = { 50, 107 } },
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
  hall = { { 27, 98 }, { 30, 98 }, { 38, 98 }, { 41, 98 }, { 27, 100 }, { 30, 100 }, { 38, 100 }, { 41, 100 },
           { 27, 102 }, { 41, 102 }, { 30, 102 }, { 38, 102 }, { 25, 99 }, { 43, 99 }, { 25, 101 } },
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
    { "The library", 15, 97, 22, 102, "Shelves of old books, most of them mouldering." },
    { "The great hall", 24, 97, 44, 102, "Your captains gather here to wait for orders." },
    { "The stair tower", 46, 97, 53, 102, "The keep stair: up to your quarters, the war room and the battlements." },
    { "The passage", 15, 104, 53, 104, "The passage that runs the width of the keep." },
    { "The kitchen", 15, 106, 22, 109, "Pots, a long table and a cold larder." },
    { "The south hall", 24, 106, 44, 109, "The south gate opens from here onto the road home." },
    { "The cellar stair", 46, 106, 53, 109, "Down to the cellar, under the keep." },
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
for k, dx in (("@CELL0@", 0), ("@CELL1@", 1), ("@CELL5@", 5), ("@CELL11@", 11)): text = text.replace(k, str(CX0 + dx))
text = text.replace("@CAVEWELL@", "%d, 29" % (L(29) - 4))
for k, dx in (("@FIRST0@", 0), ("@FIRST3@", 3), ("@FIRST22@", 22), ("@FIRST23@", 23), ("@FIRST24@", 24)): text = text.replace(k, str(FX0 + dx))
for k, dx in (("@TOP0@", 0), ("@TOP18@", 18), ("@TOP19@", 19), ("@TOP20@", 20)): text = text.replace(k, str(TX0 + dx))
# The pass's outline, row by row, for the war table's plan (only what lies inside it is drawn: never a hiding place).
text = text.replace("@OUTLINE@", ", ".join("{ %d, %d }" % (L(y), R(y)) for y in range(0, 111)))
text = text.replace("@WALLS@", ", ".join(str(w) for w in WALLS)).replace("@GATE@", "%d, %d" % (CX - 1, CX + 1))
# down_to stands beside the cellar's stair, not on it.
text = text.replace("down_to = { %d, 108 }" % (CX0 + 1), "down_to = { %d, 108 }" % (CX0 + 2))
open(sys.argv[1], "w", newline="\n").write(text)
print("wrote", sys.argv[1], W, "x", H)

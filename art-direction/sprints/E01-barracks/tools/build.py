#!/usr/bin/env python3
"""E01: guides, furnishing manifest, grey blockouts and scene inventory, all from one description of the room.
Usage (repository root): python3 -I art-direction/sprints/E01-barracks/tools/build.py"""
import csv, glob, json, os, re, subprocess
from PIL import Image, ImageDraw, ImageFont
E = os.path.abspath(os.path.join(os.path.dirname(__file__), "..")); R = os.path.abspath(os.path.join(E, "../../.."))
W, H, HEAD, T = 416, 288, 64, 32
def cell(x, y): return ((x - 10) * T, (y - 79) * T + HEAD)
cells = {(int(c["x"]), int(c["y"])): c for c in csv.DictReader(open(E + "/data/cells.tsv"), delimiter="\t") if c["state"] == "4_full_tier3"}
def bottom(x, y, w=1, h=1):  # bottom-centre of a footprint of w x h cells whose top-left is (x, y)
    cx, cy = cell(x, y); return (cx + w * T // 2, cy + h * T)

items = []
def item(iid, kind, x, y, fw, fh, ew, eh, sort, needs, group, note="", current="", lift=0):
    ax, ay = bottom(x, y, fw, fh); ay -= lift
    items.append(dict(id=iid, kind=kind, world_cell=[x, y], footprint_cells=[fw, fh],
        footprint_px=[*cell(x, y), fw * T, fh * T], envelope_px=[ax - ew // 2, ay - eh, ew, eh], anchor_px=[ax, ay],
        sorting=sort, sort_y=ay, requires=needs, reuse_group=group, current_source=current, note=note))
BUNKS = [(12,81),(14,81),(18,81),(20,81),(16,82),(12,84),(14,84),(18,84),(20,84)]
for i, (x, y) in enumerate(BUNKS):
    item(f"bunk_{i+1:02d}", "bunk", x, y, 1, 1, 48, 52, "ysort", "job:barracks", "bunk",
         "blocks its cell; also the hall's interaction point" if (x, y) == (16, 82) else "blocks its cell",
         "map terrain 'bunk' + keep5 base.png")
P = "art/keep5 (project art or atlas)"
item("bunkCurtains", "hanging", 12, 79, 3, 1, 96, 56, "wall", "project:bunkCurtains", "hanging", current=P)
item("barracksGlass", "window", 17, 79, 1, 1, 32, 64, "wall", "project:barracksGlass", "window", "permanent opening; glazing is the restoration", P)
item("watchFlag", "flag", 20, 79, 1, 1, 32, 64, "wall", "project:watchFlag", "flag", current=P)
item("stove", "hearth", 15, 79, 1, 1, 48, 72, "wall", "project:stove (= hall tier 2)", "hearth", "great work; found at the clue (13,83)", "art/keep5/greatworks/gw_stove*.png")
item("lockersW", "footlocker", 11, 82, 1, 1, 32, 28, "ysort", "project:lockersW", "footlocker", "walkable cell: collision unchanged", P)
item("lockersE", "footlocker", 21, 83, 1, 1, 32, 28, "ysort", "project:lockersE", "footlocker", "walkable cell", P)
item("barracksRug", "rug", 17, 82, 4, 2, 128, 64, "floor", "project:barracksRug", "rug", current=P)
for i, x in enumerate((11, 21, 16, 18, 19, 13, 12, 14)):
    item(f"memorial_{i+1}", "memorial hook", x, 79, 1, 1, 24, 32, "wall", f"fallen:{i+1}" + (" and no bunkCurtains" if i > 4 else ""), "memorial_hook",
         "appears only when a named defender has fallen", "art/keep5/memorial/memorial_hook.png", lift=8)
T2 = "art/keep8/halls/barracks/t2.png"; T3 = "art/keep8/halls/barracks/t3.png"
item("smith_arch", "wall display", 11, 79, 2, 1, 48, 62, "wall", "tier>=2", "wall_display", current=T2)
item("shield_plaque", "wall display", 16, 79, 1, 1, 32, 32, "wall", "tier>=2", "wall_display", current=T2)
item("sword_rack_wall", "wall display", 18, 79, 3, 1, 96, 48, "wall", "tier>=2", "wall_display", current=T2)
item("armour_alcove", "wall display", 21, 79, 1, 1, 40, 62, "wall", "tier>=2", "wall_display", current=T2)
for n, x in (("banner_W", 11), ("banner_E", 21)):
    item(n, "banner", x, 80, 1, 2, 24, 64, "wall", "tier>=3", "banner", "walkable cell: hang it on the side wall", T3)
for n, x in (("chest_W", 12), ("chest_E", 19)):
    item(n, "chest", x, 80, 1, 1, 32, 28, "ysort", "tier>=3", "footlocker", "walkable cell", T3)
item("weapon_rack", "weapon rack", 11, 83, 1, 1, 32, 40, "ysort", "tier>=3", "weapon_rack", "walkable cell", T3)
item("runner", "rug", 15, 82, 3, 3, 64, 96, "floor", "tier>=3", "rug", current=T3)
for i, (x, y) in enumerate(((11,79),(16,79),(19,79),(10,84),(22,84))):
    item(f"lantern_{i+1}", "lantern", x, y, 1, 1, 24, 32, "wall", "tier>=1" if i == 1 else "tier>=2" if i < 3 else "tier>=3", "lantern", "light source", "keep8 tier layers", lift=4)
item("door_east", "door", 22, 82, 1, 1, 40, 56, "foreground", "always", "door", "the only way in; open and shut states", "keep5 base.png / tile door")

feats = [("north wall face (row 79 plus 64 px headroom)", [0, 0, W, 96]), ("west wall", [0, 96, 32, 160]), ("east wall", [384, 96, 32, 160]),
         ("south wall cap", [0, 256, W, 32]), ("east door opening (22,82)", [*cell(22, 82), 32, 32]), ("window opening (17,79)", [*cell(17, 79), 32, 32]),
         ("stove chimney breast (15,79)", [*cell(15, 79), 32, 32])]
lights = [("stove", 176, 82, "tier>=2"), ("window daylight", 240, 89, "project:barracksGlass"), ("lantern", 208, 80, "tier>=1"),
          ("lantern", 48, 80, "tier>=3"), ("lantern", 304, 80, "tier>=2"), ("lantern", 16, 240, "tier>=3"), ("lantern", 400, 240, "tier>=3")]
walk = [k for k, c in cells.items() if c["can_enter"] == "true" and c["door"] == "none"]
block = [k for k in cells if k not in walk and k != (22, 82)]

def base():
    im = Image.new("RGBA", (W, H), (30, 30, 34, 255)); d = ImageDraw.Draw(im)
    d.rectangle((32, 96, 383, 255), fill=(92, 92, 96, 255))
    for x in range(0, W + 1, T): d.line((x, 0, x, H), fill=(120, 120, 126, 255))
    for y in range(0, H + 1, T): d.line((0, y, W, y), fill=(120, 120, 126, 255))
    return im
def rects(name, shapes, extra=None):
    """A transparent guide, and a preview of it over the grid."""
    g = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(g)
    for (x, y, w, h), col in shapes: d.rectangle((x, y, x + w - 1, y + h - 1), fill=col + (90,), outline=col + (255,))
    if extra: extra(d)
    g.save(f"{E}/guides/{name}.png")
    p = base(); p.alpha_composite(g); p.resize((W * 3, H * 3), Image.NEAREST).save(f"{E}/guides/preview/{name}.png")
os.makedirs(E + "/guides/preview", exist_ok=True)
rects("01_room_geometry", [((32, 96, 352, 160), (200, 200, 200))] + [(tuple(r), (120, 170, 255)) for _, r in feats[:4]] + [((0, 0, W, HEAD), (255, 190, 60))])
rects("02_walkable", [((*cell(*k), T, T), (60, 200, 90)) for k in walk])
rects("03_collision", [((*cell(*k), T, T), (230, 70, 70)) for k in block])
rects("04_doors_transitions", [((*cell(22, 82), T, T), (255, 200, 0)), ((*cell(21, 82), T, T), (255, 240, 150))])
pts = [("bunk/hall heart (16,82)", 16, 82, (255, 90, 200)), ("stove clue (13,83), tier 1 only", 13, 83, (90, 220, 255)), ("door (22,82)", 22, 82, (255, 200, 0)),
       ("evening: Beorn (13,82)", 13, 82, (150, 255, 150)), ("evening: Osric (17,83)", 17, 83, (150, 255, 150)), ("evening: Garmund (19,81)", 19, 81, (150, 255, 150))]
rects("05_interaction_points", [((*cell(x, y), T, T), c) for _, x, y, c in pts])
rects("06_furniture_footprints", [(tuple(i["footprint_px"]), (180, 130, 255)) for i in items if i["sorting"] in ("ysort", "floor")])
rects("07_max_envelopes", [(tuple(i["envelope_px"]), {"wall": (90, 200, 255), "floor": (200, 160, 60), "ysort": (180, 130, 255), "foreground": (255, 120, 60)}[i["sorting"]]) for i in items])
rects("08_foreground_occlusion", [((24, 96, 8, 160), (255, 120, 60)), ((384, 96, 8, 160), (255, 120, 60)), ((0, 256, W, 32), (255, 120, 60)), ((376, 136, 40, 56), (255, 120, 60))])
rects("09_permanent_architecture", [(tuple(r), (120, 170, 255)) for _, r in feats])
def glow(d):
    for _, x, y, _n in lights: d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(255, 210, 90, 255)); d.ellipse((x - 40, y - 40, x + 40, y + 40), outline=(255, 210, 90, 160))
rects("10_light_sources", [], glow)

json.dump(dict(
  canvas=dict(size=[W, H], art_px_per_world_px=1, screen_px_per_art_px=2, headroom_px=HEAD, world_origin_px=[320, 2464],
    mapping="canvas_x = world_x - 320; canvas_y = world_y - 2464; cell (tx,ty) top-left = ((tx-10)*32, (ty-79)*32+64)",
    figure_anchor="feet at (cell_x+16, cell_y+31); sheet cell 48x48, anchor (24,47)", projection="oblique: floor unforeshortened, verticals straight up, no vanishing point", status="floor plan and 416x288 canvas decided 2026-12-23; density and projection proposed"),
  room=dict(rect_cells=[10, 79, 13, 7], interior_cells=[11, 80, 11, 5], walkable=sorted(walk), blocked=sorted(block), door=[22, 82]),
  permanent_features=[dict(name=n, rect=r) for n, r in feats], light_sources=[dict(name=n, at=[x, y], requires=q) for n, x, y, q in lights],
  interaction_points=[dict(name=n, cell=[x, y]) for n, x, y, _ in pts], items=items), open(E + "/data/furnishing_manifest.json", "w"), indent=1)

# The restorable features and the visual states each needs.
rows = [("room shell", "job:barracks", "ruined (rubble, debris, broken roof edge) | repaired"),
  ("east door", "always", "shut | open"), ("window glazing", "project:barracksGlass", "broken or boarded | fitted (3 finishes)"),
  ("stove", "project:stove, hall tier 2", "rusted remains (ruin) | fitted base | fine | grand; fire animation; clue glint and read clue at (13,83)"),
  ("bunks x9", "job:barracks", "wreckage (part of ruined shell) | standing; optional tier-3 look; fallen: empty bunk variant"),
  ("bunk curtains", "project", "absent | fitted (3 finishes)"), ("watch flag", "project", "absent | fitted (3 finishes)"),
  ("west footlockers", "project", "absent | fitted (3 finishes)"), ("east footlockers", "project", "absent | fitted (3 finishes)"),
  ("barracks rug", "project", "absent | fitted (3 finishes)"), ("tier 2 wall displays x4", "hall tier 2", "absent | present"),
  ("tier 3 banners, chests, weapon rack, runner", "hall tier 3 (120 silver, 3 nights)", "absent | present"),
  ("lanterns x5", "tiers 1-3", "absent | present, lit at dusk and night"), ("memorial hooks x8", "a named defender has fallen", "absent | weapon hung (8 weapons)"),
  ("wall lost", "the zone behind the wall falls", "current game shows a lost state for halls; confirm whether the barracks needs one")]
with open(E + "/data/restorable_features.csv", "w", newline="") as f:
    w = csv.writer(f, lineterminator="\n"); w.writerow(["feature", "depends on", "visual states"]); w.writerows(rows)

# Grey blockouts: flat boxes for furnishings, the Blender bunk, and the approved 04G figures at 1:1.
bunk = Image.open(E + "/blender/b_48x52.png").convert("RGBA")
def figure(name): return Image.open(f"{R}/art/chars48/front/{name}.png").convert("RGBA").crop((0, 0, 48, 48))
def draw_item(im, i):
    d = ImageDraw.Draw(im); x, y, w, h = i["envelope_px"]
    if i["kind"] == "bunk": im.alpha_composite(bunk, (x, y)); return
    if i["sorting"] == "floor": d.rectangle((x + 2, y + 2, x + w - 3, y + h - 3), fill=(112, 112, 116, 255), outline=(150, 150, 154, 255)); return
    g = 70 if i["sorting"] == "wall" else 105
    top = 0 if i["sorting"] == "wall" else min(10, h // 3)
    d.rectangle((x + 1, y + top, x + w - 2, y + h - 1), fill=(g, g, g + 4, 255), outline=(30, 30, 30, 255))
    if top: d.rectangle((x + 1, y, x + w - 2, y + top), fill=(g + 45, g + 45, g + 49, 255), outline=(30, 30, 30, 255))
def shell():
    im = base(); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W - 1, 95), fill=(52, 52, 58, 255)); d.line((0, 95, W, 95), fill=(150, 150, 156, 255))
    for r in ((0, 96, 31, 255), (384, 96, 415, 255), (0, 256, 415, 287)): d.rectangle(r, fill=(58, 58, 64, 255))
    return im
def blockout(name, figures, state):
    im = shell()
    def ok(i):
        q = i["requires"]
        if q.startswith("fallen"): return False
        if state == "repaired": return q in ("job:barracks", "always", "tier>=1")
        return True
    for s in ("floor", "wall"):
        for i in items:
            if i["sorting"] == s and ok(i): draw_item(im, i)
    stack = [(i["sort_y"], 0, i) for i in items if i["sorting"] in ("ysort", "foreground") and ok(i)]
    stack += [(cell(x, y)[1] + 31, 1, (n, x, y)) for n, x, y in figures]
    for _, k, o in sorted(stack, key=lambda s: (s[0], s[1])):
        if k == 0: draw_item(im, o)
        else:
            n, x, y = o; cx, cy = cell(x, y); im.alpha_composite(figure(n), (cx + 16 - 24, cy + 31 - 47))
    im.save(f"{E}/blockout/{name}_1x.png"); im.resize((W * 3, H * 3), Image.NEAREST).save(f"{E}/blockout/{name}_3x.png")
evening = [("Beorn", 13, 82), ("Osric", 17, 83), ("Garmund", 19, 81), ("Captain", 16, 83)]
blockout("1_residents_full", evening, "full")
blockout("2_behind_bunks", [("Captain", 12, 80), ("Osric", 16, 81), ("Garmund", 18, 83), ("Beorn", 20, 80)], "full")
blockout("3_beside_bunks", [("Captain", 13, 81), ("Hrefna", 17, 82), ("Brand", 19, 84), ("Wenna", 15, 84)], "full")
blockout("4_in_front_and_edges", [("Captain", 12, 82), ("Halvar", 21, 82), ("Garmund", 11, 80), ("Spear-Watch", 21, 84)], "full")
blockout("5_repaired_only", evening, "repaired")

# The painted prototype's scenes against the campaign's rooms.
rooms = json.load(open(R + "/art/keep5/manifest.json"))["layout"]["rooms"]
match = dict(keep_hall="hall", keep_kitchen="kitchen", keep_library="library", keep_quarters="quarters", keep_roof="roof", keep_tower="tower",
  keep_warroom="warRoom", keep_entrance="entrance", town_barracks="barracks", town_chapel="chapel", town_forge="forge", town_infirmary="infirmary",
  town_joinery="workshop", town_square="square", zone5_drill="drill", zone1_beacon="beacon", zone1_gaol="cellar", town_belfry="tower")
inv = []
for s in sorted(os.listdir(R + "/art/painted/Scenes")):
    d = f"{R}/art/painted/Scenes/{s}"; pl = open(d + "/placement.lua").read()
    canvas = re.search(r"canvas = \{\s*(\d+),\s*(\d+)", pl); n = lambda sub: len(glob.glob(f"{d}/{sub}/*.png"))
    walks = sorted(glob.glob(d + "/walk_*.png")); bb = Image.open(walks[-1]).convert("L").point(lambda v: 255 if v > 127 else 0).getbbox() if walks else None
    pa = round((bb[2] - bb[0]) / (bb[3] - bb[1]), 2) if bb else ""
    m = match.get(s, ""); m = m if m in rooms else ""
    ca = round((rooms[m]["size"][0] - 2) / (rooms[m]["size"][1] - 2), 2) if m else ""
    outdoor = s.startswith("zone") or s in ("town_square", "keep_roof")
    if not m: cls, why = "reference only", "no campaign room matched by name"
    elif outdoor: cls, why = "salvageable", "open-air layout; take objects and mood, not the plan"
    elif pa and abs(pa - ca) / ca <= 0.25: cls, why = "adaptable", "similar floor shape; repaint at campaign scale over the campaign plan"
    else: cls, why = "salvageable", "floor shape differs; object designs carry over, composition does not"
    inv.append([s, m, f"{canvas[1]}x{canvas[2]}" if canvas else "", n("pieces"), n("decor"), n("light"), pa, ca, cls, why, "uncertain: from file data and room shots, not object-by-object review"])
inv.append(["Shared (fire, fall, weather, fixtures)", "all rooms", "", "", "", "", "", "", "direct reuse (effects only)", "small animated effects and soft light; check size against 1x in game", "uncertain until seen at campaign scale"])
with open(E + "/data/scene_inventory.csv", "w", newline="") as f:
    w = csv.writer(f, lineterminator="\n"); w.writerow(["scene", "campaign room", "canvas", "pieces", "decor", "light files", "painted floor w:h", "campaign floor w:h", "class", "why", "confidence"]); w.writerows(inv)
import collections
print(len(items), "items;", len(walk), "walkable;", len(block), "blocked;", dict(collections.Counter(r[8] for r in inv)))

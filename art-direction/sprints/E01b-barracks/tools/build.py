#!/usr/bin/env python3
"""E01b geometry revision: guides, manifest, wall audit and comparison blockouts. Proposal only.
Usage (repository root): python3 -I art-direction/sprints/E01b-barracks/tools/build.py"""
import csv, itertools, json, os
from PIL import Image, ImageDraw
E = os.path.abspath(os.path.join(os.path.dirname(__file__), "..")); R = os.path.abspath(os.path.join(E, "../../..")); E1 = E + "/../E01-barracks"
W, H, T = 416, 288, 32
def cell(x, y): return ((x - 10) * T, (y - 79) * T + 64)
BUNKS = [(12,81),(14,81),(18,81),(20,81),(12,84),(14,84),(18,84),(20,84)]; CENTRE = (16,82)
items = []
def item(iid, kind, rect, sort, needs, group, note="", **kw):
    x, y, w, h = rect
    items.append(dict(id=iid, kind=kind, envelope_px=list(rect), anchor_px=[x + w // 2, y + h], sorting=sort, sort_y=y + h, requires=needs, reuse_group=group, note=note, **kw))
def bunk_rect(c, w, h):
    cx, cy = cell(*c); return (cx + 16 - w // 2, cy + 32 - h, w, h)
def build(bw=44, bh=50, nine=False):
    items.clear()
    for n, c in enumerate(BUNKS + ([CENTRE] if nine else [])):
        x, y, w, h = bunk_rect(c, bw, bh)
        item(f"bunk_{n+1:02d}", "bunk", (x, y, w, h), "ysort", "job:barracks", "bunk", "blocks its cell", world_cell=list(c),
             empty_state_for=f"fallen:{n+1}" if n < 8 else None)
        side = "W" if c[0] < 16 else "E"
        if c != CENTRE:
            item(f"curtain_{n+1:02d}", "bunk curtain", (x + 3, y + 6, 10, h - 20), "attached", "project:bunkCurtains", "curtain", "drawn with its bunk", attached_to=f"bunk_{n+1:02d}")
            item(f"footlocker_{n+1:02d}", "footlocker", (x + 4, y + h - 12, 22, 12), "attached", f"project:lockers{side}", "footlocker",
                 "inside the bunk's blocked cell; tier 3 improves its finish", attached_to=f"bunk_{n+1:02d}")
    # north wall: one slot each
    item("shield_plaque", "wall display", (2, 12, 28, 28), "wall", "tier>=2", "wall_display", "west corner")
    item("lantern_1", "lantern", (8, 60, 16, 24), "wall", "tier>=2", "lantern")
    item("sword_rack_wall", "wall display", (34, 6, 96, 44), "wall", "tier>=2", "wall_display", "above memorial rail")
    item("lantern_2", "lantern", (134, 20, 16, 24), "wall", "tier>=1", "lantern")
    for n, x in enumerate((32, 56, 80, 104, 128, 272, 296, 348)):
        item(f"memorial_{n+1}", "memorial hook", (x, 60, 24, 32), "wall", f"fallen:{n+1}", "memorial_hook", "fixed position for every combination")
    item("stove", "hearth", (152, 24, 48, 72), "wall", "project:stove (= hall tier 2)", "hearth", "chimney breast is there from tier 1; proposed hall interaction with 8 bunks")
    item("window_surround", "window", (208, 8, 64, 80), "wall", "project:barracksGlass", "window", "opening stays at cell (17,79); broken surround when not fitted")
    item("smith_arch", "wall display", (274, 6, 48, 48), "wall", "tier>=2", "wall_display", "above memorial rail")
    item("watchFlag", "flag", (324, 4, 24, 64), "wall", "project:watchFlag", "flag")
    item("lantern_3", "lantern", (352, 20, 16, 24), "wall", "tier>=2", "lantern")
    item("armour_alcove", "wall display", (376, 34, 40, 62), "wall", "tier>=2", "wall_display", "east corner")
    # side walls (blocked cells)
    item("lantern_4", "lantern", (8, 100, 16, 24), "wall", "tier>=3", "lantern", "west wall")
    item("weapon_rack", "weapon rack", (4, 140, 24, 40), "wall", "tier>=3", "weapon_rack", "moved from walkable cell (11,83) to the west wall")
    item("banner_W", "banner", (4, 196, 24, 56), "wall", "tier>=3", "banner", "moved from walkable cell to the west wall")
    item("lantern_5", "lantern", (392, 98, 16, 20), "wall", "tier>=3", "lantern", "east wall")
    item("banner_E", "banner", (388, 196, 24, 56), "wall", "tier>=3", "banner", "moved from walkable cell to the east wall")
    item("door_east", "door", (384, 120, 48, 72), "foreground", "always", "door", "flush with the floor edge; overhangs the canvas by 16 px; transition cell (22,82) unchanged")
    item("runner", "rug", (160, 160, 64, 96), "floor", "tier>=3", "rug", "flat, walkable; drawn under the rug")
    item("barracksRug", "rug", (224, 160, 128, 64), "floor", "project:barracksRug", "rug", "flat, walkable")
def overlaps():
    a = [i for i in items if i["sorting"] in ("wall", "foreground")]
    def ov(p, q):
        (ax, ay, aw, ah), (bx, by, bw, bh) = p["envelope_px"], q["envelope_px"]
        return min(ax+aw, bx+bw) > max(ax, bx) and min(ay+ah, by+bh) > max(ay, by)
    return [(p["id"], q["id"]) for p, q in itertools.combinations(a, 2) if ov(p, q)]

blender = {w: Image.open(f"{E}/blender/bunk_{w}x{h}.png").convert("RGBA") for w, h in ((40,48),(44,50),(48,52))}
def figure(n): return Image.open(f"{R}/art/chars48/front/{n}.png").convert("RGBA").crop((0, 0, 48, 48))
def shell():
    im = Image.new("RGBA", (W + 16, H), (20, 20, 24, 255)); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W-1, 95), fill=(52,52,58,255)); d.rectangle((32, 96, 383, 255), fill=(92,92,96,255))
    for x in range(32, 385, T): d.line((x, 96, x, 255), fill=(110,110,116,255))
    for y in range(96, 257, T): d.line((32, y, 383, y), fill=(110,110,116,255))
    for r in ((0,96,31,255), (384,96,415,255), (0,256,415,287)): d.rectangle(r, fill=(58,58,64,255))
    d.rectangle((224, 30, 255, 70), fill=(150,160,180,255))  # the existing window opening's column
    return im
def box(d, r, g, top=0):
    x, y, w, h = r
    d.rectangle((x, y, x+w-1, y+h-1), fill=(g,g,g+4,255), outline=(25,25,25,255))
    if top: d.rectangle((x, y, x+w-1, y+top), fill=(g+45,g+45,g+49,255), outline=(25,25,25,255))
def render(name, figures, fallen=False, bw=44, save=True):
    im = shell(); d = ImageDraw.Draw(im)
    live = [i for i in items if fallen or not i["requires"].startswith("fallen")]
    for i in live:
        if i["sorting"] == "floor": box(d, i["envelope_px"], 114 if i["id"] == "runner" else 126)
    for i in live:
        if i["sorting"] != "wall": continue
        x, y, w, h = i["envelope_px"]
        if i["kind"] == "window": d.rectangle((x, y, x+w-1, y+h-1), outline=(150,150,158,255), width=5)
        elif i["kind"] == "memorial hook":
            box(d, (x+2, y+2, w-4, 6), 130); d.line((x+6, y+28, x+18, y+10), fill=(215,215,220,255), width=3)
        elif i["kind"] == "lantern": box(d, i["envelope_px"], 170)
        else: box(d, i["envelope_px"], 76)
    stack = [(i["sort_y"], 0, i["id"], i) for i in live if i["sorting"] in ("ysort", "foreground")]
    stack += [(cell(x, y)[1] + 31, 1, n, (n, x, y)) for n, x, y in figures]
    for _, k, _n, o in sorted(stack, key=lambda s: s[:3]):
        if k == 1:
            n, x, y = o; cx, cy = cell(x, y); im.alpha_composite(figure(n), (cx+16-24, cy+31-47)); continue
        x, y, w, h = o["envelope_px"]; d = ImageDraw.Draw(im)
        if o["kind"] == "door":
            d.rectangle((x, y, x+w-1, y+h-1), outline=(160,160,166,255), width=6); continue
        b = blender[bw]
        if fallen and (o.get("empty_state_for") or "").startswith("fallen"):
            b = b.copy(); b.putdata([(48,48,52,p[3]) if p[3] and p[0] > 90 else p for p in b.get_flattened_data()])
        im.alpha_composite(b, (x, y))
        for a in live:
            if a.get("attached_to") == o["id"]: box(ImageDraw.Draw(im), a["envelope_px"], 150 if a["kind"] == "bunk curtain" else 62, 0)
    if save:
        im.save(f"{E}/blockout/{name}_1x.png"); im.resize((im.width*3, H*3), Image.NEAREST).save(f"{E}/blockout/{name}_3x.png")
    return im
os.makedirs(E+"/blockout", exist_ok=True); os.makedirs(E+"/guides/preview", exist_ok=True)
FIG = [("Captain",13,81), ("Garmund",19,81), ("Osric",17,83), ("Beorn",13,82), ("Hrefna",19,84), ("Wenna",16,81)]
# widths against bunk counts
sheet = Image.new("RGB", (432*3*2 + 12, (H*3 + 40)*3), (10,10,12)); d = ImageDraw.Draw(sheet)
for r, (bw, bh) in enumerate(((40,48),(44,50),(48,52))):
    for c, nine in enumerate((True, False)):
        build(bw, bh, nine)
        im = render(f"bunks_{bw}px_{9 if nine else 8}", [f for f in FIG if not (nine and f[1:] == CENTRE)], bw=bw)
        ox, oy = c*(432*3+12), r*(H*3+40); d.text((ox+10, oy+12), f"{bw} x {bh}, {9 if nine else 8} bunks", fill="white"); sheet.paste(im.convert("RGB").resize((432*3, H*3), 0), (ox, oy+40))
sheet.resize((sheet.width//2, sheet.height//2), 0).save(E+"/blockout/comparison_width_and_count.png")
# worst case: everything fitted, every hook occupied, every figure
ALL = [("Captain",21,82), ("Garmund",12,80), ("Osric",15,80), ("Beorn",20,80), ("Hrefna",13,81), ("Brand",17,82),
       ("Wenna",16,83), ("Halvar",19,83), ("Spear-Watch",11,84), ("Clan-Sword-Guard",18,82)]
for nine in (False, True):
    build(44, 50, nine); render(f"worst_case_{9 if nine else 8}_bunks", ALL, fallen=True)
# window sizes
build()
win = Image.new("RGB", (160*4*3 + 24, 100*4), (10,10,12)); d = ImageDraw.Draw(win)
for k, (w, h) in enumerate(((32,64), (48,72), (64,80))):
    for i in items:
        if i["kind"] == "window": i["envelope_px"] = [240 - w//2, 88 - h, w, h]
    win.paste(render("tmp", [("Captain",17,80)], save=False).convert("RGB").crop((160, 0, 320, 100)).resize((640,400), 0), (k*652, 0)); d.text((k*652+8, 6), f"{w} x {h}", fill="white")
win.save(E+"/blockout/comparison_window.png")
# door
door = Image.new("RGB", (120*5*3 + 24, 112*5), (10,10,12)); d = ImageDraw.Draw(door)
for k, rect in enumerate(([384,136,40,56], [376,120,48,72], [384,120,48,72])):
    build()
    for i in items:
        if i["kind"] == "door": i["envelope_px"] = rect
    door.paste(render("tmp", [("Captain",21,82)], save=False).convert("RGB").crop((312,104,432,216)).resize((600,560), 0), (k*612, 0)); d.text((k*612+8, 6), f"door {rect[2]} x {rect[3]} at x={rect[0]}", fill="white")
door.save(E+"/blockout/comparison_door.png")

# manifest, audit, guides for the proposed room (8 bunks, 48 px)
build(); bad = overlaps(); assert not bad, bad
ids = [i["id"] for i in items]; assert len(ids) == len(set(ids))
walk = [(x, y) for y in range(80, 85) for x in range(11, 22) if (x, y) not in BUNKS]
for i in items:
    if i["sorting"] == "ysort": assert tuple(i["world_cell"]) not in walk
json.dump(dict(status="PROPOSAL E01b. Campaign floor plan, east door, 32 px grid, 416x288 canvas, 1:1 art pixels, oblique projection and no extra tier bunks, eight bunks at 44x50 are approved; the other positions are not.",
  canvas=dict(size=[W, H], mapping="canvas = world - (320, 2464)"), bunks=dict(approved_count=8, approved_size=[44,50], approved="2026-12-23"),
  nine_bunk_variant=dict(add=dict(id="bunk_09", cell=list(CENTRE), envelope_px=list(bunk_rect(CENTRE,44,50)))),
  hall_interaction=dict(with_8_bunks=dict(bump=[15,79], from_cell=[15,80]), with_9_bunks=dict(bump=list(CENTRE))),
  walkable_8=walk, door=[22,82], items=items), open(E+"/data/furnishing_manifest.json", "w"), indent=1)
def guide(name, shapes, dots=()):
    g = Image.new("RGBA", (W, H), (0,0,0,0)); d = ImageDraw.Draw(g)
    for r, col in shapes: x, y, w, h = r; d.rectangle((x, y, x+w-1, y+h-1), fill=col+(80,), outline=col+(255,))
    for x, y in dots: d.ellipse((x-5,y-5,x+5,y+5), fill=(255,210,90,255))
    g.save(f"{E}/guides/{name}.png")
    p = shell().crop((0,0,W,H)); p.alpha_composite(g); p.resize((W*3, H*3), 0).save(f"{E}/guides/preview/{name}.png")
rc = lambda c: (*cell(*c), T, T)
blocked = [(x, y) for y in range(79, 86) for x in range(10, 23) if (x, y) not in walk and (x, y) != (22, 82)]
guide("01_room_geometry", [((32,96,352,160), (200,200,200)), ((0,0,416,96), (120,170,255)), ((0,96,32,160), (120,170,255)), ((384,96,32,160), (120,170,255)), ((0,256,416,32), (120,170,255))])
guide("02_walkable_8_bunks", [(rc(c), (60,200,90)) for c in walk])
guide("03_collision_current_9", [(rc(c), (230,70,70)) for c in blocked + [CENTRE]])
guide("03_collision_proposed_8", [(rc(c), (230,70,70)) for c in blocked] + [(rc(CENTRE), (255,210,0))])
guide("04_doors_transitions", [(rc((22,82)), (255,200,0)), ((384,120,32,72), (255,120,60))])
guide("05_interaction_points", [(rc((15,79)), (255,90,200)), (rc((15,80)), (255,170,230)), (rc(CENTRE), (255,210,0)), (rc((13,83)), (90,220,255)), (rc((22,82)), (255,200,0))])
guide("06_furniture_footprints", [(rc(c), (180,130,255)) for c in BUNKS] + [(tuple(i["envelope_px"]), (200,160,60)) for i in items if i["sorting"] == "floor"])
colours = {"wall": (90,200,255), "floor": (200,160,60), "ysort": (180,130,255), "attached": (120,230,150), "foreground": (255,120,60)}
guide("07_max_envelopes", [((i["envelope_px"][0], i["envelope_px"][1], i["envelope_px"][2], i["envelope_px"][3]), colours[i["sorting"]]) for i in items])
guide("08_foreground_occlusion", [((24,96,8,160), (255,120,60)), ((384,96,8,160), (255,120,60)), ((0,256,416,32), (255,120,60)), ((384,120,32,72), (255,120,60))])
guide("09_permanent_architecture", [((0,0,416,96), (120,170,255)), ((224,64,32,32), (255,255,255)), (rc((22,82)), (255,200,0)), ((152,24,48,72), (200,120,90))])
guide("10_light_sources", [], [tuple((i["anchor_px"][0], i["envelope_px"][1] + i["envelope_px"][3]//2)) for i in items if i["kind"] in ("lantern", "hearth", "window")])
print(len(items), "items; wall overlaps:", len(bad), "; walkable cells", len(walk))

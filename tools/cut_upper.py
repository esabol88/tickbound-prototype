"""Cut the upper rooms' full-room overlay layers (art/upper, art 9) down to what is painted on them.

Most layers are a 2048 x 821 canvas holding a light pool, a beam or a window's glass in one corner. In graphics
memory each costs 6.7 MB however little is painted. This writes each one cropped to its painted area, with a
pixel of margin, into art/upper/cut/ (same relative path), and art/upper/cut/cut.lua with where each goes.
The map's unroll strips (8640 wide) are cut into their six frames, each cropped. src/quarters.lua reads cut.lua.

    py -3.13 -P tools/cut_upper.py
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "upper")
OUT = os.path.join(ROOT, "cut")

LAYERS = []
for room in ("Quarters", "War-Room"):
    base = os.path.join("Rooms", room)
    for sub in sorted(os.listdir(os.path.join(ROOT, base))):
        p = os.path.join(base, sub)
        if os.path.isdir(os.path.join(ROOT, p)) and (sub == "Light" or sub.startswith("window")):
            for f in sorted(os.listdir(os.path.join(ROOT, p))):
                if f.endswith(".png"):
                    LAYERS.append(os.path.join(p, f))
    for f in ("pines_dark.png", "pines_snowlit.png"):
        if os.path.exists(os.path.join(ROOT, base, f)):
            LAYERS.append(os.path.join(base, f))
LAYERS += [os.path.join("Map", "war_room_frame.png"), os.path.join("Map", "quarters_frame.png")]
STRIPS = ["unroll_edges", "roll_up_edges"]


def cut(im):
    box = im.getchannel("A").getbbox()
    if not box:
        return None, (0, 0)
    x1, y1, x2, y2 = box
    x1, y1 = max(0, x1 - 1), max(0, y1 - 1)
    x2, y2 = min(im.width, x2 + 1), min(im.height, y2 + 1)
    return im.crop((x1, y1, x2, y2)), (x1, y1)


def save(im, rel):
    dst = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    im.save(dst, optimize=True)


entries, before, after = [], 0, 0
for rel in LAYERS:
    im = Image.open(os.path.join(ROOT, rel)).convert("RGBA")
    before += im.width * im.height * 4
    c, (x, y) = cut(im)
    if c is None:
        continue
    after += c.width * c.height * 4
    save(c, rel)
    entries.append((rel.replace(os.sep, "/"), x, y))
for name in STRIPS:
    im = Image.open(os.path.join(ROOT, "Map", name + ".png")).convert("RGBA")
    before += im.width * im.height * 4
    for f in range(6):
        c, (x, y) = cut(im.crop((f * 1440, 0, f * 1440 + 1440, 936)))
        if c is None:
            continue
        after += c.width * c.height * 4
        rel = "Map/%s_%d.png" % (name, f)
        save(c, rel)
        entries.append((rel, x, y))

with open(os.path.join(OUT, "cut.lua"), "w", encoding="utf8", newline="\n") as fh:
    fh.write("-- Written by tools/cut_upper.py: each cut layer's top left in its original canvas. Do not edit.\n")
    fh.write("return {\n")
    for rel, x, y in entries:
        fh.write('  ["%s"] = { %d, %d },\n' % (rel, x, y))
    fh.write("}\n")
print("%d layers: %.0f MB of pixels before, %.0f MB after" % (len(entries), before / 1048576, after / 1048576))

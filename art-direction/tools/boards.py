#!/usr/bin/env python3
"""Review boards for Sprint 2. Usage (from the repository root): python3 art-direction/tools/boards.py WORKDIR
WORKDIR holds capture.py output. Writes art-direction/sprint2/boards/. Mock-ups are labelled as such."""
import csv, json, os, sys, textwrap
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from characters import CHARACTERS, ROSTER_HEROES

Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art-direction")
OUT = os.path.join(ART, "sprint2", "boards")
F = lambda n, b=False: ImageFont.truetype(os.path.join(ROOT, "art/fonts/LiberationSans-%s.ttf" % ("Bold" if b else "Regular")), n)
BG, FG, DIM, HEAD, PICK, WARN = (26, 26, 32), (232, 232, 236), (165, 165, 178), (255, 214, 130), (120, 230, 150), (255, 150, 120)
IDS = {r["path"]: r["id"] for r in csv.DictReader(open(os.path.join(ART, "inventory", "assets.csv")))}
NOTES = json.load(open(os.path.join(ART, "sprint2", "notes.json"), encoding="utf-8"))

def load(path, crop=None):
    im = Image.open(os.path.join(ROOT, path)).convert("RGBA")
    if crop:
        im = im.crop(crop)
    if "/atlas_src/" in path or "/keep5/people/" in path and path.endswith("sheet.png") or "/keep7/people/" in path and path.endswith("sheet.png") or "/siege6/" in path:
        im.putdata([(0, 0, 0, 0) if g > 200 and r < 80 and b < 80 else (r, g, b, a) for r, g, b, a in im.getdata()])
    return im

def fit(im, w, h):
    k = min(w / im.width, h / im.height)
    if im.width <= 64:
        k = max(1, int(k))
        return im.resize((im.width * k, im.height * k), Image.NEAREST)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)

def wrap(d, x, y, text, font, width, fill, lead=4):
    for para in text.split("\n"):
        line = ""
        for word in para.split(" "):
            t = (line + " " + word).strip()
            if d.textlength(t, font=font) > width and line:
                d.text((x, y), line, font=font, fill=fill); y += font.size + lead; line = word
            else:
                line = t
        d.text((x, y), line, font=font, fill=fill); y += font.size + lead
    return y

def tiles(S, d, x0, y0, items, tw, th, cols, marks=()):
    """items: (PIL image, id line, detail line, mark) ; returns the y below the grid."""
    for i, (im, a, b, mark) in enumerate(items):
        x, y = x0 + (i % cols) * (tw + 10), y0 + (i // cols) * (th + 62)
        d.rectangle([x, y, x + tw, y + th], fill=(78, 78, 90), outline=PICK if mark else (60, 60, 70), width=5 if mark else 1)
        t = fit(im, tw - 14, th - 14)
        S.paste(t, (x + (tw - t.width) // 2, y + (th - t.height) // 2), t)
        d.text((x, y + th + 4), a, font=F(14, True), fill=PICK if mark else FG)
        wrap(d, x, y + th + 22, b, F(12), tw, DIM, 2)
    return y0 + ((len(items) + cols - 1) // cols) * (th + 62)

GROUPS = [("painted", "PAINTED PORTRAITS"), ("pixel", "PIXEL-ART PORTRAITS"), ("face16", "16 px FACES"), ("sprite", "WORLD SPRITES (first standing frame)")]

def character_board(key, name, ident, reps):
    note = NOTES["characters"].get(key, {})
    cands = note.get("candidates", {})
    W = 1500
    S = Image.new("RGB", (W, 2400), BG); d = ImageDraw.Draw(S)
    d.text((16, 12), name, font=F(30, True), fill=HEAD)
    d.text((16, 50), ident + "   |   green frame = proposed canonical (not approved)", font=F(14), fill=DIM)
    y = 80
    for cls, title in GROUPS:
        items = []
        for c, (path, crop), used in reps:
            if c != cls:
                continue
            rid = IDS.get(path, "?")
            mark = cands.get(cls) == path
            items.append((load(path, crop), rid + ("  PROPOSED" if mark else ""), used + "\n" + path.replace("art/", ""), mark))
        if not items:
            d.text((16, y), title + ": none", font=F(15, True), fill=WARN); y += 26
            continue
        d.text((16, y), title, font=F(15, True), fill=HEAD); y += 22
        tw, th, cols = (240, 240, 6) if cls in ("painted", "pixel") else (170, 170, 8)
        y = tiles(S, d, 16, y, items, tw, th, cols) + 6
    d.line([16, y, W - 16, y], fill=(80, 80, 90)); y += 10
    d.text((16, y), "CONFLICTS", font=F(16, True), fill=WARN); y += 24
    for c in note.get("conflicts", []) or ["none seen"]:
        y = wrap(d, 16, y, "- " + c, F(15), W - 40, FG)
    S.crop((0, 0, W, y + 16)).save(os.path.join(OUT, "characters", key + ".jpg"), quality=88)

def roster_board():
    names = {}
    import re
    for m in re.finditer(r'id = "(\d+)", name = "([^"]+)"', open(os.path.join(ROOT, "data/roster.lua")).read()):
        names[m.group(1)] = m.group(2)
    heroes = {m.group(2): m.group(1) for m in re.finditer(r'"x_\d+", "([^"]+)".*?roster\("(\d+)"\)', open(os.path.join(ROOT, "data/bells_recruits.lua")).read(), re.S)}
    also = NOTES["shared_figures"]
    for page in range(2):
        ids = ROSTER_HEROES[page * 13:(page + 1) * 13]
        S = Image.new("RGB", (1500, 70 + 232 * 7), BG); d = ImageDraw.Draw(S)
        d.text((16, 12), "Siege Mode roster heroes %d/2: painted portrait and world sprite" % (page + 1), font=F(24, True), fill=HEAD)
        for i, n in enumerate(ids):
            x, y = 16 + (i % 2) * 740, 60 + (i // 2) * 232
            for k, (p, crop) in enumerate(((f"art/roster/portraits/{n}.png", None), (f"art/roster/{n}.png", (0, 0, 32, 32)))):
                t = fit(load(p, crop), 190, 190)
                d.rectangle([x + k * 200, y, x + k * 200 + 190, y + 190], fill=(78, 78, 90))
                S.paste(t, (x + k * 200 + (190 - t.width) // 2, y + (190 - t.height) // 2), t)
                d.text((x + k * 200, y + 194), IDS[p], font=F(13, True), fill=FG)
            d.text((x + 410, y + 8), heroes.get(n, "?"), font=F(19, True), fill=HEAD)
            d.text((x + 410, y + 34), "figure %s, roster name '%s'" % (n, names.get(n, "?")), font=F(12), fill=DIM)
            if n in also:
                wrap(d, x + 410, y + 58, "SAME FACE ALSO: " + also[n], F(14, True), 310, WARN)
        S.save(os.path.join(OUT, "characters", "roster-%d.jpg" % (page + 1)), quality=88)

def main():
    os.makedirs(os.path.join(OUT, "characters"), exist_ok=True)
    for c in CHARACTERS:
        character_board(*c)
    roster_board()
    print(len(CHARACTERS), "character boards")

if __name__ == "__main__":
    main()

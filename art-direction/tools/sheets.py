#!/usr/bin/env python3
"""Numbered contact sheets for every asset category, and the screenshot set.
Usage (from the repository root, after inventory.py): python3 art-direction/tools/sheets.py WORKDIR"""
import collections, csv, glob, json, os, shutil, sys
from PIL import Image, ImageDraw, ImageFont

Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ART = os.path.join(ROOT, "art-direction")
COLS, ROWS, TW, TH, LABEL = 6, 7, 236, 200, 40
FONT = ImageFont.truetype(os.path.join(ROOT, "art/fonts/LiberationSans-Regular.ttf"), 12)
BIG = ImageFont.truetype(os.path.join(ROOT, "art/fonts/LiberationSans-Bold.ttf"), 18)

def checker(w, h, s=8):
    im = Image.new("RGB", (w, h), (92, 92, 92))
    d = ImageDraw.Draw(im)
    for y in range(0, h, s):
        for x in range((y // s) % 2 * s, w, 2 * s):
            d.rectangle([x, y, x + s - 1, y + s - 1], fill=(122, 122, 122))
    return im

def thumb(path):
    im = Image.open(path).convert("RGBA")
    k = min((TW - 8) / im.width, (TH - 8) / im.height)
    if k >= 1:  # small art: whole-number enlargement, hard edges
        k = max(1, int(min(k, 8)))
        return im.resize((im.width * k, im.height * k), Image.NEAREST), "x%d" % k
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS), "%.2fx" % k

def sheet(title, items, out):
    rows = (len(items) + COLS - 1) // COLS
    S = Image.new("RGB", (COLS * TW, 34 + rows * (TH + LABEL)), (24, 24, 28))
    d = ImageDraw.Draw(S)
    d.text((8, 7), title, font=BIG, fill=(255, 220, 140))
    for i, (path, line1, line2, mark) in enumerate(items):
        x, y = (i % COLS) * TW, 34 + (i // COLS) * (TH + LABEL)
        S.paste(checker(TW - 4, TH - 4), (x + 2, y + 2))
        t, z = thumb(path)
        S.paste(t, (x + (TW - t.width) // 2, y + (TH - t.height) // 2), t)
        d.text((x + 4, y + TH - 1), (line1 + "  " + z)[:42], font=FONT, fill=mark)
        d.text((x + 4, y + TH + 13), line2[-40:], font=FONT, fill=(190, 190, 200))
    S.save(out, quality=80, optimize=True)

def dhash(im):
    g = list(im.convert("L").resize((33, 18), Image.BILINEAR).getdata())
    return sum(1 << i for i, (r, c) in enumerate((r, c) for r in range(18) for c in range(32)) if g[r * 33 + c] > g[r * 33 + c + 1] + 2)

def main():
    work = os.path.abspath(sys.argv[1])
    assets = json.load(open(os.path.join(ART, "inventory", "assets.json")))["assets"]
    out = os.path.join(ART, "contact-sheets")
    shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
    dups = collections.defaultdict(list)
    for a in assets:
        if "duplicate_group" in a:
            dups[a["duplicate_group"]].append(a["id"])
    cats = collections.defaultdict(list)
    seen = set()
    for a in assets:
        g = a.get("duplicate_group")
        if g in seen or "width" not in a:
            continue
        if g:
            seen.add(g)
        cats[a["category"]].append(a)
    index = []
    per = COLS * ROWS
    for cat in sorted(cats):
        items = cats[cat]
        pages = (len(items) + per - 1) // per
        for n in range(pages):
            name = "%s-%03d.jpg" % (cat, n + 1)
            cells = []
            for a in items[n * per:(n + 1) * per]:
                mark = (255, 255, 255) if a["drawn_at_runtime"] else (255, 150, 120)
                extra = " +%ddup" % (len(dups[a["duplicate_group"]]) - 1) if a.get("duplicate_group") else ""
                flag = " !" if a["flags"] else ""
                cells.append((os.path.join(ROOT, a["path"]), "%s %dx%d%s%s" % (a["id"], a["width"], a["height"], extra, flag), a["path"], mark))
                for i in dups.get(a.get("duplicate_group"), [a["id"]]):
                    index.append([i, name, cat])
            sheet("%s  %d/%d   (white id: drawn in a capture run; salmon: not seen; !: see flags)" % (cat, n + 1, pages), cells, os.path.join(out, name))
        print(cat, len(items), pages, flush=True)
    # art built in code
    gen, uniq = sorted(glob.glob(os.path.join(work, "generated", "*", "*.png"))), {}
    for p in gen:
        im = Image.open(p).convert("RGBA")
        uniq.setdefault((im.size, im.tobytes()), p)
    g = sorted(uniq.values(), key=lambda p: os.path.basename(p)[8:])
    for n in range((len(g) + per - 1) // per):
        cells = [(p, "G%03d %s" % (n * per + i + 1, p.rsplit("_", 1)[1][:-4]), os.path.basename(p)[8:].rsplit("_", 1)[0], (255, 255, 255)) for i, p in enumerate(g[n * per:(n + 1) * per])]
        sheet("generated in code (no image file)  %d" % (n + 1), cells, os.path.join(out, "generated-in-code-%03d.jpg" % (n + 1)))
    with open(os.path.join(out, "index.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(["asset_id", "sheet", "category"]); w.writerows(sorted(index))

    # ---- screenshots: one of each look, per run
    shots = os.path.join(ART, "screenshots")
    full = os.path.join(work, "shots-unique")
    for d in (shots, full):
        shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    meta = {}
    for f in glob.glob(os.path.join(work, "trace", "*.json")):
        for s in json.load(open(f)).get("shots") or []:
            meta[(os.path.basename(f)[:-5], os.path.basename(s["name"]))] = s.get("assets") or []
    ids = {a["path"]: a["id"] for a in assets}
    rows = []
    for run in sorted(os.listdir(os.path.join(work, "shots"))):
        kept = []
        for p in sorted(glob.glob(os.path.join(work, "shots", run, "*.png")), key=lambda p: os.path.getmtime(p)):
            name = os.path.basename(p)
            if name.endswith("_view.png"):
                continue  # the painted fortress's off-screen canvas, not what the player sees
            im = Image.open(p).convert("RGB")
            h = dhash(im)
            limit = 0 if run.startswith(("front", "size_", "screens_tour", "siege_", "quarters")) else {"prologue_route": 60, "keep_survey": 26, "painted": 16, "board_play": 30}.get(run, 14)
            if run == "siege_fall": limit = 14
            if any(bin(h ^ k).count("1") <= limit for k in kept):
                continue
            kept.append(h)
            os.makedirs(os.path.join(shots, run), exist_ok=True); os.makedirs(os.path.join(full, run), exist_ok=True)
            im.save(os.path.join(shots, run, name[:-4] + ".jpg"), quality=82, optimize=True)
            shutil.copy(p, os.path.join(full, run, name))
            used = meta.get((run, name), [])
            rows.append([run, name[:-4] + ".jpg", im.width, im.height, " ".join(sorted(ids[u] for u in used if u in ids))])
        files = sorted(glob.glob(os.path.join(shots, run, "*.jpg")))
        for n in range((len(files) + 15) // 16):
            S = Image.new("RGB", (1600, 34 + 4 * 244), (24, 24, 28)); d = ImageDraw.Draw(S)
            d.text((8, 7), "screens: %s %d" % (run, n + 1), font=BIG, fill=(255, 220, 140))
            for i, p in enumerate(files[n * 16:(n + 1) * 16]):
                t = Image.open(p); t.thumbnail((396, 224)); x, y = (i % 4) * 400 + 2, 34 + (i // 4) * 244
                S.paste(t, (x, y)); d.text((x + 2, y + 227), os.path.basename(p), font=FONT, fill=(230, 230, 230))
            S.save(os.path.join(out, "screens-%s-%02d.jpg" % (run, n + 1)), quality=86)
        print(run, len(files), flush=True)
    with open(os.path.join(shots, "index.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(["capture_run", "file", "width", "height", "asset_ids_drawn"]); w.writerows(rows)

if __name__ == "__main__":
    main()

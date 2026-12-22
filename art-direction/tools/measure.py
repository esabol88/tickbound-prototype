#!/usr/bin/env python3
"""Measure the captain and candidate reference sprites. Usage (repository root): python3 art-direction/tools/measure.py
Writes art-direction/sprint2/measurements/. Everything is read from pixels except `landmarks`, which were
marked by eye on enlarged grids (see boards/landmarks.png) and are accurate to about 1 px."""
import collections, csv, json, os
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "art-direction", "sprint2", "measurements")
IDS = {r["path"]: r["id"] for r in csv.DictReader(open(os.path.join(ROOT, "art-direction", "inventory", "assets.csv")))}
P = "art/people32/"
# (key, path, column, row of the front standing frame, group)
SPRITES = [("captain (painted fortress)", "art/upper/Actor/captain32.png", 0, 0, "captain"),
           ("captain (tile world)", "art/hero/captain32.png", 0, 0, "captain")]
SPRITES += [(n, P + n + ".png", 0, 0, "people32") for n in ("garmund", "osric", "freawyn", "cuthred", "old_ealhstan", "eadwig", "old_hunlaf", "hildeburh")]
SPRITES += [(n, "art/keep5/people/%s/sheet.png" % n, 0, 0, "keep5") for n in ("garm", "osric", "cuth", "old", "archer", "axe", "wenna", "hal", "hanna", "asta", "bram", "hild", "rusk", "pell")]
SPRITES += [(n, "art/keep7/people/%s/sheet.png" % n, 0, 0, "keep7") for n in ("aesc", "cuthwulf", "dunnmaw", "hrothmund", "sorhwine", "ulfkell", "wyrdwyn")]
SPRITES += [("roster " + n, "art/roster/%s.png" % n, 0, 0, "roster") for n in ("05", "16", "32", "48", "62")]
SPRITES += [(n, "art/crowd/%s.png" % n, 0, 8, "crowd") for n in ("Man-Crofter", "Spear-Watch", "Woman-Weaver", "Clan-Sword-Guard")]
SPRITES += [("thralls", "art/siege6/units/thralls/crowd.png", 0, 0, "siege6 host"),
            ("captain16", "art/hero/captain16.png", 0, 0, "16 px")]
# top of head (hair or hat), chin row; None where a beard or helm hides the chin
LANDMARKS = {"captain (painted fortress)": (3, 15), "captain (tile world)": (3, 15), "osric": (2, 14), "freawyn": (2, 14), "roster 16": (2, 14)}

def rgba(path):
    a = np.array(Image.open(os.path.join(ROOT, path)).convert("RGBA"))
    key = (a[..., 1] > 200) & (a[..., 0] < 80) & (a[..., 2] < 80) & (a[..., 3] > 0)  # green screen
    if key.mean() > 0.2:
        a[key] = 0
    return a

def bounds(f):
    ys, xs = np.nonzero(f[..., 3] > 127)
    return None if not len(xs) else (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))

def outline(f):
    s = f[..., 3] > 127
    p = np.pad(s, 1)
    inner = p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    edge = s & ~inner
    c = [tuple(int(v) for v in px[:3]) for px in f[edge]]
    dark = sum(max(x) < 48 for x in c) / len(c)
    top = collections.Counter(c).most_common(1)[0][0]
    return round(dark, 2), "#%02x%02x%02x" % top

def main():
    os.makedirs(OUT, exist_ok=True)
    rows = []
    for key, path, col, row, group in SPRITES:
        a = rgba(path)
        size = 16 if group == "16 px" else 32
        f = a[row * size:(row + 1) * size, col * size:(col + 1) * size]
        x0, y0, x1, y1 = bounds(f)
        dark, common = outline(f)
        cols = collections.Counter(tuple(int(v) for v in px[:3]) for px in f[f[..., 3] > 127])
        sheet = a[a[..., 3] > 127][:, :3]
        r = dict(key=key, group=group, asset_id=IDS.get(path), path=path, cell=size, visible_w=x1 - x0 + 1, visible_h=y1 - y0 + 1,
                 top_row=y0, baseline_row=y1, outline_dark_share=dark, outline_main_colour=common,
                 frame_colours=len(cols), sheet_colours=len(np.unique(sheet, axis=0)),
                 main_colours=["#%02x%02x%02x" % c for c, _ in cols.most_common(8)])
        if key in LANDMARKS:
            t, c = LANDMARKS[key]
            r["landmarks"] = dict(method="marked by eye", head_top=t, chin=c, head_px=c - t + 1,
                                  head_share_of_height=round((c - t + 1) / (y1 - t + 1), 2), heads_tall=round((y1 - t + 1) / (c - t + 1), 1))
        rows.append(r)
    frames = []
    for path in ("art/upper/Actor/captain32.png", "art/hero/captain32.png", "art/people32/garmund.png", "art/keep5/people/garm/sheet.png",
                 "art/keep5/people/osric/walk.png", "art/keep5/people/osric/jog.png"):
        a = rgba(path)
        for r in range(a.shape[0] // 32):
            for c in range(a.shape[1] // 32):
                b = bounds(a[r * 32:r * 32 + 32, c * 32:c * 32 + 32])
                if b:
                    frames.append([IDS.get(path), path, r, c, b[2] - b[0] + 1, b[3] - b[1] + 1, b[1], b[3], round((b[0] + b[2]) / 2, 1)])
    json.dump(rows, open(os.path.join(OUT, "sprites.json"), "w"), indent=1)
    with open(os.path.join(OUT, "sprites.csv"), "w", newline="") as fh:
        w = csv.writer(fh)
        keys = [k for k in rows[0] if k not in ("main_colours", "landmarks")]
        w.writerow(keys + ["heads_tall"])
        for r in rows:
            w.writerow([r[k] for k in keys] + [r.get("landmarks", {}).get("heads_tall", "")])
    with open(os.path.join(OUT, "animation_frames.csv"), "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["asset_id", "path", "row", "column", "visible_w", "visible_h", "top_row", "baseline_row", "center_x"])
        w.writerows(frames)
    g = collections.defaultdict(list)
    for r in rows:
        g[r["group"]].append(r)
    for k, v in g.items():
        rng = lambda n: "%s-%s" % (min(x[n] for x in v), max(x[n] for x in v))
        print(k, len(v), "h", rng("visible_h"), "w", rng("visible_w"), "base", rng("baseline_row"), "dark", rng("outline_dark_share"), "cols", rng("frame_colours"),
              collections.Counter(x["outline_main_colour"] for x in v).most_common(2))
    for p in sorted({f[1] for f in frames}):
        v = [f for f in frames if f[1] == p]
        print(p, len(v), "frames; h", min(f[5] for f in v), max(f[5] for f in v), "baseline", sorted(collections.Counter(f[7] for f in v).items()))

if __name__ == "__main__":
    main()

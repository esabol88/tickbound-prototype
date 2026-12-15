"""Bring Erik's crowd (SCYLD-Crowd.zip) into the game: 32 people who walk and run, for the prologue, the fortress
and the war board.

    py -3.13 tools/importcrowd.py <path to the unzipped SCYLD-Crowd folder>

Each Transparent/<Group>/<Id>.png is 128 x 256, 32 px cells, drawn for the game already (centred on x = 16, the
floor at y = 31). Rows 0-3 walk front, right, back, left; rows 4-7 run, the same; four frames a row, a loop. The
sheets have no frame of anyone standing still, and every walk frame is mid-step (Erik, 2026-12-15), so a ninth row
is added, standing: front, right, back, left. Facing out or away, the second walk frame with one leg mirrored
onto the other side below the hips (stand_square): a square stance. Side on, the passing frame with any foot off
the floor taken away (stand_side). Written to art/crowd/<Id>.png, 128 x 288 (src/render.lua heroTile, layout =
"crowd"). Groups: Villagers (folk, children among them), Keep (the fortress's soldiers, in blue), Host (the
clans, in red and furs). Writes data/crowd.lua from Roster.csv.
"""
import csv
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..")


def stand_square(frame, hip_from_bottom=8):
    """Facing out or away: below the hips, the leg with more of itself on the floor mirrored onto the other side
    of the body's middle, so they stand square."""
    a = np.array(frame)
    al = a[:, :, 3] > 0
    ys = np.nonzero(al.any(1))[0]
    bot = ys.max()
    hip = bot - hip_from_bottom + 1
    xs = np.nonzero(al[hip - 3:hip].any(0))[0]
    cx = (xs.min() + xs.max()) / 2
    left = al[bot - 2:bot + 1, :int(cx)].sum() >= al[bot - 2:bot + 1, int(np.ceil(cx)):].sum()
    out = a.copy()
    for y in range(hip, bot + 1):
        row, new = a[y].copy(), np.zeros_like(a[y])
        for x in range(32):
            src = x if ((x <= cx) == left) else int(round(2 * cx - x))
            if 0 <= src < 32:
                new[x] = row[src]
        out[y] = new
    return Image.fromarray(out, "RGBA")


def stand_side(frame, rows=7):
    """Side on: in the last few rows, only what reaches the floor (or the leg above) stays; a lifted foot goes."""
    a = np.array(frame)
    al = a[:, :, 3] > 0
    bot = np.nonzero(al.any(1))[0].max()
    y0 = bot - rows + 1
    m = al[y0:bot + 1]
    H = m.shape[0]
    seen, keep = np.zeros_like(m), np.zeros_like(m)
    for sy, sx in zip(*np.nonzero(m)):
        if seen[sy, sx]:
            continue
        stack, comp = [(sy, sx)], []
        seen[sy, sx] = True
        while stack:
            y, x = stack.pop()
            comp.append((y, x))
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < H and 0 <= nx < 32 and m[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        if any(y in (0, H - 1) for y, _ in comp):
            for y, x in comp:
                keep[y, x] = True
    region = a[y0:bot + 1]
    region[~keep] = 0
    return Image.fromarray(a, "RGBA")


def with_standing(sheet):
    """The sheet with a ninth row: standing, front, right, back, left."""
    cell = lambda c, r: sheet.crop((c * 32, r * 32, c * 32 + 32, r * 32 + 32))
    out = Image.new("RGBA", (128, 288), (0, 0, 0, 0))
    out.alpha_composite(sheet, (0, 0))
    for col, f in enumerate((stand_square(cell(1, 0)), stand_side(cell(3, 1)), stand_square(cell(1, 2)),
                             stand_side(cell(3, 3)))):
        out.alpha_composite(f, (col * 32, 256))
    return out


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main(src):
    out = os.path.join(REPO, "art", "crowd")
    os.makedirs(out, exist_ok=True)
    rows = list(csv.DictReader(open(os.path.join(src, "Roster.csv"), encoding="utf-8-sig")))
    lines = ["-- Erik's crowd (tools/importcrowd.py writes this file from SCYLD-Crowd.zip): 32 people who walk and run.",
             "-- Each art/crowd/<id>.png: rows walk front, right, back, left, then run the same, 4 frames; then a row",
             '-- standing, one a facing (layout "crowd", src/render.lua heroTile). group: Villagers, Keep or Host.',
             "return {"]
    for r in rows:
        sheet = os.path.join(src, "Transparent", r["group"], r["id"] + ".png")
        with_standing(Image.open(sheet).convert("RGBA")).save(os.path.join(out, r["id"] + ".png"))
        child = r["id"].split("-")[0] in ("Boy", "Girl")
        lines.append("  { id = %s, group = %s, sprite = %s,%s\n    note = %s }," % (
            lua_str(r["id"]), lua_str(r["group"]), lua_str("art/crowd/%s.png" % r["id"]),
            " child = true," if child else "", lua_str(r["description"])))
    lines.append("}")
    with open(os.path.join(REPO, "data", "crowd.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("wrote %d sheets to art/crowd (each with a row standing) and data/crowd.lua" % len(rows))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1])

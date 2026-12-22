"""Per-file checks: decoding, dimensions, cells, frame count, alpha, empty poses, clipping, locked palettes,
and the review measurements for sprite sheets."""
import re
import numpy as np
from core import TOOL_VERSION, any_match, canon, finding, load_rgba, match, sha_bytes, sha_file

def slivers(solid_cell):
    """Small detached pieces lying on the cell border: the usual mark of a neighbour bleeding in."""
    todo = set(zip(*[v.tolist() for v in np.nonzero(solid_cell)]))
    parts = []
    while todo:
        stack, part = [todo.pop()], []
        while stack:
            y, x = stack.pop()
            part.append((y, x))
            for n in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1), (y + 1, x + 1), (y - 1, x - 1), (y + 1, x - 1), (y - 1, x + 1)):
                if n in todo:
                    todo.remove(n)
                    stack.append(n)
        parts.append(part)
    if len(parts) < 2:
        return 0
    big = max(map(len, parts))
    h, w = solid_cell.shape
    return sum(1 for p in parts if len(p) < big * 0.15 and any(x in (0, w - 1) or y == 0 for y, x in p))

def measure(path, layout, thresholds, palette=None, key_green=False):
    """Everything that depends only on the file and its layout."""
    try:
        a = load_rgba(path)
    except Exception as e:  # a file the game could not decode either
        return {"decode_error": type(e).__name__}
    h, w = a.shape[:2]
    if key_green:  # the game's own load-time predicate
        a[(a[..., 1] > 229) & (a[..., 0] < 39) & (a[..., 2] < 39)] = 0
    al = a[..., 3]
    m = {"w": w, "h": h, "semi_pixels": int(((al > 0) & (al < 255)).sum())}
    if palette:
        vis = a[al > 0][:, :3]
        allowed = {tuple(c) for c in palette}
        off = [c for c in map(tuple, np.unique(vis, axis=0).tolist()) if c not in allowed]
        m["off_palette"] = len(off)
    if not layout:
        return m
    cw, ch = layout["cell"]
    if cw <= 0 or ch <= 0:
        return m
    cols, rows = w // cw, h // ch
    m.update(cols=cols, rows=rows, remainder=[w % cw, h % ch])
    frames = {}
    for r in range(rows):
        for c in range(cols):
            f = al[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw]
            ys, xs = np.nonzero(f > 127)
            if len(xs):
                frames["%d,%d" % (c, r)] = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
            elif (f > 0).any():
                frames["%d,%d" % (c, r)] = [0, 0, 0, 0]
    m["frames"] = frames
    solid = al > 127
    if "pose" in layout and cw <= 64 and ch <= 64:
        m["slivers"] = [[c, r, n] for r in range(rows) for c in range(cols)
                        for n in [slivers(solid[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw])] if n]
    if "pose" in layout and cw <= 64 and ch <= 64:
        cell = lambda c, r: a[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw]
        walk_rows = layout.get("walk_rows", list(range(rows)))
        walk_cols = [c for c in layout.get("walk_cols", []) if c < cols]
        stand_cols = layout.get("stand_cols", [])
        repeats, jitter, drift = [], [], []
        stand_colours = set()
        for r in range(rows):
            for c in stand_cols:
                if c < cols:
                    f = cell(c, r)
                    stand_colours |= set(map(tuple, f[f[..., 3] > 127][:, :3].tolist()))
        ref = np.array(sorted(stand_colours), dtype=np.int32) if stand_colours else None
        for r in [x for x in walk_rows if x < rows]:
            seq = [(c, cell(c, r)) for c in walk_cols if "%d,%d" % (c, r) in frames]
            for i, (c, f) in enumerate(seq):
                d, g = seq[(i + 1) % len(seq)]
                if len(seq) > 1 and c != d and np.array_equal(f, g):
                    repeats.append([r, c, d])
                if ref is not None:
                    px = f[f[..., 3] > 127][:, :3].astype(np.int32)
                    if len(px):
                        u, counts = np.unique(px, axis=0, return_counts=True)
                        dist = np.sqrt(((u[:, None, :] - ref[None, :, :]) ** 2).sum(-1)).min(1)
                        share = float(counts[dist > thresholds["palette_distance"]].sum()) / len(px)
                        if share > thresholds["palette_new_share"]:
                            drift.append([r, c, round(share, 2)])
            xs = [(frames["%d,%d" % (c, r)][0] + frames["%d,%d" % (c, r)][2]) / 2 for c, _ in seq]
            if xs and max(xs) - min(xs) > thresholds["jitter_px"]:
                jitter.append([r, round(max(xs) - min(xs), 1)])
        s = a[..., 3] > 127
        lum = (a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722)
        m.update(repeats=repeats, jitter=jitter, palette_drift=drift,
                 body_luminance=round(float(np.median(lum[s])), 1) if s.any() else None)
    return m

def check_file(prj, rel, cache):
    p = prj.abs(rel)
    layout, source = prj.layout(rel)
    key_green = any_match(rel, prj.profile.get("chroma_key", {}).get("globs", []))
    th = prj.profile["thresholds"]
    pal = next((x["colors"] for x in prj.profile.get("locked_palettes", []) if match(rel, x["glob"])), None)
    key = sha_bytes(canon([TOOL_VERSION, sha_file(p), layout, th, pal, key_green]).encode())
    m = cache.get(key, lambda: measure(p, layout, th, pal, key_green))
    return m, layout, source

def rules(prj, rel, m, layout, source):
    out = []
    aid = prj.asset_id(rel)
    F = lambda rule, sev, detail, ev, src="measured": out.append(finding(rule, sev, rel, detail, ev, src, aid))
    if "decode_error" in m:
        F("decode", "hard", "file does not decode", {"error": m["decode_error"]})
        return out
    ex = prj.profile["exemptions"]
    stem = rel.rsplit("/", 1)[-1].rsplit(".", 1)[0].lower()
    words = set(re.split(r"[^a-z]+", stem))  # whole words only: "blankets" is not "blank"
    if words & {"placeholder", "blank", "todo", "tbd"}:
        F("placeholder-name", "review", "file name says it is a placeholder", {"name": stem}, "inferred")
    is_font = any_match(rel, ex["bitmap_fonts"])
    for rule in prj.profile["allowed_alpha"]:
        if rule["rule"] == "binary" and any_match(rel, rule["globs"]) and m["semi_pixels"]:
            F("alpha", "hard", "%d semi-transparent pixels in a %s" % (m["semi_pixels"], rule["class"]), {"semi_pixels": m["semi_pixels"]})
    if m.get("off_palette"):
        F("locked-palette", "hard", "%d colours outside the supplied palette" % m["off_palette"], {"colours": m["off_palette"]})
    if not layout or is_font:
        return out
    cell = layout["cell"]
    character = "pose" in layout
    declared = source.startswith("declared")  # a cell inferred from a trace is evidence, not a contract
    if declared and m.get("remainder", [0, 0]) != [0, 0]:
        F("dimensions", "hard", "%dx%d is not divisible by the declared cell %dx%d" % (m["w"], m["h"], cell[0], cell[1]),
          {"size": [m["w"], m["h"]], "cell": cell}, source)
    have = m.get("cols", 0) * m.get("rows", 0)
    if "grid" in layout and [m.get("cols"), m.get("rows")] != layout["grid"]:
        F("frame-count", "hard", "grid %sx%s, declared %sx%s" % (m.get("cols"), m.get("rows"), *layout["grid"]),
          {"grid": [m.get("cols"), m.get("rows")], "declared": layout["grid"]}, source)
    elif declared and layout.get("frames") and have < layout["frames"]:
        F("frame-count", "hard", "%d cells for %d declared frames" % (have, layout["frames"]), {"cells": have, "frames": layout["frames"]}, source)
    frames = m.get("frames", {})
    required = []
    if "required_cols" in layout:  # only layouts that name their poses can have a "required" one missing
        rows = layout.get("required_rows", layout.get("walk_rows", list(range(m.get("rows", 0)))))
        required = [(c, r) for r in rows for c in layout["required_cols"] if c < m.get("cols", 0) and r < m.get("rows", 0)]
    empty = ["%d,%d" % c for c in required if "%d,%d" % c not in frames]
    if empty:
        F("empty-pose", "hard", "%d required cells are fully transparent (%s%s)" % (len(empty), " ".join(empty[:6]), " ..." if len(empty) > 6 else ""),
          {"cells": empty}, source)
    if m.get("slivers"):
        F("edge-sliver", "review", "%d cells hold small detached pieces on their border (possible bleed)" % len(m["slivers"]), {"cells": m["slivers"]}, source)
    if not character:
        return out
    pose = layout["pose"]
    stand = [(c, r) for r in layout.get("stand_rows", range(m.get("rows", 0))) for c in layout.get("stand_cols", [])
             if "%d,%d" % (c, r) in frames] or [(c, r) for r in layout.get("stand_rows", []) for c in range(m.get("cols", 0)) if "%d,%d" % (c, r) in frames]
    if pose == "grounded-human":
        foot = prj.profile["approved_foot_row"]
        walk = [(c, r) for r in layout.get("walk_rows", range(m.get("rows", 0))) for c in layout.get("walk_cols", []) if "%d,%d" % (c, r) in frames]
        bottoms = sorted({frames["%d,%d" % k][3] for k in set(stand + walk)})
        if bottoms and bottoms != [foot]:
            F("baseline", "review", "grounded frames end on row(s) %s; approved foot row is %d" % (bottoms, foot), {"rows": bottoms}, source)
        lo, hi = prj.profile["thresholds"]["height_range_px"]
        hs = sorted({f[3] - f[1] + 1 for f in (frames["%d,%d" % k] for k in stand)})
        if hs and (hs[0] < lo or hs[-1] > hi) and not any(match(rel, e["glob"]) for e in ex.get("proportion", [])):
            F("proportion", "review", "standing height %s px; expected %d-%d" % (hs, lo, hi), {"heights": hs}, source)
    if m.get("repeats"):
        F("repeated-steps", "review", "%d pairs of consecutive walk frames are identical" % len(m["repeats"]), {"pairs": m["repeats"]}, source)
    if m.get("jitter"):
        F("jitter", "review", "walk centre moves sideways by up to %.1f px" % max(j[1] for j in m["jitter"]), {"rows": m["jitter"]}, source)
    if m.get("palette_drift"):
        F("palette-drift", "review", "%d walk frames bring colours the standing frames lack" % len(m["palette_drift"]), {"frames": m["palette_drift"]}, source)
    return out

def contrast(prj, rel, m, floor):
    lum = m.get("body_luminance")
    if lum is None or floor is None:
        return []
    ratio = (max(lum, floor) + 12.75) / (min(lum, floor) + 12.75)
    if ratio >= prj.profile["thresholds"]["contrast_min_ratio"]:
        return []
    return [finding("contrast", "review", rel, "median body brightness is close to the reference floor (ratio %.2f)" % ratio,
                    {"ratio": round(ratio, 2)}, "measured", prj.asset_id(rel))]

def faction(prj, rel):
    """Review item: share of opaque pixels in the direction's hue."""
    for f in prj.profile.get("factions", []):
        if any_match(rel, f["globs"]):
            a = load_rgba(prj.abs(rel))
            px = a[a[..., 3] > 127][:, :3].astype(np.float32) / 255
            mx, mn = px.max(1), px.min(1)
            d = np.where(mx - mn == 0, 1, mx - mn)
            r, g, b = px[:, 0], px[:, 1], px[:, 2]
            hue = np.select([mx == r, mx == g], [((g - b) / d) % 6, (b - r) / d + 2], (r - g) / d + 4) * 60
            sat = np.where(mx == 0, 0, (mx - mn) / np.where(mx == 0, 1, mx))
            if f["expect_hue"] == "crimson":
                hit = ((hue >= 335) | (hue <= 10)) & (sat > 0.55) & (mx > 0.2)
            else:
                hit = (hue >= 90) & (hue <= 170) & (sat > 0.2) & (mx < 0.45) & (mx > 0.08)
            share = round(float(hit.mean()), 3)
            if share < 0.03:
                return [finding("faction-colour", "review", rel, "%s sheet has %.1f%% %s pixels" % (f["name"], share * 100, f["expect_hue"]),
                                {"faction": f["name"], "share": share}, "measured", prj.asset_id(rel))]
    return []

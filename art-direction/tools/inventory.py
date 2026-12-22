#!/usr/bin/env python3
"""Inventory every graphic in the repository and join it with what the capture runs saw.
Usage (from the repository root): python3 art-direction/tools/inventory.py WORKDIR
Reads WORKDIR/trace/*.json (from capture.py); writes art-direction/inventory/. Measurements only:
nothing here decides what the art should look like."""
import collections, concurrent.futures as cf, csv, glob, hashlib, json, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageFont

Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "art-direction", "inventory")
IMG = (".png", ".jpg", ".jpeg", ".gif", ".bmp", ".webp")

CATEGORY_RULES = [  # first match wins
    ("web-icons", r"^web/"),
    ("tool-sources", r"^tools/"),
    ("previews-and-references", r"(^|/)(preview[^/]*|reference|previews)(/|$)|/preview_|sprite_sheet\.png$"),
    ("splash-and-intro", r"^art/(splash|intro)/"),
    ("portraits", r"portrait|^art/portraits/|faces\.png|^art/siege[0-9]*/heroes/"),
    ("painted-scene-backgrounds", r"^art/painted/Scenes/[^/]+/base_"),
    ("painted-scene-doors", r"^art/painted/(Scenes/[^/]+|Shared)/doors/"),
    ("painted-scene-light-and-masks", r"^art/painted/Scenes/[^/]+/(light|memory|walk)"),
    ("painted-scene-layers", r"^art/painted/Scenes/"),
    ("painted-shared-effects", r"^art/painted/Shared/"),
    ("painted-map", r"^art/painted/Map/"),
    ("characters-and-creatures", r"^art/(roster|crowd|hero|people8|people16|people32|folk16|beasts16)/|/people/|/Actor/|/(walk|jog|work|sheet|crowd_|unit_)[^/]*\.png$|/units/"),
    ("interface", r"^art/(ui16|keep8ui|title|dialogue)/|/(ui|UI|HUD|icons|cards?|Offers|Markers)/|icon|panel|frame|button|plate"),
    ("quarters-prototype", r"^art/upper/"),
    ("keep-rooms-and-halls", r"^art/(keep5|keep7|keep8|keepmap)/"),
    ("siege-battlefield-and-effects", r"^art/(outworks|siege[0-9]*|bells)/"),
    ("tiles-and-environment", r"^art/(env32|tiles16|tiles32|board16|sprites|hart)/"),
]

def category(path):
    for name, rx in CATEGORY_RULES:
        if re.search(rx, path):
            return name
    return "other"

def cell_boxes(alpha, cw, ch):
    h, w = alpha.shape
    out = []
    for y in range(0, h - ch + 1, ch):
        for x in range(0, w - cw + 1, cw):
            ys, xs = np.nonzero(alpha[y:y + ch, x:x + cw])
            if len(xs):
                out.append((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    return out

def measure(path):
    full = os.path.join(ROOT, path)
    raw = open(full, "rb").read()
    r = {"path": path, "bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest()}
    try:
        im = Image.open(full); im.load()
    except Exception as e:
        r["error"] = str(e); return r
    r.update(format=im.format, mode=im.mode, width=im.width, height=im.height)
    a = np.asarray(im.convert("RGBA"))
    alpha = a[..., 3]
    r["pixel_sha256"] = hashlib.sha256(str(a.shape).encode() + a.tobytes()).hexdigest()
    n = alpha.size
    r["has_transparency"] = bool((alpha < 255).any())
    r["transparent_fraction"] = round(float((alpha == 0).sum()) / n, 4)
    r["semitransparent_fraction"] = round(float(((alpha > 0) & (alpha < 255)).sum()) / n, 4)
    packed = a.reshape(-1, 4).view(np.uint32).ravel()
    visible = packed[alpha.ravel() > 0]
    r["visible_colors"] = int(len(np.unique(visible)))
    ys, xs = np.nonzero(alpha)
    if len(xs):
        x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1
        r["visible_bounds"] = [x0, y0, x1 - x0, y1 - y0]
        r["touches_edges"] = "".join(c for c, t in (("L", x0 == 0), ("T", y0 == 0), ("R", x1 == im.width), ("B", y1 == im.height)) if t)
    else:
        r["visible_bounds"], r["touches_edges"] = None, ""
    # Is this file a whole-number nearest-neighbour enlargement of a smaller picture?
    factor = 1
    for k in (8, 6, 5, 4, 3, 2):
        if im.width % k or im.height % k or im.width < 2 * k or im.height < 2 * k:
            continue
        p = a.view(np.uint32)[..., 0]
        if np.array_equal(p, np.repeat(np.repeat(p[::k, ::k], k, 0), k, 1)):
            factor = k
            break
    r["pixel_block_factor"] = factor
    rgb = a[..., :3][alpha > 0]
    if len(rgb):
        r["magenta_fraction"] = round(float(((rgb[:, 0] > 200) & (rgb[:, 1] < 70) & (rgb[:, 2] > 200)).mean()), 4)
        r["keygreen_fraction"] = round(float(((rgb[:, 0] < 40) & (rgb[:, 1] > 230) & (rgb[:, 2] < 40)).mean()), 4)
        r["mean_rgb"] = [int(v) for v in rgb.mean(0)]
        mx, mn = rgb.max(1).astype(float), rgb.min(1).astype(float)
        r["mean_saturation"] = round(float(np.where(mx > 0, (mx - mn) / np.maximum(mx, 1), 0).mean()), 3)
        r["mean_value"] = round(float(mx.mean() / 255), 3)
    return r

def main():
    work = os.path.abspath(sys.argv[1])
    os.makedirs(OUT, exist_ok=True)
    tracked = subprocess.check_output(["git", "-C", ROOT, "ls-files", "-z"]).decode().split("\0")
    tracked = [t for t in tracked if t and not t.startswith("art-direction/")]
    images = sorted(t for t in tracked if t.lower().endswith(IMG))
    with cf.ProcessPoolExecutor() as pool:
        rows = list(pool.map(measure, images, chunksize=16))
    by_path = {r["path"]: r for r in rows}

    # ---- what the capture runs saw
    draws, loads, fonts, shaders, prims, shots = {}, {}, {}, {}, collections.Counter(), []
    for f in sorted(glob.glob(os.path.join(work, "trace", "*.json"))):
        run = os.path.basename(f)[:-5]
        t = json.load(open(f))
        for k, v in (t.get("loads") or {}).items():
            loads.setdefault(k, dict(v, runs=set()))["runs"].add(run)
        for k, v in (t.get("draws") or {}).items():
            e = draws.get(k)
            if not e:
                e = draws[k] = dict(v, runs=set())
            else:
                e["n"] += v["n"]
            e["runs"].add(run)
        for k, v in (t.get("fonts") or {}).items():
            fonts[k] = v
        for k, v in (t.get("shaders") or {}).items():
            shaders[k] = v
        for k, v in (t.get("prims") or {}).items():
            prims[k] += v
        for s in t.get("shots") or []:
            shots.append(dict(s, run=run))
    drawn = collections.defaultdict(list)
    for e in draws.values():
        drawn[e["path"]].append(e)
    loaded = collections.defaultdict(list)
    for e in loads.values():
        loaded[e["path"]].append(e)
    screens = collections.defaultdict(set)
    for s in shots:
        for p in s.get("assets") or []:
            screens[p].add(s["run"] + "/" + os.path.basename(s["name"]))

    # ---- static references: what manifests declare and what code spells out
    declared = collections.defaultdict(list)  # path -> [(cell w, cell h, frames, source)]
    listed = collections.defaultdict(set)     # path -> manifests that list it
    for m in sorted(glob.glob(os.path.join(ROOT, "art", "*", "manifest.json"))):
        base = os.path.relpath(os.path.dirname(m), ROOT)
        src = os.path.relpath(m, ROOT)
        j = json.load(open(m))
        for fid, meta in (j.get("files") or {}).items():
            fp = meta.get("path") if isinstance(meta, dict) else meta
            if not isinstance(fp, str):
                continue
            p = os.path.normpath(os.path.join(base, fp))
            listed[p].add(src)
            fr = (j.get("frames") or {}).get(fid)
            if isinstance(fr, dict) and isinstance(fr.get("size"), list):
                declared[p].append((fr["size"][0], fr["size"][1], fr.get("count"), src))
    for line in subprocess.check_output(["luajit", os.path.join(HERE, "declared.lua")], cwd=ROOT).decode().splitlines():
        p, cw, ch, n, src = line.split("\t")
        p = os.path.normpath(p)
        d = (int(float(cw)), int(float(ch)), int(float(n)) if n else None, src)
        if d not in declared[p]:
            declared[p].append(d)
    code = [t for t in tracked if t.endswith((".lua", ".json", ".py", ".js", ".html", ".tmj", ".sh")) and not t.endswith("manifest.json")]
    text = {t: open(os.path.join(ROOT, t), encoding="utf-8", errors="replace").read() for t in code}
    literal = collections.defaultdict(set)
    by_name = collections.defaultdict(list)
    for p in images:
        by_name[os.path.basename(p)].append(p)
    for src, body in text.items():
        for s in set(re.findall(r"""["']([^"'\n]*?\.(?:png|jpg))["']""", body)):
            for p in by_name.get(os.path.basename(s), []):
                if p == s or p.endswith("/" + s.lstrip("./")) and ("/" in s or os.path.dirname(src).startswith(os.path.dirname(p).split("/Scenes")[0])):
                    literal[p].add(src)

    # ---- join
    for i, r in enumerate(rows):
        p = r["path"]
        r["id"] = "A%04d" % (i + 1)
        r["category"] = category(p)
        d = drawn.get(p, [])
        r["drawn_at_runtime"] = bool(d)
        r["draw_sites"] = sorted({e["site"] for e in d})
        r["load_sites"] = sorted({e["site"] for e in loaded.get(p, [])})
        r["seen_in_screens"] = sorted(screens.get(p, []))[:12]
        r["listed_in_manifest"] = sorted(listed.get(p, []))
        r["named_in_files"] = sorted(literal.get(p, []))[:8]
        r["declared_cells"] = [{"w": a, "h": b, "frames": c, "source": s} for a, b, c, s in declared.get(p, [])]
        quads = collections.Counter()
        for e in d:
            if (e["qw"], e["qh"]) != (e["iw"], e["ih"]):
                quads[(int(e["qw"]), int(e["qh"]))] += e["n"]
        r["drawn_frame_sizes"] = ["%dx%d" % q for q, _ in quads.most_common(12)]
        r["usage_status"] = ("drawn in a capture run" if d else "loaded, not drawn" if p in loaded else
                             "not seen at runtime; listed in a manifest" if p in listed or p in declared else
                             "not seen at runtime; named in a file" if p in literal else
                             "not seen at runtime; no direct reference found")
        r["scales"] = sorted({(round(e["sx"], 3), round(e["sy"], 3), e["filter"], e["target"]) for e in d})[:24]
        # cells: verified by a drawn quad first, else declared
        cell = None
        for (qw, qh), _ in quads.most_common():
            if "width" in r and r["width"] % qw == 0 and r["height"] % qh == 0:
                cell, r["cell_source"] = (qw, qh), "drawn quad"
                break
        if not cell and declared.get(p):
            a, b = declared[p][0][:2]
            cell, r["cell_source"] = (int(a), int(b)), "declared"
        flags = []
        if "width" in r:
            for a, b, c, s in declared.get(p, []):
                if a and b and (r["width"] % a or r["height"] % b):
                    flags.append("declared-cell-does-not-divide-image")
                elif c and (r["width"] // a) * (r["height"] // b) < c:
                    flags.append("declared-more-frames-than-fit")
            if cell and (cell[0] < r["width"] or cell[1] < r["height"]) and r["has_transparency"]:
                r["cell"] = list(cell)
                alpha = np.asarray(Image.open(os.path.join(ROOT, p)).convert("RGBA"))[..., 3]
                boxes = cell_boxes(alpha, *cell)
                r["frames_with_content"] = len(boxes)
                if boxes:
                    r["frames_touching_side_or_top"] = sum(1 for x0, y0, x1, y1 in boxes if x0 == 0 or y0 == 0 or x1 == cell[0])
                    r["baseline_range_px"] = max(b[3] for b in boxes) - min(b[3] for b in boxes)
                    cx = [(b[0] + b[2]) / 2 for b in boxes]
                    r["center_x_range_px"] = round(max(cx) - min(cx), 1)
            if r.get("magenta_fraction", 0) > 0.2 and "/type/" not in p:  # bitmap fonts use magenta as their separator
                flags.append("placeholder-suspect:magenta")
            if re.search(r"(^|[_/.-])(placeholder|missing|stand_?in|blank|temp)([_/.-]|$)", p, re.I):
                flags.append("placeholder-suspect:name")
            if r.get("visible_colors") == 1:
                flags.append("single-colour")
            if r.get("visible_colors") == 0:
                flags.append("fully-transparent")
        r["flags"] = sorted(set(flags))

    dups = collections.defaultdict(list)
    for r in rows:
        dups[r.get("pixel_sha256", r["sha256"])].append(r)
    groups = [g for g in dups.values() if len(g) > 1]
    for n, g in enumerate(sorted(groups, key=lambda g: g[0]["id"]), 1):
        for r in g:
            r["duplicate_group"] = "D%03d" % n

    for r in rows:
        r["scales"] = [list(s) for s in r["scales"]]
    json.dump({"note": "Measured facts only. ids are stable for this commit.", "count": len(rows), "assets": rows},
              open(os.path.join(OUT, "assets.json"), "w"), separators=(",", ":"))
    cols = ["id", "path", "category", "width", "height", "mode", "format", "bytes", "has_transparency", "transparent_fraction",
            "semitransparent_fraction", "visible_colors", "visible_bounds", "touches_edges", "pixel_block_factor", "cell",
            "cell_source", "frames_with_content", "frames_touching_side_or_top", "baseline_range_px", "center_x_range_px",
            "drawn_frame_sizes", "usage_status", "draw_sites", "load_sites", "listed_in_manifest", "named_in_files",
            "seen_in_screens", "duplicate_group", "flags", "sha256"]
    def flat(v):
        return "; ".join(map(str, v)) if isinstance(v, list) else "" if v is None else v
    with open(os.path.join(OUT, "assets.csv"), "w", newline="") as f:
        w = csv.writer(f); w.writerow(cols)
        for r in rows:
            w.writerow([flat(r.get(c)) for c in cols])
    def table(name, header, items):
        with open(os.path.join(OUT, name), "w", newline="") as f:
            w = csv.writer(f); w.writerow(header); w.writerows(items)
    ids = {r["path"]: r["id"] for r in rows}
    table("draws.csv", ["asset_id", "path", "quad_x", "quad_y", "quad_w", "quad_h", "scale_x", "scale_y", "filter", "target", "fractional_position", "rotated", "draw_calls", "code_site", "capture_runs"],
          [[ids.get(e["path"], ""), e["path"], e["qx"], e["qy"], e["qw"], e["qh"], round(e["sx"], 4), round(e["sy"], 4), e["filter"], e["target"], e["fractional"], e["rotated"], e["n"], e["site"], " ".join(sorted(e["runs"]))]
           for e in sorted(draws.values(), key=lambda e: (e["path"], e["site"]))])
    ftable = []
    for p in sorted(t for t in tracked if t.lower().endswith((".ttf", ".otf"))):
        family, style = ImageFont.truetype(os.path.join(ROOT, p), 16).getname()
        uses = [v for v in fonts.values() if v["path"] == p]
        ftable.append([p, family, style, os.path.getsize(os.path.join(ROOT, p)), " ".join(str(s) for s in sorted({int(u["size"]) for u in uses})), "; ".join(sorted({u["site"] for u in uses}))])
    for v in sorted({(v["path"], int(v["size"]), v["site"]) for v in fonts.values() if not v["path"].startswith("art/")}):
        ftable.append([v[0], "", "", "", v[1], v[2]])
    table("fonts.csv", ["path", "family", "style", "bytes", "sizes_seen_at_runtime", "code_sites"], ftable)
    static_shaders = []
    for src, body in text.items():
        if src.endswith(".lua") and not src.startswith("art-direction"):
            for m in re.finditer(r"newShader\b", body):
                site = "%s:%d" % (src, body.count("\n", 0, m.start()) + 1)
                static_shaders.append([site, "yes" if site in shaders else "no", " ".join(body[m.start():m.start() + 200].split())])
    table("shaders.csv", ["code_site", "compiled_in_a_capture_run", "excerpt"], sorted(static_shaders))
    prim = collections.defaultdict(dict)
    for src, body in text.items():
        if src.endswith(".lua"):
            for fn in ("rectangle", "circle", "ellipse", "arc", "line", "polygon", "points", "printf", "print", "newMesh"):
                c = len(re.findall(r"(?:love\.graphics|\bL|\blg|\bg)\.%s\b" % fn, body))
                if c and not (fn == "print" and "graphics" not in body):
                    prim[src][fn] = c
    for k, v in prims.items():
        src, fn = k.split("|")
        prim[src]["runtime_" + fn] = v
    keys = ["rectangle", "circle", "ellipse", "arc", "line", "polygon", "points", "newMesh", "printf", "print"]
    keys += ["runtime_" + k for k in keys[:7]]
    table("procedural.csv", ["file"] + keys, [[s] + [prim[s].get(k, 0) for k in keys] for s in sorted(prim)])
    table("duplicates.csv", ["group", "asset_id", "path", "bytes"],
          [[r["duplicate_group"], r["id"], r["path"], r["bytes"]] for r in sorted(rows, key=lambda r: (r.get("duplicate_group", ""), r["id"])) if "duplicate_group" in r])
    missing = sorted(p for p in set(drawn) | set(loaded) if p not in by_path and not p.startswith("("))
    other = [t for t in tracked if t.lower().endswith((".ogv",))]
    summary = {
        "images": len(rows), "by_category": dict(collections.Counter(r["category"] for r in rows)),
        "by_usage_status": dict(collections.Counter(r["usage_status"] for r in rows)),
        "duplicate_groups": len(groups), "files_in_duplicate_groups": sum(map(len, groups)),
        "flags": dict(collections.Counter(f for r in rows for f in r["flags"])),
        "fonts": len(ftable), "shader_sites": len(static_shaders), "videos": other,
        "loaded_at_runtime_but_not_a_tracked_file": missing, "screenshots": len(shots),
    }
    json.dump(summary, open(os.path.join(OUT, "summary.json"), "w"), indent=1)
    print(json.dumps(summary, indent=1))

if __name__ == "__main__":
    main()

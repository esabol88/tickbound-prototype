"""Prop sizes from visible bounds. Canvas size, footprint and interaction anchor are reported separately and
each says where it came from. Name-to-class matching is inference, so everything here is a review item."""
import os, re, shutil, subprocess
import numpy as np
from core import finding, load_rgba

HERE = os.path.dirname(os.path.abspath(__file__))

def visible(a):
    ys, xs = np.nonzero(a[..., 3] > 127)
    return None if not len(xs) else [int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)]

def collect(prj):
    cfg = prj.profile.get("props")
    if not cfg:
        return [], "not configured"
    rows, status = [], "ok"
    for t in cfg.get("tile_cells", []):
        if not os.path.exists(prj.abs(t["sheet"])):
            continue
        c, r = t["cell"]
        a = load_rgba(prj.abs(t["sheet"]))[r * 32:(r + 1) * 32, c * 32:(c + 1) * 32]
        rows.append(dict(where="tile world", id="%s@%d,%d" % (t["sheet"], c, r), name=t["name"], canvas=[32, 32], visible=visible(a),
                         captain_px=cfg["captain_px_tile"], footprint=[32, 32], footprint_source="inferred: one tile",
                         anchor=None, anchor_source="missing"))
    lj = shutil.which("luajit")
    if not lj:
        return rows, "painted rooms skipped: luajit not found"
    out = subprocess.run([lj, os.path.join(HERE, "dump_placement.lua"), prj.root], capture_output=True, text=True, check=True).stdout
    for line in out.splitlines():
        room, pid, path, x, y, w, h, base = (line.split("\t") + [""])[:8]
        if not os.path.exists(prj.abs(path)):
            continue
        rows.append(dict(where=room, id=path, name=pid.split("/")[-1], canvas=[int(float(w)), int(float(h))], at=[float(x), float(y)],
                         visible=visible(load_rgba(prj.abs(path))), captain_px=cfg["captain_px_painted"],
                         footprint=None, footprint_source="missing: only a room-wide walk mask exists",
                         anchor=float(base) if base else None, anchor_source="declared: placement baseline (sort line)" if base else "missing"))
    return rows, status

def rules(prj):
    rows, status = collect(prj)
    out = []
    guide = prj.profile.get("props", {}).get("height_guide", {})
    for r in rows:
        if not r["visible"]:
            continue
        r["ratio"] = round(r["visible"][3] / r["captain_px"], 2)
        words = [w for w in re.split(r"[^a-z]+", r["name"].lower()) if w]
        cls = next((w for w in words if w in guide), None)
        r["class"] = cls
        if cls and r["ratio"] > guide[cls][1] * 1.15:
            out.append(finding("oversized-prop", "review", r["id"], "%s in %s is %.2f captains tall; proposed guide %.1f-%.1f" % (r["name"], r["where"], r["ratio"], *guide[cls]),
                               {"ratio": r["ratio"], "class": cls}, "inferred", prj.asset_id(r["id"].split("@")[0])))
    return out, rows, status

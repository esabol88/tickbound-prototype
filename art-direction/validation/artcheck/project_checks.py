"""Checks across files: references, aliases, identity, final screen transforms."""
import os, re
from core import finding, match, read_json, sha_file

LITERAL = re.compile(r'"(art/[A-Za-z0-9_\-./ ]+\.(?:png|jpg|jpeg))"')

def strip_comments(src):
    src = re.sub(r"--\[(=*)\[.*?\]\1\]", "", src, flags=re.S)
    return "\n".join(re.sub(r'^((?:[^"\'-]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|-(?!-))*)--.*$', r"\1", ln) for ln in src.split("\n"))

def references(prj):
    """Literal art paths in Lua code, and every path the registry and manifest cite. Paths assembled at run
    time are not seen by this rule."""
    out, seen = [], set()
    exact = set()
    for d, _, files in os.walk(prj.abs("art")):
        for n in files:
            exact.add(os.path.relpath(os.path.join(d, n), prj.root).replace(os.sep, "/"))
    def need(path, where, source):
        if path not in exact and (path, where) not in seen:
            seen.add((path, where))
            why = "differs only in letter case" if path.lower() in {e.lower() for e in exact} else "does not exist"
            out.append(finding("reference", "hard", where, "%s refers to %s, which %s" % (where, path, why), {"missing": path}, source))
    folders = ["src", "data", "modes", "maps"]
    lua = [os.path.join(d, n) for f in folders for d, _, files in os.walk(prj.abs(f)) for n in files if n.endswith(".lua")]
    lua += [prj.abs(n) for n in ("main.lua", "conf.lua") if os.path.exists(prj.abs(n))]
    for p in sorted(lua):
        rel = os.path.relpath(p, prj.root).replace(os.sep, "/")
        with open(p, encoding="utf-8", errors="replace") as f:
            for lit in LITERAL.findall(strip_comments(f.read())):
                need(lit, rel, "declared")
    for key, c in sorted(prj.registry.items()):
        for r in c.get("representations", []):
            if r["path"].startswith("art/"):
                need(r["path"], "registry:" + key, "declared")
    for e in prj.manifest.get("proposed_general", []) + prj.manifest.get("approved_files", []):
        if e.get("path", "").startswith("art/"):
            need(e["path"], "manifest:" + e.get("subject", "?"), "declared")
    for e in prj.manifest.get("characters", []):
        for c in e.get("candidates", {}).values():
            if c["path"].startswith("art/"):
                need(c["path"], "manifest:" + e["subject"], "declared")
    return out

def aliases(prj):
    out = []
    A = prj.aliases
    known = set(prj.registry)
    meanings = {}
    for mode, table in sorted(A.get("modes", {}).items()):
        pairs = table if isinstance(table, list) else list(table.items())
        seen = {}
        for alias, who in pairs:
            if alias in seen and seen[alias] != who:
                out.append(finding("alias-collision", "hard", "alias:%s:%s" % (mode, alias), "'%s' means both %s and %s in %s mode" % (alias, seen[alias], who, mode),
                                   {"identities": sorted([seen[alias], who])}, "declared"))
            seen[alias] = who
            if known and who not in known:
                out.append(finding("alias-collision", "hard", "alias:%s:%s" % (mode, alias), "'%s' points at unknown identity '%s'" % (alias, who), {"unknown": who}, "declared"))
            meanings.setdefault(alias, {})[mode] = who
    for alias, by in sorted(meanings.items()):
        if len(set(by.values())) > 1:
            out.append(finding("alias-scoped", "review", "alias:" + alias, "'%s' means different people by mode: %s" % (alias, ", ".join("%s=%s" % x for x in sorted(by.items()))),
                               {"by_mode": by}, "declared"))
    for a in A.get("ambiguous", []):
        out.append(finding("alias-ambiguous", "review", "alias:" + a["alias"], a["why"], {"alias": a["alias"]}, "declared"))
    return out

def installed(prj, path):
    """True if path now holds a file Erik approved for it (decisions approved_files)."""
    if not path or not os.path.exists(prj.abs(path)):
        return False
    digest = sha_file(prj.abs(path))
    return any(f.get("target") == path and f.get("installed_sha256") == digest for f in prj.decisions.get("approved_files", []))

def identity(prj):
    out = []
    owners = {}
    for key, c in sorted(prj.registry.items()):
        portraits = {r["path"] for r in c.get("representations", []) if r.get("kind") in ("painted", "pixel")}
        digests = {}
        for p in sorted(portraits):
            if os.path.exists(prj.abs(p)):
                digests.setdefault(sha_file(prj.abs(p)), p)
                if "/portraits/" in p or p.startswith("art/portraits/"):
                    owners.setdefault(p, set()).add(key)
        if len(digests) > 1:
            out.append(finding("same-person-pictures", "review", "identity:" + key, "%d different portraits of %s need a human side-by-side comparison" % (len(digests), c["name"]),
                               {"files": sorted(digests.values())}, "declared"))
    for p, users in prj.aliases.get("face_users", {}).items():
        owners.setdefault(p, set()).update(users)
    for r in prj.decisions.get("rejected_representations", []):
        # fixed once the slot holds the approved file, or the game reaches an approved portrait before this one
        if installed(prj, r["path"]) or installed(prj, r.get("bypassed_by")):
            owners.get(r["path"], set()).discard(r["identity"])
            continue
        c = prj.registry.get(r["identity"])
        if c and any(x["path"] == r["path"] for x in c.get("representations", [])):
            out.append(finding("superseded-identity", "hard", "%s:%s" % (r["identity"], r["path"]),
                               "%s is still wired to %s although %s: %s" % (r["path"], c["name"], r["decision"], r["why"]),
                               {"path": r["path"], "decision": r["decision"]}, "declared", prj.asset_id(r["path"])))
    for p, who in sorted(owners.items()):
        if len(who) > 1:
            out.append(finding("shared-face", "hard", p, "one portrait serves %s" % ", ".join(sorted(who)), {"identities": sorted(who)}, "declared", prj.asset_id(p)))
    return out

def clipped_quads(prj):
    """A traced quad that reaches outside its image: the game samples pixels that are not there."""
    bad = {}
    for x in prj.draws:
        r = prj.inventory.get(x["path"])
        if not r or not x["quad_w"]:
            continue
        qx, qy, qw, qh = (float(x[k]) for k in ("quad_x", "quad_y", "quad_w", "quad_h"))
        if qx < 0 or qy < 0 or qx + qw > r["width"] + 0.5 or qy + qh > r["height"] + 0.5:
            bad.setdefault(x["path"], set()).add((qx, qy, qw, qh))
    return [finding("clipped-quad", "hard", p, "%d traced frames reach outside the %dx%d image" % (len(q), prj.inventory[p]["width"], prj.inventory[p]["height"]),
                    {"quads": sorted(q)[:20], "count": len(q)}, "trace", prj.asset_id(p)) for p, q in sorted(bad.items())]

def nine_slices(prj):
    """Art whose own manifest declares nine-slice margins."""
    out = set()
    for d in sorted(os.listdir(prj.abs("art"))) if os.path.isdir(prj.abs("art")) else []:
        mp = prj.abs("art/%s/manifest.json" % d)
        if not os.path.exists(mp):
            continue
        try:
            m = read_json(mp)
        except ValueError:
            continue
        frames, files = m.get("frames"), m.get("files")
        if isinstance(frames, dict) and isinstance(files, dict):
            for k, v in frames.items():
                if isinstance(v, dict) and v.get("nineSlice") and isinstance(files.get(k), dict) and "path" in files[k]:
                    out.add("art/%s/%s" % (d, files[k]["path"]))
    return out

def parse_target(t):
    m = re.fullmatch(r"(canvas|screen) (\d+)x(\d+)", t)
    return (m.group(1), int(m.group(2)), int(m.group(3))) if m else None

def canvas_links(draws):
    links = {}
    for x in draws:
        m = re.fullmatch(r"\(canvas (\d+)x(\d+)\)", x["path"])
        if not m:
            continue
        size = "canvas %sx%s" % m.groups()
        if x["target"] == size:
            continue  # ping-pong between two canvases of one size: no scale of its own
        for run in x["capture_runs"].split():
            links.setdefault((run, size), set()).add((float(x["scale_x"]), float(x["scale_y"]), x["target"]))
    return links

def final_scales(links, run, target, sx, sy, depth=0):
    """All ways a draw reaches a screen, as (scale_x, scale_y, screen) tuples."""
    if target.startswith("screen"):
        return {(round(sx, 4), round(sy, 4), target)}
    out = set()
    if depth < 5:
        for lx, ly, parent in links.get((run, target), ()):
            if lx < 0.2 and ly < 0.2:
                continue  # downsample passes for blur are not how the picture is shown
            out |= final_scales(links, run, parent, sx * lx, sy * ly, depth + 1)
    return out

def transforms(prj, trace_stale=False):
    """Final on-screen scale of every traced draw, one finding per (asset, code file, kind)."""
    th = prj.profile["thresholds"]
    links = canvas_links(prj.draws)
    ex = prj.profile["exemptions"]["transform"]
    agg, table = {}, {}
    nine = nine_slices(prj)
    for x in prj.draws:
        path = x["path"]
        if not path.startswith("art/"):
            continue
        site = x["code_site"].split(":")[0]
        for run in x["capture_runs"].split():
            finals = final_scales(links, run, x["target"], abs(float(x["scale_x"])), abs(float(x["scale_y"])))
            if not finals:
                table.setdefault((path, site, x["filter"], None), set()).add(run)
            for fx, fy, screen in finals:
                table.setdefault((path, site, x["filter"], (fx, fy, screen)), set()).add(run)
                if screen != "screen 1280x720":
                    continue
                distorted = abs(fx - fy) / max(fx, fy, 1e-9) > th["aspect_tolerance"]
                fractional = abs(fx - round(fx)) > th["integer_tolerance"] or abs(fy - round(fy)) > th["integer_tolerance"]
                if distorted:
                    why = "nine-slice declared in manifest" if path in nine else next(
                        (e["reason"] for e in ex if e["kind"] == "aspect" and match(path, e["glob"])), None)
                    agg.setdefault((path, site, "aspect", why), set()).add((fx, fy))
                elif fractional and x["filter"] == "nearest":
                    agg.setdefault((path, site, "fractional", None), set()).add((fx, fy))
    out = []
    for (path, site, kind, why), scales in sorted(agg.items(), key=lambda i: tuple(map(str, i[0]))):
        sc = sorted(scales)[:6]
        txt = ", ".join("%g x %g" % s for s in sc)
        sid = "%s@%s" % (path, site)
        aid = prj.asset_id(path)
        src = "trace-stale" if trace_stale else "trace"
        if kind == "aspect" and why:
            out.append(finding("aspect-exempt", "info", sid, "%s (%s)" % (txt, why), {"reason": why}, src, aid))
        elif kind == "aspect":
            out.append(finding("aspect-distortion", "hard", sid, "drawn at %s on 1280x720" % txt, {"scales": sc}, src, aid))
        else:
            out.append(finding("fractional-scale", "review", sid, "pixel art reaches 1280x720 at %s (nearest)" % txt, {"scales": sc}, src, aid))
    rows = [dict(path=k[0], code=k[1], filter=k[2], final=list(k[3]) if k[3] else None, runs=sorted(v)) for k, v in table.items()]
    return out, sorted(rows, key=lambda r: (r["path"], r["code"], r["filter"], str(r["final"])))

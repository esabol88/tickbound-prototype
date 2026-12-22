"""Shared pieces of artcheck: project loading, findings, hashing, the measurement cache."""
import csv, fnmatch, hashlib, json, os, re
import numpy as np
from PIL import Image

TOOL_VERSION = "1.0.0"
Image.MAX_IMAGE_PIXELS = None

def sha_bytes(b):
    return hashlib.sha256(b).hexdigest()

def sha_file(p):
    with open(p, "rb") as f:
        return sha_bytes(f.read())

def canon(obj):
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=False)

def match(path, glob):
    """Glob on repository paths: ** crosses folders, * does not."""
    rx = "".join(".*" if t == "**" else "[^/]*" if t == "*" else re.escape(t) for t in re.split(r"(\*\*|\*)", glob))
    return re.fullmatch(rx.replace(".*/", "(?:.*/)?"), path) is not None

def any_match(path, globs):
    return any(match(path, g) for g in globs)

def finding(rule, severity, sid, detail, evidence, source="measured", asset_id=None):
    """A finding is keyed by stable id, rule and evidence, so changed evidence is a new finding."""
    f = dict(rule=rule, severity=severity, id=sid, detail=detail, evidence=evidence, source=source)
    if asset_id:
        f["asset_id"] = asset_id
    f["key"] = sha_bytes(canon([rule, sid, evidence]).encode())[:16]
    return f

def read_json(p, default=None):
    if not os.path.exists(p):
        if default is None:
            raise FileNotFoundError(p)
        return default
    with open(p, encoding="utf-8") as f:
        return json.load(f)

def write_json(p, obj):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8", newline="\n") as f:
        json.dump(obj, f, indent=1, sort_keys=True, ensure_ascii=False)
        f.write("\n")

def tree_hash(root, folders=("src", "data", "modes", "maps")):
    """Hash of the code that decides how art is drawn."""
    items = []
    for folder in folders:
        for d, _, files in os.walk(os.path.join(root, folder)):
            for n in files:
                if n.endswith(".lua"):
                    p = os.path.join(d, n)
                    with open(p, "rb") as f:
                        items.append((os.path.relpath(p, root).replace(os.sep, "/"), sha_bytes(f.read().replace(b"\r\n", b"\n"))))
    return sha_bytes(canon(sorted(items)).encode())

class Project:
    def __init__(self, root, val=None, profile=None):
        self.root = os.path.abspath(root)
        self.val = val or os.path.join(self.root, "art-direction", "validation")
        self.ad = os.path.join(self.root, "art-direction")
        self.profile_path = profile or os.path.join(self.val, "profiles", "scyld.v1.json")
        self.profile = read_json(self.profile_path)
        if self.profile.get("version") != 1:
            raise ValueError("unsupported profile version %r" % self.profile.get("version"))
        inv = read_json(os.path.join(self.ad, "inventory", "assets.json"), {"assets": []})
        self.inventory = {r["path"]: r for r in inv["assets"]}
        self.draws = []
        dp = os.path.join(self.ad, "inventory", "draws.csv")
        if os.path.exists(dp):
            with open(dp, newline="", encoding="utf-8") as f:
                self.draws = list(csv.DictReader(f))
        self.registry = read_json(os.path.join(self.ad, "registry", "characters.json"), {})
        self.manifest = read_json(os.path.join(self.ad, "references", "manifest.json"), {})
        self.decisions = read_json(os.path.join(self.val, "data", "decisions.v1.json"), {})
        self.aliases = read_json(os.path.join(self.val, "data", "aliases.v1.json"), {"modes": {}, "ambiguous": []})

    def abs(self, rel):
        return os.path.join(self.root, rel)

    def asset_id(self, rel):
        r = self.inventory.get(rel)
        return r["id"] if r else None

    def production_files(self):
        exts = tuple(self.profile["production"]["extensions"])
        out = []
        for d, _, files in os.walk(self.abs("art")):
            for n in files:
                if n.lower().endswith(exts):
                    rel = os.path.relpath(os.path.join(d, n), self.root).replace(os.sep, "/")
                    out.append(rel)
        return sorted(out)

    def layout(self, rel):
        """(layout dict or None, source label). Never assumes a grid."""
        for spec in self.profile["layouts"]:
            if match(rel, spec["glob"]):
                if spec["cell"] is None:  # the cell differs per file: take the manifest's
                    dc = (self.inventory.get(rel) or {}).get("declared_cells") or []
                    if not dc:
                        break
                    spec = dict(spec, cell=[dc[0]["w"], dc[0]["h"]])
                    if (self.inventory[rel]["width"] // dc[0]["w"]) != spec["grid"][0]:
                        spec.pop("grid")
                return spec, "declared:profile"
        r = self.inventory.get(rel) or {}
        dc = r.get("declared_cells") or []
        if dc:
            d = dc[0]
            return {"cell": [d["w"], d["h"]], "frames": int(d["frames"]) if str(d.get("frames") or "").isdigit() else None,
                    "source": d["source"]}, "declared:manifest"
        cells = sorted({(int(float(x["quad_w"])), int(float(x["quad_h"]))) for x in self._draws_of(rel)
                        if x["quad_w"] and (float(x["quad_w"]), float(x["quad_h"])) != (r.get("width"), r.get("height"))})
        if len(cells) == 1:
            return {"cell": list(cells[0]), "source": "capture trace quads"}, "trace"
        return None, "missing"

    def _draws_of(self, rel):
        if not hasattr(self, "_by_path"):
            self._by_path = {}
            for x in self.draws:
                self._by_path.setdefault(x["path"], []).append(x)
        return self._by_path.get(rel, [])

class Cache:
    """Measurements keyed by file bytes + layout + tool version. Rules are never cached: they re-run every time,
    so a changed rule, mapping or render file always takes effect."""
    def __init__(self, path, enabled=True):
        self.path, self.enabled = path, enabled
        self.data = read_json(path, {}) if enabled and path else {}
        self.used, self.hits, self.misses = {}, 0, 0

    def get(self, key, fn):
        if self.enabled and key in self.data:
            self.hits += 1
            v = self.data[key]
        else:
            self.misses += 1
            v = fn()
        self.used[key] = v
        return v

    def save(self):
        if self.enabled and self.path:
            os.makedirs(os.path.dirname(self.path), exist_ok=True)
            with open(self.path, "w") as f:
                json.dump(self.used, f, sort_keys=True, separators=(",", ":"))

def load_rgba(p):
    im = Image.open(p)
    im.load()
    return np.array(im.convert("RGBA"))

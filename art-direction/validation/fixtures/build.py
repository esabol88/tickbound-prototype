"""Synthetic test projects. Flat colour blocks only, written into a temporary folder: never production art.

  python3 art-direction/validation/fixtures/build.py OUTDIR      writes every case for inspection"""
import csv, json, os, sys
from PIL import Image

INK = (20, 20, 30, 255)
FILL = (200, 40, 40, 255)
FOOT = 30
DRAW_COLS = ["asset_id", "path", "quad_x", "quad_y", "quad_w", "quad_h", "scale_x", "scale_y", "filter", "target", "code_site", "capture_runs"]

def figure(img, col, row, cell=32, bottom=FOOT, top=2, dx=0, colour=FILL):
    """A block 'person' standing on `bottom` inside a cell."""
    for y in range(top, bottom + 1):
        for x in range(10 + dx, 22 + dx):
            img.putpixel((col * cell + x, row * cell + y), INK if x in (10 + dx, 21 + dx) or y in (top, bottom) else colour)

def sheet(cols=4, rows=1, cell=32, **kw):
    im = Image.new("RGBA", (cols * cell, rows * cell))
    for r in range(rows):
        for c in range(cols):
            figure(im, c, r, cell, dx=c % 2, **kw)
    return im

class Fixture:
    def __init__(self, root):
        self.root = root
        self.layouts, self.draws, self.inventory = [], [], []
        self.registry, self.manifest = {}, {}
        self.aliases = {"modes": {}, "ambiguous": []}
        self.decisions = {}
        self.extra = {}
        self.lua = {"src/draw.lua": "-- fixture\n"}
        self.files = {}

    def image(self, rel, im):
        self.files[rel] = im
        return self

    def layout(self, glob, **kw):
        spec = dict(glob=glob, cell=[32, 32], grid=[4, 1], required_cols=[0, 1, 2, 3], walk_cols=[0, 1, 2, 3], stand_cols=[0], pose="grounded-human", source="fixture")
        spec.update(kw)
        self.layouts.append(spec)
        return self

    def draw(self, path, sx=1, sy=1, target="screen 1280x720", quad=(0, 0, 32, 32), filt="nearest", site="src/draw.lua:1", run="fx"):
        self.draws.append(dict(zip(DRAW_COLS, ["", path, *quad, sx, sy, filt, target, site, run])))
        return self

    def put(self, rel, data):
        p = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "wb") as f:
            f.write(data if isinstance(data, bytes) else data.encode())

    def write(self):
        for rel, im in self.files.items():
            p = os.path.join(self.root, rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            if isinstance(im, bytes):
                self.put(rel, im)
                w = h = 0
            else:
                im.save(p)
                w, h = im.size
            self.inventory.append({"id": "F%03d" % len(self.inventory), "path": rel, "width": w, "height": h})
        for rel, text in self.lua.items():
            self.put(rel, text)
        profile = dict(profile="fixture", version=1, approved_foot_row=FOOT, production={"include": ["art/**"], "extensions": [".png"]},
                       allowed_alpha=[{"class": "world-sprite", "rule": "binary", "globs": ["art/people/*"]}], layouts=self.layouts,
                       exemptions={"empty_frames": [], "bitmap_fonts": ["art/**/font*.png"], "transform": [], "proportion": []},
                       thresholds={"aspect_tolerance": 0.005, "integer_tolerance": 0.001, "height_range_px": [28, 30], "jitter_px": 2.0,
                                   "palette_distance": 40, "palette_new_share": 0.15, "contrast_min_ratio": 1.25}, locked_palettes=[])
        profile.update(self.extra)
        ad = "art-direction/"
        self.put(ad + "validation/profiles/scyld.v1.json", json.dumps(profile))
        self.put(ad + "validation/data/aliases.v1.json", json.dumps(self.aliases))
        self.put(ad + "validation/data/decisions.v1.json", json.dumps(self.decisions))
        self.put(ad + "inventory/assets.json", json.dumps({"assets": self.inventory}))
        self.put(ad + "registry/characters.json", json.dumps(self.registry))
        self.put(ad + "references/manifest.json", json.dumps(self.manifest))
        dp = os.path.join(self.root, ad + "inventory/draws.csv")
        with open(dp, "w", newline="") as f:
            w = csv.DictWriter(f, DRAW_COLS)
            w.writeheader()
            w.writerows(self.draws)
        return self.root

def person(name, *portraits):
    return {"name": name, "representations": [{"path": p, "kind": "painted", "asset_id": ""} for p in portraits]}

def block(size=(64, 64), colour=FILL):
    return Image.new("RGBA", size, colour)

# ---- one passing and one failing case per hard rule: rule -> (pass builder, fail builder)
def ok_sheet(f):
    f.layout("art/people/*.png").image("art/people/a.png", sheet())

def bad_alpha(f):
    im = sheet(); im.putpixel((12, 12), (200, 40, 40, 128)); f.layout("art/people/*.png").image("art/people/a.png", im)

def bad_dimensions(f):
    f.layout("art/people/*.png", grid=[4, 1]).image("art/people/a.png", sheet().crop((0, 0, 129, 32)))

def bad_frames(f):
    f.layout("art/people/*.png", grid=[4, 1]).image("art/people/a.png", sheet(cols=3))

def bad_empty(f):
    im = sheet(); im.paste((0, 0, 0, 0), (64, 0, 96, 32)); f.layout("art/people/*.png").image("art/people/a.png", im)

def palette_case(colour):
    def make(f):
        f.extra["locked_palettes"] = [{"glob": "art/pal/*.png", "colors": [list(FILL[:3])]}]
        f.image("art/pal/a.png", block(colour=colour))
    return make

def quad_case(x):
    def make(f):
        f.image("art/q/a.png", block()).draw("art/q/a.png", quad=(x, 0, 32, 32))
    return make

def ref_case(name):
    def make(f):
        f.image("art/r/a.png", block())
        f.lua["src/draw.lua"] = 'local a = "art/r/%s.png" -- "art/r/in-a-comment.png"\n--[[ "art/r/block.png" ]]\n' % name
    return make

def alias_case(second):
    def make(f):
        f.registry = {"beorn": person("Beorn"), "bram": person("Bram")}
        f.aliases["modes"] = {"war": [["bram", "beorn"], ["bram", second]]}
    return make

def scale_case(sy):
    def make(f):
        f.image("art/s/a.png", block())
        f.draw("art/s/a.png", 1, 1, "canvas 640x360").draw("(canvas 640x360)", 2, sy, quad=(0, 0, 640, 360))
    return make

def face_case(users):
    def make(f):
        f.image("art/portraits/a.png", block())
        f.registry = {u: person(u, "art/portraits/a.png") for u in users}
    return make

def superseded_case(path):
    def make(f):
        f.image("art/portraits/old.png", block()).image("art/portraits/new.png", block(colour=INK))
        f.registry = {"wenna": person("Wenna", path)}
        f.decisions = {"rejected_representations": [{"identity": "wenna", "path": "art/portraits/old.png", "decision": "D4", "why": "x"}]}
    return make

def decode_ok(f):
    f.image("art/d/a.png", block())

def decode_bad(f):
    f.image("art/d/a.png", b"\x89PNG\r\n\x1a\nnot really")

HARD = {
    "decode": (decode_ok, decode_bad),
    "alpha": (ok_sheet, bad_alpha),
    "dimensions": (ok_sheet, bad_dimensions),
    "frame-count": (ok_sheet, bad_frames),
    "empty-pose": (ok_sheet, bad_empty),
    "locked-palette": (palette_case(FILL), palette_case(INK)),
    "clipped-quad": (quad_case(32), quad_case(48)),
    "reference": (ref_case("a"), ref_case("missing")),
    "alias-collision": (alias_case("beorn"), alias_case("bram")),
    "aspect-distortion": (scale_case(2), scale_case(1.9)),
    "shared-face": (face_case(["a"]), face_case(["a", "b"])),
    "superseded-identity": (superseded_case("art/portraits/new.png"), superseded_case("art/portraits/old.png")),
}

# ---- controls that must raise no hard failure and none of the named review rules
def control_font(f):
    """Bitmap font: solid separator columns run into every 'cell' and across its borders."""
    im = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    for x in range(0, 128, 8):
        for y in range(32):
            im.putpixel((x, y), (255, 0, 255, 255))
    for x in (31, 32, 63, 64):
        for y in range(32):
            im.putpixel((x, y), INK)
    f.layout("art/people/*.png").image("art/people/font_glyphs.png", im)

def control_blankets(f):
    f.image("art/decor/blankets_bone.png", block())
    f.lua["src/draw.lua"] = 'local label = "blankets"; local a = "art/decor/blankets_bone.png"\n'

def control_duplicates(f):
    f.image("art/portraits/a.png", block()).image("art/portraits/copy_of_a.png", block())
    f.registry = {"a": person("A", "art/portraits/a.png", "art/portraits/copy_of_a.png")}

def control_layered_ui(f):
    """Soft-edged layers over each other are allowed outside world sprites, and a declared nine-slice may stretch."""
    f.image("art/ui/panel.png", block(colour=(10, 10, 40, 128))).image("art/ui/rule.png", block((64, 2), (200, 170, 80, 90)))
    f.files["art/ui/manifest.json"] = json.dumps({"files": {"p": {"path": "panel.png"}}, "frames": {"p": {"nineSlice": [8, 8, 8, 8]}}}).encode()
    f.draw("art/ui/panel.png", 8, 1, quad=(0, 0, 64, 64))

def control_poses(f):
    """Kneeling and prone frames end elsewhere and are not judged against the foot row."""
    im = sheet(rows=2)
    im.paste((0, 0, 0, 0), (96, 0, 128, 32)); figure(im, 3, 0, top=14, bottom=27)
    f.layout("art/people/a.png", grid=[4, 2], walk_cols=[1, 2], walk_rows=[0, 1], stand_rows=[0, 1])
    f.image("art/people/a.png", im)
    fallen = Image.new("RGBA", (64, 32))
    for c in range(2):
        figure(fallen, c, 0, top=20, bottom=31)
    f.layout("art/people/fallen.png", grid=[2, 1], required_cols=[0, 1], walk_cols=[], stand_cols=[], pose="prone-or-seated")
    f.image("art/people/fallen.png", fallen)

def control_edge_contact(f):
    """Full-height figures in stacked rows touch across the border. Contact alone is not clipping."""
    f.layout("art/people/*.png", grid=[4, 2], walk_rows=[0, 1]).image("art/people/a.png", sheet(rows=2, top=0, bottom=31))

CONTROLS = {"bitmap-glyph-separators": (control_font, ["edge-sliver"]), "blankets-label": (control_blankets, ["placeholder-name"]),
            "intentional-duplicates": (control_duplicates, ["same-person-pictures"]), "layered-ui": (control_layered_ui, []),
            "pose-types": (control_poses, ["baseline", "proportion"]), "edge-contact": (control_edge_contact, ["edge-sliver"])}

if __name__ == "__main__":
    out = sys.argv[1]
    cases = {"%s-%s" % (r, k): b for r, pair in HARD.items() for k, b in zip(("pass", "fail"), pair)}
    cases.update({"control-" + n: c[0] for n, c in CONTROLS.items()})
    for name, build in sorted(cases.items()):
        f = Fixture(os.path.join(out, name))
        build(f)
        f.write()
    print(len(cases), "fixture projects written")

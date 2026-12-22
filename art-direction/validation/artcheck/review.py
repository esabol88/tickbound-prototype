"""Review strips made only from existing art (and runtime captures, when given). Every panel says how it was made:
RUNTIME = the game's own frame; OFFLINE = composited here, not proof of what the game draws."""
import json, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from core import any_match, load_rgba, read_json

BG, FG, DIM, HEAD, WARN, OK = (28, 27, 34), (232, 228, 218), (160, 156, 150), (255, 214, 128), (255, 140, 120), (140, 230, 160)
FLOOR = "art/painted/Scenes/keep_hall/base_sound.png"

def font(n):
    try:
        return ImageFont.load_default(size=n)
    except TypeError:
        return ImageFont.load_default()

def img(prj, rel, box=None, key=False):
    a = load_rgba(prj.abs(rel))
    if key or any_match(rel, prj.profile.get("chroma_key", {}).get("globs", [])):
        a[(a[..., 1] > 229) & (a[..., 0] < 39) & (a[..., 2] < 39)] = 0
    im = Image.fromarray(a)
    return im.crop(box) if box else im

def cell(prj, rel, c=0, r=0, s=32):
    return img(prj, rel, (c * s, r * s, c * s + s, r * s + s))

def up(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)

class Strip:
    def __init__(self, title, notes, width=1600):
        self.im = Image.new("RGB", (width, 6000), BG)
        self.d = ImageDraw.Draw(self.im)
        self.w, self.x, self.y, self.row = width, 16, 16, 0
        self.text(title, 24, HEAD)
        for n in notes:
            self.text(n, 13, DIM)

    def text(self, s, size=15, colour=FG):
        self.newline()
        self.d.text((16, self.y), s, font=font(size), fill=colour)
        self.y += size + 8

    def newline(self):
        if self.row:
            self.y += self.row + 12
            self.x, self.row = 16, 0

    def add(self, pic, label, colour=DIM):
        lw = int(self.d.textlength(label, font=font(12)))
        w = max(pic.width, lw) + 16
        if self.x + w > self.w:
            self.newline()
        self.im.paste(pic.convert("RGB"), (self.x, self.y)) if pic.mode != "RGBA" else self.im.paste(pic, (self.x, self.y), pic)
        self.d.text((self.x, self.y + pic.height + 2), label, font=font(12), fill=colour)
        self.x += w
        self.row = max(self.row, pic.height + 20)

    def save(self, path):
        self.newline()
        self.im.crop((0, 0, self.w, self.y + 8)).save(path)

def backed(pic, colour=(78, 78, 90)):
    b = Image.new("RGBA", pic.size, colour + (255,))
    b.alpha_composite(pic)
    return b.convert("RGB")

def floor_patch(prj, size):
    return img(prj, FLOOR, (1600, 620, 1600 + size[0], 620 + size[1])).convert("RGBA")

def identity(prj, out):
    reg = prj.registry
    rejected = {(r["identity"], r["path"]): r["decision"] for r in prj.decisions.get("rejected_representations", [])}
    s = Strip("Identity conflicts: what is wired today against the approved direction",
              ["OFFLINE. Existing files only. Sprites at native size and x4 nearest. Portraits reduced to 180 px (not native).",
               "Red label = the approved direction says this picture is not (or no longer) this character."])
    for key in ("garmund", "osric", "wenna", "halvar", "hrefna", "beorn", "brand", "freawyn"):
        c = reg.get(key)
        if not c:
            continue
        s.text(c["name"], 18, HEAD)
        for r in c["representations"]:
            if r["kind"] == "face16" or not os.path.exists(prj.abs(r["path"])) or "tools/" in r["path"]:
                continue
            bad = rejected.get((key, r["path"]))
            label = "%s %s" % (r.get("asset_id", ""), r["path"].replace("art/", "")[:30]) + ("  [%s: not this person]" % bad if bad else "")
            if r["kind"] == "sprite":
                if "/crowd/" in r["path"]:
                    pic = cell(prj, r["path"], 0, 8)
                else:
                    pic = cell(prj, r["path"])
                s.add(backed(pic), "1x", WARN if bad else DIM)
                s.add(backed(up(pic, 4)), label, WARN if bad else DIM)
            else:
                pic = img(prj, r["path"])
                if r["path"].endswith("faces.png"):
                    cells = {"garmund": (2, 0), "osric": (0, 1), "hrefna": (0, 0)}
                    if key not in cells:
                        continue
                    cx, cy = cells[key]
                    pic = pic.crop((cx * 512, cy * 512, cx * 512 + 512, cy * 512 + 512))
                pic.thumbnail((180, 180), Image.LANCZOS)
                s.add(backed(pic), label, WARN if bad else DIM)
    s.save(os.path.join(out, "1-identity-conflicts.png"))

def baseline(prj, out, caps):
    s = Strip("Captain baseline: foot row 31 today, approved row 30",
              ["The lift is a render offset in a throwaway copy (runtime/foot_offset.py). No art or game file is changed."])
    keepers = ["art/keep5/people/garm/sheet.png", "art/keep5/people/osric/sheet.png", "art/keep5/people/hanna/sheet.png"]
    def lineup(lift):
        b = floor_patch(prj, (160, 40))
        cap = cell(prj, prj.profile["captain"]["sheet"])
        b.alpha_composite(cap, (6, 4 - lift))
        for i, k in enumerate(keepers):
            b.alpha_composite(cell(prj, k), (42 + i * 36, 4))
        d = ImageDraw.Draw(b)
        d.line([0, 35, 159, 35], fill=(90, 255, 130, 255))
        return b.convert("RGB")
    s.text("OFFLINE composite: captain, then three keepers. Green line = the row under approved foot row 30.", 14)
    for lift, name in ((0, "today"), (1, "lifted 1 px")):
        s.add(lineup(lift), "native, " + name)
        s.add(up(lineup(lift), 8), "x8 nearest, " + name)
    shot = os.path.join(caps or "", "lifted", "evidence.json")
    if caps and os.path.exists(shot):
        for e in json.load(open(shot)):
            s.text("RUNTIME capture, run %s, frame %s (%d pixels differ); cropped at 1:1" % (e["run"], e["frame"], e["pixels"]), 14, OK)
            for v, name in (("base_a", "today"), ("lifted", "lifted")):
                crop = Image.open(os.path.join(caps, v, "shots", e["run"], e["frame"])).convert("RGB").crop(tuple(e["box"]))
                s.add(crop, "native, " + name)
                s.add(up(crop, 3), "x3 nearest, " + name)
    else:
        s.text("RUNTIME comparison not available: run artcheck review CAPTUREDIR after runtime/foot_offset.py.", 14, WARN)
    s.save(os.path.join(out, "2-captain-baseline.png"))

def vision(im, kind):
    a = np.asarray(im.convert("RGB"), dtype=np.float32)
    if kind == "grey":
        g = a @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
        a = np.stack([g] * 3, -1)
    elif kind == "deuteranopia":  # simple linear approximation, for screening only
        m = np.array([[0.625, 0.375, 0], [0.7, 0.3, 0], [0, 0.3, 0.7]], dtype=np.float32)
        a = a @ m.T
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))

def legibility(prj, out, caps):
    s = Strip("Colour legibility: can the sides be told apart without hue?",
              ["OFFLINE. Existing crowd sprites on a painted floor crop. Grey and deuteranopia views are simulations for screening.",
               "Today: three keep soldiers (blue) then three clan soldiers (red and fur). Approved direction is crimson against near-black green."])
    names = ["Spear-Watch", "Shield-Guard", "Bow-Warden", "Clan-Sword-Guard", "Clan-Shield-Bear", "Clan-Spear-Rider"]
    b = floor_patch(prj, (6 * 34 + 20, 36))
    for i, n in enumerate(names):
        if os.path.exists(prj.abs("art/crowd/%s.png" % n)):
            b.alpha_composite(cell(prj, "art/crowd/%s.png" % n, 0, 8), (i * 34 + (20 if i > 2 else 0), 2))
    for kind in ("colour", "grey", "deuteranopia"):
        v = vision(b, kind)
        s.add(v, "native, " + kind)
        s.add(up(v, 4), "x4 nearest, " + kind)
        s.newline()
    shot = os.path.join(caps or "", "shots", "siege_closeup", "board.png")
    if caps and os.path.exists(shot):
        s.text("RUNTIME capture of the siege board (strategic state). Colour, then grey.", 14, OK)
        im = Image.open(shot).convert("RGB")
        for kind in ("colour", "grey"):
            v = vision(im, kind)
            v.thumbnail((780, 440))
            s.add(v, "reduced, " + kind)
    s.save(os.path.join(out, "3-colour-legibility.png"))

def props(prj, out):
    rows = read_json(os.path.join(prj.val, "reports", "props.json"), [])
    s = Strip("Oversized props: visible bounds beside the captain",
              ["OFFLINE composites of the real files, feet on one line. Ratios are visible height / captain visible height.",
               "Guide heights are PROPOSED, not approved. A name match is inference: judge each in its room before redrawing."])
    cap = cell(prj, prj.profile["captain"]["sheet"])
    cap = cap.crop(cap.getbbox())
    def pair(pic, scale):
        c = up(cap, scale)
        h = max(c.height, pic.height)
        b = Image.new("RGBA", (c.width + pic.width + 10, h), (78, 78, 90, 255))
        b.alpha_composite(c, (0, h - c.height))
        b.alpha_composite(pic, (c.width + 10, h - pic.height))
        return b.convert("RGB")
    s.text("Tile world (native 1x, then x4 nearest)", 16, HEAD)
    for r in [r for r in rows if r["where"] == "tile world" and r.get("class")]:
        rel, at = r["id"].split("@")
        c, rr = map(int, at.split(","))
        pic = cell(prj, rel, c, rr)
        pic = pic.crop(pic.getbbox())
        s.add(pair(pic, 1), "1x")
        s.add(up(pair(pic, 1), 4), "%s %.2f" % (r["name"], r["ratio"]))
    s.text("Painted fortress (native canvas pixels, captain at x4)", 16, HEAD)
    seen = set()
    for r in sorted([r for r in rows if r["where"] != "tile world" and r.get("class") and r.get("ratio")], key=lambda r: -r["ratio"]):
        if (r["where"], r["class"]) in seen or len(seen) >= 8:
            continue
        seen.add((r["where"], r["class"]))
        pic = img(prj, r["id"])
        pic = pic.crop(pic.getbbox())
        s.add(pair(pic, 4), "%s/%s %.2f" % (r["where"], r["name"], r["ratio"]))
    s.save(os.path.join(out, "4-oversized-props.png"))

def watch(prj, out, caps):
    s = Strip("Siege watch scene: drawn at 0.6886 x 0.6464 (about 6% squashed)",
              ["art/siege3/watch.lua M.world fits a 1536x1024 picture into a box of a different shape."])
    layers = ["art/siege3/%s/watch_%s_01.png" % (k, k) for k in ("sky", "far", "mid", "stage")]
    base = None
    for rel in layers:
        if os.path.exists(prj.abs(rel)):
            im = img(prj, rel)
            base = im if base is None else base
            if im is not base:
                base.alpha_composite(im)
    if base is not None:
        s.text("OFFLINE: the same four layers at today's scale and at one scale for both axes (bottom-aligned crop).", 14)
        w, h = round(base.width * 0.6886), round(base.height * 0.6464)
        true_h = round(base.height * 0.6886)
        now = base.resize((w, h), Image.LANCZOS).convert("RGB")
        fixed = base.resize((w, true_h), Image.LANCZOS).crop((0, true_h - h, w, true_h)).convert("RGB")
        for v, name in ((now, "today 0.6886 x 0.6464"), (fixed, "equal axes 0.6886, top cropped by %d px" % (true_h - h))):
            d = v.copy()
            d.thumbnail((780, 520))
            s.add(d, name + " (reduced)")
        s.newline()
        for v, name in ((now, "today"), (fixed, "equal axes")):
            crop = v.crop((430, 330, 630, 490))
            s.add(crop, "native crop, " + name)
            s.add(up(crop, 3), "x3 nearest, " + name)
    shot = os.path.join(caps or "", "shots", "siege_closeup", "closeup-2.png")
    if caps and os.path.exists(shot):
        s.text("RUNTIME capture of the scene as the game draws it.", 14, OK)
        im = Image.open(shot).convert("RGB")
        im.thumbnail((1000, 600))
        s.add(im, "reduced")
    else:
        s.text("RUNTIME capture not available here.", 14, WARN)
    s.save(os.path.join(out, "5-watch-scene.png"))

def main(prj, captures=None):
    out = os.path.join(prj.val, "review")
    os.makedirs(out, exist_ok=True)
    identity(prj, out)
    baseline(prj, out, captures)
    legibility(prj, out, captures)
    props(prj, out)
    watch(prj, out, captures)
    print("5 strips written to " + os.path.relpath(out, prj.root))
    return 0

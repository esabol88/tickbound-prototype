"""Import art round 5, pack B (the keep at war: life inside the keep) from its unzipped folder.

    py -3.13 tools/importkeep5.py <folder holding art/keep5>

Copies the pack to art/keep5 (its preview pictures stay out: they are for looking at, not the game), then cuts
each of the fourteen residents into the game's figure layout (layout = "roster", src/render.lua heroTile):
art/keep5/residents/<id>.png, 192 x 128, rows front, right, back, then cheer, hurt, kneel, fallen; columns idle,
step A, step B, crouch; side on, the resident's jog strip in columns 1, 2, 4, 5 (data/tiles.lua jog). The pack's
exact green key (#00ff00) is made clear. Each one's two work poses go to art/keep5/residents/<id>_work.png.
"""
import json
import os
import shutil
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(sys.argv[1], "art", "keep5")
DST = os.path.join(ROOT, "art", "keep5")
S = 32


def unkey(im):
    im = im.convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][:3] == (0, 255, 0):
                px[x, y] = (0, 0, 0, 0)
    return im


if os.path.exists(DST):
    sys.exit(f"{DST} exists: move it aside first")
shutil.copytree(SRC, DST, ignore=shutil.ignore_patterns("preview_*.png"))
manifest = json.load(open(os.path.join(DST, "manifest.json"), encoding="utf8"))
os.makedirs(os.path.join(DST, "residents"))
for rid in manifest["layout"]["people"]["order"]:
    sheet = unkey(Image.open(os.path.join(DST, "people", rid, "sheet.png")))
    jog = unkey(Image.open(os.path.join(DST, "people", rid, "jog.png")))
    assert sheet.size == (128, 128) and jog.size == (128, 32), rid
    out = Image.new("RGBA", (S * 6, S * 4), (0, 0, 0, 0))
    out.paste(sheet, (0, 0))
    for i, c in enumerate((1, 2, 4, 5)):
        out.paste(Image.new("RGBA", (S, S), (0, 0, 0, 0)), (c * S, S))
        out.paste(jog.crop((i * S, 0, i * S + S, S)), (c * S, S))
    out.save(os.path.join(DST, "residents", rid + ".png"))
    # the two work poses, alternated at the workplace (src/home.lua working, src/render.lua)
    unkey(Image.open(os.path.join(DST, "people", rid, "work.png"))).save(os.path.join(DST, "residents", rid + "_work.png"))
print("art/keep5:", sum(len(f) for _, _, f in os.walk(DST)), "files;", len(manifest["layout"]["people"]["order"]), "residents cut")

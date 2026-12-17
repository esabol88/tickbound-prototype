"""Cut Erik's captain-format pose sheets into the game's 32 px figures, the way tools/cuthero32.py cuts the hero.

    py -3.13 tools/cutpeople32.py tools/atlas_src/people [name ...]

Sources: tools/atlas_src/people/<name>_sheet_src.png, from Erik's SCYLD-Prologue-and-Carry.zip (atlas_src/) and,
for Freawyn, the approved "Freawyn 16-pose pixel art sprite sheet" (2026-12-15). Each is: a 4 x 4 grid on flat green, 1254 px, one figure per cell,
  rows front, right, back (idle, step A, step B, crouch); row 3 cheer, hurt, kneel, knocked down.
Output: art/people32/<name>.png (captain_carrying_freawyn: see cut_carry), 128 x 128, in the same layout: the roster's (layout = "roster",
src/render.lua heroTile), so a cut figure drops in wherever a roster figure did. A person with a jog strip
(tools/atlas_src/people/jog/<name>_jog_src.png) gets it side on, and two more columns for it: 192 x 128.

Each figure gets its own scale, its standing height over FIG_H rows, as the hero does, so everyone stands the
hero's height. Every output pixel is the most common colour of its block in the source (cuthero32.cut).
Frames sit on the bottom row and are centred on the head, except the knocked-down frame, centred on the body.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cuthero32 as C  # noqa: E402

OUT = os.path.join(HERE, "..", "art", "people32")
SIZE, FIG_H = C.SIZE, C.FIG_H


def load(path):
    im = np.array(Image.open(path).convert("RGB"))
    g, r, b = im[:, :, 1].astype(int), im[:, :, 0].astype(int), im[:, :, 2].astype(int)
    mask = ~((g > 150) & (g > r + 50) & (g > b + 50))
    return im, mask


def cut_sheet(path):
    im, mask = load(path)
    cs = C.cells(im, mask)
    scale = max(cs[(r, 0)]["bot"] - cs[(r, 0)]["top"] + 1 for r in range(3)) / FIG_H
    jog = os.path.join(os.path.dirname(path), "jog", os.path.basename(path).replace("_sheet_src", "_jog_src"))
    sheet = Image.new("RGBA", (SIZE * (6 if os.path.exists(jog) else 4), SIZE * 4), (0, 0, 0, 0))
    for r in range(4):
        for c in range(4):
            cell = cs[(r, c)]
            centre = None
            if r == 3 and c == 3:  # knocked down: lying across the cell, so centre on the whole body
                cm = mask[cell["y0"]:cell["y1"], cell["x0"]:cell["x1"]]
                xs = np.nonzero(cm.any(0))[0]
                centre = cell["x0"] + (xs.min() + xs.max()) / 2
            elif r < 3 and c > 0:  # walk and crouch: keep the head where the idle frame has it
                centre = cell["cx"]
            f = C.keep_largest(C.cut(im, mask, cell, scale, centre))
            if r == 1 and c in (1, 2) and not os.path.exists(jog):  # no jog strip: the side strides, shortened
                f = C.narrow_stride(f)
            sheet.paste(f, (c * SIZE, r * SIZE))
    if os.path.exists(jog):
        # Side on, the person's jog strip (cuthero32.jog_frames): right foot and passing in row 1's stride columns
        # (1, 2), left foot and passing in two more (4, 5), so the sheet is six columns wide (data/tiles.lua jog).
        side = cs[(1, 0)]
        frames = C.jog_frames(scale, side["bot"] - side["top"] + 1, jog)
        for c, f in zip((1, 2, 4, 5), frames):
            sheet.paste(Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0)), (c * SIZE, SIZE))
            sheet.paste(f, (c * SIZE, SIZE))
    return sheet, scale


def bbox_centre(mask, cell):
    cm = mask[cell["y0"]:cell["y1"], cell["x0"]:cell["x1"]]
    xs = np.nonzero(cm.any(0))[0]
    return cell["x0"] + (xs.min() + xs.max()) / 2


def cut_carry(path):
    """The captain carrying Freawyn (SCYLD-Prologue-and-Carry.zip): rows front, right, back, left; columns idle,
    step A, passing, step B. Output: the hero's layout (tools/cuthero32.py), 7 x 3: rows facing down, up, right
    (left is mirrored, as the hero's is); columns idle, walk x4 (step A, passing, step B, passing: each step
    is a stride then the passing frame, src/render.lua heroTile), lunge (step A), hurt (idle). The two of them are wider than he is, so each row is centred on
    its idle frame's whole width, and every frame of the row keeps the idle frame's offset from the head."""
    im, mask = load(path)
    cs = C.cells(im, mask)
    scale = max(cs[(r, 0)]["bot"] - cs[(r, 0)]["top"] + 1 for r in range(3)) / C.HERO_FIG_H
    sheet = Image.new("RGBA", (SIZE * 7, SIZE * 3), (0, 0, 0, 0))
    for game_row, src_row in ((0, 0), (1, 2), (2, 1)):
        idle = cs[(src_row, 0)]
        shift = bbox_centre(mask, idle) - idle["cx"]
        for col, src_col in enumerate((0, 1, 2, 3, 2, 1, 0)):  # walk: step A, passing, step B, passing
            cell = cs[(src_row, src_col)]
            f = C.keep_largest(C.cut(im, mask, cell, scale, cell["cx"] + shift))
            if game_row == 1:  # the back: a plain red cape, as the hero's (cuthero32.plain_cape)
                f = C.plain_cape(f)
            sheet.paste(f, (col * SIZE, game_row * SIZE))
    return sheet, scale


def captain_scale():
    """The hero's own scale (tools/cuthero32.py main), for sheets of him with no standing frame to measure."""
    im, mask = C.load()
    cs = C.cells(im, mask)
    return max(cs[(r, 0)]["bot"] - cs[(r, 0)]["top"] + 1 for r in range(3)) / C.HERO_FIG_H


def cut_wounded(path):
    """The captain hurt (tools/atlas_src/captain_wounded_sheet_src.png, Erik's "Wounded red-caped captain pose
    sheet", 2026-12-15): rows sitting (facing right) clutching his side, sitting with his head going down, kneeling
    (front), kneeling and falling (facing right); four steps each, the last the lowest. Nobody stands in it, so it
    takes the hero's scale and he stays his own size. Output: art/hero/captain_wounded32.png, 4 x 4, cell for
    cell. The prologue's opening uses row 2, column 1: kneeling, hunched (data/tiles.lua captain_slumped)."""
    im, mask = load(path)
    cs = C.cells(im, mask)
    scale = captain_scale()
    sheet = Image.new("RGBA", (SIZE * 4, SIZE * 4), (0, 0, 0, 0))
    for r in range(4):
        for c in range(4):
            cell = cs[(r, c)]
            f = C.keep_largest(C.cut(im, mask, cell, scale, bbox_centre(mask, cell)))
            sheet.paste(f, (c * SIZE, r * SIZE))
    return sheet, scale


def main(src, names):
    os.makedirs(OUT, exist_ok=True)
    paths = sorted(glob.glob(os.path.join(src, "*_sheet_src.png")))
    for p in paths:
        name = os.path.basename(p)[: -len("_sheet_src.png")]
        if names and name not in names:
            continue
        if name == "captain_carrying_freawyn":  # the hero's own layout, beside the hero
            sheet, scale = cut_carry(p)
            out = os.path.join(HERE, "..", "art", "hero", "captain_carry32.png")
        elif name == "captain_wounded":
            sheet, scale = cut_wounded(p)
            out = os.path.join(HERE, "..", "art", "hero", "captain_wounded32.png")
        else:
            sheet, scale = cut_sheet(p)
            out = os.path.join(OUT, name + ".png")
        sheet.save(out)
        print("%-16s scale %.2f -> %s" % (name, scale, os.path.normpath(out)))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1], set(sys.argv[2:]))

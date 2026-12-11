"""The hero, the reluctant captain, at 16x16, drawn by hand from his portrait: navy-black hair in a mess, tired
heavy-lidded eyes, a big nose and stubble, a red scarf, a long crimson cloak that flares to his boots, a brown
tunic with a strap and a gold buckle, grey sleeves, dark trousers. Mini Medieval colours, outline 181229.

What makes him read at this size (lessons taken from small-sprite games, not their art):
  - his shape: the hair breaking the top, the cloak flaring into a triangle at the bottom;
  - few colours, far apart in value: dark hair and cloak, one warm face, one bright accent (the buckle, the scarf);
  - the face is three marks: two heavy lids and a nose. The lids are the whole character.

Rows: 0 facing down, 1 facing up, 2 facing right (left mirrored). Columns: 0 idle, 1-4 walk, 5 lunge, 6 hurt.
Run: py tools/drawhero16.py [out.png] [preview.png]"""
import sys
from PIL import Image

PAL = {
    "o": "181229", "v": "dacea4",                    # outline, the glint of an eye under the hair
    "d": "2a2942", "m": "4f5778",                    # hair, its light (blue-grey strands)
    "F": "e39a6c", "S": "b8704c", "p": "c78539",     # skin, its shade, the nose's edge
    "f": "6e3a2c", "u": "6e3a2c",                    # the mouth
    "R": "b74132", "r": "7a2849",                    # the cloak, its folds
    "C": "7a2849", "c": "3a1b40", "K": "c23753",     # the cloak behind (back and side views), its shade, its lit edge
    "D": "1d1b2c", "N": "2a2942",                    # the dark coat under the cloak, its light
    "U": "764032", "y": "ebb85b", "Y": "a15c34",     # the belt; the gold ring at his chest, its shade
    "T": "6f6e72", "t": "534664",                    # trousers
    "B": "764032", "b": "402e2b",                    # boots
}

# Front: the hair falls over his eyes (slits in its shadow); a small face; the cloak open over a dark coat,
# a gold ring at the chest, his hands at his sides, the cloak's edges hanging to his boots.
FRONT = [
    "....o.oo..o.....",
    "...oDoDDDoDo.o..",
    "..oDmmDDDDmmDDo.",
    ".oDDDDmmDDDDmmo.",
    ".omDDDDDmDDDDDo.",
    ".oDmDFDDmFFDDDo.",
    "..oSFooFFooFSo..",
    "..oSFFFuuFFFSo..",
    "...oRoFFFFoRo...",
    "..oRRrDDDDrRRo..",
    ".oRRrDDyyyDrRRo.",
    ".oRrrDDyDyDDrRo.",
    ".oRrFDDyyyDFrRo.",
    ".oRrrUUUUUUrrRo.",
    "oRRroTToTTorrRRo",
    "ooooBBBooBBBoooo",
]

BACK = [
    "....o.oo..o.....",
    "...oDoDDDoDo.o..",
    "..oDmmDDDDmmDDo.",
    ".oDDDDmmDDDDmmo.",
    ".omDDDDDmDDDDDo.",
    ".oDmDDDDDmDDDDo.",
    "..oDmDDDDDmDDo..",
    "..oDDmDDDDDmDo..",
    "...oRDDDDDDRo...",
    "..oRRRRRRRRRRo..",
    ".oRRrRRRRRRrRRo.",
    ".oRRrRRRRRRrRRo.",
    ".oRrRRRrRRRRrRo.",
    ".oRrRRRrRRRRrRo.",
    "oRRrRRRrRRRRrRRo",
    "ooooBBBooBBBoooo",
]

RIGHT = [
    "......o.oo......",
    "....oDDDDoo.o...",
    "...oDmmDDDmmDo..",
    "..oDDDmmDDDDmmo.",
    "..omDDDDmDDDDDDo",
    "..oDmDDDDmDFDmo.",
    "..oDDSDFFoFFo...",
    "...oDDFFFFuFo...",
    "....oRoFFFo.....",
    "...oRRrDDDo.....",
    "..oRRrDDyyyo....",
    "..oRrrDDyDyo....",
    ".oRRrrDFyyyo....",
    ".oRrrrUUUUUo....",
    ".oRRrroTTo......",
    ".oooooBBBBo.....",
]

def grid_img(rows):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        assert len(row) == 16, (y, row, len(row))
        for x, ch in enumerate(row):
            if ch in PAL:
                h = PAL[ch]
                im.putpixel((x, y), (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255))
    return im


def shift(im, dx, dy):
    out = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    out.paste(im, (dx, dy), im)
    return out


def legs(rows, a, b):
    """A step: swap the bottom two rows for a stride."""
    return rows[:14] + [a, b]


FRONT_STEP = [  # left foot forward, then right
    ("oRrroTTooTTrrRRo", "oooBBBooo.BBBooo"),
    ("oRrroTToTTorrRRo", "ooooBBBooBBBoooo"),
    ("oRrroTTooTTrrRRo", "ooo.BBBoooBBBoo."),
    ("oRrroTToTTorrRRo", "ooooBBBooBBBoooo"),
]
BACK_STEP = [
    ("oRRrRRRrRRRRrRRo", "oooBBBooo.BBBooo"),
    ("oRRrRRRrRRRRrRRo", "ooooBBBooBBBoooo"),
    ("oRRrRRRrRRRRrRRo", "ooo.BBBoooBBBoo."),
    ("oRRrRRRrRRRRrRRo", "ooooBBBooBBBoooo"),
]
RIGHT_STEP = [
    (".oRRrroTToTo....", ".ooooBBBo.BBo..."),
    (".oRRrroTTo......", ".oooooBBBBo....."),
    (".oRRrooTo.oTo...", ".oooBBBo..oBBo.."),
    (".oRRrroTTo......", ".oooooBBBBo....."),
]


def hurt_of(rows):
    """Hurt: a grimace, the mouth pulled wide."""
    out = list(rows)
    out[8] = out[8].replace("FuuF", "uuuu").replace("FuF", "uuu")
    return out


def row_frames(base, steps, lunge_d):
    idle = grid_img(base)
    walk = [shift(grid_img(legs(base, *s)), 0, -1 if i % 2 == 0 else 0) for i, s in enumerate(steps)]
    lunge = shift(idle, *lunge_d)
    hurt = shift(grid_img(hurt_of(base)), -lunge_d[0], -lunge_d[1])
    return [idle] + walk + [lunge, hurt]


def sheet():
    out = Image.new("RGBA", (16 * 7, 16 * 3), (0, 0, 0, 0))
    for r, (base, steps, d) in enumerate([(FRONT, FRONT_STEP, (0, 1)), (BACK, BACK_STEP, (0, -1)),
                                          (RIGHT, RIGHT_STEP, (1, 0))]):
        for c, im in enumerate(row_frames(base, steps, d)):
            out.paste(im, (c * 16, r * 16), im)
    return out


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/hero/captain16.png"
    s = sheet()
    s.save(out)
    print("wrote", out)
    if len(sys.argv) > 2:
        bg = Image.new("RGBA", s.size, (0x4a, 0x3f, 0x5a, 255))
        bg.alpha_composite(s)
        bg.resize((s.width * 10, s.height * 10), Image.NEAREST).save(sys.argv[2])

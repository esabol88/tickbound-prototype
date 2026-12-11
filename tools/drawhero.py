"""Draws the hero (the captain) as 8x8 frames in Mini Medieval's style and writes art/hero/captain.png.
Rows: 0 facing down (toward the viewer), 1 facing up, 2 facing right (left is drawn mirrored).
Columns: 0-1 idle, 2-5 walk, 6 lunge, 7 hurt. Run: python tools/drawhero.py [out.png]"""
import sys
from PIL import Image

PAL = {  # Mini Medieval colours only
    "H": "2a2942",  # hair
    "h": "534664",  # hair light
    "S": "ebb85b",  # skin
    "s": "c78539",  # skin shade
    "C": "b74132",  # cloak
    "c": "7a2849",  # cloak shade
    "V": "a15c34",  # vest, sleeves
    "v": "764032",  # belt
    "g": "c78539",  # buckle
    "T": "534664",  # trousers
    "B": "764032",  # boots
}

def pose(top, legs):
    return top + legs

# Facing down (toward the viewer).
D_HEAD = ["..HhHH..", "..HSSH..", "...SS..."]
D_IDLE = D_HEAD + [".CVVVVC.", ".SvgvvS.", ".cTTTTc.", "..T..T..", "..B..B.."]
D_IDLE2 = D_HEAD + [".CVVVVC.", ".CvgvvC.", ".STTTTS.", "..T..T..", "..B..B.."]   # breathing: hands lower
DOWN = [
    D_IDLE, D_IDLE2,
    D_HEAD + [".CVVVVC.", ".VvgvvS.", ".STTTTc.", "..T..B..", "..B....."],
    D_IDLE,
    D_HEAD + [".CVVVVC.", ".SvgvvV.", ".cTTTTS.", "..B..T..", ".....B.."],
    D_IDLE,
    ["..HhHH..", "..HSSH..", "S..SS..S", "VCVVVVCV", ".cvgvvc.", ".cTTTTc.", ".T....T.", "B......B"],   # lunge: arms out
    [".HhHH...", ".HSSH...", "..SS....", "CVVVVC..", "SvgvvSc.", "cTTTTc..", ".T..T...", ".B...B.."],    # hurt: knocked aside
]

# Facing up (away).
U_HEAD = ["..HhHH..", "..HHHH..", "...HH..."]
U_IDLE = U_HEAD + [".CCCCCC.", ".SCCCCS.", ".cCCCCc.", "..T..T..", "..B..B.."]
U_IDLE2 = U_HEAD + [".CCCCCC.", ".CCCCCC.", ".ScCCcS.", "..T..T..", "..B..B.."]
UP = [
    U_IDLE, U_IDLE2,
    U_HEAD + [".CCCCCC.", ".CCCCCS.", ".ScCCCc.", "..T..B..", "..B....."],
    U_IDLE,
    U_HEAD + [".CCCCCC.", ".SCCCCC.", ".cCCCcS.", "..B..T..", ".....B.."],
    U_IDLE,
    ["..HhHH..", "..HHHH..", "S..HH..S", "VCCCCCCV", ".cCCCCc.", ".cCCCCc.", ".T....T.", "B......B"],
    [".HhHH...", ".HHHH...", "..HH....", "CCCCCC..", "SCCCCSc.", "cCCCCc..", ".T..T...", ".B...B.."],
]

# Facing right (left is the same, mirrored). The cloak hangs behind him.
R_HEAD = ["...HHH..", "..HHhS..", "...HSS.."]
R_IDLE = R_HEAD + [".cCVVS..", ".cCvgV..", ".ccTT...", "..cT.T..", "...B.B.."]
R_IDLE2 = R_HEAD + [".cCVVV..", ".cCvgS..", ".ccTT...", "..cT.T..", "...B.B.."]
RIGHT = [
    R_IDLE, R_IDLE2,
    R_HEAD + ["cCCVVVS.", "cCCvgv..", ".cTTTT..", ".cT...T.", ".B....B."],   # stride: the cloak swings out
    R_HEAD + [".cCVVS..", ".cCvgV..", ".ccTT...", "..cTT...", "...BB..."],   # passing
    R_HEAD + ["cCSVVV..", "cC.vgv..", ".ccTTT..", "..T..T..", ".B...B.."],   # stride, other arm
    R_HEAD + [".cCVVS..", ".cCvgV..", ".ccTT...", "..cTT...", "...BB..."],
    ["....HHH.", "...HHhS.", "....HSS.", "cCCVVVSS", "cCCvgv..", ".cTTTT..", ".T....T.", "B......B"],  # lunge
    ["..HHH...", ".HHhS...", "..HSS...", ".CVVScC.", ".CvgVcC.", ".cTT.cC.", ".cT.T...", "..B..B.."],  # hurt: cloak thrown forward
]

FRAMES = {"down": DOWN, "up": UP, "right": RIGHT}

def build():
    rows = ["down", "up", "right"]
    img = Image.new("RGBA", (8 * 8, 8 * len(rows)), (0, 0, 0, 0))
    px = img.load()
    for r, name in enumerate(rows):
        for c, grid in enumerate(FRAMES[name]):
            assert len(grid) == 8 and all(len(l) == 8 for l in grid), (name, c)
            for y, line in enumerate(grid):
                for x, ch in enumerate(line):
                    if ch != ".":
                        h = PAL[ch]
                        px[c * 8 + x, r * 8 + y] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
    return img

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/hero/captain.png"
    build().save(out)
    print("wrote", out)

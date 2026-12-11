"""The war board's interface icons, in Mini Medieval's colours, as text grids: the stat marks (sword, heart,
armour), the wall's crest, the vanguard's chevrons, crossed swords for Fight, the host's banner, the small
castles and flags of the overview strip, and the gold diamond that marks a selection.
One 16 px cell each, in the order of NAMES (src/render/board.lua reads them by that order).
Writes art/ui16/icons.png. Run: python tools/drawui16.py [png]"""
import os
import sys
from PIL import Image

PAL = {
    "o": "181229", "k": "2a2942",
    "M": "dacea4", "m": "8c8a86", "n": "57525e",            # steel: light, mid, dark
    "W": "a15c34", "w": "764032",                           # wood, leather
    "G": "ebb85b", "g": "c78539", "y": "fff1a9",            # gold, its shade, shine
    "R": "c23753", "r": "7a2849", "p": "e67a84",            # red, dark red, pink light
    "B": "2a7d75", "b": "24505f", "c": "6dba79",            # the fortress's blue-green, dark, light
    "S": "8c8a86", "s": "6f6e72", "d": "534664",            # stone, shade, dark
    "E": "56642e", "e": "7e9432",                           # grass, light
}

ICONS = {
    "sword": [
        "........",
        "......oM",
        ".....oMo",
        "....oMo.",
        "o..oMo..",
        "ogoMo...",
        ".oGo....",
        "oWooG...",
    ],
    "heart": [
        "........",
        ".oo.oo..",
        "oRpoRRo.",
        "oRRRRRo.",
        "oRRRRro.",
        ".oRRro..",
        "..oro...",
        "...o....",
    ],
    "armour": [
        "........",
        "oooooo..",
        "oMMmmo..",
        "oMGGmo..",
        "oMGGmo..",
        ".omno...",
        "..oo....",
        "........",
    ],
    "crest": [
        "................",
        ".oooooooooooooo.",
        ".oGGGGGGGGGGGGo.",
        ".oGbbbbbbbbbbGo.",
        ".oGbbMbMMbMbbGo.",
        ".oGbbMMMMMMbbGo.",
        ".oGbbbMMMMbbbGo.",
        ".oGbbbMkkMbbbGo.",
        ".oGbbbMkkMbbbGo.",
        ".oGbbbMMMMbbbGo.",
        "..oGbbbbbbbbGo..",
        "..oGbbbbbbbbGo..",
        "...oGbbbbbbGo...",
        "....oGGbbGGo....",
        ".....ooGGoo.....",
        ".......oo.......",
    ],
    "chevron": [
        "................",
        ".......oo.......",
        "......oGGo......",
        ".....oGyyGo.....",
        "....oGGooGGo....",
        "...oGgo..ogGo...",
        "..ogo.oGGo.ogo..",
        "..oo.oGyyGo.oo..",
        "....oGGooGGo....",
        "...oGgo..ogGo...",
        "..ogo.oGGo.ogo..",
        "..oo.oGyyGo.oo..",
        "....oGGooGGo....",
        "...oGgo..ogGo...",
        "...oo......oo...",
        "................",
    ],
    "fight": [
        "oo............oo",
        "oMo..........oMo",
        ".oMo........oMo.",
        "..oMo......oMo..",
        "...oMo....oMo...",
        "....oMo..oMo....",
        ".....oMooMo.....",
        "......oMMo......",
        "......oMMo......",
        ".....oMooMo.....",
        "..oooMo..oMooo..",
        "..oGGo....oGGo..",
        "...oGo....oGo...",
        "..oWoGo..oGoWo..",
        ".oWo.oo..oo.oWo.",
        ".oo..........oo.",
    ],
    "banner": [
        "oooooooooooooooo",
        "oWWWWWWWWWWWWWWo",
        "oooooooooooooooo",
        ".oRRRRRRRRRRRRo.",
        ".oRMoRRRRRRoMRo.",
        ".oRoMoRRRRoMoRo.",
        ".oRRoMoRRoMoRRo.",
        ".oRRRoMooMoRRRo.",
        ".oRRRRoMMoRRRRo.",
        ".oRRRoMooMoRRRo.",
        ".oRRoGoRRoGoRRo.",
        ".oRoGoRRRRoGoRo.",
        ".oRRRRRrrRRRRRo.",
        ".oRRRRroorRRRRo.",
        ".oRRRro..orRRRo.",
        ".ooooo....ooooo.",
    ],
    "tower": [
        "................",
        "................",
        "................",
        "...o.o.o.o.o....",
        "...oSoSoSoSo....",
        "...oSSSSSSSo....",
        "...osSSSsSSo....",
        "...oSSSSSSso....",
        "...oSsSSSSSo....",
        "...oSSSkSSSo....",
        "...oSSSkSSso....",
        "...oSSSSSsSo....",
        "...osSSSSSSo....",
        "...oSSSsSSSo....",
        "...oSSSSSSSo....",
        "...ooooooooo....",
    ],
    "keep": [
        "..o.o.o.o.o.o...",
        "..oSoSoSoSoSo...",
        "..oSSSSSSSSSo...",
        "..oSSSkSSkSSo...",
        "..osSSkSSkSSo...",
        "..oSSSSSSSSso...",
        "o.o.oSSSSSSSo.o.",
        "oSoSoSSSkSSSoSo.",
        "oSSSSSsSkSSSSSo.",
        "oSSsSSSSSSSsSSo.",
        "osSSSSSSSSSSSso.",
        "oSSSSSokkoSSSSo.",
        "oSSSsSokkoSSsSo.",
        "oSSSSSokkoSSSSo.",
        "oSsSSSokkoSSSSo.",
        "oooooooooooooooo",
    ],
    "flag": [
        "o.......",
        "oRRRo...",
        "oRRRRRo.",
        "oRRRro..",
        "oro.....",
        "o.......",
        "o.......",
        "o.......",
    ],
    "flag_blue": [
        "o.......",
        "oBBBo...",
        "oBBBBBo.",
        "oBBBbo..",
        "obo.....",
        "o.......",
        "o.......",
        "o.......",
    ],
    "diamond": [
        "...o....",
        "..oyo...",
        ".oyGGo..",
        "oyGGGgo.",
        ".oGGgo..",
        "..ogo...",
        "...o....",
        "........",
    ],
    "bow": [
        "..oo....",
        "..oWo.o.",
        "...oWomo",
        "....oWmo",
        "....oWmo",
        "...oWomo",
        "..oWo.o.",
        "..oo....",
    ],
    "axe": [
        "..ooo...",
        ".oMMMo..",
        "oMMmWo..",
        "oMmoWo..",
        ".ooWo...",
        "..oWo...",
        ".oWo....",
        ".oo.....",
    ],
    "ladder": [
        "oWo.oWo.",
        "oWoooWo.",
        "oWWWWWo.",
        "oWoooWo.",
        "oWo.oWo.",
        "oWWWWWo.",
        "oWoooWo.",
        "oWo.oWo.",
    ],
}
NAMES = ["sword", "heart", "armour", "crest", "chevron", "fight", "banner", "tower", "keep", "flag", "flag_blue",
         "diamond", "bow", "axe", "ladder"]

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def build():
    img = Image.new("RGBA", (16 * len(NAMES), 16), (0, 0, 0, 0))
    for i, name in enumerate(NAMES):
        rows = ICONS[name]
        for y, line in enumerate(rows):
            for x, ch in enumerate(line):
                if ch != ".":
                    img.putpixel((i * 16 + x, y), rgb(PAL[ch]))
    return img

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "ui16", "icons.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    build().save(out)
    print("wrote", out)

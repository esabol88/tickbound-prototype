"""The captains' faces at 16x16 for the war board's roster: head and shoulders, facing out, in Mini Medieval's
colours with no tint (the company's colour is the portrait's frame, drawn by the renderer). Each matches the
captain's figure (tools/drawpeople16.py).
One row, in the order of ORDER; the renderer reads them by recruit portrait name ("portrait_" .. id).
Writes art/board16/portraits.png. Run: python tools/drawportraits16.py [png]"""
import os
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

BASE = {"o": "181229", "e": "181229", "S": "c78539", "s": "a15c34", "d": "402e2b", "m": "a15c34"}

FACES = {
    # Old Hesk, keeper of the guard: an old rimmed helm, bushy grey brows, a great pale beard, mail on the
    # shoulders over the guard's gold.
    "hesk": ({"M": "8c8a86", "N": "57525e", "H": "aea47e", "L": "dacea4", "l": "aea47e", "F": "8c8a86",
              "f": "57525e", "G": "ebb85b"}, [
        "................",
        ".....oooooo.....",
        "....oMMMMMMo....",
        "...oMMMMMNMMo...",
        "..oNNNNNNNNNNo..",
        "..oHSSSSSSSSHo..",
        "..oSHHSSSSHHSo..",
        "..oSSeSSSSeSSo..",
        "..sSSSSsSSSSSs..",
        "..oSLLSSSSLLSo..",
        "..oLLLLLLLLLLo..",
        "..oLLLlLLlLLLo..",
        "...oLLLLLLLLo...",
        ".ooFFoLLLLoFFoo.",
        "oFFfFFoLLoFFfFFo",
        "oFfFFGGooGGFFfFo",
    ]),
    # Mirel Ashdown, master of bows: dark hair under a red band, a lean face, the red scarf, a dark teal coat.
    "mirel": ({"H": "2a2942", "h": "534664", "R": "b74132", "r": "7a2849", "K": "24505f", "k": "2a2942",
               "d": "2a2942"}, [
        "................",
        ".....oooooo.....",
        "....oHHhHHHo....",
        "...oHHHHHHHHo...",
        "..oRRRRRRRRRRo..",
        "..oHHSSSSSSHHo..",
        "..oHSddSSddSHo..",
        "..oHSeSSSSeSHo..",
        "..oSSSSsSSSSSo..",
        "..oSSSSSSSSSSo..",
        "...oSSSmmSSSo...",
        "....oSSSSSSo....",
        ".....oSSSSo.....",
        "..ooRRRoooKKoo..",
        ".oRRrRRKKKKKKKo.",
        ".oRrRKKKKKKkKKo.",
    ]),
    # Aldo Vern, captain of spears: a kettle helm, a short brown beard, mail on the shoulders.
    "aldo": ({"H": "8c8a86", "h": "6f6e72", "i": "57525e", "B": "764032", "b": "402e2b", "M": "8c8a86",
              "N": "6f6e72"}, [
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHHHHhHHHo..",
        ".oiiiiiiiiiiiio.",
        "..oSSSSSSSSSSo..",
        "..oSddSSSSddSo..",
        "..oSSeSSSSeSSo..",
        "..sSSSSsSSSSSs..",
        "..oSBBSSSSBBSo..",
        "..oBBBmmmmBBBo..",
        "...oBBBBBBBBo...",
        "....oBBbbBBo....",
        "..ooNNNooNNNoo..",
        ".oMNMMNMMNMMNMo.",
        ".oMMNMMNMMNMMNo.",
    ]),
    # Tam Brennick, farmer with a pike: a wide straw hat, young, freckled, a plain shirt.
    "tam": ({"Y": "ebb85b", "y": "c78539", "H": "764032", "f": "a15c34", "C": "aea47e", "c": "6f6e72"}, [
        "....oooooooo....",
        "...oYYYYYYYYo...",
        "...oYYYYyYYYo...",
        "..oyyyyyyyyyyo..",
        "oYYYYYYYYYYYYYYo",
        ".oooHSSSSSSHooo.",
        "..oHSddSSddSHo..",
        "..oSSeSSSSeSSo..",
        "..sSfSSsSSfSSs..",
        "..oSSSSSSSSSSo..",
        "...oSSSmmSSSo...",
        "....oSSSSSSo....",
        ".....oSSSSo.....",
        "..ooCCCSSCCCoo..",
        ".oCCCCcSScCCCCo.",
        ".oCCCCCcCCCCCCo.",
    ]),
    # Bram Holloway, woodcutter of the hill farms: a knitted cap, a great red-brown beard, a checked shirt.
    "bram": ({"G": "56642e", "g": "4c5a29", "R": "764032", "r": "402e2b", "C": "7a2849", "c": "402e2b"}, [
        "................",
        "....oooooooo....",
        "...oGGGGGGGGo...",
        "..oGGgGGgGGgGo..",
        "..oggggggggggo..",
        "..oSSSSSSSSSSo..",
        "..oSddSSSSddSo..",
        "..oSSeSSSSeSSo..",
        "..sSSSSsSSSSSs..",
        "..oRRRSSSSRRRo..",
        "..oRRRRmmRRRRo..",
        "..oRRRrRRrRRRo..",
        "...oRRRRRRRRo...",
        ".ooCCoRRRRoCCoo.",
        "oCcCCCoRRoCCcCCo",
        "oCCcCCCooCCCcCCo",
    ]),
    # Sella Rook, hunter of the high passes: a brown hood, auburn hair, a scar across one cheek.
    "sella": ({"D": "764032", "d": "402e2b", "H": "a15c34", "x": "7a2849"}, [
        "................",
        ".....oooooo.....",
        "....oDDDDDDo....",
        "...oDDDDDDDDo...",
        "..oDDHHHHHHDDo..",
        "..oDHSSSSSSHDo..",
        "..oDSddSSddSDo..",
        "..oDSeSSSSeSDo..",
        "..oDSSSsSSSxDo..",
        "..oDSSSSSSxSDo..",
        "..oDdSSmmSSdDo..",
        "..oDDoSSSSoDDo..",
        "..oDDDoSSoDDDo..",
        ".oDDDDDooDDDDDo.",
        "oDDdDDDDDDDDdDDo",
        "oDDDDdDDDDdDDDDo",
    ]),
}
ORDER = ["aldo", "mirel", "tam", "hesk", "bram", "sella"]

def build():
    im = Image.new("RGBA", (16 * len(ORDER), 16), (0, 0, 0, 0))
    for i, name in enumerate(ORDER):
        pal, rows = FACES[name]
        colours = dict(BASE, **pal)
        assert len(rows) == 16, name
        for y, row in enumerate(rows):
            assert len(row) == 16, (name, y, row)
            for x, ch in enumerate(row):
                if ch != ".": im.putpixel((i * 16 + x, y), rgb(colours[ch]))
    return im

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "board16", "portraits.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    build().save(out)
    print("wrote", out)

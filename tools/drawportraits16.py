"""The captains' faces at 16x16 for the war board's roster, in Mini Medieval's colours with no tint (the company's
colour is the portrait's frame, drawn by the renderer). Each matches the captain's figure (tools/drawpeople16.py).

How they are drawn (after studying good 16 px portraits):
- the head fills the frame: hats and helms run off the top, the shoulders fill the bottom rows edge to edge;
- three-quarter view, turned to the right; light from the upper left, so the far side of the face is in shadow,
  the near ear shows, and the nose is a lit ridge with its shadow on the far side;
- four tones of skin (light, base, shade, deep), with three skin tones across the captains;
- eyes two pixels wide: a dark lid above, then the white and a coloured iris (looking right), under the brows;
- a mouth, and one mark each that tells them apart (freckles, a scar, wrinkles, a broken nose);
- each silhouette differs: a kettle helm, a headband, a straw hat, a rimmed helm, a knitted cap, a hood.
One row, in the order of ORDER; the renderer reads them by recruit portrait name ("portrait_" .. id).
Writes art/board16/portraits.png. Run: python tools/drawportraits16.py [png]"""
import os
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

# K light, S base, s shade, d deep: three skin tones on Mini Medieval's warm ramp.
TAN = {"K": "ebb85b", "S": "c78539", "s": "a15c34", "d": "764032"}
FAIR = {"K": "fff1a9", "S": "ebb85b", "s": "c78539", "d": "a15c34"}
DARK = {"K": "c78539", "S": "a15c34", "s": "764032", "d": "402e2b"}
BASE = {"o": "181229", "e": "181229", "W": "dacea4", "p": "e67a84"}  # outline, lids, eye whites, a flush

FACES = {
    # Aldo Vern, captain of spears: a kettle helm with a broad brim, a short brown beard, mail over a blue coat.
    "aldo": (TAN, {"L": "dacea4", "M": "8c8a86", "N": "6f6e72", "n": "57525e", "I": "24505f",
                   "B": "764032", "b": "402e2b", "C": "a15c34", "T": "24505f", "t": "2a2942"}, [
        "...oLLMMMMMNo...",
        "..oLMMMMMMMNNo..",
        "..oMMMMMMMMNNno.",
        ".onnnnnnnnnnnnno",
        "..oddddddddddo..",
        "..oSbbSSSSbbso..",
        ".osSeeSSSSeesdo.",
        ".osSWISSKSWIsdo.",
        "..oSSSSSKsssso..",
        "..oSCBBSSdBBdo..",
        "..oBBBBBBBBBbo..",
        "..oBBBddddBBbo..",
        "...oBBBBBBBbo...",
        ".ooMMMoBBBboNoo.",
        "oMLMMNMoooNMNNno",
        "oMMTTTTTTTTTTNno",
    ]),
    # Mirel Ashdown, master of bows: black hair under a red band, a lean fair face, the red scarf, a teal coat.
    "mirel": (FAIR, {"H": "2a2942", "h": "534664", "R": "b74132", "r": "7a2849", "I": "2a7d75", "T": "24505f", "t": "2a2942", "q": "e67146"}, [
        "....oohhHHHoo...",
        "...ohhHHHHHHHo..",
        "..ohHHHHHHHHHHo.",
        "..oRqRRRRRRRRro.",
        "..oHrrrrrrrrrHo.",
        "..oHHHSSSSHHdHo.",
        "..oHeeSSSSeesHo.",
        "..oHWISSKSWIsHo.",
        "..oHSSSSKsSsdHo.",
        "..oHSSSSSdSsdHo.",
        "...oSSSppSSsdHo.",
        "...oSSSSSSsdHHo.",
        "....odSSSsdoHHo.",
        "..ooRqRRRRRooHo.",
        ".oRqRRRrRRTTTTo.",
        "oRRRrRRTTTTTtTTo",
    ]),
    # Tam Brennick, a young farmer with a pike: a wide straw hat, freckles, a flush, a plain shirt.
    "tam": (FAIR, {"Y": "ebb85b", "y": "c78539", "L": "fff1a9", "z": "a15c34", "H": "a15c34", "h": "764032",
                   "I": "24505f", "C": "dacea4", "c": "aea47e"}, [
        "....oLLYYYYYo...",
        "...oLYYYYYYYyo..",
        "...oYYYYYYYYyo..",
        "...ozzzzzzzzzo..",
        "ooLLYYYYYYYYYyyo",
        "ozyyyyyyyyyyyyzo",
        "..oHHHHSSSHHho..",
        "..oHSeeSSSeesh..",
        "..oSSWISKSWIso..",
        "..oSpsSSKsspdo..",
        "..oSSsSSSdsSso..",
        "...oSSSddSSso...",
        "....oSSSSSdo....",
        "..oooCSSSsCooo..",
        ".oCCCCcCCcCCCco.",
        "oCCCCCcCCcCCCcco",
    ]),
    # Old Hesk, keeper of the guard: an old rimmed helm, bushy white brows, a great pale beard, wrinkles, mail
    # on the shoulders over the guard's gold.
    "hesk": (TAN, {"L": "dacea4", "M": "8c8a86", "N": "6f6e72", "n": "57525e", "I": "57525e",
                   "B": "dacea4", "b": "aea47e", "c": "8c8a86", "G": "ebb85b", "g": "c78539"}, [
        "....oLMMMMNo....",
        "...oLMMMMMMNo...",
        "..oMMMMMMMMNno..",
        "..oNNnNNnNNnno..",
        "..onSSSSSSSSdo..",
        "..oBBBsSSsBBBo..",
        ".osSeeSSSSeesdo.",
        ".osSWISSKSWIsdo.",
        "..osSdSSKssdso..",
        "..oBBBSSdsBBbo..",
        "..oBBBBBBBBBbo..",
        "..oBBbBccBbBbo..",
        "..oBBBBBBBBbbo..",
        ".ooMMBBBBBbbNoo.",
        "oMLMNoBBbbcoNNno",
        "oMMGGGGoocGGgNno",
    ]),
    # Bram Holloway, woodcutter of the hill farms: a knitted cap, dark skin, a great beard, a broken nose, a
    # checked shirt.
    "bram": (DARK, {"G": "56642e", "g": "4c5a29", "L": "7e9432", "I": "402e2b", "B": "402e2b", "b": "2a2942",
                    "C": "764032", "R": "7a2849", "r": "b74132"}, [
        "...ooooooooo....",
        "..oLLGGGGGGGo...",
        ".oLGGgGGgGGgGo..",
        ".oGGGGGGGGGGgo..",
        ".oggggggggggggo.",
        "..oSBBSSSSBBdo..",
        ".osSeeSSSSeesdo.",
        ".osSWISSKSWIsdo.",
        "..oSSSSKSsssso..",
        "..oSCCSSddCCdo..",
        "..oBCBBBBBBBbo..",
        "..oBBBddddBBbo..",
        "..oBBBBBBBBBbo..",
        ".ooRrBBBBBBbRoo.",
        "oRrRRroBBboRrRRo",
        "orRRrRRoorRRrRRo",
    ]),
    # Sella Rook, hunter of the high passes: a brown hood, auburn hair, a scar across the far cheek.
    "sella": (TAN, {"D": "764032", "U": "a15c34", "H": "b74132", "h": "7a2849", "I": "349c58",
                    "x": "7a2849", "F": "4c5a29"}, [
        "....oooooooo....",
        "...oUUUDDDDDo...",
        "..oUUDDDDDDDDo..",
        ".oUDDHHHHHHHDDo.",
        ".oUDHHHHHHHHhDo.",
        ".oDHHSSSSSSShDo.",
        ".oDHSeeSSSeehDo.",
        ".oDHSWISKSWIsDo.",
        ".oDHSSSSKsxsdDo.",
        ".oDhSSSSSdsxdDo.",
        ".oDDhSSppSsddDo.",
        ".oDDDoSSSSdoDDo.",
        "oUDDDDoSSdoDDDDo",
        "oUDDDDDooDDDDDDo",
        "oUDDFFFFFFFFDDDo",
        "oDDFFFFFFFFFFDDo",
    ]),
    # Dell Fenner, a man from a burned village: wild dark hair, stubble, soot on his cheeks, a burned grey coat.
    "dell": (TAN, {"H": "402e2b", "h": "2a2942", "I": "57525e", "x": "57525e", "z": "764032",
                   "C": "6f6e72", "c": "534664"}, [
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHhHHHHHhHo..",
        ".oHHHHHHhHHHHHo.",
        ".oHHhSSSSSHHhHo.",
        ".oHSSHHSSSHHsdo.",
        ".osSeeSSSSeesdo.",
        ".osSWISSKSWIsdo.",
        "..oSSSSSKsssso..",
        "..oSxSSSSdsxdo..",
        "..ozSSddSSzzdo..",
        "...ozzSSSzzdo...",
        "....ozzzzzdo....",
        ".ooCCCoSSSoCCoo.",
        "oCCcCCCoooCCCcCo",
        "oCcCCCxCCCCxCCco",
    ]),
    # Ruk, the thing from under the mine: grey hide, a heavy brow, small blind eyes, a wide mouth of blunt teeth.
    "ruk": ({"K": "aea47e", "S": "8c8a86", "s": "6f6e72", "d": "534664"}, {"e": "2a2942"}, [
        "...oooooooooo...",
        "..osSSSSSSSSso..",
        ".osSSKKKKKSSsso.",
        ".oSSSSSSSSSSsdo.",
        "oSSKKKSSSKKKSsdo",
        "oSeeeSSSSSeeesdo",
        "oSSWSSSSSSSWSsdo",
        "oSSSSSSKSSSSSsdo",
        "oSSSSSSKKSSSSsdo",
        "osSSSSdddSSSssdo",
        "osSoooooooooSsdo",
        "osSWoWoWoWoSssdo",
        ".osSSSSSSSSSsdo.",
        "oSSssSSSSSSssSSo",
        "oSSSSSssssSSSSSo",
        "oSSSSSSSSSSSSSSo",
    ]),
    # Hanna Barley, a baker from the valley farms: a cream kerchief over fair hair, rosy cheeks, a brown bodice
    # over a linen shift (from her sheet, 48).
    "hanna": (FAIR, {"V": "dacea4", "x": "aea47e", "H": "ebb85b", "h": "c78539", "I": "24505f",
                     "B": "764032"}, [
        "...oooooooooo...",
        "..oVVVVVVVVxVo..",
        ".oVVVVVVVVVVxVo.",
        ".oVVVxVVVVVVVxVo",
        ".oVHHHHHHHHHxVo.",
        ".oHHSSSSSSSHhVo.",
        ".oHSeeSSSSeesho.",
        ".oHSWISSKSWIsho.",
        ".ohSSSSSKssssho.",
        ".ohSppSSSdsppho.",
        "..ohSSSddSSsho..",
        "...ohSSSSSsho...",
        "....oSSSSSdo....",
        ".ooBBoWWWWoBBoo.",
        "oWWBBBWWWWBBBWWo",
        "oWWBBBBBBBBBBWWo",
    ]),
    # Hild, the smith: red hair tied back, freckles, a soot smudge, a leather apron over a linen shirt.
    "hild": (FAIR, {"H": "b74132", "h": "7a2849", "I": "349c58", "x": "402e2b", "X": "764032", "g": "6f6e72"}, [
        "...oooooooooo...",
        "..oHHHHHHHHhHo..",
        ".oHHHhHHHHHHhHo.",
        ".oHHHHHHHHHHHho.",
        ".oHhSSSSSSSHhho.",
        ".ohSSSSSSSSShho.",
        ".ohSeeSSSSeesho.",
        ".ohSWISSKSWIsho.",
        ".ohSpSpSKspssho.",
        "..oSSSSSSdgsso..",
        "..oSSSSddSSsdo..",
        "...oSSSSSSsdo...",
        "....oSSSSSdo....",
        ".ooXXoWWWWoXXoo.",
        "oWWXXXXWWXXXXWWo",
        "oWWXXXXXXXXXXWWo",
    ]),
    # Wenna, who keeps the herbs: a moss-green hood, a lined face, grey eyes, a shawl pinned at the throat.
    "wenna": (TAN, {"D": "56642e", "d": "4c5a29", "E": "7e9432", "I": "57525e", "H": "aea47e", "g": "ebb85b"}, [
        "...oooooooooo...",
        "..oEDDDDDDDDdo..",
        ".oEDDDDDDDDDDdo.",
        ".oDDDoooooooDdo.",
        ".oDDoHHHHHHHoDdo",
        ".oDoHSSSSSSSHodo",
        ".oDoSeeSSSSeesdo",
        ".oDoSWISSKSWIsdo",
        ".oDoSSsSSKsssodo",
        ".oDDoSSSSSdsodo.",
        ".oDDoSSdddSsodo.",
        ".oDDDoSSSSsoDdo.",
        "..oDDDooooodDdo.",
        ".ooDDDDDgDDDDoo.",
        "oDDdDDDDDDDDdDDo",
        "oDDDdDDDDDDdDDDo",
    ]),
    # Corran, the old soldier: grey hair cropped short, a long grey beard, a scar through one brow, a worn coat.
    "corran": (TAN, {"H": "8c8a86", "h": "6f6e72", "Z": "aea47e", "z": "8c8a86", "I": "24505f", "C": "6f6e72",
                     "c": "534664", "r": "e67a84"}, [
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHhHHHHHhHo..",
        ".oHHSSSSSSSShHo.",
        ".oHSSSSSSrSSshdo",
        ".oSSSSSSSrSSsdo.",
        ".osSeeSSSSeesdo.",
        ".osSWISSKSWIsdo.",
        "..oSSSSSKsssso..",
        "..oZZSSSSdsZZo..",
        "..oZZZddddZZzo..",
        "..oZZZZZZZZZzo..",
        "...oZZZZZZZzo...",
        ".ooCoZZZZZzoCoo.",
        "oCCcCoZZZzoCcCCo",
        "oCcCCCoZzoCCCcCo",
    ]),
}
ORDER = ["aldo", "mirel", "tam", "hesk", "bram", "sella", "dell", "ruk", "hanna", "hild", "wenna", "corran"]

def build():
    im = Image.new("RGBA", (16 * len(ORDER), 16), (0, 0, 0, 0))
    for i, name in enumerate(ORDER):
        skin, pal, rows = FACES[name]
        colours = dict(BASE, **skin)
        colours.update(pal)
        assert len(rows) == 16, name
        for y, row in enumerate(rows):
            assert len(row) == 16, (name, y, row, len(row))
            for x, ch in enumerate(row):
                if ch != ".": im.putpixel((i * 16 + x, y), rgb(colours[ch]))
    return im

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "board16", "portraits.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    build().save(out)
    print("wrote", out)

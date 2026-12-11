"""The war board's soldiers at 16x16, facing right (the renderer mirrors the host), on the big-headed plan of tools/drawpeople16.py:
head rows 0-8 (eyes with whites), body 9-12, legs 13-15. Each figure is a head, a body and a weapon laid over one another, so all
types share one build. The company's (or band's) colour is painted in three key colours (K mid, k dark,
q light) that the renderer swaps for the unit's ramp; everything else is fixed Mini Medieval colour.
Rows: spear, bow, axe, clan_spear, clan_bow, clan_axe, hound, champion. Columns: stand, step, strike.
Writes art/board16/troops.png. Run: python tools/drawtroops16.py [png]"""
import os
import sys
from PIL import Image

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

PAL = {
    "o": "181229", "e": "181229",
    "S": "c78539", "s": "a15c34", "f": "764032",     # skin, its shade, the mouth
    "v": "dacea4",                                   # the white of the eye
    "H": "8c8a86", "h": "6f6e72", "i": "57525e",      # iron helm, its shade, its rim
    "R": "2a2942", "r": "534664",                    # dark hair, its light
    "F": "aea47e", "f": "6f6e72",                    # fur, its shade
    "T": "402e2b", "B": "764032", "b": "402e2b",      # trousers, boots
    "Y": "764032",                                   # belt
    "W": "a15c34", "w": "764032",                    # wood
    "M": "c2c3c7", "m": "8c8a86",                    # steel, its shade
    "L": "fff1a9", "l": "aea47e",                    # horn, bowstring
}
KEYS = {"K": (200, 0, 200, 255), "k": (140, 0, 140, 255), "q": (255, 0, 255, 255)}

HELM = [
    "...ooooooooo....",
    "..oHHHHHHHHHo...",
    ".oHHHHHHHHhHHo..",
    "oiiiiiiiiiiiiio.",
    ".ohhhhhSSSSSSo..",
    ".ohhhSSSSSveSo..",
    ".ohhsSSSSSSSSSo.",
    "..ohhSSSSSfSo...",
    "...ooSSSSSoo....",
]
HOOD = [
    "...ooooooooo....",
    "..oKKKKKKKKKo...",
    ".oKKKKKKKqKKKo..",
    ".oKKKKKKkkSSSo..",
    ".oKKKKKkSSSSSo..",
    ".oKKKKkSSSSveSo.",
    ".oKKKkSSSSSSSSSo",
    "..oKKkSSSSSfSo..",
    "...okkkSSSSoo...",
]
CLAN = [
    "....oooooooo....",
    "...oRRRRrRRRo...",
    "..oRRrRRRRRRRo..",
    ".oRRRRRRRRSSSSo.",
    ".oRRRrRRSSSSSSo.",
    ".oRRRRRSSSSveSo.",
    ".oRRrRSSSSSSSSSo",
    "..oRRRRRRRRRRo..",
    "...oRRRRRRRo....",
]
BODY = [
    "...oKKKKKKKo....",
    "..oKqKKKKKKKo...",
    "..oKkYYYYYYYo...",
    "...okKKKKKko....",
]
CHAMP = [  # a champion of the host: a horned iron helm over the clan's dark hair and beard
    ".oo.........oo..",
    ".oLoooooooooLo..",
    "..oLHHHHHHHHLo..",
    ".oiiiiiiiiiiiio.",
    ".oRRRRRRSSSSSSo.",
    ".oRRRRRSSSSveSo.",
    ".oRRrRSSSSSSSSSo",
    "..oRRRRRRRRRRo..",
    "...oRRRRRRRo....",
]
CLAN_BODY = [
    "...oFFFFfKKo....",
    "..oFFfFFKKKKo...",
    "..oSoKYYYYYYo...",
    "...okKKKKKko....",
]
LEGS = [
    "....oTToTTo.....",
    "....oBBoBBo.....",
    "....obbbobbbo...",
]
STEP = [
    "...oTTo.oTTo....",
    "..oBBo...oBBo...",
    "..obbbo..obbbo..",
]

# Weapons: (x, y, letter) pixels, outlined automatically where they meet empty space.
def spear(strike):
    if strike:  # levelled, the point well forward
        px = [(x, 10, "W") for x in range(5, 14)] + [(14, 10, "M"), (15, 10, "M"), (14, 9, "m"), (14, 11, "m")]
        return px + [(11, 10, "S"), (12, 10, "S")]
    px = [(15, y, "W") for y in range(3, 16)] + [(15, 0, "M"), (15, 1, "M"), (15, 2, "m"), (14, 1, "m")]
    return px + [(13, 11, "S"), (14, 11, "S")]

def axe(strike):
    if strike:  # brought down in front
        px = [(x, 10, "W") for x in range(9, 14)] + [(14, 9, "M"), (14, 10, "M"), (14, 11, "M"), (15, 10, "m"),
                                                     (14, 12, "m"), (14, 8, "m")]
        return px + [(10, 10, "S"), (11, 10, "S")]
    px = [(14, y, "W") for y in range(6, 13)] + [(14, 3, "m"), (14, 4, "M"), (15, 4, "M"), (14, 5, "M"), (15, 5, "M"),
                                                 (15, 6, "m")]
    return px + [(13, 11, "S")]

def bow(strike):
    if strike:  # drawn at the chest: the string pulled back, an arrow on it
        arc = [(13, 6), (14, 7), (14, 8), (15, 9), (15, 10), (15, 11), (14, 12), (14, 13), (13, 14)]
        px = [(x, y, "W") for x, y in arc]
        px += [(x, y, "l") for x, y in ((12, 7), (11, 8), (10, 9), (10, 11), (11, 12), (12, 13))]
        px += [(x, 10, "w") for x in range(10, 15)] + [(15, 10, "M"), (10, 10, "S")]
        return px
    arc = [(13, 7), (14, 8), (14, 9), (15, 10), (15, 11), (15, 12), (14, 13), (14, 14), (13, 15)]
    px = [(x, y, "W") for x, y in arc]
    return px + [(13, y, "l") for y in range(8, 15)] + [(14, 11, "S")]

def figure(head, body, legs, weapon):
    rows = head + body + legs
    assert len(rows) == 16, len(rows)
    for r in rows: assert len(r) == 16, r
    g = [[c if c != "." else None for c in r] for r in rows]
    placed = set()
    for x, y, c in weapon:
        g[y][x] = c
        placed.add((x, y))
    for x, y in placed:  # outline the weapon's iron where it meets empty space; a bare shaft stays thin
        if g[y][x] not in ("M", "m"): continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < 16 and 0 <= ny < 16 and g[ny][nx] is None: g[ny][nx] = "o"
    return g

HOUND = [
    [
        "................",
        "................",
        "................",
        "...........oo...",
        "..........oRRo..",
        "o........oRRRRoo",
        "ro.......oRRRReo",
        ".roooooooRRRRRRo",
        ".oRRRRRRRRRRRrro",
        ".oRRrRRRRRKKKoo.",
        ".oRRRRRRRRRRo...",
        "..oRRoooooRRo...",
        "..oRo.....oRo...",
        "..oRo.....oRo...",
        "..oro.....oro...",
        "..ooo.....ooo...",
    ],
    [
        "................",
        "................",
        "................",
        "...........oo...",
        "..........oRRo..",
        ".........oRRRRoo",
        "o........oRRRReo",
        "rooooooooRRRRRRo",
        ".oRRRRRRRRRRRrro",
        ".oRRrRRRRRKKKoo.",
        ".oRRRRRRRRRRo...",
        ".oRRooooooRRRo..",
        "oRo........oRo..",
        "oRo........oRo..",
        "oro.........oro.",
        "ooo.........ooo.",
    ],
    [
        "................",
        "................",
        "................",
        "................",
        "............oo..",
        "...........oRRo.",
        "o.........oRRRRo",
        "roooooooooRRRReo",
        ".oRRRRRRRRRRRRRo",
        ".oRRrRRRRRKKKMoo",
        ".oRRRRRRRRRRo.M.",
        ".oRRooooooRRRo..",
        "oRo........oRo..",
        "oRo.........oRo.",
        "oro..........oro",
        "ooo..........ooo",
    ],
]

def types():
    out = []
    for head, body, weapon in ((HELM, BODY, spear), (HOOD, BODY, bow), (HELM, BODY, axe),
                               (CLAN, CLAN_BODY, spear), (CLAN, CLAN_BODY, bow), (CLAN, CLAN_BODY, axe),
                               (CHAMP, CLAN_BODY, axe)):
        out.append([figure(head, body, LEGS, weapon(False)), figure(head, body, STEP, weapon(False)),
                    figure(head, body, LEGS, weapon(True))])
    hound = [[[c if c != "." else None for c in r] for r in f] for f in HOUND]
    return out[:6] + [hound] + out[6:]

def build():
    rows = types()
    im = Image.new("RGBA", (16 * 3, 16 * len(rows)), (0, 0, 0, 0))
    for r, frames in enumerate(rows):
        for c, g in enumerate(frames):
            for y in range(16):
                for x in range(16):
                    ch = g[y][x]
                    if ch:
                        im.putpixel((c * 16 + x, r * 16 + y), KEYS[ch] if ch in KEYS else rgb(PAL[ch]))
    return im

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "board16", "troops.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    build().save(out)
    print("wrote", out)

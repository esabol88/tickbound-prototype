"""Everyone else at 16x16: the captains, the folk who join, the host's warriors, the cultists and the lantern
bearer. One body on the hero's plan (head rows 0-7, about 12 px wide; body rows 8-12; legs rows 13-15), dressed
per person: a head (hair, a helm, a hood, a hat), the colours of their clothes, and what they carry. Faces and
colours follow the captains' portraits (tools/drawportraits16.py). Sheets are in the layout of tools/figure16.py.
Writes art/people16/<name>.png. Run: python tools/drawpeople16.py [outdir]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # figure16, beside this file
from figure16 import build, four_way, paint, shift

# ---------------------------------------------------------------------------------------------------------
# Heads: rows 0-7, front, back and right. Letters: H hair, h its shade, S skin, s shade, e eyes, M/m iron,
# D/d hood, Y/y straw, G/g knitted cap, Z/z beard.
# ---------------------------------------------------------------------------------------------------------
HEADS = {
    "hair": ([
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHhHHHHhHo..",
        "..oHSSSSSSSSHo..",
        "..oSSeSSSSeSSo..",
        "...oSSSSSSSSo...",
        "....osSSSSso....",
    ], [
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHhHHHHhHo..",
        "..oHHHHHHHHHHo..",
        "..oHHhHHHHhHHo..",
        "...oHHHHHHHHo...",
        "....osssssso....",
    ], [
        "................",
        "....ooooooo.....",
        "...oHHHHHHHo....",
        "..oHHHhHHHHHo...",
        "..oHHHHHSSSSo...",
        "..oHHHSSSSeSo...",
        "...oHHSSSSSSSo..",
        "....oosSSSSo....",
    ]),
    "beard": ([
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHhHHHHhHo..",
        "..oHSSSSSSSSHo..",
        "..oSSeSSSSeSSo..",
        "..oZZSSSSSSZZo..",
        "...oZZZZZZZZo...",
    ], [
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHhHHHHhHo..",
        "..oHHHHHHHHHHo..",
        "..oHHhHHHHhHHo..",
        "...oHHHHHHHHo...",
        "....osssssso....",
    ], [
        "................",
        "....ooooooo.....",
        "...oHHHHHHHo....",
        "..oHHHhHHHHHo...",
        "..oHHHHHSSSSo...",
        "..oHHHSSSSeSo...",
        "..oHHSSZZZZZSo..",
        "...ooZZZZZZZo...",
    ]),
    "kettle": ([  # a round iron helm with a brim
        "................",
        "....oooooooo....",
        "...oMMMMMMMMo...",
        "..oMMMMMMmMMMo..",
        ".ommmmmmmmmmmmo.",
        "..oSSeSSSSeSSo..",
        "..oSZZSSSSZZSo..",
        "...oZZZZZZZZo...",
    ], [
        "................",
        "....oooooooo....",
        "...oMMMMMMMMo...",
        "..oMMMMMMmMMMo..",
        ".ommmmmmmmmmmmo.",
        "..oHHHHHHHHHHo..",
        "..oHHHHhHHHHHo..",
        "...osssssssso...",
    ], [
        "................",
        "....ooooooo.....",
        "...oMMMMMMMo....",
        "..oMMMMMMmMMo...",
        ".ommmmmmmmmmmo..",
        "..oHHHSSSSeSo...",
        "..oHHSSSZZZZSo..",
        "...ooZZZZZZZo...",
    ]),
    "spike": ([  # the host's tall iron cap with a nose guard, a dark beard under it
        ".......oo.......",
        ".....ooMMoo.....",
        "....oMMMMmMo....",
        "...oMMMMMMmMo...",
        "..ommmmMmmmmmo..",
        "..oSSeSmSSeSSo..",
        "..oZZSSSSSSZZo..",
        "...oZZZZZZZZo...",
    ], [
        ".......oo.......",
        ".....ooMMoo.....",
        "....oMMMMmMo....",
        "...oMMMMMMmMo...",
        "..ommmmmmmmmmo..",
        "..oHHHHHHHHHHo..",
        "...oHHHHHHHHo...",
        "....osssssso....",
    ], [
        "......oo........",
        "....ooMMoo......",
        "...oMMMMmMo.....",
        "..oMMMMMMmMo....",
        "..ommmmmmmmmo...",
        "..oHHHSSSmeSo...",
        "..oHHSSZZZZZSo..",
        "...ooZZZZZZZo...",
    ]),
    "hood": ([
        ".....oooooo.....",
        "....oDDDDDDo....",
        "...oDDDDDDDDo...",
        "..oDDHHHHHHDDo..",
        "..oDHSSSSSSHDo..",
        "..oDSeSSSSeSDo..",
        "..oDdSSSSSSdDo..",
        "...oDDoSSoDDo...",
    ], [
        ".....oooooo.....",
        "....oDDDDDDo....",
        "...oDDDDDDDDo...",
        "..oDDDDDDDDDDo..",
        "..oDDDDdDDDDDo..",
        "..oDDDDdDDDDDo..",
        "..oDDDDdDDDDDo..",
        "...oDDDdDDDDo...",
    ], [
        "....oooooo......",
        "...oDDDDDDo.....",
        "..oDDDDDDDDo....",
        "..oDDDDDHHHDo...",
        "..oDDDDHSSSSo...",
        "..oDDDDdSSeSo...",
        "..oDDDDdSSSSSo..",
        "...oDDDDosSSo...",
    ]),
    "cowl": ([  # a deep hood: no face, two pale eyes in the dark
        ".....oooooo.....",
        "....oDDDDDDo....",
        "...oDDDDDDDDo...",
        "..oDDdddddDDDo..",
        "..oDdddddddDDo..",
        "..oDdEddddEdDo..",
        "..oDDddddddDDo..",
        "...oDDDddDDDo...",
    ], [
        ".....oooooo.....",
        "....oDDDDDDo....",
        "...oDDDDDDDDo...",
        "..oDDDDDDDDDDo..",
        "..oDDDDdDDDDDo..",
        "..oDDDDdDDDDDo..",
        "..oDDDDdDDDDDo..",
        "...oDDDdDDDDo...",
    ], [
        "....oooooo......",
        "...oDDDDDDo.....",
        "..oDDDDDDDDo....",
        "..oDDDDDDdddo...",
        "..oDDDDdddddo...",
        "..oDDDDddddEo...",
        "..oDDDDdddddo...",
        "...oDDDDDddo....",
    ]),
    "straw": ([  # a wide straw hat
        "....oooooooo....",
        "...oYYYYYYYYo...",
        "..oyyyyyyyyyyo..",
        "oYYYYYYYYYYYYYYo",
        ".oooHSSSSSSHooo.",
        "..oHSeSSSSeSHo..",
        "...oSSSSSSSSo...",
        "....osSSSSso....",
    ], [
        "....oooooooo....",
        "...oYYYYYYYYo...",
        "..oyyyyyyyyyyo..",
        "oYYYYYYYYYYYYYYo",
        ".oooHHHHHHHHooo.",
        "..oHHHHHHHHHHo..",
        "...oHHHHHHHHo...",
        "....osssssso....",
    ], [
        "...oooooooo.....",
        "..oYYYYYYYYo....",
        ".oyyyyyyyyyyo...",
        "oYYYYYYYYYYYYYo.",
        ".oooHHHSSSSooo..",
        "...oHHSSSeSo....",
        "...oHHSSSSSSo...",
        "....oosSSSo.....",
    ]),
    "knit": ([  # a knitted cap over a great beard
        "................",
        "....oooooooo....",
        "...oGGGGGGGGo...",
        "..oGGgGGgGGgGo..",
        "..oggggggggggo..",
        "..oSSeSSSSeSSo..",
        "..oZZZSSSSZZZo..",
        "...oZZZZZZZZo...",
    ], [
        "................",
        "....oooooooo....",
        "...oGGGGGGGGo...",
        "..oGGgGGgGGgGo..",
        "..oggggggggggo..",
        "..oZZZZZZZZZZo..",
        "...oZZZzZZZZo...",
        "....osssssso....",
    ], [
        "................",
        "....ooooooo.....",
        "...oGGGGGGGo....",
        "..oGGgGGgGGGo...",
        "..ogggggggggo...",
        "..oZZSSSSeSo....",
        "..oZZSZZZZZSo...",
        "...ooZZZZZZZo...",
    ]),
}

HEADS.update({
    "warden": ([  # Hesk: an old iron helm with a rim over a mail hood, and a great pale beard
        "................",
        "....oooooooo....",
        "...oMMMMMMMMo...",
        "..oMMMMMNMMMMo..",
        "..oNNNNNNNNNNo..",
        "..oMSeSSSSeSMo..",
        "..oMZZSSSSZZMo..",
        "...oZZZZZZZZo...",
    ], [
        "................",
        "....oooooooo....",
        "...oMMMMMMMMo...",
        "..oMMMMMNMMMMo..",
        "..oNNNNNNNNNNo..",
        "..oMMMMmMMMMMo..",
        "...oMMMMmMMMo...",
        "....ommmmmmo....",
    ], [
        "................",
        "....ooooooo.....",
        "...oMMMMMMMo....",
        "..oMMMMMMNMMo...",
        "..oNNNNNNNNNNo..",
        "..oMMMMSSSeSo...",
        "..oMMMSZZZZZZo..",
        "...ooZZZZZZZo...",
    ]),
    "tied": ([  # Mirel: dark hair under a red band, tied back in a tail
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHhHHHHhHo..",
        "..oRRRRRRRRRRo..",
        "..oSSeSSSSeSSo..",
        "...oSSSSSSSSo...",
        "....osSSSSso....",
    ], [
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oHHHhHHHHhHo..",
        "..oRRRRRRRRRRo..",
        "..oHHHHhHHHHHo..",
        "...oHHHHHHHHo...",
        "....ooHHHHoo....",
    ], [
        "................",
        "....ooooooo.....",
        "...oHHHHHHHo....",
        "..oHHHhHHHHHo...",
        ".roRRRRRRRRRo...",
        "rRoHHHSSSSeSo...",
        ".o.oHHSSSSSSSo..",
        "....oosSSSSo....",
    ]),
})

# ---------------------------------------------------------------------------------------------------------
# The body: rows 8-15. U tunic, u its shade, A sleeves, L belt, S hands, T legs, t shade, B boots, b shade.
# ---------------------------------------------------------------------------------------------------------
BODY_FRONT = [
    "..oAUUUUUUUUAo..",
    ".oAAUUuUUuUUAAo.",
    ".oSoUULLLLUUoSo.",
    "..ooUUUUUUUUoo..",
    "...oUUuUUuUUo...",
    "...oTTo..oTTo...",
    "...oBBo..oBBo...",
    "...obbo..obbo...",
]
BODY_BACK = [
    "..oAUUUUUUUUAo..",
    ".oAAUUUUUUUUAAo.",
    ".oSoUULLLLUUoSo.",
    "..ooUUUUUUUUoo..",
    "...oUUuUUuUUo...",
    "...oTTo..oTTo...",
    "...oBBo..oBBo...",
    "...obbo..obbo...",
]
BODY_RIGHT = [
    "....oUUUUUo.....",
    "...oUUUAAUo.....",
    "...oUUUASUo.....",
    "...oULLLLLo.....",
    "...oUUUUUUo.....",
    "....oTToTTo.....",
    "....oBBooBBo....",
    "....obbbobbbo...",
]
STRIDE = [  # the side view's rows 11-15 mid-step
    "...oULLLLLo.....",
    "...oUUUUUUUo....",
    "..ooTTo.oTTo....",
    "..oBBo...oBBo...",
    ".obbbo...obbbo..",
]
PASSING = [
    "...oULLLLLo.....",
    "...oUUUUUUo.....",
    "....oTTTTo......",
    "....oBBBBo......",
    "....obbbbbo.....",
]
# Builds: the same clothes on a broader or a slighter frame, so people differ by shape as well as colour.
BROAD_FRONT = [
    ".oAAUUUUUUUUAAo.",
    "oAAUUUuUUuUUUAAo",
    "oSoUUULLLLUUUoSo",
    ".ooUUUUUUUUUUoo.",
    "..oUUUuUUuUUUo..",
    "..oTTTo..oTTTo..",
    "..oBBBo..oBBBo..",
    "..obbbo..obbbo..",
]
BROAD_BACK = [l.replace("u", "U") if i in (0, 1) else l for i, l in enumerate(BROAD_FRONT)]
BROAD_RIGHT = [
    "....oUUUUUUo....",
    "...oUUUUAAUo....",
    "...oUUUUASUo....",
    "...oUULLLLLo....",
    "...oUUUUUUUo....",
    "....oTTToTTo....",
    "....oBBBooBBo...",
    "....obbbbobbbo..",
]
BROAD_STRIDE = [
    "...oUULLLLLo....",
    "...oUUUUUUUUo...",
    "..ooTTTo.oTTo...",
    "..oBBBo...oBBo..",
    ".obbbbo...obbbo.",
]
BROAD_PASS = [
    "...oUULLLLLo....",
    "...oUUUUUUUo....",
    "....oTTTTTo.....",
    "....oBBBBBo.....",
    "....obbbbbbo....",
]
SLIGHT_FRONT = [
    "...oAUUUUUUAo...",
    "..oAAUuUUuUAAo..",
    "..oSoULLLLUoSo..",
    "...ooUUUUUUoo...",
    "....oUuUUuUo....",
    "....oTo..oTo....",
    "....oBo..oBo....",
    "....obo..obo....",
]
SLIGHT_BACK = [l.replace("u", "U") if i in (0, 1) else l for i, l in enumerate(SLIGHT_FRONT)]
SLIGHT_RIGHT = [
    ".....oUUUUo.....",
    "....oUUAAUo.....",
    "....oUUASUo.....",
    "....oULLLLo.....",
    "....oUUUUUo.....",
    ".....oToTo......",
    ".....oBooBo.....",
    ".....obbobbo....",
]
SLIGHT_STRIDE = [
    "....oULLLLo.....",
    "....oUUUUUUo....",
    "...ooTo.oTo.....",
    "...oBo...oBo....",
    "..obbo...obbo...",
]
SLIGHT_PASS = [
    "....oULLLLo.....",
    "....oUUUUUo.....",
    ".....oTTTo......",
    ".....oBBBo......",
    ".....obbbbo.....",
]

# A long coat or robe to the ankles: the legs show only below it.
ROBE_FRONT = [
    "..oAUUUUUUUUAo..",
    ".oAAUUuUUuUUAAo.",
    ".oSoUULLLLUUoSo.",
    "..oUUUUuUUUUUo..",
    "..oUUUuUUuUUUo..",
    "..oUUuUUUUuUUo..",
    "...ooBBooBBoo...",
    "....obbo.obbo...",
]
ROBE_RIGHT = [
    "....oUUUUUo.....",
    "...oUUUAAUo.....",
    "...oUUUASUo.....",
    "...oULLLLLo.....",
    "..oUUUUuUUUo....",
    "..oUUuUUUuUo....",
    "...ooBBooBBo....",
    "....obbbobbbo...",
]
ROBE_STRIDE = [
    "...oULLLLLo.....",
    "..oUUUUuUUUo....",
    ".oUUuUUUUuUUo...",
    "..oBBooooBBo....",
    ".obbbo...obbbo..",
]
ROBE_PASS = [
    "...oULLLLLo.....",
    "..oUUUUuUUUo....",
    "..oUUuUUUuUo....",
    "....ooBBBoo.....",
    "....obbbbbo.....",
]

# ---------------------------------------------------------------------------------------------------------
# What they carry, painted over every frame of a direction: { (x, y): letter }. W wood, w its shade, M iron,
# q bowstring, Y/y lantern light, K a staff's bone head.
# ---------------------------------------------------------------------------------------------------------
def column(x, y0, y1, ch):
    return {(x, y): ch for y in range(y0, y1 + 1)}

def gear(kind):
    """(front, back, right) marks for what a figure carries."""
    if kind in ("spear", "pike"):
        top = 0 if kind == "pike" else 1
        f = column(14, top + 2, 14, "w"); f.update({(14, top): "M", (14, top + 1): "M"})
        b = column(1, top + 2, 14, "w"); b.update({(1, top): "M", (1, top + 1): "M"})
        r = column(13, top + 2, 14, "w"); r.update({(13, top): "M", (13, top + 1): "M"})
        if kind == "pike":
            for m in (f, b, r):  # a longer blade, and a crossbar under it
                xs = [x for (x, y) in m]
                x = xs[0]
                m[(x, 2)] = "M"; m[(x - 1, 3)] = "w"; m[(x + 1, 3)] = "w" if x < 15 else "w"
        return f, b, r
    if kind == "axe":
        f = column(14, 7, 13, "w"); f.update({(14, 6): "M", (15, 6): "M", (15, 7): "M", (15, 8): "M", (13, 6): "M"})
        b = column(1, 7, 13, "w"); b.update({(1, 6): "M", (0, 6): "M", (0, 7): "M", (0, 8): "M", (2, 6): "M"})
        r = column(12, 6, 13, "w"); r.update({(12, 5): "M", (13, 5): "M", (13, 6): "M", (13, 7): "M", (11, 5): "M"})
        return f, b, r
    if kind == "bow":
        f = {(1, 4): "w", (0, 5): "W", (0, 6): "W", (0, 7): "W", (0, 8): "W", (0, 9): "W", (0, 10): "W",
             (0, 11): "W", (1, 12): "w"}
        f.update(column(1, 5, 11, "q"))
        b = {(13, 6): "w", (14, 6): "w", (13, 7): "W", (14, 7): "W", (13, 8): "W", (14, 8): "w", (12, 9): "W",
             (12, 5): "q"}  # a quiver across the back
        r = {(12, 3): "w", (13, 4): "W", (14, 5): "W", (14, 6): "W", (14, 7): "W", (14, 8): "W", (14, 9): "W",
             (14, 10): "W", (13, 11): "W", (12, 12): "w"}
        r.update(column(12, 4, 11, "q"))
        return f, b, r
    if kind == "lantern":
        f = {(13, 11): "M", (13, 12): "Y", (14, 12): "y", (13, 13): "M", (12, 12): "y"}
        b = {(2, 11): "M", (2, 12): "Y", (1, 12): "y", (2, 13): "M", (3, 12): "y"}
        r = {(10, 11): "M", (10, 12): "Y", (11, 12): "y", (10, 13): "M", (9, 12): "y"}
        return f, b, r
    if kind == "staff":
        f = column(14, 3, 14, "w"); f.update({(14, 1): "K", (14, 2): "K", (13, 1): "K", (15, 1): "K"})
        b = column(1, 3, 14, "w"); b.update({(1, 1): "K", (1, 2): "K", (0, 1): "K", (2, 1): "K"})
        r = column(12, 3, 14, "w"); r.update({(12, 1): "K", (12, 2): "K", (11, 1): "K", (13, 1): "K"})
        return f, b, r
    if kind == "hammer":
        f = column(14, 8, 13, "w"); f.update({(13, 6): "M", (14, 6): "M", (15, 6): "M", (13, 7): "M", (14, 7): "M", (15, 7): "M"})
        b = column(1, 8, 13, "w"); b.update({(0, 6): "M", (1, 6): "M", (2, 6): "M", (0, 7): "M", (1, 7): "M", (2, 7): "M"})
        r = column(12, 7, 13, "w"); r.update({(11, 5): "M", (12, 5): "M", (13, 5): "M", (11, 6): "M", (12, 6): "M", (13, 6): "M"})
        return f, b, r
    if kind == "basket":
        f = {(12, 11): "W", (13, 11): "W", (14, 11): "W", (12, 12): "w", (13, 12): "W", (14, 12): "w", (13, 10): "j"}
        b = {(1, 11): "W", (2, 11): "W", (3, 11): "W", (1, 12): "w", (2, 12): "W", (3, 12): "w"}
        r = {(10, 11): "W", (11, 11): "W", (12, 11): "W", (10, 12): "w", (11, 12): "W", (12, 12): "w", (11, 10): "j"}
        return f, b, r
    if kind == "sword":  # a sword held up, and a round shield with the guard's cross
        f = column(14, 3, 9, "M"); f.update({(14, 2): "q", (13, 10): "L", (14, 10): "L", (15, 10): "L", (14, 11): "w"})
        f.update({(0, 9): "C", (1, 9): "C", (2, 9): "C", (0, 10): "C", (1, 10): "R", (2, 10): "C", (0, 11): "R",
                  (1, 11): "R", (2, 11): "R", (0, 12): "C", (1, 12): "R", (2, 12): "C", (1, 13): "c"})
        b = {(5, 8): "c", (6, 8): "C", (7, 8): "C", (8, 8): "C", (9, 8): "C", (10, 8): "c", (5, 9): "C", (6, 9): "C",
             (7, 9): "R", (8, 9): "R", (9, 9): "C", (10, 9): "C", (5, 10): "R", (6, 10): "R", (7, 10): "R", (8, 10): "R",
             (9, 10): "R", (10, 10): "R", (5, 11): "c", (6, 11): "C", (7, 11): "R", (8, 11): "R", (9, 11): "C",
             (10, 11): "c"}
        b.update(column(1, 4, 9, "M")); b.update({(0, 10): "L", (1, 10): "L", (2, 10): "L", (1, 11): "w"})
        r = column(13, 2, 8, "M"); r.update({(13, 1): "q", (12, 9): "L", (13, 9): "L", (14, 9): "L", (13, 10): "w"})
        return f, b, r
    if kind == "longbow":  # a bow as tall as she is, and the tail of her band
        f = {(1, 1): "w", (1, 14): "w"}
        f.update(column(0, 2, 13, "W")); f.update(column(1, 2, 13, "q"))
        b = {(13, 6): "w", (14, 6): "w", (13, 7): "W", (14, 7): "W", (13, 8): "W", (14, 8): "w", (12, 9): "W",
             (12, 5): "q", (7, 8): "R", (8, 8): "r", (7, 9): "R"}
        r = {(12, 1): "w", (13, 2): "W", (12, 14): "w", (13, 13): "W"}
        r.update(column(14, 3, 12, "W")); r.update(column(12, 2, 13, "q"))
        return f, b, r
    return {}, {}, {}

BASE_PAL = {"S": "c78539", "s": "a15c34", "e": "181229", "M": "8c8a86", "m": "534664", "W": "a15c34",
            "w": "764032", "q": "aea47e", "Y": "fff1a9", "y": "ebb85b", "K": "aea47e", "E": "e67a84", "j": "7e9432"}

# ---------------------------------------------------------------------------------------------------------
# The people: head, robe or not, gear, and colours.
# ---------------------------------------------------------------------------------------------------------
PEOPLE = {
    # Captains (data/recruits.lua), as in their portraits: the same skin (fair, tan or dark), hair and colours.
    "aldo": ("kettle", False, "spear", {"M": "8c8a86", "m": "57525e", "H": "764032", "Z": "764032",
             "U": "24505f", "u": "2a2942", "A": "8c8a86", "L": "764032", "T": "534664", "t": "2a2942",
             "B": "764032", "b": "402e2b"}),
    "hesk": ("warden", False, "sword", {"M": "8c8a86", "m": "534664", "N": "57525e", "Z": "dacea4", "z": "aea47e",
             "U": "ebb85b", "u": "c78539", "A": "8c8a86", "L": "764032",
             "T": "534664", "t": "2a2942", "B": "402e2b", "b": "2a2942", "C": "dacea4", "c": "aea47e",
             "R": "b74132"}),
    "mirel": ("tied", True, "longbow", {"S": "ebb85b", "s": "c78539", "H": "2a2942", "h": "534664", "R": "b74132", "r": "7a2849",
              "U": "24505f", "u": "2a2942", "A": "b74132", "L": "402e2b", "B": "402e2b", "b": "2a2942"}),
    "tam": ("straw", False, "pike", {"S": "ebb85b", "s": "c78539", "Y": "ebb85b", "y": "c78539", "H": "764032", "U": "aea47e", "u": "6f6e72",
            "A": "aea47e", "L": "764032", "T": "56642e", "t": "4c5a29", "B": "764032", "b": "402e2b"}),
    "bram": ("knit", False, "axe", {"S": "a15c34", "s": "764032", "G": "56642e", "g": "4c5a29", "Z": "402e2b", "z": "2a2942", "U": "7a2849",
             "u": "402e2b", "A": "7a2849", "L": "402e2b", "T": "534664", "t": "2a2942", "B": "764032",
             "b": "402e2b"}),
    "sella": ("hood", False, "bow", {"D": "764032", "d": "402e2b", "H": "b74132", "U": "56642e", "u": "4c5a29",
              "A": "764032", "L": "402e2b", "T": "764032", "t": "402e2b", "B": "402e2b", "b": "2a2942"}),
    # Folk (data/folk.lua).
    "hild": ("hair", False, "hammer", {"H": "b74132", "h": "7a2849", "S": "ebb85b", "s": "c78539",
             "U": "764032", "u": "402e2b", "A": "ebb85b", "L": "402e2b", "T": "534664", "t": "2a2942",
             "B": "402e2b", "b": "2a2942"}),
    "wenna": ("hood", True, "basket", {"D": "56642e", "d": "4c5a29", "H": "aea47e", "U": "6f6e72", "u": "534664",
              "A": "56642e", "L": "a15c34", "B": "764032", "b": "402e2b"}),
    "corran": ("beard", False, "spear", {"H": "8c8a86", "h": "6f6e72", "Z": "aea47e", "z": "8c8a86",
               "U": "6f6e72", "u": "534664", "A": "8c8a86", "L": "764032", "T": "534664", "t": "2a2942",
               "B": "764032", "b": "402e2b"}),
    # The host (data/actors.lua): blood-red wool under hides and iron.
    "host_spearman": ("spike", False, "spear", {"M": "6f6e72", "m": "534664", "H": "402e2b", "Z": "402e2b",
                      "U": "7a2849", "u": "3a1b40", "A": "a15c34", "L": "402e2b", "T": "534664", "t": "2a2942",
                      "B": "402e2b", "b": "2a2942"}),
    "host_axeman": ("beard", False, "axe", {"H": "402e2b", "h": "2a2942", "Z": "402e2b", "S": "c78539",
                    "U": "a15c34", "u": "764032", "A": "c78539", "L": "7a2849", "T": "7a2849", "t": "3a1b40",
                    "B": "402e2b", "b": "2a2942"}),
    "host_bowman": ("hood", False, "bow", {"D": "7a2849", "d": "3a1b40", "H": "402e2b", "U": "764032",
                    "u": "402e2b", "A": "7a2849", "L": "402e2b", "T": "534664", "t": "2a2942", "B": "402e2b",
                    "b": "2a2942"}),
    # The ash cultist and the lantern bearer (the crypt).
    "cultist": ("cowl", True, "staff", {"D": "57525e", "d": "2a2942", "U": "57525e", "u": "3a3550",
                "A": "57525e", "L": "b74132", "B": "2a2942", "b": "181229", "E": "e67146"}),
    "bearer": ("hair", False, "lantern", {"H": "aea47e", "h": "6f6e72", "U": "24505f", "u": "2a2942",
               "A": "2a7d75", "L": "764032", "T": "534664", "t": "2a2942", "B": "764032", "b": "402e2b"}),
}

REACH = {(12, 9): "S", (13, 9): "S", (14, 9): "o", (12, 8): "o", (13, 8): "o", (12, 10): "o", (13, 10): "o"}

# Who is built how (everyone else is of middling build). stooped: the old lean their heads forward.
BUILD = {"bram": "broad", "hild": "broad", "hesk": "broad", "host_axeman": "broad", "corran": "broad",
         "tam": "slight", "sella": "slight", "host_bowman": "slight", "bearer": "slight"}
STOOPED = {"hesk", "corran", "bearer"}

def sheet(head, robe, kind, colours, name=None):
    hf, hb, hr = HEADS[head]
    build_ = BUILD.get(name)
    legs = (3, 6, 9, 12)
    if robe:
        front, back, right = hf + ROBE_FRONT, hb + ROBE_FRONT, hr + ROBE_RIGHT
        stride, passing = ROBE_STRIDE, ROBE_PASS
    elif build_ == "broad":
        front, back, right = hf + BROAD_FRONT, hb + BROAD_BACK, hr + BROAD_RIGHT
        stride, passing, legs = BROAD_STRIDE, BROAD_PASS, (2, 6, 9, 13)
    elif build_ == "slight":
        front, back, right = hf + SLIGHT_FRONT, hb + SLIGHT_BACK, hr + SLIGHT_RIGHT
        stride, passing, legs = SLIGHT_STRIDE, SLIGHT_PASS, (4, 6, 9, 11)
    else:
        front, back, right = hf + BODY_FRONT, hb + BODY_BACK, hr + BODY_RIGHT
        stride, passing = STRIDE, PASSING
    if name in STOOPED:  # the head a pixel forward over the chest in the side view
        right = shift(right, 1, range(0, 8))
    rows = four_way(front, back, right, stride, passing, legs, 9, "S", REACH, "s")
    marks = gear(kind)
    rows = [[paint(g, marks[r]) for g in frames] for r, frames in enumerate(rows)]
    pal = dict(BASE_PAL); pal.update(colours)
    for up in "HZDGYUTB":  # a shade not given is the colour itself
        if up in pal and up.lower() not in colours and up.lower() not in BASE_PAL: pal[up.lower()] = pal[up]
    pal.setdefault("h", pal.get("H", "402e2b")); pal.setdefault("z", pal.get("Z", "402e2b"))
    return build(rows, pal)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/people16"
    os.makedirs(out, exist_ok=True)
    for name, (head, robe, kind, colours) in PEOPLE.items():
        sheet(head, robe, kind, colours, name).save(os.path.join(out, name + ".png"))
    print("wrote", len(PEOPLE), "sheets to", out + ":", ", ".join(PEOPLE))

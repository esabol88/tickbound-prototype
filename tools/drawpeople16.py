"""Everyone else at 16x16: the captains, the folk who join, the host's warriors, the cultists and the lantern
bearer. Big heads, after the user's reference sheets: the head takes rows 1-9 (14 px wide), so a face has room for
eyes with whites and irises, brows, a flush and a mouth, as in the portraits (tools/drawportraits16.py); the body
takes rows 10-13 and the legs rows 14-15. Builds differ (middling, broad, slight, robed), and so do heads: hair, a
beard, a kettle helm, a spiked cap, a hood, a cowl, a straw hat, a knitted cap, a rimmed helm, a headband.
Sheets are in the layout of tools/figure16.py (rows down, up, right; idle, walk x4, lunge, hurt).
Writes art/people16/<name>.png. Run: python tools/drawpeople16.py [outdir]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # figure16, beside this file
from figure16 import build, four_way, paint

# ---------------------------------------------------------------------------------------------------------
# Heads: rows 0-9, front, back and right. Faces: F skin light, S skin, s shade, f deep (mouth, nostril),
# e lids, v eye white, i iris, p flush. H hair, h its shade, Z/z beard, M/m iron with N its shine,
# D/d hood, Y/y straw, G/g knitted cap with K its light, R/r band, E eyes glowing in a cowl.
# ---------------------------------------------------------------------------------------------------------
FACE_FRONT = [  # rows 5-9 of a bare head; hair (H) frames it
    ".oHHFSSSSSSSHHo.",
    ".oHSeeSSSSeeSHo.",
    ".oHSviSSSSivSHo.",
    ".osSpSSSSSSpSso.",
    "..osSSSffSSSso..",
]
FACE_RIGHT = [
    ".oHHHHHHFSSSHHo.",
    ".oHHHHHFSSSeeSo.",
    ".oHHsHHSSSSviSo.",
    ".oHHssHSSSSpSSSo",
    "..oHHHsSSSSfSo..",
]
HAIR_TOP = [
    "................",
    "....oooooooo....",
    "...oHHHHHHhHo...",
    "..oHHhHHHHHHHo..",
    ".oHHHHHHHHHHHHo.",
]
HAIR_TOP_RIGHT = [
    "................",
    "....ooooooo.....",
    "...oHHHHHHHoo...",
    "..oHHHhHHHHHHo..",
    ".oHHHHHHHHhHHHo.",
]
BACK_HAIR = [
    ".oHHHhHHHHhHHHo.",
    ".oHHHHHHHHHHHHo.",
    ".oHHhHHHHHHhHHo.",
    ".osHHHHHHHHHHso.",
    "..oHHHHHHHHHHo..",
]
BEARD_FRONT = [  # rows 8-9 under a bare face: a moustache and a beard
    ".oZSSZZZZZZSSZo.",
    "..oZZZZZZZZZZo..",
]
BEARD_RIGHT = [
    ".oHHZZZSSSZZSSSo",
    "..oHZZZZZZZZZo..",
]

HEADS = {
    "hair": (HAIR_TOP + FACE_FRONT, HAIR_TOP + BACK_HAIR, HAIR_TOP_RIGHT + FACE_RIGHT),
    "beard": (HAIR_TOP + FACE_FRONT[:3] + BEARD_FRONT, HAIR_TOP + BACK_HAIR, HAIR_TOP_RIGHT + FACE_RIGHT[:3] + BEARD_RIGHT),
    "kettle": ([  # Aldo: a round iron helm with a broad brim, a short beard
        "................",
        "....oooooooo....",
        "...oNMMMMMMMo...",
        "..oNMMMMMMMmMo..",
        "..oMMMMMMMMmmo..",
        "ommmmmmmmmmmmmmo",
        ".oSSeeSSSSeeSso.",
        ".oSSviSSSSivSso.",
        ".oZSSZZZZZZSSZo.",
        "..oZZZZZZZZZZo..",
    ], [
        "................",
        "....oooooooo....",
        "...oNMMMMMMMo...",
        "..oNMMMMMMMmMo..",
        "..oMMMMMMMMmmo..",
        "ommmmmmmmmmmmmmo",
        ".oHHHHHHHHHHHHo.",
        ".oHHhHHHHHHhHHo.",
        ".osHHHHHHHHHHso.",
        "..oHHHHHHHHHHo..",
    ], [
        "................",
        "...ooooooooo....",
        "..oNMMMMMMMMo...",
        ".oNMMMMMMMMmMo..",
        ".oMMMMMMMMMmmo..",
        "ommmmmmmmmmmmmmo",
        ".oHHHsSSSSSeeSo.",
        ".oHHsfSSSSSviSo.",
        ".oZZZZSSSZZSSSSo",
        "..oZZZZZZZZZZo..",
    ]),
    "spike": ([  # the host's tall iron cap with a nose guard, a dark beard under it
        ".......oo.......",
        "......oNMo......",
        ".....oNMMmo.....",
        "....oNMMMMmo....",
        "...oMMMMMMMmo...",
        ".ommmmmMmmmmmmo.",
        ".oSSeeSmSSeeSso.",
        ".oSSviSmSSivSso.",
        ".oZSSZZZZZZSSZo.",
        "..oZZZZZZZZZZo..",
    ], [
        ".......oo.......",
        "......oNMo......",
        ".....oNMMmo.....",
        "....oNMMMMmo....",
        "...oMMMMMMMmo...",
        ".ommmmmmmmmmmmo.",
        ".oHHHHHHHHHHHHo.",
        ".oHHhHHHHHHhHHo.",
        ".osHHHHHHHHHHso.",
        "..oHHHHHHHHHHo..",
    ], [
        "........oo......",
        ".......oNMo.....",
        "......oNMMmo....",
        ".....oNMMMMmo...",
        "...ooMMMMMMMmo..",
        ".ommmmmmmmmmmmo.",
        ".oHHHsSSSSSeemo.",
        ".oHHsfSSSSSvimo.",
        ".oZZZZSSSZZSSSSo",
        "..oZZZZZZZZZZo..",
    ]),
    "hood": ([
        "................",
        "....oooooooo....",
        "...oDDDDDDDDo...",
        "..oDDDDDDDDDdo..",
        ".oDDDHHHHHHDDdo.",
        ".oDDHSSSSSSHDdo.",
        ".oDHSeeSSeeSHdo.",
        ".oDHSviSSivSHdo.",
        ".oDdSpSSSSpSddo.",
        "..oDdSSffSSdDo..",
    ], [
        "................",
        "....oooooooo....",
        "...oDDDDDDDDo...",
        "..oDDDDDDDDDdo..",
        ".oDDDDDDDDDDDdo.",
        ".oDDDDDdDDDDDdo.",
        ".oDDDDDdDDDDDdo.",
        ".oDDDDDdDDDDDdo.",
        ".oDDDDDdDDDDddo.",
        "..oDDDDdDDDDdo..",
    ], [
        "................",
        "...ooooooo......",
        "..oDDDDDDDoo....",
        ".oDDDDDDDDDDo...",
        ".oDDDDDDDHHHHDo.",
        ".oDDDDDDHSSSSHo.",
        ".oDDdDDDSSSeeSo.",
        ".oDDdDDDSSSviSo.",
        ".oDDDdDDSSSSSSSo",
        "..oDDDDdoSSfSo..",
    ]),
    "cowl": ([  # a deep hood: no face, two pale eyes in the dark
        "................",
        "....oooooooo....",
        "...oDDDDDDDDo...",
        "..oDDDDDDDDDdo..",
        ".oDDDddddddDDdo.",
        ".oDDddddddddDdo.",
        ".oDddddddddddDo.",
        ".oDdEEddddEEdDo.",
        ".oDddddddddddDo.",
        "..oDDddddddDDo..",
    ], None, [
        "................",
        "...ooooooo......",
        "..oDDDDDDDoo....",
        ".oDDDDDDDDDDo...",
        ".oDDDDDDDDdddDo.",
        ".oDDDDDDDddddDo.",
        ".oDDdDDDdddddDo.",
        ".oDDdDDDdddEEdo.",
        ".oDDDdDDddddddo.",
        "..oDDDDdddddDo..",
    ]),
    "straw": ([  # Tam: a wide straw hat
        "................",
        ".....oooooo.....",
        "....oYYYYYYo....",
        "...oyyyyyyyyo...",
        "oYYYYYYYYYYYYYyo",
        ".oHHssssssssHHo.",
        ".oHSeeSSSSeeSHo.",
        ".oSSviSSSSivSso.",
        ".osSpsSSSSspSso.",
        "..osSSSffSSSso..",
    ], [
        "................",
        ".....oooooo.....",
        "....oYYYYYYo....",
        "...oyyyyyyyyo...",
        "oYYYYYYYYYYYYYyo",
        ".oHHHHHHHHHHHHo.",
        ".oHHhHHHHHHhHHo.",
        ".oHHHHHHHHHHHHo.",
        ".osHHHHHHHHHHso.",
        "..oHHHHHHHHHHo..",
    ], [
        "................",
        "....oooooo......",
        "...oYYYYYYo.....",
        "..oyyyyyyyyo....",
        "oYYYYYYYYYYYYYyo",
        ".oHHHHHHsssssso.",
        ".oHHHHHSSSSeeSo.",
        ".oHHsHHSSSSviSo.",
        ".oHHssHSSSpSSSSo",
        "..oHHHsSSSSfSo..",
    ]),
    "knit": ([  # Bram: a knitted cap over a great beard
        "................",
        "....oooooooo....",
        "...oKGGGGGGGo...",
        "..oKGgGGgGGgGo..",
        ".oGGGGGGGGGGGGo.",
        ".oggggggggggggo.",
        ".oSSeeSSSSeeSso.",
        ".oSSviSSSSivSso.",
        ".oZSSZZZZZZSSZo.",
        "..oZZZZZZZZZZo..",
    ], [
        "................",
        "....oooooooo....",
        "...oKGGGGGGGo...",
        "..oKGgGGgGGgGo..",
        ".oGGGGGGGGGGGGo.",
        ".oggggggggggggo.",
        ".oZZZZZZZZZZZZo.",
        ".oZZzZZZZZZzZZo.",
        ".osZZZZZZZZZZso.",
        "..oZZZZZZZZZZo..",
    ], [
        "................",
        "...ooooooooo....",
        "..oKGGGGGGGGo...",
        ".oKGgGGgGGgGGo..",
        ".oGGGGGGGGGGGGo.",
        ".oggggggggggggo.",
        ".oZZZsSSSSSeeSo.",
        ".oZZsfSSSSSviSo.",
        ".oZZZZSSSZZSSSSo",
        "..oZZZZZZZZZZo..",
    ]),
    "warden": ([  # Hesk: an old iron helm with a rim over a mail hood, bushy white brows, a great pale beard
        "................",
        "....oooooooo....",
        "...oNMMMMMMMo...",
        "..oNMMMMMMMmMo..",
        ".oMMMMMMMMMMmmo.",
        ".ommmmmmmmmmmmo.",
        ".oMSZZSSSSZZSMo.",
        ".oMSeiSSSSieSMo.",
        ".oMZSZZZZZZSZMo.",
        "..oZZZZZZZZZZo..",
    ], [
        "................",
        "....oooooooo....",
        "...oNMMMMMMMo...",
        "..oNMMMMMMMmMo..",
        ".oMMMMMMMMMMmmo.",
        ".ommmmmmmmmmmmo.",
        ".oMMMMMMMMMMMMo.",
        ".oMMmMMMMMMmMMo.",
        ".oMMMMMMMMMMMMo.",
        "..ommmmmmmmmmo..",
    ], [
        "................",
        "...ooooooooo....",
        "..oNMMMMMMMMo...",
        ".oNMMMMMMMMmMo..",
        ".oMMMMMMMMMMmmo.",
        ".ommmmmmmmmmmmo.",
        ".oMMMMMSSSZZSSo.",
        ".oMMMMMSSSSeiSo.",
        ".oMMMMZZZSSSSSSo",
        "..oMMZZZZZZZZo..",
    ]),
    "tied": ([  # Mirel: black hair under a red band, tied back in a tail
        "................",
        "....oooooooo....",
        "...oHHHHHHhHo...",
        "..oHHhHHHHHHHo..",
        ".oRRRRRRRRRRRRo.",
        ".oHHFSSSSSSSHHo.",
        ".oHSeeSSSSeeSHo.",
        ".oHSviSSSSivSHo.",
        ".oHSpSSSSSSpSHo.",
        "..oHSSSffSSSHo..",
    ], [
        "................",
        "....oooooooo....",
        "...oHHHHHHhHo...",
        "..oHHhHHHHHHHo..",
        ".oRRRRRRRRRRRRo.",
        ".oHHHHHrHHHHHHo.",
        ".oHHhHHRHHHhHHo.",
        ".oHHHHHHHHHHHHo.",
        ".osHHHHHHHHHHso.",
        "..oHHHHHHHHHHo..",
    ], [
        "................",
        "....ooooooo.....",
        "...oHHHHHHHoo...",
        "..oHHHhHHHHHHo..",
        "roRRRRRRRRRRRRo.",
        "RroHHHHHHFSSHHo.",
        ".oHHHHHFSSSeeSo.",
        ".oHHsHHSSSSviSo.",
        ".oHHHHHSSSSSSSSo",
        "..oHHHHsSSSfSo..",
    ]),
}
HEADS["cowl"] = (HEADS["cowl"][0], HEADS["hood"][1], HEADS["cowl"][2])
# Hanna: a cream kerchief (V, x its fold) over fair hair, knotted at the back.
HEADS["kerchief"] = ([
    "................",
    "....oooooooo....",
    "...oVVVVVVxVo...",
    "..oVVVVVVVVVVo..",
    ".oVVVVVVVVVVxVo.",
] + FACE_FRONT, [
    "................",
    "....oooooooo....",
    "...oVVVVVVVVo...",
    "..oVVVVxVVVVVo..",
    ".oVVVVVVVVVVVVo.",
    ".oHHHVVVVVVHHHo.",
    ".oHHHHxVVxHHHHo.",
] + BACK_HAIR[2:], [
    "................",
    "....ooooooo.....",
    "...oVVVVVVVoo...",
    "..oVVVVVVVVVVo..",
    ".oVVVVVVVVxVVVo.",
    ".oVxHHHHFSSSHHo.",
] + FACE_RIGHT[1:])

# Ruk: a grey hide head, low and wide, with small blind eyes (v) and a wide mouth. Hide is the skin letters.
HEADS["brute"] = ([
    "................",
    "................",
    "....oooooooo....",
    "...osSSSSSSso...",
    "..osSSFFFFSSso..",
    ".osSSSSSSSSSSso.",
    ".oSSeSSSSSSeSSo.",
    ".oSSvSSSSSSvSSo.",
    ".osSSSffffSSSso.",
    "..osSSSSSSSSso..",
], [
    "................",
    "................",
    "....oooooooo....",
    "...osSSSSSSso...",
    "..osSSSSSSSSso..",
    ".osSSSsSSsSSSso.",
    ".oSSSSSSSSSSSSo.",
    ".oSsSSSSSSSSsSo.",
    ".osSSSSSSSSSSso.",
    "..osSSSSSSSSso..",
], [
    "................",
    "................",
    "....ooooooo.....",
    "...osSSSSSSo....",
    "..osSSSSFFSSo...",
    ".osSSSSSSSSSSo..",
    ".oSSSSSSSSSeSSo.",
    ".osSSSSSSSSvSSo.",
    ".osSSSSSSSffSSo.",
    "..osSSSSSSSSso..",
])

TOUSLE_TOP = [  # the hero: dark hair in locks that stick up
    ".....o.oo.o.....",
    "....oHoHHoHo....",
    "...oHHhHHHhHo...",
    "..oHHhHHHHHHHo..",
    ".oHhHHHhHHHhHHo.",
]
HEADS["tousle"] = (TOUSLE_TOP + [".oHHFSSHSSSSHHo."] + FACE_FRONT[1:], TOUSLE_TOP + BACK_HAIR, [
    "....o.oo.o......",
    "...oHoHHoHo.....",
    "..oHHhHHHhHoo...",
    ".oHHHhHHHHHHHo..",
    ".oHhHHHHHhHHHHo.",
] + FACE_RIGHT)

# ---------------------------------------------------------------------------------------------------------
# Bodies: rows 10-15 (body 10-13, legs 14-15). U tunic, u its shade, A sleeves, L belt, S hands, T legs,
# B boots. Side views come with a stride and a passing pose for rows 12-15.
# ---------------------------------------------------------------------------------------------------------
BODIES = {
    "middling": dict(front=[
        "..oAAUUUUUUAAo..",
        "..oAAUUuuUUAAo..",
        "..oSoULLLLUoSo..",
        "...oUUuUUuUUo...",
        "....oTTooTTo....",
        "...oBBBooBBBo...",
    ], right=[
        "....oUUUUUUo....",
        "...oUUUAAUUo....",
        "...oULLASLLo....",
        "....oUUUUUo.....",
        ".....oTToTTo....",
        ".....oBBBoBBBo..",
    ], stride=[
        "...oULLLLLLo....",
        "...oUUUUUUUo....",
        "..oTTo..oTTo....",
        ".oBBBo...oBBBo..",
    ], passing=[
        "...oULLLLLLo....",
        "....oUUUUUo.....",
        ".....oTTTo......",
        ".....oBBBBo.....",
    ], legs=(3, 7, 8, 12)),
    "broad": dict(front=[
        ".oAAUUUUUUUUAAo.",
        ".oAAUUUuuUUUAAo.",
        ".oSoULLLLLLUoSo.",
        "..oUUUuUUuUUUo..",
        "...oTTTooTTTo...",
        "..oBBBBooBBBBo..",
    ], right=[
        "...oUUUUUUUo....",
        "..oUUUUAAUUUo...",
        "..oUULLASLLLo...",
        "...oUUUUUUUo....",
        "....oTTToTTo....",
        "....oBBBBoBBBo..",
    ], stride=[
        "..oUULLLLLLo....",
        "..oUUUUUUUUo....",
        ".oTTTo..oTTTo...",
        "oBBBBo...oBBBBo.",
    ], passing=[
        "..oUULLLLLLo....",
        "...oUUUUUUo.....",
        "....oTTTTo......",
        "....oBBBBBo.....",
    ], legs=(2, 7, 8, 13)),
    "slight": dict(front=[
        "...oAUUUUUUAo...",
        "...oAUuUUuUAo...",
        "..oSoULLLLUoSo..",
        "....oUuUUuUo....",
        "....oTo..oTo....",
        "....oBBo.oBBo...",
    ], right=[
        ".....oUUUUo.....",
        "....oUUAAUo.....",
        "....oULASLo.....",
        ".....oUUUo......",
        ".....oToTo......",
        ".....oBBoBBo....",
    ], stride=[
        "....oULLLLo.....",
        "....oUUUUUo.....",
        "...oTo..oTo.....",
        "..oBBo...oBBo...",
    ], passing=[
        "....oULLLLo.....",
        ".....oUUUo......",
        "......oTo.......",
        ".....oBBBo......",
    ], legs=(4, 7, 8, 12)),
    "cloak": dict(front=[  # the hero: a vest and linen sleeves under a red cloak (C, c its folds)
        ".oCAAUAAAAUAACo.",
        ".oCAAUUAAUUAACo.",
        ".oCSoULLLLUoSCo.",
        ".occUUuUUuUUcco.",
        "...ooTTooTToo...",
        "...oBBBooBBBo...",
    ], back=[
        ".oCCCCCCCCCCCCo.",
        ".oCCCcCCCCcCCCo.",
        ".oCCcCCCCCCcCCo.",
        ".occCCCCCCCCcco.",
        "....oTTooTTo....",
        "...oBBBooBBBo...",
    ], right=[
        "..oCCUUUUUo.....",
        ".oCCCUUAAUo.....",
        ".oCCcULASLo.....",
        "..occUUUUUo.....",
        ".....oTToTTo....",
        ".....oBBBoBBBo..",
    ], stride=[
        ".oCCcULLLLLo....",
        "..occUUUUUUo....",
        "..oTTo..oTTo....",
        ".oBBBo...oBBBo..",
    ], passing=[
        ".oCCcULLLLLo....",
        "..occUUUUUo.....",
        ".....oTTTo......",
        ".....oBBBBo.....",
    ], legs=(3, 7, 8, 12)),
    "robe": dict(front=[
        "..oAAUUUUUUAAo..",
        "..oAAUUuuUUAAo..",
        "..oSoULLLLUoSo..",
        "..oUUUuUUuUUUo..",
        "..oUUuUUUUuUUo..",
        "...ooBBooBBoo...",
    ], right=[
        "....oUUUUUUo....",
        "...oUUUAAUUo....",
        "...oULLASLLo....",
        "..oUUUUuUUUo....",
        "..oUUuUUUuUUo...",
        "...ooBBBooBBBo..",
    ], stride=[
        "...oULLLLLLo....",
        "..oUUUUuUUUo....",
        ".oUUuUUUUuUUo...",
        ".oBBBoooooBBBo..",
    ], passing=[
        "...oULLLLLLo....",
        "..oUUUUuUUUo....",
        "..oUUuUUUuUUo...",
        "....ooBBBBoo....",
    ], legs=(3, 7, 8, 12)),
}

# Hanna: a bodice (U) with linen sleeves (A), and a long apron (P, n its folds) over a skirt (Q).
BODIES["apron"] = dict(front=[
    "..oAAUAAAAUAAo..",
    "..oAAUUuuUUAAo..",
    "..oSoPPPPPPoSo..",
    "..oQPPPPPPPPQo..",
    "..oQPPnPPnPPQo..",
    "...ooBBooBBoo...",
], back=[
    "..oAAUUUUUUAAo..",
    "..oAAUUUUUUAAo..",
    "..oSoUPPPPUoSo..",
    "..oQQQQQQQQQQo..",
    "..oQQqQQQQqQQo..",
    "...ooBBooBBoo...",
], right=[
    "....oUUUUAAo....",
    "...oUUUAAUUo....",
    "...oUPPASPPo....",
    "..oQQQQPPPPo....",
    "..oQQQQQPPPPo...",
    "...ooBBBooBBBo..",
], stride=[
    "...oUPPPPPPo....",
    "..oQQQQPPPPo....",
    ".oQQQQQQPPPPo...",
    ".oBBBoooooBBBo..",
], passing=[
    "...oUPPPPPPo....",
    "..oQQQQPPPPo....",
    "..oQQQQQPPPPo...",
    "....ooBBBBoo....",
], legs=(3, 7, 8, 12))

# Ruk: shoulders the whole width of the cell, hands like shovels (F), a loincloth (L); hide is the skin letters.
BODIES["hulk"] = dict(front=[
    "oSSSSSSSSSSSSSSo",
    "oSSsSSSSSSSSsSSo",
    "oFFoSSLLLLSSoFFo",
    "oFFosSLLLLSsoFFo",
    "...oSSSooSSSo...",
    "..osSSSooSSSso..",
], back=[
    "oSSSSSSSSSSSSSSo",
    "oSSSSsSSSSsSSSSo",
    "oFFoSSSLLSSSoFFo",
    "oFFosSLLLLSsoFFo",
    "...oSSSooSSSo...",
    "..osSSSooSSSso..",
], right=[
    "...oSSSSSSSSo...",
    "..oSSSSsSSSSSo..",
    "..oSSLLLSSFFFo..",
    "...oSLLLSSFFo...",
    "....oSSSoSSSo...",
    "....osSSSoSSSo..",
], stride=[
    "..oSSLLLLSSo....",
    "..oSSLLLLSSo....",
    ".oSSSo..oSSSo...",
    "osSSSo...oSSSo..",
], passing=[
    "..oSSLLLLSSo....",
    "...oSSSSSSo.....",
    "....oSSSSo......",
    "....osSSSSo.....",
], legs=(2, 7, 8, 13))

def back_of(front):
    """The back view of a body: no shading folds on the chest."""
    return [l.replace("u", "U") if i < 2 else l for i, l in enumerate(front)]

REACH = {(12, 11): "S", (13, 11): "S", (14, 11): "o", (12, 10): "o", (13, 10): "o", (12, 12): "o", (13, 12): "o"}

# ---------------------------------------------------------------------------------------------------------
# What they carry, painted over every frame of a direction: { (x, y): letter }. W wood, w its shade, M iron,
# q bowstring, Y/y lantern light, X a staff's bone head, C/c and R a shield's face and its cross.
# ---------------------------------------------------------------------------------------------------------
def column(x, y0, y1, ch):
    return {(x, y): ch for y in range(y0, y1 + 1)}

def mirror(m):
    return {(15 - x, y): c for (x, y), c in m.items()}

def gear(kind):
    """(front, back, right) marks for what a figure carries."""
    if kind in ("spear", "pike"):
        top = 0 if kind == "pike" else 1
        f = column(15, top + 2, 15, "w"); f.update({(15, top): "M", (15, top + 1): "M", (14, 12): "S"})
        r = column(15, top + 2, 15, "w"); r.update({(15, top): "M", (15, top + 1): "M", (12, 12): "A", (13, 12): "A", (14, 12): "S"})
        if kind == "pike":  # a longer blade, and a crossbar under it
            for m in (f, r):
                m[(15, 2)] = "M"; m[(14, 3)] = "w"
        return f, mirror(f), r
    if kind == "axe":
        f = column(14, 11, 15, "w"); f.update({(14, 9): "M", (15, 9): "M", (15, 10): "M", (15, 11): "M", (13, 10): "M", (14, 10): "M"})
        r = column(12, 11, 15, "w"); r.update({(12, 9): "M", (13, 9): "M", (13, 10): "M", (13, 11): "M", (12, 10): "M"})
        return f, mirror(f), r
    if kind == "bow":
        f = {(1, 7): "w", (1, 14): "w"}
        f.update(column(0, 8, 13, "W"))
        b = {(11, 10): "w", (12, 10): "w", (11, 11): "W", (12, 11): "W", (12, 12): "w", (10, 12): "W", (3, 10): "q", (4, 11): "q"}
        r = {(13, 8): "w", (13, 14): "w"}
        r.update(column(14, 9, 13, "W")); r.update(column(13, 10, 13, "q"))
        return f, b, r
    if kind == "lantern":
        f = {(13, 12): "M", (13, 13): "Y", (14, 13): "y", (13, 14): "M", (12, 13): "y"}
        r = {(10, 12): "M", (10, 13): "Y", (11, 13): "y", (10, 14): "M", (9, 13): "y"}
        return f, mirror(f), r
    if kind == "staff":
        f = column(15, 3, 15, "w"); f.update({(15, 1): "X", (15, 2): "X", (14, 1): "X", (14, 12): "S"})
        r = column(14, 3, 15, "w"); r.update({(14, 1): "X", (14, 2): "X", (13, 1): "X", (15, 1): "X", (13, 12): "S"})
        return f, mirror(f), r
    if kind == "hammer":
        f = column(14, 11, 15, "w"); f.update({(13, 9): "M", (14, 9): "M", (15, 9): "M", (13, 10): "M", (14, 10): "M", (15, 10): "M"})
        r = column(12, 11, 15, "w"); r.update({(11, 9): "M", (12, 9): "M", (13, 9): "M", (11, 10): "M", (12, 10): "M", (13, 10): "M"})
        return f, mirror(f), r
    if kind == "basket":
        f = {(12, 13): "W", (13, 13): "W", (14, 13): "W", (12, 14): "w", (13, 14): "W", (14, 14): "w", (13, 12): "j"}
        r = {(10, 13): "W", (11, 13): "W", (12, 13): "W", (10, 14): "w", (11, 14): "W", (12, 14): "w", (11, 12): "j"}
        return f, mirror(f), r
    if kind == "sword":  # a sword held up, and a round shield with the guard's cross
        f = column(15, 3, 10, "M"); f.update({(15, 2): "q", (14, 11): "L", (15, 11): "L", (15, 12): "w", (14, 12): "S"})
        f.update({(0, 10): "C", (1, 10): "C", (2, 10): "C", (0, 11): "C", (1, 11): "R", (2, 11): "C", (0, 12): "R",
                  (1, 12): "R", (2, 12): "R", (0, 13): "C", (1, 13): "R", (2, 13): "C", (1, 14): "c"})
        b = {(x, y): ("R" if (x in (7, 8) or y == 11) else "C") for x in range(5, 11) for y in range(10, 14)}
        b.update({(5, 10): "c", (10, 10): "c", (5, 13): "c", (10, 13): "c"})
        b.update(column(0, 3, 10, "M")); b.update({(0, 2): "q", (0, 11): "L", (1, 11): "L", (0, 12): "w"})
        r = column(15, 3, 10, "M"); r.update({(15, 2): "q", (14, 11): "L", (15, 11): "L", (15, 12): "w", (14, 12): "S", (13, 12): "A"})
        return f, b, r
    if kind == "longbow":  # a bow as tall as its archer, and the tail of the band
        f = {(1, 1): "w", (1, 15): "w"}
        f.update(column(0, 2, 14, "W"))
        b = {(11, 10): "w", (12, 10): "w", (11, 11): "W", (12, 11): "W", (12, 12): "w", (10, 12): "W", (3, 10): "q",
             (4, 11): "q", (7, 10): "R", (8, 10): "r", (7, 11): "R"}
        r = {(14, 1): "w", (14, 15): "w"}
        r.update(column(15, 2, 14, "W")); r.update(column(14, 10, 13, "q"))
        return f, b, r
    return {}, {}, {}

# A long beard over the chest (front and side views).
LONG_BEARD = ({(6, 10): "Z", (7, 10): "Z", (8, 10): "Z", (9, 10): "Z", (7, 11): "z", (8, 11): "Z"},
              {(9, 10): "Z", (10, 10): "Z", (10, 11): "z"})

SKIN = {"tan": {"F": "ebb85b", "S": "c78539", "s": "a15c34", "f": "764032"},
        "fair": {"F": "fff1a9", "S": "ebb85b", "s": "c78539", "f": "a15c34"},
        "dark": {"F": "c78539", "S": "a15c34", "s": "764032", "f": "402e2b"},
        "hide": {"F": "aea47e", "S": "8c8a86", "s": "6f6e72", "f": "2a2942"}}
BASE_PAL = {"e": "181229", "v": "dacea4", "i": "24505f", "p": "e67a84", "M": "8c8a86", "m": "534664", "N": "dacea4",
            "W": "a15c34", "w": "764032", "q": "aea47e", "Y": "fff1a9", "y": "ebb85b", "X": "aea47e", "E": "e67a84",
            "j": "7e9432", "L": "764032"}

# ---------------------------------------------------------------------------------------------------------
# The people: head, build, gear, skin, colours, and whether a long beard falls over the chest.
# ---------------------------------------------------------------------------------------------------------
PEOPLE = {
    # Captains (data/recruits.lua), as in their portraits: the same skin, hair, eyes and colours.
    "aldo": ("kettle", "middling", "spear", "tan", {"M": "8c8a86", "m": "57525e", "H": "764032", "Z": "764032",
             "z": "402e2b", "U": "24505f", "u": "2a2942", "A": "8c8a86", "L": "764032", "T": "534664", "B": "764032"}),
    "hesk": ("warden", "broad", "sword", "tan", {"M": "8c8a86", "m": "57525e", "Z": "dacea4", "z": "aea47e",
             "i": "57525e", "U": "ebb85b", "u": "c78539", "A": "8c8a86", "L": "764032", "T": "534664",
             "B": "402e2b", "C": "dacea4", "c": "aea47e", "R": "b74132"}, True),
    "mirel": ("tied", "robe", "longbow", "fair", {"H": "2a2942", "h": "534664", "R": "b74132", "r": "7a2849",
              "i": "2a7d75", "U": "24505f", "u": "2a2942", "A": "b74132", "L": "402e2b", "B": "402e2b"}),
    "tam": ("straw", "slight", "pike", "fair", {"Y": "ebb85b", "y": "c78539", "H": "a15c34", "h": "764032",
            "U": "aea47e", "u": "6f6e72", "A": "aea47e", "L": "764032", "T": "56642e", "B": "764032"}),
    "bram": ("knit", "broad", "axe", "dark", {"G": "56642e", "g": "4c5a29", "K": "7e9432", "Z": "402e2b",
             "z": "2a2942", "i": "402e2b", "U": "7a2849", "u": "402e2b", "A": "7a2849", "T": "534664",
             "B": "764032"}, True),
    "sella": ("hood", "slight", "bow", "tan", {"D": "764032", "d": "402e2b", "H": "b74132", "i": "349c58",
              "U": "56642e", "u": "4c5a29", "A": "764032", "L": "402e2b", "T": "764032", "B": "402e2b"}),
    # Folk (data/folk.lua).
    "hild": ("hair", "broad", "hammer", "fair", {"H": "b74132", "h": "7a2849", "U": "764032", "u": "402e2b",
             "A": "ebb85b", "L": "402e2b", "T": "534664", "B": "402e2b", "i": "349c58"}),
    "wenna": ("hood", "robe", "basket", "tan", {"D": "56642e", "d": "4c5a29", "H": "aea47e", "U": "6f6e72",
              "u": "534664", "A": "56642e", "L": "a15c34", "B": "764032", "i": "57525e"}),
    "corran": ("beard", "broad", "spear", "tan", {"H": "8c8a86", "h": "6f6e72", "Z": "aea47e", "z": "8c8a86",
               "U": "6f6e72", "u": "534664", "A": "8c8a86", "L": "764032", "T": "534664", "B": "764032"}, True),
    # Found through their stories (data/stories.lua). Hanna from her sheet (48): a cream kerchief over fair hair,
    # a brown bodice, linen sleeves, a long apron over a tan skirt. Dell: a man from a burned village, in a
    # soot-grey coat, with a walking stick. Ruk: grey hide, blind eyes, hands like shovels.
    "hanna": ("kerchief", "apron", None, "fair", {"V": "dacea4", "x": "aea47e", "H": "ebb85b", "h": "c78539",
              "U": "764032", "u": "402e2b", "A": "dacea4", "P": "aea47e", "n": "8c8a86", "Q": "a15c34",
              "q": "764032", "B": "764032", "i": "24505f"}),
    "dell": ("hair", "slight", "staff", "tan", {"H": "402e2b", "h": "2a2942", "U": "6f6e72", "u": "534664",
             "A": "57525e", "L": "402e2b", "T": "534664", "B": "402e2b", "X": "764032", "i": "57525e"}),
    "ruk": ("brute", "hulk", None, "hide", {"L": "56642e", "e": "2a2942", "v": "dacea4"}),
    # The host (data/actors.lua): blood-red wool under hides and iron.
    "host_spearman": ("spike", "middling", "spear", "tan", {"M": "6f6e72", "m": "534664", "N": "8c8a86",
                      "H": "402e2b", "Z": "402e2b", "z": "2a2942", "i": "3a1b40", "U": "7a2849", "u": "3a1b40",
                      "A": "a15c34", "L": "402e2b", "T": "534664", "B": "402e2b"}),
    "host_axeman": ("beard", "broad", "axe", "tan", {"H": "402e2b", "h": "2a2942", "Z": "402e2b", "z": "2a2942",
                    "i": "3a1b40", "U": "a15c34", "u": "764032", "A": "c78539", "L": "7a2849", "T": "7a2849",
                    "B": "402e2b"}),
    "host_bowman": ("hood", "slight", "bow", "dark", {"D": "7a2849", "d": "3a1b40", "H": "402e2b", "i": "3a1b40",
                    "U": "764032", "u": "402e2b", "A": "7a2849", "L": "402e2b", "T": "534664", "B": "402e2b"}),
    # The hero (written to art/hero/captain16.png by tools/drawhero16.py, not with the people).
    "hero": ("tousle", "cloak", None, "fair", {"H": "534664", "h": "2a2942", "U": "764032", "u": "402e2b",
             "A": "aea47e", "C": "b74132", "c": "7a2849", "L": "402e2b", "T": "534664", "B": "a15c34"}),
    # The ash cultist and the lantern bearer (the crypt).
    "cultist": ("cowl", "robe", "staff", "tan", {"D": "57525e", "d": "2a2942", "U": "57525e", "u": "3a3550",
                "A": "57525e", "L": "b74132", "B": "2a2942", "E": "e67146"}),
    "bearer": ("hair", "slight", "lantern", "tan", {"H": "aea47e", "h": "6f6e72", "U": "24505f", "u": "2a2942",
               "A": "2a7d75", "L": "764032", "T": "534664", "B": "764032"}),
}

# The darker step of each colour a palette gives, for the letters whose shade is not given.
SHADE_OF = {"H": "h", "Z": "z", "D": "d", "G": "g", "Y": "y", "U": "u", "T": "t", "B": "b"}
DARKER = {"402e2b": "2a2942", "764032": "402e2b", "a15c34": "764032", "c78539": "a15c34", "534664": "2a2942",
          "56642e": "4c5a29", "7a2849": "3a1b40", "24505f": "2a2942", "6f6e72": "534664", "8c8a86": "6f6e72",
          "aea47e": "8c8a86", "dacea4": "aea47e", "ebb85b": "c78539", "b74132": "7a2849", "57525e": "2a2942",
          "2a2942": "181229"}

def sheet(name):
    entry = PEOPLE[name]
    head, build_, kind, skin, colours = entry[:5]
    long_beard = len(entry) > 5 and entry[5]
    hf, hb, hr = HEADS[head]
    body = BODIES[build_]
    front, back, right = hf + body["front"], hb + body.get("back", back_of(body["front"])), hr + body["right"]
    if long_beard:
        front, right = paint(front, LONG_BEARD[0]), paint(right, LONG_BEARD[1])
    rows = four_way(front, back, right, body["stride"], body["passing"], body["legs"], 11, "S", REACH, "s",
                    top=12, hem=13)
    marks = gear(kind)
    rows = [[paint(g, marks[r]) for g in frames] for r, frames in enumerate(rows)]
    pal = dict(BASE_PAL); pal.update(SKIN[skin]); pal.update(colours)
    for up, low in SHADE_OF.items():
        if up in pal and low not in colours: pal[low] = DARKER.get(pal[up], pal[up])
    for k in "Hh":
        pal.setdefault(k, "402e2b")
    pal.setdefault("Z", pal["H"]); pal.setdefault("z", pal["h"])
    return build(rows, pal)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/people16"
    os.makedirs(out, exist_ok=True)
    for name in PEOPLE:
        if name == "hero": continue
        sheet(name).save(os.path.join(out, name + ".png"))
    print("wrote", len(PEOPLE) - 1, "sheets to", out + ":", ", ".join(n for n in PEOPLE if n != "hero"))

"""People at 16x16, drawn from their pose sheets, in Mini Medieval's colours. Writes art/folk16/<name>.png in
the layout of tools/figure16.py. Run: python tools/drawfolk16.py [outdir]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # figure16, beside this file
from figure16 import build, four_way

# The bellwarden: old and broad, an iron skullcap, a white beard, a fur mantle, bronze on his arms.
BELL_PAL = {
    "M": "6f6e72", "m": "534664",          # iron cap
    "S": "ebb85b", "s": "c78539",          # skin
    "Z": "fff1a9", "z": "aea47e",          # beard
    "F": "a15c34", "f": "764032", "L": "c78539",  # fur mantle, its shadow, its light edge
    "U": "534664", "u": "2a2942",          # dark leather tunic
    "G": "ebb85b", "g": "c78539",          # bronze
    "T": "2a2942", "t": "2a2942",          # leggings
    "B": "764032", "b": "402e2b",          # boots
}
BELL_FRONT = [
    "....oooooooo....",
    "...oMMMmMMMMo...",
    "..oMMmMMMMMMMo..",
    "..oSSSSSSSSSSo..",
    "..oSSeSSSSeSSo..",
    "..osSSZZZZSSso..",
    ".oLoZZZZZZZZoLo.",
    "oLFFoZZZzZZoFFLo",
    "oFFfoZZZZZZofFFo",
    "oGgoUUoZZoUUoGgo",
    "oggoUUUozoUUoggo",
    ".ooUUUUUUUUUUoo.",
    "..oUUuUUUUuUUo..",
    "..ootTTooTTtoo..",
    "...oBBBooBBBo...",
    "...obbbooobbbo..",
]
BELL_BACK = [
    "....oooooooo....",
    "...oMMMmMMMMo...",
    "..oMMmMMMMMMMo..",
    "..oMMMMMMMMMMo..",
    "..oMMMMMMMmMMo..",
    "..osSSSSSSSSso..",
    ".oLLLLLLLLLLLLo.",
    "oLFFFFFFFFFFFFLo",
    "oFFfFFFFFFFfFFFo",
    "oGgofFFfFFFfogGo",
    "oggoUfFFfFFUoggo",
    ".ooUUUfffffUUoo.",
    "..oUUUUUUUUUUo..",
    "..ootTTooTTtoo..",
    "...oBBBooBBBo...",
    "...obbbooobbbo..",
]
BELL_RIGHT = [
    "...ooooooo......",
    "..oMMMmMMMo.....",
    ".oMMmMMMMMMo....",
    ".oMMMMSSSSSo....",
    ".oMMSSSSSeSSo...",
    ".oLsSSSZZZZSo...",
    "oLFFsZZZZZZo....",
    "oLFFoZZZzZZo....",
    "oFFfoZZZZZo.....",
    "oFfoGGoZZZo.....",
    ".ooUggoUZo......",
    "..oUUUUUUUo.....",
    "..oUUuUUUUo.....",
    "..ootTTotTo.....",
    "...oBBBoBBBo....",
    "...obbbobbbbo...",
]
BELL_STRIDE = [
    "..oUUUUUUUo.....",
    "..oUUuUUUUUo....",
    ".ootTTooTTtoo...",
    ".oBBBo...oBBBo..",
    ".obbbo...obbbbo.",
]
BELL_PASS = [
    "..oUUUUUUUo.....",
    "..oUUuUUUUo.....",
    "...otTTTTo......",
    "....oBBBBo......",
    "....obbbbbo.....",
]

# The steppe khan: tall and lean, a black topknot, a long dark coat with gold trim, a red scarf.
KHAN_PAL = {
    "H": "2a2942", "h": "534664",          # hair
    "S": "c78539", "s": "a15c34",          # skin
    "K": "534664", "k": "2a2942",          # coat, its shade
    "Y": "ebb85b",                         # gold trim
    "R": "b74132", "r": "7a2849",          # scarf
    "L": "764032",                         # belt
    "B": "764032", "b": "402e2b",          # boots
}
KHAN_FRONT = [
    ".......oo.......",
    "....oooHHooo....",
    "...oHHHhHHHHo...",
    "..oHHHHHHHHHHo..",
    "..oHSSSSSSSSHo..",
    "..oHSeSSSSeSHo..",
    "...oSSSSSSSSo...",
    "..oRRosSSsoKKo..",
    ".oRRrKoYYoKKKKo.",
    ".oRrKKKYKKKKKKo.",
    ".oSrKoLLLLLLoSo.",
    ".oorKKKYKKKKKoo.",
    "..oKKKKYKKKKKo..",
    "..okKKKYKKKKko..",
    "...oBBo..oBBo...",
    "...obbo..obbo...",
]
KHAN_BACK = [
    ".......oo.......",
    "....oooHHooo....",
    "...oHHHhHHHHo...",
    "..oHHHHHHhHHHo..",
    "..oHHhHHHHHHHo..",
    "..oHHHHHHhHHHo..",
    "...oHHHHHHHHo...",
    "..oRRoHHHHoKKo..",
    ".oRRrRKKKKKKKKo.",
    ".oRrRrKKKKKKKKo.",
    ".oSoLLLLLLLLLoSo",
    ".ooKKKKKKKKKKoo.",
    "..oKKkKKKKKKKo..",
    "..okKKKKKKKKko..",
    "...oBBo..oBBo...",
    "...obbo..obbo...",
]
KHAN_RIGHT = [
    "......oo........",
    "...oooHHo.......",
    "..oHHHhHHo......",
    "..oHHHHHHSo.....",
    "..oHHHHSSSSo....",
    "..oHHHSSSeSo....",
    "...oHHSSSSSSo...",
    "...oRoosSSSo....",
    "..oRRrKKKKo.....",
    ".oRRrKKSKKo.....",
    ".oRRoLLLLLo.....",
    "..oRKKKKYKo.....",
    "..oKKKKKYKo.....",
    "..okKKKKYko.....",
    "...oBBooBBo.....",
    "...obbbobbbo....",
]
KHAN_STRIDE = [
    "..oRKKKKYKo.....",
    ".oKKKKKKYKKo....",
    ".okKKoooKYko....",
    ".oBBo....oBBo...",
    "obbbo....obbbo..",
]
KHAN_PASS = [
    "..oRKKKKYKo.....",
    "..oKKKKKYKo.....",
    "..okKKKKYko.....",
    "....oBBBo.......",
    "....obbbbo......",
]

# The Uniter, the host's warlord: a black topknot and a long braid ringed with gold, a white streak at the
# temple, a dark beard, a great pale fur collar, dark lamellar armour trimmed with gold, a maroon skirt.
UNITER_PAL = {
    "H": "2a2942", "h": "534664", "W": "aea47e",  # hair and beard, its light, the white streak
    "S": "c78539", "s": "a15c34",                # skin
    "F": "aea47e", "f": "6f6e72", "L": "fff1a9",  # fur collar, its shade, its light
    "A": "534664", "a": "6f6e72",                # lamellar armour, its plates
    "Y": "ebb85b", "y": "c78539",                # gold, its shade
    "R": "7a2849",                               # maroon skirt
    "T": "402e2b",                               # trousers
    "B": "764032", "b": "402e2b",                # boots
}
UNITER_FRONT = [
    ".......oo.......",
    "....oooHHooo....",
    "...oHHHhHHHHo...",
    "..oWHHHHHHHHHo..",
    "..oWSSSSSSSSHo..",
    "..oHSeSSSSeSHo..",
    "..oHSSSSSSSSHo..",
    ".oFLoSHHHHSoLFo.",
    "oLFFFoHHHHoFFFLo",
    "oFfFFFFaaFFFFfFo",
    "oSoAaAYyyYAaAoSo",
    ".ooRRRaYYaRRRoo.",
    "..oRYRRRRRRYRo..",
    "..ooTTooooTToo..",
    "...oBBBooBBBo...",
    "...obbbooobbbo..",
]
UNITER_BACK = [
    ".......oo.......",
    "....oooHHooo....",
    "...oHHHhHHHHo...",
    "..oHHHHHHhHHHo..",
    "..oHHhHHHHHHHo..",
    "..oHHHHYYHHHHo..",
    "..oHHHHHHHHHHo..",
    ".oFLoFFHHFFoLFo.",
    "oLFFFFFHHFFFFFLo",
    "oFfFFFFYYFFFFfFo",
    "oSoAaAAHHAAaAoSo",
    ".ooRRRRYYRRRRoo.",
    "..oRYRRRRRRYRo..",
    "..ooTTooooTToo..",
    "...oBBBooBBBo...",
    "...obbbooobbbo..",
]
UNITER_RIGHT = [
    "......oo........",
    "...oooHHo.......",
    "..oHHHhHHo......",
    "..oHHHHWWSo.....",
    "..oHHHHSSSSo....",
    ".oHHHHSSSeSo....",
    ".oYHHHSSSSSSo...",
    ".oHoFLoSHHHo....",
    ".oHFFFFoHHo.....",
    ".oYFfFFFFaao....",
    "..oFAaAYYAao....",
    "..oRRAaSaRo.....",
    "..oRYRRRRYo.....",
    "..ooTTooTTo.....",
    "...oBBBoBBBo....",
    "...obbbobbbbo...",
]
UNITER_STRIDE = [
    "..oRRAaSaRo.....",
    ".oRYRRRRRRYo....",
    ".ooTTooooTTo....",
    ".oBBBo...oBBBo..",
    ".obbbo...obbbbo.",
]
UNITER_PASS = [
    "..oRRAaSaRo.....",
    "..oRYRRRRYo.....",
    "...ooTTTTo......",
    "....oBBBBo......",
    "....obbbbbo.....",
]

FOLK = {
    "bellwarden": (BELL_PAL, BELL_FRONT, BELL_BACK, BELL_RIGHT, BELL_STRIDE, BELL_PASS,
                   (3, 6, 9, 12), 8, "G", {(13, 9): "G", (14, 9): "G", (15, 9): "o", (13, 10): "o", (14, 10): "o"}, "s"),
    "uniter": (UNITER_PAL, UNITER_FRONT, UNITER_BACK, UNITER_RIGHT, UNITER_STRIDE, UNITER_PASS,
               (3, 6, 9, 12), 9, "S", {(12, 9): "S", (13, 9): "S", (14, 9): "o", (12, 8): "o", (13, 8): "o",
                                       (12, 10): "o", (13, 10): "o"}, "s"),
    "steppe_khan": (KHAN_PAL, KHAN_FRONT, KHAN_BACK, KHAN_RIGHT, KHAN_STRIDE, KHAN_PASS,
                    (3, 6, 9, 12), 9, "S", {(12, 9): "S", (13, 9): "S", (14, 9): "o", (12, 8): "o", (13, 8): "o",
                                            (12, 10): "o", (13, 10): "o"}, "s"),
}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/folk16"
    os.makedirs(out, exist_ok=True)
    for name, (pal, front, back, right, stride, passing, legs, arm_row, hand, reach, shade) in FOLK.items():
        rows = four_way(front, back, right, stride, passing, legs, arm_row, hand, reach, shade)
        path = os.path.join(out, name + ".png")
        build(rows, pal).save(path)
        print("wrote", path)

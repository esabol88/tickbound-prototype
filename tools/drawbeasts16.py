"""The crypt's and the roads' creatures at 16x16, in Mini Medieval's colours: hounds (the bog hound and the
host's war hound), the marsh rat, the marsh spitter and the stone sentry. Sheets are in the layout of
tools/figure16.py (rows down, up, right; columns idle, walk x4, lunge, hurt). Beasts keep the figures' scale (a
hound stands about as tall as a man's chest) but not their body plan.
Writes art/beasts16/<name>.png. Run: python tools/drawbeasts16.py [outdir]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # figure16, beside this file
from figure16 import build, lift, shift, paint, eyes_shut

E = "................"

HOUND = ([  # front
    E, E,
    "...oo......oo...",
    "..oFFo....oFFo..",
    "..oFFFooooFFFo..",
    "..oFFFFFFFFFFo..",
    "..oFeFFFFFFeFo..",
    "...oFFFFFFFFo...",
    "....oFfNNfFo....",
    "...ooofnnfooo...",
    "..oFFFoffoFFFo..",
    "..oFfFFFFFFfFo..",
    "...oFFFFFFFFo...",
    "...oFFo..oFFo...",
    "...oFFo..oFFo...",
    "...oooo..oooo...",
], [  # back
    E, E,
    "...oo......oo...",
    "..oFFo....oFFo..",
    "..oFFFooooFFFo..",
    "..oFFFFFFFFFFo..",
    "..oFFFFFFFFFFo..",
    "...oFFFFFFFFo...",
    "....ooFFFFoo....",
    "...oFFFfFFFFo...",
    "..oFFFFfFFFFFo..",
    "..oFFFFfFFFFFo..",
    "...oFFFffFFFo...",
    "...oFFo..oFFo...",
    "...oFFo..oFFo...",
    "...oooo..oooo...",
], [  # right
    E, E, E,
    "..........oo....",
    ".........oFFo...",
    "........oFFFFoo.",
    ".o......oFFeFFFo",
    "oFo.....oFFFFNNo",
    ".oFoooooFFFFfoo.",
    "..oFFFFFFFFFfo..",
    "..oFFFFFFFFFFo..",
    "..oFfFFFFFFfFo..",
    "..ofFFFFFFFFfo..",
    "..oFFoo..oFFo...",
    "..oFFo...oFFo...",
    "..oooo...oooo...",
], 13, [".oFFo....oFFo...", "oFFo......oFFo..", "ooo........ooo.."],
   ["...oFFooFFo.....", "....oFFoFFo.....", "....oooooo......"],
   (3, 6, 9, 12), {(6, 9): "n", (7, 9): "n", (8, 9): "n", (9, 9): "n", (7, 10): "n", (8, 10): "n"},
   {(14, 8): "n", (15, 8): "o", (13, 8): "n"}, "f")

RAT = ([
    E, E, E, E, E, E, E, E, E,
    "....oo....oo....",
    "...oRRo..oRRo...",
    "...oGGGooGGGo...",
    "...oGeGGGGeGo...",
    "....oGGppGGo....",
    "...oGGGGGGGGo...",
    "....oooooooo....",
], [
    E, E, E, E, E, E, E, E, E,
    "....oo....oo....",
    "...oGGo..oGGo...",
    "...oGGGooGGGo...",
    "...oGGGGGGGGo...",
    "....oGGGGGGo....",
    "...oGGGGGGGGo...",
    "....ooooopooo...",
], [
    E, E, E, E, E, E, E, E, E,
    "..........oo....",
    ".........oRRo...",
    "...ooooooGGGoo..",
    "..oGGGGGGGGeGGo.",
    "ppoGGGGGGGGGGpo.",
    "..oGgGGGGGgGoo..",
    "...oo.oo.oo.....",
], 15, ["..oo...oo.oo...."], ["....oo.oo......."],
   (4, 6, 9, 11), {(7, 13): "p", (8, 13): "p", (7, 14): "R", (8, 14): "R"}, {(15, 13): "p"}, "g")

SPITTER = ([
    E, E, E, E,
    "....ooo..ooo....",
    "...oKeKooKeKo...",
    "..oGKKGGGGKKGo..",
    "..oGGGGGGGGGGo..",
    ".oGGgGGGGGGgGGo.",
    ".oGRRRRRRRRRRGo.",
    ".oGGrrrrrrrrGGo.",
    ".oGGGGPPPPGGGGo.",
    "..oGGPPPPPPGGo..",
    "..oGGoPPPPoGGo..",
    ".oGGGo....oGGGo.",
    ".oooo......oooo.",
], [
    E, E, E, E,
    "....ooo..ooo....",
    "...oKKKooKKKo...",
    "..oGKKGGGGKKGo..",
    "..oGGGgGGgGGGo..",
    ".oGGGGGGGGGGGGo.",
    ".oGGgGGGGGGgGGo.",
    ".oGGGGGgGGGGGGo.",
    ".oGGGGGGGGGGGGo.",
    "..oGGGgGGgGGGo..",
    "..oGGoooooGGo...",
    ".oGGGo....oGGGo.",
    ".oooo......oooo.",
], [
    E, E, E, E,
    "........ooo.....",
    ".......oKeKo....",
    ".....ooGKKGGo...",
    "...ooGGGGGGGGo..",
    "..oGGGGgGGGGGGo.",
    ".oGGGGGGGRRRRRo.",
    ".oGGgGGGGGrrrro.",
    ".oGGGGGGPPPPPo..",
    "..oGGGGPPPPPo...",
    "..oGGGoGGoPo....",
    ".oGGGGooGGGo....",
    ".ooooo.oooo.....",
], 14, [".oGGGo..oGGGo...", ".oooo....oooo..."], ["..oGGGooGGGo....", "..oooooooooo...."],
   (1, 5, 10, 14), {(5, 10): "r", (6, 10): "j", (9, 10): "j", (10, 10): "r", (7, 11): "j", (8, 11): "j"},
   {(14, 10): "j", (15, 10): "j", (15, 9): "j"}, "g")

SENTRY = ([
    "....oooooooo....",
    "...oNNNNNNNNo...",
    "...oNnNNNNnNo...",
    "...oNNEEEENNo...",
    "...oNNNNNNNNo...",
    "..ooIIIIIIIIoo..",
    ".oNNoNNNNNNoNNo.",
    "oNNNoNnNNnNoNNNo",
    "oNnNoNNNNNNoNnNo",
    "oNNNoNNEENNoNNNo",
    "oNNNoNNNNNNoNNNo",
    "oIIIoNNNNNNoIIIo",
    ".ooooNNooNNoooo.",
    "...oNNNooNNNo...",
    "...oNNNooNNNo...",
    "...oIIIooIIIo...",
], [
    "....oooooooo....",
    "...oNNNNNNNNo...",
    "...oNnNNNNnNo...",
    "...oNNNNNNNNo...",
    "...oNNNnNNNNo...",
    "..ooIIIIIIIIoo..",
    ".oNNoNNNNNNoNNo.",
    "oNNNoNnNNnNoNNNo",
    "oNnNoNNNNNNoNnNo",
    "oNNNoNNnNNNoNNNo",
    "oNNNoNNNNNNoNNNo",
    "oIIIoNNNNNNoIIIo",
    ".ooooNNooNNoooo.",
    "...oNNNooNNNo...",
    "...oNNNooNNNo...",
    "...oIIIooIIIo...",
], [
    ".....oooooooo...",
    "....oNNNNNNNNo..",
    "....oNNNNNnNNo..",
    "....oNNNNNEEEo..",
    "....oNNNNNNNNo..",
    "....ooIIIIIIoo..",
    "...oNNNNNNNNo...",
    "..oNNNNnNNNNNo..",
    "..oNNNNNNNNNNo..",
    "..oNNoNNNNNNNo..",
    "..oNNoNNNNNNNo..",
    "..oIIoNNNNNNNo..",
    "...ooNNNNNNNo...",
    "....oNNNoNNNo...",
    "....oNNNoNNNo...",
    "....oIIIoIIIo...",
], 13, ["...oNNNo.oNNNo..", "..oNNNo...oNNNo.", "..oIIIo...oIIIo."],
   ["....oNNNNNNo....", "....oNNNNNNo....", "....oIIIIIIo...."],
   (3, 7, 8, 12), {(0, 6): "o", (0, 7): "I", (15, 6): "o", (15, 7): "I", (1, 6): "I", (14, 6): "I"},
   {(14, 9): "I", (15, 9): "I", (14, 10): "I", (15, 10): "o"}, "n")

def frames(spec):
    front, back, right, top, stride, passing, legs, lunge_f, lunge_r, shade = spec
    lx0, lx1, rx0, rx1 = legs
    def fb(g, eyes):
        hurt = shift(g, 1, range(0, top))
        if eyes: hurt = eyes_shut(hurt, shade)
        lunge = paint(g, lunge_f) if eyes else shift(g, 1, range(0, top))  # from behind: a lurch, no jaws
        return [g, lift(g, rx0, rx1), g, lift(g, lx0, lx1), g, lunge, hurt]
    side_stride = right[:top] + stride
    side_pass = right[:top] + passing
    lunge = paint(shift(right, 1, range(0, top)), lunge_r)[:top] + stride
    hurt = eyes_shut(shift(right, -1, range(0, top)), shade)
    return [fb(front, True), fb(back, False), [right, side_stride, side_pass, side_stride, side_pass, lunge, hurt]]

BEASTS = {
    "bog_hound": (HOUND, {"F": "764032", "f": "402e2b", "N": "2a2942", "n": "b74132"}),
    "war_hound": (HOUND, {"F": "534664", "f": "2a2942", "N": "181229", "n": "b74132"}),
    "marsh_rat": (RAT, {"G": "6f6e72", "g": "534664", "R": "e67a84", "p": "e67a84"}),
    "marsh_spitter": (SPITTER, {"G": "56642e", "g": "4c5a29", "K": "7e9432", "P": "c9c03d", "R": "7a2849",
                                "r": "3a1b40", "j": "7e9432"}),
    "stone_sentry": (SENTRY, {"N": "6f6e72", "n": "534664", "I": "3a3550", "E": "e67a84"}),
}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/beasts16"
    os.makedirs(out, exist_ok=True)
    for name, (spec, pal) in BEASTS.items():
        build(frames(spec), pal).save(os.path.join(out, name + ".png"))
    print("wrote", len(BEASTS), "sheets to", out + ":", ", ".join(BEASTS))

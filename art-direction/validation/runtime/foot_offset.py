#!/usr/bin/env python3
"""Reversible experiment: lift the captain's grounded sheets by N art pixels, in a THROWAWAY copy of the game.

  python3 art-direction/validation/runtime/foot_offset.py WORKDIR [run ...]     (default: painted quarters screens_tour)

For each run it captures the unpatched copy twice (to measure run-to-run noise) and the patched copy once, all
with art-direction/tools/capture.py, then compares frames and the game's own check reports. The repository's
source files are never edited; the patch applied to the copy is written to WORKDIR/foot_offset.diff."""
import difflib, glob, json, os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "art-direction", "tools"))
import capture

LIFT = "(tonumber(os.getenv('ART_FOOT_LIFT')) or 0)"
# (file, exact original text, replacement). Each must occur exactly once, or the experiment refuses to run.
PATCHES = [
    ("src/painted.lua", "L.draw(im, actorQuad, x, y, 0, SCALE, SCALE) end, 0.55)",
     "L.draw(im, actorQuad, x, y - " + LIFT + " * SCALE, 0, SCALE, SCALE) end, 0.55)"),
    ("src/quarters.lua", "fx - 16 * SCALE, fy - 32 * SCALE, SCALE)",
     "fx - 16 * SCALE, fy - (32 + " + LIFT + ") * SCALE, SCALE)"),
    ("src/render.lua", "self:worldThing(tile, self:actorSprite(a), px, py + hop,",
     "self:worldThing(tile, self:actorSprite(a), px, py + hop - ((tile and (tile[1] == 'hero32' or tile[1] == 'hero_carry32')) and " + LIFT + " or 0),"),
]
# Deliberately NOT patched: hero_wounded32 (sitting, kneeling, fallen poses), and the scaled draws in
# src/below_view.lua (1.73x), src/houseview.lua (2.25x) and src/render/menus.lua (16 px at 1.5x).

# Put at the top of the COPY's main.lua in every variant, so that two runs draw the same frames: a fixed clock,
# fixed step and fixed seeds. Without this, flames and timers make most frames differ between identical runs.
FIXED = """do local t = 0
love.timer.step = function() t = t + 1 / 60; return 1 / 60 end
love.timer.getTime = function() return t end
love.timer.getDelta = function() return 1 / 60 end
os.time = function() return 1700000000 end
os.clock = function() return t end
math.randomseed(1); love.math.setRandomSeed(1) end
"""

def apply(game):
    diff = []
    for rel, old, new in PATCHES:
        p = os.path.join(game, rel)
        src = open(p, encoding="utf-8").read()
        if src.count(old) != 1:
            raise SystemExit("patch no longer applies (%d matches) in %s: %r" % (src.count(old), rel, old))
        out = src.replace(old, new)
        diff += difflib.unified_diff(src.splitlines(True), out.splitlines(True), "a/" + rel, "b/" + rel)
        open(p, "w", encoding="utf-8").write(out)
    return "".join(diff)

def main():
    work = os.path.abspath(sys.argv[1])
    runs = sys.argv[2:] or ["painted", "quarters", "screens_tour"]
    variants = {"base_a": None, "base_b": None, "lifted": "1"}
    boot = os.path.join(work, "boot")
    shutil.rmtree(boot, ignore_errors=True)
    os.makedirs(boot)
    for n in ("art_boot.lua", "art_trace.lua", "art_tour.lua"):
        shutil.copy(os.path.join(capture.HERE, n), os.path.join(boot, n))
    p = os.path.join(boot, "art_boot.lua")
    src = open(p, encoding="utf-8").read()
    open(p, "w", encoding="utf-8").write(FIXED + src)
    for v, lift in variants.items():
        d = os.path.join(work, v)
        shutil.rmtree(d, ignore_errors=True)
        game = capture.stage(d)
        # capture.run() re-copies art_boot.lua over main.lua, so pin the source it copies from
        capture.HERE = boot
        if lift:
            open(os.path.join(work, "foot_offset.diff"), "w").write(apply(game))
            os.environ["ART_FOOT_LIFT"] = lift
        else:
            os.environ.pop("ART_FOOT_LIFT", None)
        for r in runs:
            print(v, end=" ", flush=True)
            capture.run(d, r)

if __name__ == "__main__":
    main()

# Builds the text version of Scyld as a zip another program (ChatGPT's Python sandbox, for one) can play.
# Usage, from the repo:  py -3.13 tools/textplay/build_zip.py <wheels folder> <output folder>
# The zip holds: play.py, love_stub.lua, text.lua, README.md, game/ (the game's Lua and data, no images or sound)
# and wheels/ (the lupa package for Linux and Windows, so it installs with no internet).
import os, shutil, subprocess, sys, zipfile

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.dirname(os.path.abspath(__file__))
wheels, outdir = sys.argv[1], sys.argv[2]
NAME = "SCYLD-Text"
SKIP_EXT = {".png", ".jpg", ".ogg", ".wav", ".mp3", ".ogv", ".ttf", ".otf", ".zip", ".exe", ".dll", ".psd", ".gif", ".webp"}
SKIP_TOP = {"tests", "tools", "web", "playtests"}

out = os.path.join(outdir, NAME)
if os.path.exists(out) or os.path.exists(out + ".zip"):
    sys.exit(f"{out} already exists: move it aside first")
os.makedirs(os.path.join(out, "game"))
tracked = subprocess.run(["git", "ls-files"], cwd=REPO, capture_output=True, text=True, check=True).stdout.split("\n")
n = 0
for f in tracked:
    if not f or f.split("/")[0] in SKIP_TOP or os.path.splitext(f)[1].lower() in SKIP_EXT:
        continue
    if f.endswith(".md") and "/" not in f:
        continue
    dst = os.path.join(out, "game", f)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(os.path.join(REPO, f), dst)
    n += 1
# the keep's grid tool is loaded by the game; keep it
for f in ("tools/grid.lua",):
    os.makedirs(os.path.join(out, "game", "tools"), exist_ok=True)
    shutil.copy2(os.path.join(REPO, f), os.path.join(out, "game", f))
for f in ("play.py", "love_stub.lua", "text.lua", "README.md"):
    shutil.copy2(os.path.join(HERE, f), os.path.join(out, f))
os.makedirs(os.path.join(out, "wheels"))
for w in os.listdir(wheels):
    if w.endswith(".whl"):
        shutil.copy2(os.path.join(wheels, w), os.path.join(out, "wheels", w))
with zipfile.ZipFile(out + ".zip", "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(out):
        for f in files:
            if "__pycache__" in root or root.endswith("save"):
                continue
            p = os.path.join(root, f)
            z.write(p, os.path.join(NAME, os.path.relpath(p, out)))
print(f"{n} game files; {out}.zip {os.path.getsize(out + '.zip') / 1e6:.1f} MB")

# Builds the Windows package of the game into a new folder on the desktop (an older build is never overwritten).
# Usage (from the repo): py -3.13 tools/build_windows.py
# Makes <Desktop>/SCYLD-Great-Restoration/ (the game, LÖVE included; Notes; Source) and a zip of that folder.
import os, shutil, subprocess, sys, zipfile
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOVE = r"C:\Program Files\LOVE"
DESK = os.path.join(os.path.expanduser("~"), "Desktop")
NAME = "SCYLD-Great-Restoration"
EXE = "SCYLD-The-Great-Restoration.exe"
OUT = os.path.join(DESK, NAME)
if os.path.exists(OUT) or os.path.exists(OUT + ".zip"):
    sys.exit(f"{OUT} already exists: move it aside first (builds are never overwritten)")
GAME = ["main.lua", "conf.lua", "src", "data", "art", "audio", "maps", "modes"]
NOTES = ["RESTORATION.md", "MILESTONE.md", "MARKET.md", "PEOPLE.md", "Verification.txt"]
os.makedirs(OUT)
# the game (tracked files only, so nothing stray gets shipped)
tracked = subprocess.run(["git", "ls-files"], cwd=REPO, capture_output=True, text=True, check=True).stdout.split("\n")
love_path = os.path.join(OUT, "game.love")
with zipfile.ZipFile(love_path, "w", zipfile.ZIP_DEFLATED) as z:
    for f in tracked:
        if f and f.split("/")[0] in GAME:
            z.write(os.path.join(REPO, f), f)
with open(os.path.join(OUT, EXE), "wb") as out:
    for part in (os.path.join(LOVE, "love.exe"), love_path):
        with open(part, "rb") as src:
            shutil.copyfileobj(src, out)
os.remove(love_path)
for f in os.listdir(LOVE):
    if f.endswith(".dll"):
        shutil.copy2(os.path.join(LOVE, f), OUT)
shutil.copy2(os.path.join(LOVE, "license.txt"), os.path.join(OUT, "LOVE-license.txt"))
# notes and source
os.makedirs(os.path.join(OUT, "Notes"))
for f in NOTES:
    shutil.copy2(os.path.join(REPO, f), os.path.join(OUT, "Notes", f))
src_out = os.path.join(OUT, "Source")
for f in tracked:
    if f:
        os.makedirs(os.path.dirname(os.path.join(src_out, f)), exist_ok=True)
        shutil.copy2(os.path.join(REPO, f), os.path.join(src_out, f))
shutil.copy2(os.path.join(REPO, "tools", "START-HERE.txt"), os.path.join(OUT, "START-HERE.txt"))
# the zip
with zipfile.ZipFile(OUT + ".zip", "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(OUT):
        for f in files:
            p = os.path.join(root, f)
            z.write(p, os.path.join(NAME, os.path.relpath(p, OUT)))
size = os.path.getsize(OUT + ".zip") / 1e6
print(f"{OUT}\n{OUT}.zip  {size:.1f} MB")

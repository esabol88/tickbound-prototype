"""Build a zip of the siege on its own: the Three Bells board and everything it draws and plays, and nothing else.

    py -3.13 tools/build_siege_zip.py [out.zip]

Unzip anywhere and run the folder with LOVE 11 (love scyld-siege), or zip it as a .love.
"""
import os, re, sys, zipfile, glob

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.expanduser("~"), "Desktop", "Scyld-Siege.zip")
TOP = "scyld-siege/"

files = {}  # served path -> source path
def add(rel, src=None):
    src = src or os.path.join(ROOT, rel)
    if not os.path.isfile(src): raise SystemExit("missing: " + rel)
    files[rel.replace("\\", "/")] = src
def add_glob(pattern):
    hits = glob.glob(os.path.join(ROOT, pattern), recursive=True)
    if not hits: raise SystemExit("nothing matches: " + pattern)
    for h in hits:
        if os.path.isfile(h): add(os.path.relpath(h, ROOT))

here = os.path.join(ROOT, "tools", "siege_standalone")
add("main.lua", os.path.join(here, "main.lua")); add("conf.lua", os.path.join(here, "conf.lua"))
for m in ["board", "host", "rules", "scenes", "scenebook", "scenery", "siege_art", "muster"]: add(f"src/bells/{m}.lua")
add("src/sound.lua"); add("data/bells.lua"); add("data/sounds.lua")
add_glob("art/bells/*.png"); add_glob("art/outworks/**/*.png"); add("art/outworks/manifest.json")
add_glob("art/siege2/**/*.png"); add("art/siege2/manifest.json")
add_glob("art/siege3/**/*.png"); add("art/siege3/manifest.json"); add("art/siege3/watch.lua")
for sub in ("backdrop", "buttons", "cards", "fx", "icons", "line", "report"): add_glob("art/siege4/" + sub + "/*.png")
add("art/siege4/manifest.json"); add("art/siege4/muster.lua")
add("art/fonts/Cinzel-Bold.ttf"); add("art/fonts/AtkinsonHyperlegible-Bold.ttf")
add("art/siege/Duel.png"); add_glob("art/siege/duels/*.png")

# the set pieces' figures: every sprite sheet src/bells/scenebook.lua names
book = open(os.path.join(ROOT, "src/bells/scenebook.lua"), encoding="utf8").read()
for name in sorted(set(re.findall(r'"([A-Z][A-Za-z]+(?:-[A-Za-z]+)+)"', book))): add(f"art/crowd/{name}.png")
people = re.search(r"local PEOPLE = (\{.*?\})", book).group(1)
for name in re.findall(r'"([a-z_0-9]+)"', people): add(f"art/people32/{name}.png")

# the sounds the siege plays, and any recordings they use
main = open(os.path.join(here, "main.lua"), encoding="utf8").read()
keys = re.findall(r'"([a-z_]+)"', re.search(r"SIEGE_SOUNDS = (\{.*?\})", main, re.S).group(1))
snd = open(os.path.join(ROOT, "data/sounds.lua"), encoding="utf8").read()
for k in keys:
    m = re.search(r"^  " + k + r" *= *\{(.*?)(?=^  [a-z_]+ *= *\{|^\})", snd, re.S | re.M)
    if not m: continue
    body = m.group(1)
    for prefix, count in re.findall(r'n\("([^"]+)",\s*(\d+)', body):
        for i in range(1, int(count) + 1):
            p = f"{prefix}{i}.ogg"
            if os.path.isfile(os.path.join(ROOT, p)): add(p)
    for p in re.findall(r'"(audio/[^"]+\.(?:ogg|wav))"', body):
        if os.path.isfile(os.path.join(ROOT, p)): add(p)

add("README.txt", os.path.join(here, "README.txt"))
if os.path.exists(OUT): os.remove(OUT)
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    for rel in sorted(files): z.write(files[rel], TOP + rel)
print(f"{len(files)} files, {os.path.getsize(OUT) / 1e6:.1f} MB -> {OUT}")

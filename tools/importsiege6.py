# Import art round 6 (SCYLD-Art-Round-6-The-Long-Winter.zip) into art/siege6.
# Usage, from the repo:  py -3.13 tools/importsiege6.py <folder holding art/siege6>
# Copies the pack without its preview sheets, and stores the falling snow and wind strips at half size (each full
# strip decodes to 72 MiB; halved, a quarter of that), marking them "scale": 2 in the manifest so the game draws
# them back at full size. Refuses to write over an art/siege6 that already exists.
import json, os, shutil, sys
from PIL import Image

src = os.path.join(sys.argv[1], "art", "siege6")
dst = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "art", "siege6")
if os.path.exists(dst):
    sys.exit("art/siege6 already exists; move it aside first")
shutil.copytree(src, dst, ignore=shutil.ignore_patterns("preview_*.png"))

path = os.path.join(dst, "manifest.json")
m = json.load(open(path, encoding="utf8"))
halved = 0
for fid, f in m["frames"].items():
    if not (fid.startswith("fall_") or fid.startswith("wind_")):
        continue
    file = os.path.join(dst, m["files"][fid]["path"])
    im = Image.open(file)
    w, h = im.size
    im.resize((w // 2, h // 2), Image.LANCZOS).save(file, optimize=True)
    f["size"] = [f["size"][0] // 2, f["size"][1] // 2]
    if "pivot" in f:
        f["pivot"] = [f["pivot"][0] // 2, f["pivot"][1] // 2]
    f["scale"] = 2
    halved += 1
json.dump(m, open(path, "w", encoding="utf8"), ensure_ascii=False, indent=1)
count = sum(len(fs) for _, _, fs in os.walk(dst))
print(f"{count} files in art/siege6; {halved} snow strips at half size")

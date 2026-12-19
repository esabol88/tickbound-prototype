# Import art round 7, the Unsung (SCYLD-Art-Round-7-Siege.zip and -Keep.zip) into art/siege7 and art/keep7.
# Usage, from the repo:  py -3.13 tools/importunsung.py <folder holding art/siege7> <folder holding art/keep7>
# Copies both packs without their preview sheets, and turns the people sheets' green key (#00FF00) transparent
# (the keep's loader keys them as it loads; the siege's cut-scenes read the files as they are). Refuses to write
# over a pack that already exists.
import os, shutil, sys
from PIL import Image

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
for src_root, name in ((sys.argv[1], "siege7"), (sys.argv[2], "keep7")):
    if os.path.exists(os.path.join(root, "art", name)):
        sys.exit(f"art/{name} already exists; move it aside first")
for src_root, name in ((sys.argv[1], "siege7"), (sys.argv[2], "keep7")):
    dst = os.path.join(root, "art", name)
    shutil.copytree(os.path.join(src_root, "art", name), dst, ignore=shutil.ignore_patterns("preview_*.png"))
    keyed = 0
    for d, _, fs in os.walk(os.path.join(dst, "people")):
        for f in fs:
            if f == "portrait.png":
                continue
            path = os.path.join(d, f)
            im = Image.open(path).convert("RGBA")
            px = [(0, 0, 0, 0) if p[:3] == (0, 255, 0) else p for p in im.getdata()]
            im.putdata(px); im.save(path, optimize=True); keyed += 1
    if keyed:
        print(f"{keyed} people sheets keyed")
    count = sum(len(fs) for _, _, fs in os.walk(dst))
    print(f"{count} files in art/{name}")

"""Bring Erik's 32 px roster (SCYLD-Roster-32.zip, folder Roster32) into the game.

    python tools/importroster32.py <path to the unzipped Roster32 folder>

Copies each character's sheet (Sheets/NN-Name.png, 192 x 256: 32 px cells, 6 columns x 8 rows) to
art/roster32/NN.png and writes data/roster32.lua, the list the game reads. Each sheet's layout (Layout.txt):
  rows 0-1 facing down, 2-3 up, 4-5 left, 6-7 right;
  first row of a pair:  idle, walk01, walk02, walk03, walk04, guard
  second row:           shove, hurt, collapse, lunge, interact, fallen
The names are kept as notes only; for now the figures populate the fortress (modes/fortress.lua).
"""
import os
import re
import shutil
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..")


def main(src):
    sheets = os.path.join(src, "Sheets")
    out_dir = os.path.join(REPO, "art", "roster32")
    os.makedirs(out_dir, exist_ok=True)
    rows = []
    for name in sorted(os.listdir(sheets)):
        m = re.match(r"^(\d+)-(.+)\.png$", name)
        if not m or m.group(1) == "00":  # 00 is the overview
            continue
        num, title = m.group(1), m.group(2).replace("-", " ")
        im = Image.open(os.path.join(sheets, name))
        assert im.size == (192, 256), (name, im.size)
        shutil.copyfile(os.path.join(sheets, name), os.path.join(out_dir, num + ".png"))
        rows.append((num, title))
    shutil.copyfile(os.path.join(src, "Layout.txt"), os.path.join(out_dir, "Layout.txt"))
    with open(os.path.join(REPO, "data", "roster32.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Erik's 32 px roster (tools/importroster32.py writes this file): art/roster32/<id>.png, one figure each.\n")
        f.write("-- The names are notes from the sheets; the game does not use them yet.\n")
        f.write("return {\n")
        for num, title in rows:
            f.write('  { id = "%s", note = "%s" },\n' % (num, title.replace('"', "'")))
        f.write("}\n")
    print("copied %d sheets to art/roster32, wrote data/roster32.lua" % len(rows))


if __name__ == "__main__":
    main(sys.argv[1])

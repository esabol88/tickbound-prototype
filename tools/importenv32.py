"""Bring Erik's 32 px environment collection (SCYLD-Environment.zip) into the game.

    python tools/importenv32.py <path to the unzipped collection>

Copies the atlas sheets (Sheets/*.png, 32 px cells, no margins) to art/env32/, with the collection's README,
Index.csv, Furniture.csv and the Examples. From its README:
  - Flagstones: the keep floor.
  - Walls: column = 1 for a wall north + 2 east + 4 south + 8 west; any of eight rows (variants).
  - Weathering and Wear: optional overlays. Keep and Furnishings: props, fixtures, modular interior pieces.
  - World: outdoor terrain, trees, snow, caves, props. Pass: strategic map scenery. CryptAndCastle: earlier pieces.
"""
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "art", "env32")


def main(src):
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for name in sorted(os.listdir(os.path.join(src, "Sheets"))):
        if name.lower().endswith(".png"):
            shutil.copyfile(os.path.join(src, "Sheets", name), os.path.join(OUT, name))
            n += 1
    for name in ("README.txt", "Index.csv", "Furniture.csv"):
        shutil.copyfile(os.path.join(src, name), os.path.join(OUT, name))
    ex = os.path.join(OUT, "Examples")
    os.makedirs(ex, exist_ok=True)
    for name in os.listdir(os.path.join(src, "Examples")):
        shutil.copyfile(os.path.join(src, "Examples", name), os.path.join(ex, name))
    print("copied %d sheets and the notes to art/env32" % n)


if __name__ == "__main__":
    main(sys.argv[1])

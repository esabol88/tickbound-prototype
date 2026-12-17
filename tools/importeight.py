"""The eight people of the prologue in the first captain's style (SCYLD-Eight.zip, 2026-12-17).

    py -3.13 tools/importeight.py

Erik's sheets are drawn for the game already: 128 x 128, 32 px cells, in the roster's layout (rows front, right,
back: idle, step A, step B, crouch; then cheer, hurt, kneel, knocked down). Kept in tools/atlas_src/people/eight
(the zip's Cast/Native), and copied as they are to art/people32/<name>.png, which data/tiles.lua TL.drawn32 wears.
They walk as the captain does (classic: src/render.lua). The earlier, finer sheets and their jog strips are in
tools/atlas_src/people/v2, and tools/cutpeople32.py no longer cuts them over these.
"""
import os
import shutil

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "atlas_src", "people", "eight")
OUT = os.path.join(HERE, "..", "art", "people32")
NAMES = ["freawyn", "cuthred", "garmund", "osric", "old_ealhstan", "eadwig", "old_hunlaf", "hildeburh"]


def main():
    for name in NAMES:
        src = os.path.join(SRC, name + ".png")
        im = Image.open(src)
        assert im.size == (128, 128), (name, im.size)
        shutil.copyfile(src, os.path.join(OUT, name + ".png"))
        print("%-14s -> art/people32/%s.png" % (name, name))


if __name__ == "__main__":
    main()

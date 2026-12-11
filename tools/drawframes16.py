"""The interface frames and the recruit mark, in the keep's look: dark iron with a bevel, a gold inner rule, gold
studs at the corners of windows. Each frame is a nine-slice (src/render/menus.lua FRAMES): its corners keep their
pixels, its edges and middle stretch, its middle is clear (the renderer fills it first).

Layout of art/ui16/frames.png:
  window  32x32 at (0, 0),  corners 7     popups and windows
  panel   32x32 at (32, 0), corners 5     the side panel
  row     12x12 at (64, 0), corners 4     an option, a button
  chosen  12x12 at (76, 0), corners 4     the chosen option
  recruit  8x8  at (88, 0)                the mark for "someone may join you" (8 px cell 11, 0)
  pointer  8x8  at (96, 0)                the arrow at the chosen card (8 px cell 12, 0)
Run: py tools/drawframes16.py [png]"""
import os
import sys
from PIL import Image

HEX = {"o": "181229", "d": "2a2942", "s": "534664", "n": "6f6e72", "L": "8c8a86", "g": "ebb85b", "G": "a15c34",
       "h": "fff1a9", "e": "349c58", "E": "6dba79"}


def rgb(c):
    h = HEX[c]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def ring(im, x0, y0, w, h, inset, top_left, bottom_right=None):
    bottom_right = bottom_right or top_left
    x1, y1 = x0 + w - 1 - inset, y0 + h - 1 - inset
    a, b = x0 + inset, y0 + inset
    for x in range(a, x1 + 1):
        im.putpixel((x, b), rgb(top_left)); im.putpixel((x, y1), rgb(bottom_right))
    for y in range(b, y1 + 1):
        im.putpixel((a, y), rgb(top_left)); im.putpixel((x1, y), rgb(bottom_right))


def stud(im, cx, cy):
    """A gold stud: a little diamond, lit at the upper left, ringed dark."""
    for dx, dy in ((0, -2), (-2, 0), (2, 0), (0, 2), (-1, -1), (1, -1), (-1, 1), (1, 1)):
        im.putpixel((cx + dx, cy + dy), rgb("o"))
    for dx, dy, c in ((0, -1, "g"), (-1, 0, "g"), (0, 0, "h"), (1, 0, "G"), (0, 1, "G")):
        im.putpixel((cx + dx, cy + dy), rgb(c))


def build():
    im = Image.new("RGBA", (104, 32), (0, 0, 0, 0))
    # The window: outline, an iron bevel, a dark band, the gold rule, studs at the corners.
    ring(im, 0, 0, 32, 32, 0, "o")
    ring(im, 0, 0, 32, 32, 1, "n", "d")
    ring(im, 0, 0, 32, 32, 2, "s", "d")
    ring(im, 0, 0, 32, 32, 3, "o")
    ring(im, 0, 0, 32, 32, 4, "g", "G")
    for cx, cy in ((3, 3), (28, 3), (3, 28), (28, 28)): stud(im, cx, cy)
    # The panel: the same iron, a plainer rule.
    ring(im, 32, 0, 32, 32, 0, "o")
    ring(im, 32, 0, 32, 32, 1, "s", "d")
    ring(im, 32, 0, 32, 32, 2, "o")
    ring(im, 32, 0, 32, 32, 3, "G", "G")
    # A row: iron, beveled. Chosen: gold, lit at the upper left.
    ring(im, 64, 0, 12, 12, 0, "o")
    ring(im, 64, 0, 12, 12, 1, "s", "d")
    ring(im, 76, 0, 12, 12, 0, "o")
    ring(im, 76, 0, 12, 12, 1, "h", "g")
    ring(im, 76, 0, 12, 12, 2, "G", "G")
    # The recruit mark: a green plus.
    plus = ["..ooo...", "..oEo...", "oooeooo.", "oEeeeeo.", "oooeooo.", "..oeo...", "..ooo...", "........"]
    for y, row in enumerate(plus):
        for x, c in enumerate(row):
            if c != ".": im.putpixel((88 + x, y), rgb(c))
    arrow = ["oo......", "ohoo....", "ohggoo..", "ohgggGo.", "ohgGGo..", "ohGoo...", "ooo.....", "........"]
    for y, row in enumerate(arrow):
        for x, c in enumerate(row):
            if c != ".": im.putpixel((96 + x, y), rgb(c))
    return im


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "ui16", "frames.png")
    build().save(out)
    print("wrote", out)

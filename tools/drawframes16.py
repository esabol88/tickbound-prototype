"""The interface frames and the recruit mark, in the "gilded night" look (after the menus of HD-2D console RPGs,
drawn our own way): deep ink windows inside a thin double rule of gold, small diamond ornaments at the corners,
and a chosen option lit by a gold sheen that fades to the right. Each frame is a nine-slice
(src/render/menus.lua FRAMES): its corners keep their pixels, its edges and middle stretch, its middle is clear
(the renderer fills it first, with a gradient).

Layout of art/ui16/frames.png:
  window  32x32 at (0, 0),  corners 8     popups and windows
  panel   32x32 at (32, 0), corners 6     the side panel
  row     12x12 at (64, 0), corners 4     an option, a button, a keycap
  chosen  12x12 at (76, 0), corners 4     the chosen option: gold rules above, below and at the left
  recruit  8x8  at (88, 0)                the mark for "someone may join you" (8 px cell 11, 0)
  pointer  8x8  at (96, 0)                the cursor at the chosen option: a gold diamond
Run: py tools/drawframes16.py [png]"""
import os
import sys
from PIL import Image

HEX = {"o": "181229", "d": "2a2942", "s": "534664", "n": "6f6e72", "L": "8c8a86", "g": "ebb85b", "G": "a15c34",
       "h": "fff1a9", "e": "349c58", "E": "6dba79", "c": "c78539", "w": "764032"}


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


def px(im, x, y, c):
    im.putpixel((x, y), rgb(c))


def ornament(im, cx, cy, sx, sy, big):
    """A corner ornament where the two gold rules meet: a diamond, lit at the top, with a short tick running
    inward along each rule. (sx, sy): which way is inward."""
    pts = [(0, -2), (-1, -1), (1, -1), (-2, 0), (2, 0), (-1, 1), (1, 1), (0, 2)] if big else \
          [(0, -1), (-1, 0), (1, 0), (0, 1)]
    for dx, dy in pts: px(im, cx + dx, cy + dy, "o")
    px(im, cx, cy, "h")
    if big:
        px(im, cx, cy - 1, "h"); px(im, cx - 1, cy, "g"); px(im, cx + 1, cy, "g"); px(im, cx, cy + 1, "c")
        for k in (3, 4): px(im, cx + k * sx, cy + 2 * sy, "c"); px(im, cx + 2 * sx, cy + k * sy, "c")


def build():
    im = Image.new("RGBA", (104, 32), (0, 0, 0, 0))
    # The window: a dark outline, a clear pixel, the bright rule, two clear pixels, a dim inner rule; a diamond
    # at each corner where the bright rule turns.
    ring(im, 0, 0, 32, 32, 0, "o")
    ring(im, 0, 0, 32, 32, 2, "g", "c")
    ring(im, 0, 0, 32, 32, 5, "w")
    for cx, cy, sx, sy in ((2, 2, 1, 1), (29, 2, -1, 1), (2, 29, 1, -1), (29, 29, -1, -1)):
        ornament(im, cx, cy, sx, sy, True)
    # The panel: a single rule of darker gold, small diamonds at its corners.
    ring(im, 32, 0, 32, 32, 0, "o")
    ring(im, 32, 0, 32, 32, 2, "c", "w")
    for cx, cy in ((34, 2), (61, 2), (34, 29), (61, 29)): ornament(im, cx, cy, 1, 1, False)
    # A row: a hairline of bronze round a clear middle.
    ring(im, 64, 0, 12, 12, 0, "w")
    # Chosen: a bright rule above and below and at the left; the right end left open, so the sheen can fade.
    for x in range(76, 88):
        px(im, x, 0, "h" if x < 80 else "g"); px(im, x, 11, "c")
    for y in range(0, 12): px(im, 76, y, "g")
    # The recruit mark: a green plus.
    plus = ["..ooo...", "..oEo...", "oooeooo.", "oEeeeeo.", "oooeooo.", "..oeo...", "..ooo...", "........"]
    for y, row in enumerate(plus):
        for x, c in enumerate(row):
            if c != ".": im.putpixel((88 + x, y), rgb(c))
    cursor = ["...o....", "..oho...", ".ohhgo..", "ohhggco.", ".ogccw..", "..ocw...", "...o....", "........"]
    for y, row in enumerate(cursor):
        for x, c in enumerate(row):
            if c != ".": im.putpixel((96 + x, y), rgb(c))
    return im


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join("art", "ui16", "frames.png")
    build().save(out)
    print("wrote", out)

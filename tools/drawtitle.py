"""The start menu's art: the SCYLD wordmark with its mountain mark, and the menu's icons, in Mini Medieval's golds.
The wordmark is set in a serif from the system's fonts (Bookman Old Style Bold, or Georgia Bold), rendered as
hard pixels with no smoothing, then given a gold ramp and an outline. The renderer draws it at twice size.
The backdrop (art/title/backdrop.png) is the owner's own painting, scaled to the canvas with a 64-colour palette.
Writes art/title/wordmark.png and art/title/icons.png. Run: python tools/drawtitle.py"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

def rgb(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

OUT = rgb("181229")
RAMP = [rgb("fff1a9"), rgb("ebb85b"), rgb("ebb85b"), rgb("c78539"), rgb("a15c34")]  # top to bottom
FONTS = ["C:/Windows/Fonts/BOOKOSB.TTF", "C:/Windows/Fonts/georgiab.ttf"]

def wordmark(text="SCYLD", cap=20):
    path = next(p for p in FONTS if os.path.exists(p))
    size = cap
    while True:  # find the size whose capitals are `cap` pixels tall
        f = ImageFont.truetype(path, size)
        box = f.getbbox("H")
        if box[3] - box[1] >= cap: break
        size += 1
    # Letters set one by one with a little extra space, as in an inscription.
    widths = [f.getbbox(ch)[2] - f.getbbox(ch)[0] for ch in text]
    gap = 3
    W = sum(widths) + gap * (len(text) - 1) + 8
    top = 14  # room for the mountain mark above
    H = top + cap + 6
    mask = Image.new("1", (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.fontmode = "1"
    x = 4
    for ch, w in zip(text, widths):
        bx = f.getbbox(ch)
        d.text((x - bx[0], top - box[1]), ch, font=f, fill=1)
        x += w + gap
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    m = mask.load()
    px = im.load()
    for y in range(H):
        for xx in range(W):
            if m[xx, y]:
                k = min(len(RAMP) - 1, max(0, (y - top) * len(RAMP) // cap))
                px[xx, y] = RAMP[k]
    # The mountain mark: three peaks in a gold line, centred over the name.
    cx = W // 2
    peaks = [(-21, 12), (-12, 5), (-6, 9), (0, 1), (7, 8), (12, 5), (21, 12)]
    pts = [(cx + dx, dy) for dx, dy in peaks]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for t in range(n + 1):
            X = round(x0 + (x1 - x0) * t / n); Y = round(y0 + (y1 - y0) * t / n)
            px[X, Y] = RAMP[1]
    for X in range(cx - 30, cx + 31):  # the line it stands on
        if px[X, 12][3] == 0: px[X, 12] = RAMP[3]
    px[cx, 1] = RAMP[0]; px[cx - 1, 2] = RAMP[0]  # snow on the peak
    # Outline: every clear pixel touching gold.
    src = im.copy().load()
    for y in range(H):
        for xx in range(W):
            if src[xx, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    a, b = xx + dx, y + dy
                    if 0 <= a < W and 0 <= b < H and src[a, b][3] and src[a, b] != OUT:
                        px[xx, y] = OUT; break
    return im

# Icons, 12x12, drawn in gold on clear: what each menu entry is.
ICONS = {
    "campaign": [  # a keep
        "............",
        "..g.g..g.g..",
        "..ggg..ggg..",
        "..ggggggg...",
        "..gGGGGGg...",
        "..gGgGGgG...",
        "..gGGGGGg...",
        "..gGGooGG...",
        "..gGGooGg...",
        ".gggggggggg.",
        "............",
        "............",
    ],
    "chronicle": [  # an open book
        "............",
        ".gggg..gggg.",
        ".gGGGggGGGg.",
        ".gGooggooGg.",
        ".gGGGggGGGg.",
        ".gGooggooGg.",
        ".gGGGggGGGg.",
        ".gGooggooGg.",
        ".gggggggggg.",
        "....gggg....",
        "............",
        "............",
    ],
    "tests": [  # crossed swords
        "............",
        ".g........g.",
        "..g......g..",
        "...g....g...",
        "....g..g....",
        ".....gg.....",
        ".....gg.....",
        "....g..g....",
        ".ggg....ggg.",
        "..g......g..",
        ".g........g.",
        "............",
    ],
    "quit": [  # power
        "............",
        ".....gg.....",
        "..g..gg..g..",
        ".g...gg...g.",
        ".g...gg...g.",
        ".g........g.",
        ".g........g.",
        "..g......g..",
        "...gggggg...",
        "............",
        "............",
        "............",
    ],
    "back": [  # an arrow back
        "............",
        "....g.......",
        "...gg.......",
        "..gggggggg..",
        ".ggggggggg..",
        "..gggggggg..",
        "...gg....g..",
        "....g....g..",
        ".........g..",
        "..ggggggg...",
        "............",
        "............",
    ],
    "test": [  # a small diamond, for the tests' own list
        "............",
        "............",
        ".....gg.....",
        "....gGGg....",
        "...gGGGGg...",
        "..gGGGGGGg..",
        "..gGGGGGGg..",
        "...gGGGGg...",
        "....gGGg....",
        ".....gg.....",
        "............",
        "............",
    ],
}
ORDER = ["campaign", "chronicle", "tests", "quit", "back", "test"]

def icons():
    im = Image.new("RGBA", (12 * len(ORDER), 12), (0, 0, 0, 0))
    col = {"g": RAMP[1], "G": RAMP[3], "o": OUT}
    for i, name in enumerate(ORDER):
        rows = ICONS[name]
        assert len(rows) == 12, name
        for y, r in enumerate(rows):
            assert len(r) == 12, (name, r)
            for x, ch in enumerate(r):
                if ch != ".": im.putpixel((i * 12 + x, y), col[ch])
    return im

if __name__ == "__main__":
    os.makedirs(os.path.join("art", "title"), exist_ok=True)
    wordmark().save(os.path.join("art", "title", "wordmark.png"))
    icons().save(os.path.join("art", "title", "icons.png"))
    print("wrote art/title/wordmark.png, art/title/icons.png (icons: " + ", ".join(ORDER) + ")")

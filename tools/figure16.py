"""Shared pieces for 16x16 figures drawn as text grids (tools/drawhero16.py, tools/drawfolk16.py).
A sheet has rows 0 facing down, 1 facing up, 2 facing right (left is mirrored in game);
columns 0 idle, 1-4 walk, 5 lunge, 6 hurt. src/render.lua heroTile reads this layout."""
from PIL import Image

OUTLINE = "181229"  # a step off the pack's night blue (18,14,35), which the game's loader makes transparent

def lift(grid, x0, x1, y0=12):
    """One leg raised a pixel: columns x0..x1 of rows y0-15 move up one row."""
    g = [list(l) for l in grid]
    for y in range(y0, 15):
        for x in range(x0, x1 + 1):
            g[y][x] = grid[y + 1][x]
    for x in range(x0, x1 + 1):
        g[15][x] = "."
    return ["".join(l) for l in g]

def shift(grid, dx, rows):
    """Rows moved sideways by dx (the upper body leaning)."""
    g = list(grid)
    for y in rows:
        l = grid[y]
        g[y] = ("." * dx + l[:16 - dx]) if dx > 0 else (l[-dx:] + "." * -dx)
    return g

def paint(grid, marks):
    g = [list(l) for l in grid]
    for (x, y), ch in marks.items():
        g[y][x] = ch
    return ["".join(l) for l in g]

def arms_out(grid, row, hand):
    """Both hands thrown out to the sides at `row` (the lunge, seen from front or back)."""
    return paint(grid, {(0, row): "o", (0, row + 1): "o", (1, row): hand, (1, row + 1): "o",
                        (15, row): "o", (15, row + 1): "o", (14, row): hand, (14, row + 1): "o"})

def eyes_shut(grid, skin):
    """Every eye pixel ('e') becomes skin shade."""
    return [l.replace("e", skin) for l in grid]

def bob(grid, hem=12):
    """The body a pixel higher, mid-step (the legs passing under it): rows 1-hem move up a row; the hem stays,
    so the body stretches rather than floats."""
    if grid[0].strip("."): return grid  # nothing above the head to rise into
    g = list(grid)
    for y in range(0, hem):
        g[y] = grid[y + 1]
    return g

def dip(grid, hem=12):
    """The body a pixel lower, putting its weight into a blow: rows 0 to hem-1 move down a row onto the hem."""
    g = list(grid)
    for y in range(hem, 0, -1):
        g[y] = grid[y - 1]
    g[0] = "." * 16
    return g

def four_way(front, back, right, stride, passing, legs, arm_row, hand, reach, shade, top=11, hem=12):
    """The seven frames for each direction from three idle poses. top: the first row the side view's stride
    replaces; hem: the last row of the body (the legs are below it). The hero's plan: top 11, hem 12; the
    big-headed plan of tools/drawpeople16.py: top 12, hem 13.
    stride, passing: the side view's rows from `top` down while walking. legs: (left x0, x1, right x0, x1) of
    the legs in the front and back views. arm_row: the row hands are thrown out at. reach: marks for the side
    lunge's arm (after the body leans one pixel forward). shade: the skin shade for shut eyes."""
    lx0, lx1, rx0, rx1 = legs
    def fb(g, hurt_eyes):
        hurt = shift(g, 1, range(0, top))
        if hurt_eyes: hurt = eyes_shut(hurt, shade)
        return [g, bob(lift(g, rx0, rx1, hem), hem), g, bob(lift(g, lx0, lx1, hem), hem), g,
                dip(arms_out(g, arm_row, hand), hem), hurt]
    side_stride = right[:top] + stride
    side_pass = bob(right[:top] + passing, hem)
    lunge = dip(paint(shift(right, 2, range(0, top)), {(x + 1, y): c for (x, y), c in reach.items() if x + 1 < 16})[:top] + stride, hem)
    hurt = eyes_shut(shift(right, -1, range(0, top)), shade)
    return [fb(front, True), fb(back, False), [right, side_stride, side_pass, side_stride, side_pass, lunge, hurt]]

# Light comes from the upper left. Each colour's step darker and step lighter in Mini Medieval's ramps.
RAMPS = [
    ["181229", "2a2942", "3a3550", "534664", "6f6e72", "8c8a86", "aea47e", "dacea4", "fff1a9"],
    ["2a2942", "57525e", "6f6e72"], ["534664", "66636c", "8c8a86"],
    ["402e2b", "764032", "a15c34", "c78539", "ebb85b", "fff1a9"],
    ["3a1b40", "7a2849", "b74132", "e67146", "ebb85b"], ["7a2849", "c23753", "e67a84"],
    ["2a2942", "24505f", "2a7d75", "6dba79"], ["4c5a29", "56642e", "7e9432", "c9c03d"],
    ["2a2942", "349c58", "6dba79"],
]
DARKER, LIGHTER = {}, {}
for ramp in RAMPS:
    for i, c in enumerate(ramp):
        if i > 0: DARKER.setdefault(c, ramp[i - 1])
        if i + 1 < len(ramp): LIGHTER.setdefault(c, ramp[i + 1])

def _hex(p): return "%02x%02x%02x" % p[:3]
def _rgba(h): return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def finish(img, size=16):
    """The finishing pass every figure gets, frame by frame:
    - selective outline: on the lit sides (top and left) the outer outline takes the darker shade of the colour
      it bounds instead of the night outline, so figures sit in the light rather than being cut out of it;
    - a rim of light: the first pixel inside that edge (from the top) steps one shade lighter."""
    px = img.load()
    W, H = img.size
    o = _rgba(OUTLINE)
    src = img.copy().load()
    def clear(x, y, fx, fy):
        if x < fx or y < fy or x >= fx + size or y >= fy + size: return True
        return src[x, y][3] == 0
    for fy in range(0, H, size):
        for fx in range(0, W, size):
            for y in range(fy, fy + size):
                for x in range(fx, fx + size):
                    p = src[x, y]
                    if p[3] == 0: continue
                    if p[:3] == o[:3]:
                        # an outer outline pixel on the top or left of a shape
                        for dx, dy, ox, oy in ((0, 1, 0, -1), (1, 0, -1, 0)):
                            if clear(x + ox, y + oy, fx, fy) and not clear(x + dx, y + dy, fx, fy):
                                inner = src[x + dx, y + dy]
                                d = DARKER.get(_hex(inner))
                                if inner[:3] != o[:3] and d and d != OUTLINE:
                                    px[x, y] = _rgba(d)
                                break
                    elif y - 1 >= fy:
                        # just under the top edge: the outline above it has clear air above that
                        up = src[x, y - 1]
                        if up[3] and up[:3] == o[:3] and clear(x, y - 2, fx, fy):
                            l = LIGHTER.get(_hex(p))
                            if l: px[x, y] = _rgba(l)
    return img

def build(rows, pal):
    """rows: three lists of seven grids. pal: letter -> hex colour ('.' is clear; 'o' and 'e' default to
    the outline colour)."""
    pal = dict(pal)
    pal.setdefault("o", OUTLINE)
    pal.setdefault("e", OUTLINE)
    img = Image.new("RGBA", (16 * 7, 16 * 3), (0, 0, 0, 0))
    px = img.load()
    for r, frames in enumerate(rows):
        for c, grid in enumerate(frames):
            assert len(grid) == 16 and all(len(l) == 16 for l in grid), (r, c, [len(l) for l in grid])
            for y, line in enumerate(grid):
                for x, ch in enumerate(line):
                    if ch != ".":
                        h = pal[ch]
                        px[c * 16 + x, r * 16 + y] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
    return finish(img)

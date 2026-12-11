"""Shared pieces for 16x16 figures drawn as text grids (tools/drawhero16.py, tools/drawfolk16.py).
A sheet has rows 0 facing down, 1 facing up, 2 facing right (left is mirrored in game);
columns 0 idle, 1-4 walk, 5 lunge, 6 hurt. src/render.lua heroTile reads this layout."""
from PIL import Image

OUTLINE = "181229"  # a step off the pack's night blue (18,14,35), which the game's loader makes transparent

def lift(grid, x0, x1):
    """One leg raised a pixel: columns x0..x1 of rows 12-15 move up one row."""
    g = [list(l) for l in grid]
    for y in range(12, 15):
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

def four_way(front, back, right, stride, passing, legs, arm_row, hand, reach, shade, top=11):
    """The seven frames for each direction from three idle poses.
    stride, passing: the side view's rows from `top` down while walking. legs: (left x0, x1, right x0, x1) of
    the legs in the front and back views. arm_row: the row hands are thrown out at. reach: marks for the side
    lunge's arm (after the body leans one pixel forward). shade: the skin shade for shut eyes."""
    lx0, lx1, rx0, rx1 = legs
    def fb(g, hurt_eyes):
        hurt = shift(g, 1, range(0, top))
        if hurt_eyes: hurt = eyes_shut(hurt, shade)
        return [g, lift(g, rx0, rx1), g, lift(g, lx0, lx1), g, arms_out(g, arm_row, hand), hurt]
    side_stride = right[:top] + stride
    side_pass = right[:top] + passing
    lunge = paint(shift(right, 1, range(0, top)), reach)[:top] + stride
    hurt = eyes_shut(shift(right, -1, range(0, top)), shade)
    return [fb(front, True), fb(back, False), [right, side_stride, side_pass, side_stride, side_pass, lunge, hurt]]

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
    return img

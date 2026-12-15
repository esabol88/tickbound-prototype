"""Cut Erik's red-caped captain sheet (tools/atlas_src/captain_sheet_src.png) into the game's 32 px hero sheet.

Source: a 4x4 grid on a green screen, upscaled about 8.9x and not on an exact pixel grid.
  row 0 front (idle, step A, step B, crouch), row 1 right side (same), row 2 back (same),
  row 3 cheer, hurt, kneel, knocked down.
Output: art/hero/captain32.png, the same layout as captain16.png (tools/drawhero16.py) at 32 px:
  rows 0 facing down, 1 facing up, 2 facing right (left is mirrored);
  columns 0 idle, 1-4 walk, 5 lunge, 6 hurt.

Each output pixel takes the most common colour of its block in the source, so the upscale's soft edges and
JPEG-like noise fall away. Every frame uses one scale, so the hero is the same size in every pose. Frames sit
on the tile's bottom edge and are centred on the head, which stays still while the cape and legs swing.
"""
import collections
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "atlas_src", "captain_sheet_src.png")
OUT = os.path.join(HERE, "..", "art", "hero", "captain32.png")
SIZE = 32
FIG_H = 31  # art pixels from the top of the hair to the soles in the standing frames (one row of headroom)


def load():
    im = np.array(Image.open(SRC).convert("RGB"))
    mask = ~((im[:, :, 1].astype(int) > 150) & (im[:, :, 1].astype(int) > im[:, :, 0].astype(int) + 50)
             & (im[:, :, 1].astype(int) > im[:, :, 2].astype(int) + 50))
    return im, mask


def cells(im, mask):
    H, W, _ = im.shape
    out = {}
    for r in range(4):
        for c in range(4):
            y0, y1, x0, x1 = r * H // 4, (r + 1) * H // 4, c * W // 4, (c + 1) * W // 4
            m = mask[y0:y1, x0:x1].copy()
            # Ignore specks (the hurt frame's "!" lines are kept: they are large)
            ys, xs = np.nonzero(m)
            top, bot = ys.min(), ys.max()
            head = m[top:top + max(1, (bot - top) * 2 // 5)]
            hx = np.nonzero(head.any(0))[0]
            out[(r, c)] = dict(x0=x0, y0=y0, x1=x1, y1=y1, top=y0 + top, bot=y0 + bot,
                               cx=x0 + (hx.min() + hx.max()) / 2)
    return out


def cut(im, mask, cell, scale, center_x=None):
    """One frame: SIZE x SIZE RGBA, feet on the bottom row, centred on the head."""
    frame = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    px = frame.load()
    cx = cell["cx"] if center_x is None else center_x
    left = cx - SIZE * scale / 2
    top = cell["bot"] + 1 - SIZE * scale
    for oy in range(SIZE):
        for ox in range(SIZE):
            sx0, sy0 = int(round(left + ox * scale)), int(round(top + oy * scale))
            sx1, sy1 = int(round(left + (ox + 1) * scale)), int(round(top + (oy + 1) * scale))
            # Stay inside this cell: a neighbour's cape must not leak in.
            sx0, sx1 = max(sx0, cell["x0"]), min(sx1, cell["x1"])
            sy0, sy1 = max(sy0, cell["y0"]), min(sy1, cell["y1"])
            if sx1 <= sx0 or sy1 <= sy0:
                continue
            # The block's inner part: the edges of a block are where the upscale blurs.
            ix = max(1, (sx1 - sx0) // 4)
            iy = max(1, (sy1 - sy0) // 4)
            blk_m = mask[sy0 + iy:sy1 - iy, sx0 + ix:sx1 - ix]
            if blk_m.size == 0 or blk_m.mean() < 0.5:
                continue
            blk = im[sy0 + iy:sy1 - iy, sx0 + ix:sx1 - ix][blk_m]
            # Most common colour after a light quantise, then the mean of those source pixels.
            q = (blk // 24)
            keys = [tuple(k) for k in q]
            best = collections.Counter(keys).most_common(1)[0][0]
            sel = blk[(q == np.array(best)).all(1)]
            r, g, b = sel.mean(0).astype(int)
            if g > r + 30 and g > b + 30:
                continue  # green-screen fringe
            px[ox, oy] = (int(r), int(g), int(b), 255)
    return frame


EYE = (6, 2, 9)  # the pupils' near-black


def dark_eyes(frame):
    """At 32 px each eye's white catchlight is a single pixel and reads as a white eye: make the eyes all pupil.
    Only the head (top half) is touched; the armour's highlights lower down stay."""
    px = frame.load()
    for y in range(SIZE // 2):
        for x in range(SIZE):
            r, g, b, a = px[x, y]
            if a and r > 230 and g > 220 and b > 190:
                px[x, y] = EYE + (255,)
    return frame


def skinlike(p):
    r, g, b, a = p
    return a and r > 150 and g > 70 and r > b + 60


def even_eyes(frame):
    """Front-facing frames: the shrink keeps one eye's dark pupil beside its white catchlight and loses the
    other's, so one eye is 2 px wide and the other 1. The catchlights mark where each eye is: a dark pixel
    beside one, with skin on its far side, is the extra pupil column and becomes skin. dark_eyes() then
    turns the catchlights into the pupils, so both eyes are the same 1 px column. Run before dark_eyes()."""
    px = frame.load()
    white = lambda p: p[3] and p[0] > 230 and p[1] > 220 and p[2] > 190
    dark = lambda p: p[3] and sum(p[:3]) < 150
    skin = (253, 201, 135, 255)
    lights = [(x, y) for y in range(SIZE // 2) for x in range(SIZE) if white(px[x, y])]
    for x, y in lights:
        for d in (-1, 1):
            nx, fx = x + d, x + 2 * d
            if 0 <= fx < SIZE and dark(px[nx, y]) and skinlike(px[fx, y]):
                px[nx, y] = skin
    return frame


def keep_largest(frame):
    """Drop everything not joined to the figure (the hurt frame's '!' lines)."""
    a = np.array(frame)
    solid = a[:, :, 3] > 0
    seen = np.zeros_like(solid)
    best = None
    for y0, x0 in zip(*np.nonzero(solid)):
        if seen[y0, x0]:
            continue
        comp, stack = [], [(y0, x0)]
        seen[y0, x0] = True
        while stack:
            y, x = stack.pop()
            comp.append((y, x))
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < SIZE and 0 <= nx < SIZE and solid[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    stack.append((ny, nx))
        if best is None or len(comp) > len(best):
            best = comp
    out = np.zeros_like(a)
    for y, x in best or []:
        out[y, x] = a[y, x]
    return Image.fromarray(out, "RGBA").copy()


LEG_SEAM = 25  # facing down: the row below the belt, where the hips meet the tunic's hem


def alternate_legs(step_a, step_b, seam=LEG_SEAM, x0=9, x1=24):
    """The source's two front steps put the same foot forward (step B differs only in the arm swing), so the walk
    read as a limp (Erik, 2026-12-13). Step B keeps its own upper body and takes step A's legs mirrored: the
    other foot forward. The cape (left of x0) is not mirrored. The mirror's axis is the middle of step A's feet,
    so the legs land under the hips."""
    pa = step_a.load()
    feet = [x for y in range(seam + 2, SIZE) for x in range(x0, x1 + 1) if pa[x, y][3]]
    axis = min(feet) + max(feet)
    out = step_b.copy()
    po = out.load()
    for y in range(seam, SIZE):
        for x in range(x0, x1 + 1):
            po[x, y] = (0, 0, 0, 0)
        for x in range(x0, x1 + 1):
            sx = axis - x
            if x0 <= sx <= x1:
                po[x, y] = pa[sx, y]
    return out

def _red(p):
    return p[3] and p[0] > 110 and p[1] < 80 and p[2] < 75 and p[0] > 2 * p[1]


def _gold(p):
    return p[3] and p[0] > 150 and p[2] < 70 and p[1] > 0.57 * p[0]  # not the hands' skin, which has more blue


def plain_cape(frame):
    """The source sheets put a gold tower on the back of the cape; Erik wants it plain red (2026-12-15). The tower
    is the gold set deep in red (a gold pixel with a lot of red around it, so Freawyn's hair over his shoulder is
    left alone); every pixel in its box, outline included, takes the cape's red from the same row, blended from
    the nearest red left of the box to the nearest red right of it, so the cape's shading runs straight through."""
    px = frame.load()
    W, H = frame.size
    deep = []
    for y in range(H):
        for x in range(W):
            if _gold(px[x, y]):
                n = sum(_red(px[i, j]) for j in range(max(0, y - 3), min(H, y + 4))
                        for i in range(max(0, x - 3), min(W, x + 4)))
                if n >= 12:
                    deep.append((x, y))
    if not deep:
        return frame
    x0, x1 = min(x for x, _ in deep) - 1, max(x for x, _ in deep) + 1
    y0, y1 = min(y for _, y in deep) - 1, max(y for _, y in deep) + 1
    for y in range(max(0, y0), min(H, y1 + 1)):
        left = next((x for x in range(x0 - 1, -1, -1) if _red(px[x, y])), None)
        right = next((x for x in range(x1 + 1, W) if _red(px[x, y])), None)
        if left is None and right is None:
            continue
        a, b = px[left if left is not None else right, y], px[right if right is not None else left, y]
        lx, rx = (left if left is not None else x0 - 1), (right if right is not None else x1 + 1)
        for x in range(max(0, x0), min(W, x1 + 1)):
            if not px[x, y][3]:
                continue
            t = (x - lx) / (rx - lx)
            px[x, y] = tuple(int(round(a[k] + (b[k] - a[k]) * t)) for k in range(3)) + (255,)
    return frame


def main():
    im, mask = load()
    cs = cells(im, mask)
    standing = [cs[(r, 0)]["bot"] - cs[(r, 0)]["top"] + 1 for r in range(3)]
    scale = max(standing) / FIG_H
    print("scale %.2f source px per art px" % scale)
    # (game row, source row): down = front, up = back, right = side
    rows = [(0, 0), (1, 2), (2, 1)]
    hurt = cs[(3, 1)]
    sheet = Image.new("RGBA", (SIZE * 7, SIZE * 3), (0, 0, 0, 0))
    for game_row, src_row in rows:
        idle, a, b = cs[(src_row, 0)], cs[(src_row, 1)], cs[(src_row, 2)]
        # Keep the head in one place across the walk: centre every frame of a row on the idle head.
        frames = [idle, a, idle, b, idle, a, hurt if game_row != 1 else idle]
        step_a = None
        for col, cell in enumerate(frames):
            f = keep_largest(cut(im, mask, cell, scale))
            if game_row == 0 and col < 6:  # facing down, not the hurt frame (its eyes are shut)
                f = even_eyes(f)
            f = dark_eyes(f)
            if game_row == 1:  # the back: a plain red cape (plain_cape)
                f = plain_cape(f)
            if game_row == 0 and col == 1:
                step_a = f
            if game_row == 0 and col == 3:  # the other foot forward (alternate_legs)
                f = alternate_legs(step_a, f)
            sheet.paste(f, (col * SIZE, game_row * SIZE))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print("wrote", os.path.normpath(OUT), sheet.size)


if __name__ == "__main__":
    main()

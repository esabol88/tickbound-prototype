"""Cut Erik's red-caped captain sheet (tools/atlas_src/captain_sheet_src.png) into the game's 32 px hero sheet.

Source: Erik's first red-caped captain sheet, the rounder, bigger-headed captain: Erik went back to him from the
movement sheet of 2026-12-15 (kept as tools/atlas_src/captain_v2_sheet_src.png, with its jog strip) on
2026-12-17, and the rest of the cast is to follow in his style. A 4x4 grid on a green screen, upscaled about
8.9x and not on an exact pixel grid.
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
# The captain, a row shorter: cut at 31 he stood a pixel taller and his head a pixel or two wider than the
# prologue's eight (SCYLD-Eight.zip, 29 px); Erik saw it (2026-12-17). His carry and wounded sheets follow.
HERO_FIG_H = 30


def load():
    im = np.array(Image.open(SRC).convert("RGB"))
    mask = ~((im[:, :, 1].astype(int) > 150) & (im[:, :, 1].astype(int) > im[:, :, 0].astype(int) + 50)
             & (im[:, :, 1].astype(int) > im[:, :, 2].astype(int) + 50))
    return im, mask


def cells(im, mask, head_frac=0.25):
    H, W, _ = im.shape
    out = {}
    for r in range(4):
        for c in range(4):
            y0, y1, x0, x1 = r * H // 4, (r + 1) * H // 4, c * W // 4, (c + 1) * W // 4
            m = mask[y0:y1, x0:x1].copy()
            # Ignore specks (the hurt frame's "!" lines are kept: they are large)
            ys, xs = np.nonzero(m)
            top, bot = ys.min(), ys.max()
            # the head alone (a quarter of the figure: lower down, a streaming cape pulls the centre back); the
            # first captain's walk was cut with two fifths, and keeps it (main)
            head = m[top:top + max(1, int((bot - top) * head_frac))]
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


def _skin(p):
    return p[3] and p[0] > 150 and p[1] > 90 and p[0] > p[2] + 40


def mirror_face(frame, y0=11, y1=15):
    """Facing out: the eyes made a pair. Cut a row shorter (HERO_FIG_H), one eye kept its highlight as a grey-pink
    pixel beside the pupil and the other did not, so he looked cross-eyed (Erik's cockeye.png, 2026-12-17). His
    face is symmetrical from the front and his right eye (on the viewer's left) comes out clean, so in the rows of
    the brows and eyes, inside the face's skin, the left half is mirrored onto the right. The fringe above (rows
    before y0) keeps its sweep. The centre is the middle of the skin at the cheeks (row y1)."""
    a = np.array(frame)
    W = a.shape[1]
    xs = [x for x in range(W) if _skin(a[y1, x])]
    if not xs:
        return frame
    lo, hi = min(xs), max(xs)
    c2 = lo + hi
    out = a.copy()
    for y in range(y0, y1 + 1):
        for x in range(W):
            m = c2 - x
            if 2 * x > c2 and lo <= m and x <= hi:
                out[y, x] = a[y, m]
    return Image.fromarray(out, "RGBA")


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


STRIDE_SQUEEZE = 0.3  # how far the side strides' feet are drawn in, at the soles (Erik, 2026-12-15)


def narrow_stride(frame, squeeze=STRIDE_SQUEEZE):
    """The sheets' side steps are running strides, the feet nearly the tile's width apart; walking, his legs came
    out too far (Erik, 2026-12-15). Below the hips each row is drawn in toward the middle of the hips, not at all
    at the hips and by `squeeze` at the soles, so the stride closes like a narrower angle of the legs."""
    a = np.array(frame)
    solid = a[:, :, 3] > 0
    ys = np.nonzero(solid.any(1))[0]
    if len(ys) == 0:
        return frame
    top, bot = ys.min(), ys.max()
    hip = int(top + 0.62 * (bot - top))
    xs = np.nonzero(solid[hip])[0]
    if len(xs) == 0:
        return frame
    cx = (xs.min() + xs.max()) / 2
    out = a.copy()
    for y in range(hip, bot + 1):
        k = 1 - squeeze * (y - hip) / max(1, bot - hip)
        row = np.zeros_like(a[y])
        for x in range(SIZE):
            sx = int(round(cx + (x - cx) / k))
            if 0 <= sx < SIZE:
                row[x] = a[y, sx]
        out[y] = row
    return Image.fromarray(out, "RGBA")


JOG_SRC = os.path.join(HERE, "atlas_src", "captain_v2_jog_src.png")  # (the v2 captain's; this one has no jog)


def jog_frames(scale, side_idle_h, path=JOG_SRC):
    """The side walk: a jog strip, one row of four on green: right foot forward, passing, left foot forward,
    passing. The v2 captain's is tools/atlas_src/captain_v2_jog_src.png ("Four pixel captains, one reversed
    stride", 2026-12-15, not used while the first captain is the hero); the prologue's people's are in tools/atlas_src/people/jog (SCYLD-Jog.zip). A strip is drawn at
    its own size, so it is cut at the figure's scale times the ratio of the two standing heights: everyone jogs
    at the height they stand. The movement sheets' own side steps were a sprint, and trimmed they flapped (Erik)."""
    im = np.array(Image.open(path).convert("RGB"))
    g, r, b = im[:, :, 1].astype(int), im[:, :, 0].astype(int), im[:, :, 2].astype(int)
    mask = ~((g > 150) & (g > r + 50) & (g > b + 50))
    H, W = mask.shape
    cells, heights = [], []
    for k in range(4):
        x0, x1 = k * W // 4, (k + 1) * W // 4
        m = mask[:, x0:x1]
        ys = np.nonzero(m.any(1))[0]
        top, bot = ys.min(), ys.max()
        hx = np.nonzero(m[top:top + max(1, (bot - top) // 4)].any(0))[0]
        cells.append(dict(x0=x0, y0=0, x1=x1, y1=H, top=top, bot=bot, cx=x0 + (hx.min() + hx.max()) / 2))
        heights.append(bot - top + 1)
    jscale = scale * max(heights) / side_idle_h
    return [keep_largest(cut(im, mask, c, jscale)) for c in cells]


def plain_cape_src(im, mask, cell):
    """plain_cape, done on the large source before the cut, for sheets whose tower is too big to paint out at
    32 px (the movement sheet of 2026-12-15). The tower is the gold with cape red on both sides of it (the gold
    wrist bands have his sleeve on one side); its box, a few pixels larger, is refilled row by row, blended from the
    cape just left of it to the cape just right of it. Changes im in place."""
    y0, y1, x0, x1 = cell["y0"], cell["y1"], cell["x0"], cell["x1"]
    sub = im[y0:y1, x0:x1].astype(int)
    m = mask[y0:y1, x0:x1]
    r, g, b = sub[:, :, 0], sub[:, :, 1], sub[:, :, 2]
    gold = m & (r > 170) & (g > 110) & (b < 100) & (g > 0.5 * r)
    # The tower has cape on both sides of it; a wrist band has his sleeve on one side.
    red = m & (r > 110) & (g < 80) & (b < 75)
    near = np.zeros_like(red)
    for d in range(18, 40, 3):
        near |= np.roll(red, d, axis=1) & np.roll(red, -d, axis=1)
    gold &= near
    ys, gx = np.nonzero(gold)
    if len(ys) < 30:
        return
    # The tower is one block: keep the gold near its middle (a stray gold pixel must not stretch the box).
    my, mx = np.median(ys), np.median(gx)
    keep = (abs(ys - my) < 32) & (abs(gx - mx) < 32)
    ys, gx = ys[keep], gx[keep]
    pad = 5
    by0, by1 = max(0, ys.min() - pad), min(sub.shape[0] - 1, ys.max() + pad)
    bx0, bx1 = max(1, gx.min() - pad), min(sub.shape[1] - 2, gx.max() + pad)
    for y in range(by0, by1 + 1):
        # The nearest cape red outside the box on each side (else the other side's).
        lx = next((x for x in range(bx0 - 1, -1, -1) if red[y, x]), None)
        rx = next((x for x in range(bx1 + 1, sub.shape[1]) if red[y, x]), None)
        if lx is None and rx is None:
            continue
        lx = lx if lx is not None else rx
        rx = rx if rx is not None else lx
        a, c = sub[y, lx], sub[y, rx]
        for x in range(bx0, bx1 + 1):
            if m[y, x]:
                t = 0 if rx == lx else (x - lx) / (rx - lx)
                im[y0 + y, x0 + x] = (a + (c - a) * t).astype(im.dtype)

def main():
    im, mask = load()
    cs = cells(im, mask, 0.4)
    standing = [cs[(r, 0)]["bot"] - cs[(r, 0)]["top"] + 1 for r in range(3)]
    scale = max(standing) / HERO_FIG_H
    print("scale %.2f source px per art px" % scale)
    for c in range(4):  # the back: the tower taken off in the source first (a row shorter, its gold base got through)
        plain_cape_src(im, mask, cs[(2, c)])
    # (game row, source row): down = front, up = back, right = side
    rows = [(0, 0), (1, 2), (2, 1)]
    hurt = cs[(3, 1)]
    sheet = Image.new("RGBA", (SIZE * 7, SIZE * 3), (0, 0, 0, 0))
    for game_row, src_row in rows:
        idle, a, b = cs[(src_row, 0)], cs[(src_row, 1)], cs[(src_row, 2)]
        # His walk as it always was (Erik, 2026-12-17: "not what it used to be"): step A, idle, step B, idle in
        # every direction, played on the walk's own clock with the hop (data/tiles.lua classic).
        frames = [idle, a, idle, b, idle, a, hurt if game_row != 1 else idle]
        step_a = None
        for col, cell in enumerate(frames):
            f = keep_largest(cut(im, mask, cell, scale))
            f = dark_eyes(f)
            if game_row == 0 and col < 6:  # facing down, not the hurt frame (its eyes are shut): a pair of eyes
                f = mirror_face(f)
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

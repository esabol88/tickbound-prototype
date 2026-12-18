# Draws the fortress map (maps/fortress.lua rows) with every restoration project from data/renew.lua outlined.
# Usage: py -3.13 tools/mapshot.py out.png [x0 y0 x1 y1] [scale]
import re, sys
from PIL import Image, ImageDraw
src = open("maps/fortress.lua", encoding="utf8").read()
rows = re.search(r"rows = \[\[\n(.*?)\]\]", src, re.S).group(1).split("\n")
rows = [r for r in rows if r]
col = {"^": (40, 36, 40), "#": (110, 100, 96), ".": (196, 180, 150), "+": (150, 90, 40), ":": (150, 140, 120), '"': (90, 130, 70),
       "=": (170, 160, 150), "%": (120, 110, 90), "x": (120, 100, 80), ",": (110, 140, 70), " ": (10, 10, 20)}
args = sys.argv[1:]
out = args[0]
x0, y0, x1, y1 = (int(v) for v in args[1:5]) if len(args) >= 5 else (0, 0, len(rows[0]) - 1, len(rows) - 1)
S = int(args[5]) if len(args) >= 6 else 8
im = Image.new("RGB", ((x1 - x0 + 1) * S, (y1 - y0 + 1) * S), (0, 0, 0))
d = ImageDraw.Draw(im)
for y in range(y0, y1 + 1):
    for x in range(x0, x1 + 1):
        c = rows[y][x] if y < len(rows) and x < len(rows[y]) else " "
        d.rectangle([(x - x0) * S, (y - y0) * S, (x - x0 + 1) * S - 1, (y - y0 + 1) * S - 1], fill=col.get(c, (220, 120, 200)))
        if S >= 12 and c not in col:
            d.text(((x - x0) * S + 2, (y - y0) * S), c, fill=(0, 0, 0))
ren = open("data/renew.lua", encoding="utf8").read()
for m in re.finditer(r'add\("(\w+)","[^"]*",(\d+),(\d+),"(\w+)"(?:,(\d+),(\d+))?', ren):
    pid, x, y, k = m.group(1), int(m.group(2)), int(m.group(3)), m.group(4)
    w, h = int(m.group(5) or 1), int(m.group(6) or 1)
    d.rectangle([(x - x0) * S, (y - y0) * S, (x - x0 + w) * S - 1, (y - y0 + h) * S - 1], outline=(255, 40, 40), width=2)
if S >= 8:
    for x in range(x0, x1 + 1, 5): d.text(((x - x0) * S, 0), str(x), fill=(255, 255, 0))
    for y in range(y0, y1 + 1, 5): d.text((0, (y - y0) * S), str(y), fill=(0, 255, 255))
im.save(out)

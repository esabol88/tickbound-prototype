"""Art round 8's people (art/people8): each roster figure's side-on jog strip merged into its sheet.

The roster sheets (art/roster/<id>.png, 128 x 128) are four columns: idle, stride A, stride B, crouch, a row
per facing (front, right, back) and a row of moments. The keep's residents (art/keep5/residents) are six
columns wide, with the jog in the side row's columns 1, 2, 4 and 5 (src/render.lua heroTile, t.jog). This
writes art/people8/sheets/<id>.png in that layout: the roster sheet, widened to six columns, with the jog
strip's four frames (right lead, passing, left lead, passing) in row 1, columns 1, 2, 4, 5.

    py -3.13 -P tools/composepeople8.py
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "people8", "people")
OUT = os.path.join(ROOT, "art", "people8", "sheets")
os.makedirs(OUT, exist_ok=True)
done = []
for pid in sorted(os.listdir(SRC)):
    jog_p = os.path.join(SRC, pid, "jog.png")
    sheet_p = os.path.join(ROOT, "art", "roster", pid + ".png")
    if not (os.path.isfile(jog_p) and os.path.isfile(sheet_p)):
        continue
    sheet = Image.open(sheet_p).convert("RGBA")
    jog = Image.open(jog_p).convert("RGBA")
    assert sheet.size == (128, 128) and jog.size == (128, 32), (pid, sheet.size, jog.size)
    out = Image.new("RGBA", (192, 128), (0, 0, 0, 0))
    out.paste(sheet, (0, 0))
    for k, col in enumerate((1, 2, 4, 5)):
        out.paste((0, 0, 0, 0), (col * 32, 32, col * 32 + 32, 64))
        out.paste(jog.crop((k * 32, 0, k * 32 + 32, 32)), (col * 32, 32))
    out.save(os.path.join(OUT, pid + ".png"))
    done.append(pid)
print(len(done), "sheets:", " ".join(done))

"""Bring Erik's complete roster (SCYLD-Roster-Complete.zip) into the game: the pool of characters to draw from.

    python tools/importroster.py <path to the unzipped SCYLD-Roster-Complete folder>

For each character NN-Name (ids 04 to 76):
  Transparent/NN-Name.png  128 x 128, 32 px cells  ->  art/roster/NN.png
  Portraits/NN-Name.png    1254 x 1254 painted bust ->  art/roster/portraits/NN.png, at 512 x 512
and writes data/roster.lua, the list the game reads (id, name, sprite, portrait).

The sheet's layout (Roster-Guide.txt):
  rows 0-2 face front, right, back; columns idle, stride A, stride B, crouch (mirror row 1 for left);
  row 3: cheer, shout, kneel, fallen.
The painted pose sheets (NN-Name.png at the top, and Reference/Green) are the source art and are not copied.
"""
import os
import re
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..")
PORTRAIT = 512
# Names the game already changed, so they do not clash with a named person (bram, dell) or are that person (Eadburh).
RENAMED = {"07": "Beorn Voss", "24": "Omber Brand", "48": "Eadburh"}


def main(src):
    out = os.path.join(REPO, "art", "roster")
    pout = os.path.join(out, "portraits")
    os.makedirs(pout, exist_ok=True)
    rows = []
    for name in sorted(os.listdir(os.path.join(src, "Transparent"))):
        m = re.match(r"^(\d+)-(.+)\.png$", name)
        if not m:
            continue
        num, title = m.group(1), m.group(2).replace("-", " ")
        sheet = Image.open(os.path.join(src, "Transparent", name)).convert("RGBA")
        assert sheet.size == (128, 128), (name, sheet.size)
        sheet.save(os.path.join(out, num + ".png"), optimize=True)
        portrait = Image.open(os.path.join(src, "Portraits", name)).convert("RGBA")
        portrait.resize((PORTRAIT, PORTRAIT), Image.LANCZOS).save(os.path.join(pout, num + ".png"), optimize=True)
        rows.append((num, RENAMED.get(num, title), title))
    with open(os.path.join(REPO, "data", "roster.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("-- The pool of characters to draw from: Erik's complete roster (tools/importroster.py writes this file).\n")
        f.write("-- Each: a 32 px sheet art/roster/<id>.png (front, right, back x idle, stride A, stride B, crouch; then\n")
        f.write("-- cheer, shout, kneel, fallen) and a painted portrait art/roster/portraits/<id>.png (512 x 512).\n")
        f.write("return {\n")
        for num, title, sheet in rows:
            note = "" if title == sheet else "  -- the sheet's name: %s" % sheet
            f.write('  { id = "%s", name = "%s", sprite = "art/roster/%s.png", portrait = "art/roster/portraits/%s.png" },%s\n'
                    % (num, title.replace('"', "'"), num, num, note))
        f.write("}\n")
    print("copied %d characters to art/roster, wrote data/roster.lua" % len(rows))


if __name__ == "__main__":
    main(sys.argv[1])

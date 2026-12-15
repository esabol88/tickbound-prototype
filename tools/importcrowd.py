"""Bring Erik's crowd (SCYLD-Crowd.zip) into the game: 32 people who walk and run, for the prologue, the fortress
and the war board.

    py -3.13 tools/importcrowd.py <path to the unzipped SCYLD-Crowd folder>

Each Transparent/<Group>/<Id>.png is 128 x 256, 32 px cells, drawn for the game already (centred on x = 16, the
floor at y = 31), so it is copied as it is to art/crowd/<Id>.png. Rows 0-3 walk front, right, back, left; rows 4-7
run, the same; four frames a row, a loop. The fourth walk frame has the feet closest together: it is the one
they stand in (src/render.lua heroTile, layout = "crowd"). Groups: Villagers (folk, children among them), Keep (the
fortress's soldiers, in blue), Host (the clans, in red and furs). Writes data/crowd.lua from Roster.csv.
"""
import csv
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..")


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main(src):
    out = os.path.join(REPO, "art", "crowd")
    os.makedirs(out, exist_ok=True)
    rows = list(csv.DictReader(open(os.path.join(src, "Roster.csv"), encoding="utf-8-sig")))
    lines = ["-- Erik's crowd (tools/importcrowd.py writes this file from SCYLD-Crowd.zip): 32 people who walk and run.",
             "-- Each art/crowd/<id>.png: rows walk front, right, back, left, then run the same; 4 frames (layout",
             '-- "crowd", src/render.lua heroTile). group: Villagers, Keep (our soldiers) or Host (the clans).',
             "return {"]
    for r in rows:
        sheet = os.path.join(src, "Transparent", r["group"], r["id"] + ".png")
        shutil.copyfile(sheet, os.path.join(out, r["id"] + ".png"))
        child = r["id"].split("-")[0] in ("Boy", "Girl")
        lines.append("  { id = %s, group = %s, sprite = %s,%s\n    note = %s }," % (
            lua_str(r["id"]), lua_str(r["group"]), lua_str("art/crowd/%s.png" % r["id"]),
            " child = true," if child else "", lua_str(r["description"])))
    lines.append("}")
    with open(os.path.join(REPO, "data", "crowd.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    print("copied %d sheets to art/crowd, wrote data/crowd.lua" % len(rows))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    main(sys.argv[1])

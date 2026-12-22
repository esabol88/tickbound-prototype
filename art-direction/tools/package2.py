#!/usr/bin/env python3
"""Zip the Sprint 2 review. Usage (repository root): python3 art-direction/tools/package2.py OUT.zip
index.html is written into the zip root so the boards can be read in one page."""
import glob, html, os, sys, zipfile

B = "art-direction/sprint2/boards/"
SECTIONS = [("Decisions needing your answer", sorted(glob.glob(B + "decisions/*.jpg"))),
            ("The captain and construction", [B + "landmarks.jpg", B + "construction-families.jpg"]),
            ("Scale", [B + "scale-tileworld.jpg", B + "scale-painted.jpg", B + "scale-in-place.jpg"]),
            ("Competing styles", sorted(glob.glob(B + "style-*.jpg"))),
            ("Characters", sorted(glob.glob(B + "characters/*.jpg")))]
DOCS = ["DESIGN.md", "art-direction/decisions/DECISIONS.md", "art-direction/decisions/LOG.md", "art-direction/registry/CHARACTERS.md",
        "art-direction/references/manifest.json", "art-direction/ART_STATUS.md"] + sorted(glob.glob("art-direction/standards/*.md"))
FILES = DOCS + [f for _, v in SECTIONS for f in v] + sorted(glob.glob("art-direction/sprint2/measurements/*")) + \
    sorted(glob.glob("art-direction/tools/*.py")) + ["art-direction/README.md", "art-direction/audit/AUDIT.md",
    "art-direction/registry/characters.json", "art-direction/sprint2/notes.json", "art-direction/inventory/assets.csv"]

page = ["<!doctype html><meta charset=utf-8><title>SCYLD art direction, review 02</title>",
        "<style>body{background:#1c1b22;color:#e6e2da;font:15px/1.5 sans-serif;margin:24px;max-width:1600px}img{max-width:100%;display:block;margin:12px 0}a{color:#ffd680}h2{color:#ffd680;margin-top:40px}</style>",
        "<h1>SCYLD art direction, review 02</h1><p>Everything marked proposed or recommended is not approved.</p><h2>Documents</h2><ul>"]
page += ['<li><a href="%s">%s</a>' % (d, d) for d in DOCS] + ["</ul>"]
for title, files in SECTIONS:
    page.append("<h2>%s</h2>" % html.escape(title))
    page += ['<a href="%s"><img loading=lazy src="%s" alt="%s"></a>' % (f, f, os.path.basename(f)) for f in files]
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("index.html", "\n".join(page))
    for f in FILES:
        z.write(f)
print(len(FILES), "files", os.path.getsize(sys.argv[1]) // 1000000, "MB")

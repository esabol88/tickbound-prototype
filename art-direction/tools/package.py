#!/usr/bin/env python3
"""Zip the audit for outside review, and the untouched source art in parts.
Usage (from the repository root): python3 art-direction/tools/package.py WORKDIR OUTDIR"""
import glob, os, subprocess, sys, zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
LIMIT = 410 * 1000 * 1000

def add(z, path, name):
    stored = path.lower().endswith((".png", ".jpg", ".ogv", ".ttf"))
    z.write(path, name, zipfile.ZIP_STORED if stored else zipfile.ZIP_DEFLATED)

def main():
    work, out = map(os.path.abspath, sys.argv[1:3])
    os.makedirs(out, exist_ok=True)
    tracked = subprocess.check_output(["git", "-C", ROOT, "ls-files"]).decode().splitlines()

    # review package: reports, inventory, every contact sheet, and a sample of the screenshots
    # (the screens-* sheets show the whole set)
    review = os.path.join(out, "SCYLD-Art-Audit-01.zip")
    counts = {}
    with zipfile.ZipFile(review, "w") as z:
        for p in tracked:
            if not p.startswith("art-direction/"):
                continue
            if p.startswith("art-direction/screenshots/") and p.endswith(".jpg"):
                run = p.split("/")[2]
                counts[run] = counts.get(run, 0) + 1
                if run in ("keep_survey", "prologue_route", "painted") and counts[run] % 5 != 1:
                    continue
            add(z, os.path.join(ROOT, p), "SCYLD-Art-Audit-01/" + p[len("art-direction/"):])

    # full-resolution sources, unchanged
    files = [(os.path.join(ROOT, p), p) for p in tracked if not p.startswith("art-direction/")
             and (p.startswith(("art/", "tools/atlas_src/")) or p.lower().endswith((".png", ".jpg")))]
    shots = os.path.join(work, "shots-unique")
    files += [(f, "screenshots-full/" + os.path.relpath(f, shots)) for f in sorted(glob.glob(os.path.join(shots, "*", "*.png")))]
    part, size, z, made = 0, LIMIT, None, [review]
    for path, name in files:
        n = os.path.getsize(path)
        if size + n > LIMIT:
            if z:
                z.close()
            part, size = part + 1, 0
            made.append(os.path.join(out, "SCYLD-Art-Sources-01-part%d.zip" % part))
            z = zipfile.ZipFile(made[-1], "w")
        add(z, path, name); size += n
    z.close()
    for f in made:
        with zipfile.ZipFile(f) as c:
            assert c.testzip() is None, f
            print(f, len(c.namelist()), "files", round(os.path.getsize(f) / 1e6, 1), "MB")

if __name__ == "__main__":
    main()

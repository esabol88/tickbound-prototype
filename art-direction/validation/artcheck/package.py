"""Build and verify the review archive: artcheck package OUT.zip"""
import glob, os, re, subprocess, sys, tempfile, zipfile

SKIP = re.compile(r"(^|/)(\.cache|__pycache__)(/|$)")

def walk(root, rel):
    for d, _, files in os.walk(os.path.join(root, rel)):
        for n in files:
            p = os.path.relpath(os.path.join(d, n), root).replace(os.sep, "/")
            if not SKIP.search(p):
                yield p

def main(prj, out):
    if not out:
        raise SystemExit("usage: artcheck package OUT.zip")
    root = prj.root
    files = list(walk(root, "art-direction/validation"))
    files += ["DESIGN.md", "CLAUDE.md", "art-direction/ART_STATUS.md", "art-direction/inventory/assets.json", "art-direction/inventory/draws.csv",
              "art-direction/tools/capture.py", "art-direction/tools/docs.py", "art-direction/tools/art_boot.lua", "art-direction/tools/art_trace.lua",
              "art-direction/tools/art_tour.lua"]
    for folder in ("standards", "decisions", "registry", "references"):
        files += list(walk(root, "art-direction/" + folder))
    with tempfile.TemporaryDirectory() as tmp:
        fx = os.path.join(tmp, "fx")
        subprocess.run([sys.executable, os.path.join(prj.val, "fixtures", "build.py"), fx], check=True, capture_output=True)
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            z.write(os.path.join(prj.val, "README.md"), "README.md")
            for f in sorted(set(files)):
                z.write(os.path.join(root, f), f)
            for f in sorted(walk(fx, ".")):
                z.write(os.path.join(fx, f), "art-direction/validation/fixtures/generated/" + os.path.normpath(f).replace(os.sep, "/"))
        # verify: CRCs, then run the suite from an extracted copy
        with zipfile.ZipFile(out) as z:
            bad = z.testzip()
            names = z.namelist()
            z.extractall(os.path.join(tmp, "x"))
        p = subprocess.run([sys.executable, os.path.join(tmp, "x", "art-direction", "validation", "artcheck"), "test"], capture_output=True, text=True)
        tail = " | ".join(l for l in p.stderr.strip().splitlines()[-3:] if l)
        print("%d entries, %.1f MB, CRC %s, tests in extracted copy: exit %d (%s)" %
              (len(names), os.path.getsize(out) / 1e6, "ok" if bad is None else "BAD " + bad, p.returncode, tail))
        return 0 if bad is None and p.returncode == 0 else 2

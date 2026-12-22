#!/usr/bin/env python3
"""Compare the captures made by foot_offset.py. Usage: python3 art-direction/validation/runtime/compare.py WORKDIR
Writes reports/runtime_foot_offset.json and WORKDIR/lifted/evidence.json (frames used by `artcheck review`)."""
import json, os, re, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))

def diff(a, b):
    x, y = np.asarray(Image.open(a).convert("RGB"), np.int16), np.asarray(Image.open(b).convert("RGB"), np.int16)
    if x.shape != y.shape:
        return -1, None
    m = (np.abs(x - y).sum(-1) > 0)
    if not m.any():
        return 0, None
    ys, xs = np.nonzero(m)
    return int(m.sum()), [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]

def report_lines(work, v, run):
    p = os.path.join(work, v, "trace", run + ".report.txt")
    if not os.path.exists(p):
        return None
    with open(p, errors="replace") as f:  # wall-clock figures differ run to run
        return [re.sub(r"\d+(\.\d+)? ?(ms|s|fps|KB|MB)\b", "#", ln.rstrip()) for ln in f]

def main():
    work = os.path.abspath(sys.argv[1])
    out, evidence = {}, []
    for run in sorted(os.listdir(os.path.join(work, "base_a", "shots"))):
        dirs = [os.path.join(work, v, "shots", run) for v in ("base_a", "base_b", "lifted")]
        if not all(map(os.path.isdir, dirs)):
            continue
        names = sorted(set.intersection(*[set(n for n in os.listdir(d) if n.endswith(".png")) for d in dirs]))
        r = dict(frames=len(names), noisy=0, stable=0, stable_unchanged=0, stable_changed=0, changed=[],
                 only_in_one_run=len(set(os.listdir(dirs[0])) ^ set(os.listdir(dirs[2]))))
        for n in names:
            noise, _ = diff(os.path.join(dirs[0], n), os.path.join(dirs[1], n))
            if noise:
                r["noisy"] += 1
                continue
            r["stable"] += 1
            px, box = diff(os.path.join(dirs[0], n), os.path.join(dirs[2], n))
            if not px:
                r["stable_unchanged"] += 1
            else:
                r["stable_changed"] += 1
                r["changed"].append(dict(frame=n, pixels=px, box=box))
        a, b, c = (report_lines(work, v, run) for v in ("base_a", "base_b", "lifted"))
        if a is None:
            r["check_report"] = "none written by this run"
        else:
            noise_lines = {i for i, (x, y) in enumerate(zip(a, b)) if x != y}
            changed = [[x, y] for i, (x, y) in enumerate(zip(a, c)) if x != y and i not in noise_lines]
            r["check_report"] = dict(lines=len(a), lifted_lines=len(c), differing_lines=changed[:20])
        small = sorted((e for e in r["changed"] if e["box"][2] - e["box"][0] <= 200 and e["box"][3] - e["box"][1] <= 200), key=lambda e: -e["pixels"])
        r["changed_box_small"] = len(small)
        if small:
            e = small[0]
            x0, y0, x1, y1 = e["box"]
            box = [max(0, (x0 + x1) // 2 - 90), max(0, (y0 + y1) // 2 - 80), (x0 + x1) // 2 + 90, (y0 + y1) // 2 + 70]
            evidence.append(dict(run=run, frame=e["frame"], pixels=e["pixels"], box=box))
        out[run] = r
        print("%s: %d frames, %d vary between identical runs, %d stable: %d unchanged, %d changed (%d within 200 px)" %
              (run, r["frames"], r["noisy"], r["stable"], r["stable_unchanged"], r["stable_changed"], r["changed_box_small"]))
        rep = r["check_report"]
        print("  check report:", rep if isinstance(rep, str) else "%d lines, %d differ" % (rep["lines"], len(rep["differing_lines"])))
    with open(os.path.join(HERE, "..", "reports", "runtime_foot_offset.json"), "w") as f:
        json.dump(out, f, indent=1, sort_keys=True)
    with open(os.path.join(work, "lifted", "evidence.json"), "w") as f:
        json.dump(evidence, f, indent=1)

if __name__ == "__main__":
    main()

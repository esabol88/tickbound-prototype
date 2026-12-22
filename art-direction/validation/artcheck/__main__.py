"""artcheck: local art validation for SCYLD.

  python3 art-direction/validation/artcheck check [--no-cache] [--write-reports]
  python3 art-direction/validation/artcheck baseline
  python3 art-direction/validation/artcheck review
  python3 art-direction/validation/artcheck requests
  python3 art-direction/validation/artcheck test
  python3 art-direction/validation/artcheck package OUT.zip

Exit codes: 0 no new hard failure; 1 new hard failure(s); 2 the tool itself failed."""
import argparse, collections, concurrent.futures, os, sys, traceback

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import assets, core, project_checks, props  # noqa: E402

def run_checks(root, val=None, profile=None, use_cache=True):
    prj = core.Project(root, val, profile)
    cache = core.Cache(os.path.join(prj.val, ".cache", "measure.json"), use_cache)
    findings, layouts = [], collections.Counter()
    files = prj.production_files()
    floor = None
    fr = prj.profile.get("floor_reference")
    if fr and os.path.exists(prj.abs(fr)):
        a = core.load_rgba(prj.abs(fr))
        lum = a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722
        floor = float(__import__("numpy").median(lum[a.shape[0] // 2:, :]))
    with concurrent.futures.ThreadPoolExecutor(os.cpu_count() or 2) as pool:
        results = list(pool.map(lambda r: assets.check_file(prj, r, cache), files))
    for rel, (m, layout, source) in zip(files, results):
        layouts[source] += 1
        findings += assets.rules(prj, rel, m, layout, source)
        if layout and layout.get("pose") == "grounded-human":
            findings += assets.contrast(prj, rel, m, floor)
        findings += assets.faction(prj, rel)
    cache.save()
    code = core.tree_hash(prj.root)
    prov = core.read_json(os.path.join(prj.val, "data", "trace_provenance.json"), {})
    stale = bool(prov) and prov.get("code_sha256") != code
    tf, table = project_checks.transforms(prj, stale)
    pf, prop_rows, prop_status = props.rules(prj)
    core.write_json(os.path.join(prj.val, "reports", "props.json"), prop_rows)
    findings += pf + tf + project_checks.clipped_quads(prj) + project_checks.references(prj) + project_checks.aliases(prj) + project_checks.identity(prj)
    findings.sort(key=lambda f: (f["severity"], f["rule"], f["id"], f["key"]))
    seen = {x["path"] for x in prj.draws}
    changed = [f for f in files if f in prj.inventory and prj.inventory[f].get("sha256") != core.sha_file(prj.abs(f))]
    summary = dict(
        tool_version=core.TOOL_VERSION, profile="%s v%s" % (prj.profile["profile"], prj.profile["version"]),
        files=len(files), layouts_by_source=dict(layouts),
        not_in_inventory=[f for f in files if f not in prj.inventory], changed_since_inventory=changed,
        seen_in_captures=sum(f in seen for f in files), not_seen_in_captures=sum(f not in seen for f in files),
        not_seen_note="not seen in captures does not mean unused",
        props={"measured": len(prop_rows), "status": prop_status},
        locked_palettes=len(prj.profile.get("locked_palettes", [])),
        trace_data="stale: render code changed since capture" if stale else ("current" if prov else "provenance missing"),
        inputs={"profile": core.sha_file(prj.profile_path), "render_code": code,
                **{n: core.sha_file(p) for n, p in (("draws", os.path.join(prj.ad, "inventory", "draws.csv")),
                                                    ("aliases", os.path.join(prj.val, "data", "aliases.v1.json")),
                                                    ("registry", os.path.join(prj.ad, "registry", "characters.json")),
                                                    ("manifest", os.path.join(prj.ad, "references", "manifest.json")),
                                                    ("decisions", os.path.join(prj.val, "data", "decisions.v1.json"))) if os.path.exists(p)}})
    return prj, findings, summary, table, (cache.hits, cache.misses)

def compare(prj, findings):
    base = core.read_json(os.path.join(prj.val, "baseline", "baseline.v1.json"), {"entries": [], "inputs": {}})
    known = {e["key"] for e in base["entries"]}
    now = {f["key"] for f in findings}
    new = [f for f in findings if f["severity"] == "hard" and f["key"] not in known]
    debt = [f for f in findings if f["severity"] == "hard" and f["key"] in known]
    gone = [e for e in base["entries"] if e["key"] not in now]
    return base, new, debt, gone

def write_reports(prj, findings, summary, table, new, debt):
    rep = os.path.join(prj.val, "reports")
    core.write_json(os.path.join(rep, "findings.json"), findings)
    core.write_json(os.path.join(rep, "summary.json"), summary)
    core.write_json(os.path.join(rep, "transforms.json"), table)
    lines = ["# Validation report", "", "Full data: `findings.json`, `transforms.json`, `summary.json`.", "",
             "| rule | severity | count |", "|---|---|---|"]
    for (rule, sev), n in sorted(collections.Counter((f["rule"], f["severity"]) for f in findings).items()):
        lines.append("| %s | %s | %d |" % (rule, sev, n))
    for title, items in (("New hard failures", new), ("Existing debt (baselined hard findings)", debt)):
        lines += ["", "## %s: %d" % (title, len(items)), ""]
        lines += ["- `%s` %s %s: %s" % (f["rule"], f.get("asset_id", ""), f["id"], f["detail"]) for f in items[:200]]
    with open(os.path.join(rep, "REPORT.md"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")

def main(argv=None):
    ap = argparse.ArgumentParser(prog="artcheck")
    ap.add_argument("command", choices=["check", "baseline", "review", "requests", "test", "package"])
    ap.add_argument("out", nargs="?")
    ap.add_argument("--root", default=os.path.abspath(os.path.join(HERE, "..", "..", "..")))
    ap.add_argument("--val", help="validation data folder (default: ROOT/art-direction/validation)")
    ap.add_argument("--no-cache", action="store_true")
    ap.add_argument("--top", type=int, default=8)
    a = ap.parse_args(argv)
    if a.command == "test":
        import subprocess
        return subprocess.call([sys.executable, "-m", "unittest", "discover", "-s", os.path.join(HERE, "..", "tests"), "-v"])
    if a.command in ("review", "requests", "package"):
        mod = __import__({"review": "review", "requests": "requests_", "package": "package"}[a.command])
        return mod.main(core.Project(a.root, a.val), a.out)
    prj, findings, summary, table, (hits, misses) = run_checks(a.root, a.val, use_cache=not a.no_cache)
    if a.command == "baseline":
        entries = [dict(key=f["key"], rule=f["rule"], id=f["id"], severity=f["severity"], evidence=f["evidence"],
                        **({"asset_id": f["asset_id"]} if "asset_id" in f else {})) for f in findings if f["severity"] != "info"]
        core.write_json(os.path.join(prj.val, "baseline", "baseline.v1.json"), {"version": 1, "inputs": summary["inputs"], "entries": entries})
        base, new, debt, gone = compare(prj, findings)
        write_reports(prj, findings, summary, table, new, debt)
        print("baseline written: %d entries (%d hard)" % (len(entries), sum(e["severity"] == "hard" for e in entries)))
        return 0
    base, new, debt, gone = compare(prj, findings)
    write_reports(prj, findings, summary, table, new, debt)
    changed = sorted(k for k, v in summary["inputs"].items() if base.get("inputs", {}).get(k) not in (None, v))
    rev = collections.Counter(f["rule"] for f in findings if f["severity"] == "review")
    print("files %d | measured %d, cached %d | trace data: %s" % (summary["files"], misses, hits, summary["trace_data"]))
    print("changed inputs since baseline: %s" % (", ".join(changed) or "none"))
    print("hard: %d new, %d existing debt, %d baseline entries resolved" % (len(new), len(debt), len(gone)))
    print("hard debt by rule: %s" % dict(sorted(collections.Counter(f["rule"] for f in debt).items())))
    print("review by rule: %s" % dict(sorted(rev.items())))
    for f in new[:a.top]:
        print("NEW %s %s %s: %s" % (f["rule"], f.get("asset_id") or "-", f["id"], f["detail"]))
    return 1 if new else 0

if __name__ == "__main__":
    try:
        sys.exit(main())
    except SystemExit:
        raise
    except Exception:
        traceback.print_exc()
        sys.exit(2)

"""Run with: python3 art-direction/validation/artcheck test"""
import io, os, shutil, sys, tempfile, unittest
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "..", "artcheck"), os.path.join(HERE, "..", "fixtures")]
import build  # noqa: E402
import importlib.util
spec = importlib.util.spec_from_file_location("artcheck_cli", os.path.join(HERE, "..", "artcheck", "__main__.py"))
cli = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cli)

class Base(unittest.TestCase):
    def project(self, builder):
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d)
        f = build.Fixture(d)
        builder(f)
        f.write()
        return f

    def run_on(self, f, **kw):
        return cli.run_checks(f.root, **kw)

    def main(self, f, *args):
        with redirect_stdout(io.StringIO()):
            try:
                return cli.main(list(args) + ["--root", f.root])
            except SystemExit as e:
                return e.code

class HardRules(Base):
    pass

def add(rule, ok, bad):
    def test_pass(self):
        found = [x for x in self.run_on(self.project(ok))[1] if x["severity"] == "hard"]
        self.assertEqual([], [(x["rule"], x["detail"]) for x in found])
    def test_fail(self):
        found = {x["rule"] for x in self.run_on(self.project(bad))[1] if x["severity"] == "hard"}
        self.assertIn(rule, found)
    setattr(HardRules, "test_%s_passes" % rule.replace("-", "_"), test_pass)
    setattr(HardRules, "test_%s_fails" % rule.replace("-", "_"), test_fail)

for rule, (ok, bad) in build.HARD.items():
    add(rule, ok, bad)

class Controls(Base):
    def test_controls_raise_nothing(self):
        for name, (builder, forbidden) in build.CONTROLS.items():
            with self.subTest(name):
                found = self.run_on(self.project(builder))[1]
                self.assertEqual([], [(x["rule"], x["detail"]) for x in found if x["severity"] == "hard" or x["rule"] in forbidden])

class ReviewRules(Base):
    """Review items must fire when they should, and never fail the run."""
    def rules_for(self, builder):
        return {(x["rule"], x["severity"]) for x in self.run_on(self.project(builder))[1]}

    def sheet_case(self, edit, **layout):
        def make(f):
            im = build.sheet()
            im = edit(im) or im
            f.layout("art/people/*.png", **layout).image("art/people/a.png", im)
        return self.rules_for(make)

    def test_baseline(self):
        self.assertIn(("baseline", "review"), self.rules_for(lambda f: f.layout("art/people/*.png").image("art/people/a.png", build.sheet(bottom=31))))

    def test_proportion(self):
        self.assertIn(("proportion", "review"), self.rules_for(lambda f: f.layout("art/people/*.png").image("art/people/a.png", build.sheet(top=12))))

    def test_repeated_steps(self):
        self.assertIn(("repeated-steps", "review"), self.sheet_case(lambda im: im.paste(im.crop((0, 0, 32, 32)), (32, 0))))

    def test_jitter(self):
        def edit(im):
            im.paste((0, 0, 0, 0), (64, 0, 96, 32)); build.figure(im, 2, 0, dx=8)
        self.assertIn(("jitter", "review"), self.sheet_case(edit))

    def test_palette_drift(self):
        def edit(im):
            im.paste((0, 0, 0, 0), (64, 0, 96, 32)); build.figure(im, 2, 0, colour=(30, 220, 60, 255))
        self.assertIn(("palette-drift", "review"), self.sheet_case(edit))

    def test_edge_sliver(self):
        def edit(im):
            for y in range(8, 12):
                im.putpixel((32, y), build.INK)
        self.assertIn(("edge-sliver", "review"), self.sheet_case(edit))

    def test_placeholder_name(self):
        self.assertIn(("placeholder-name", "review"), self.rules_for(lambda f: f.image("art/d/blank_card.png", build.block())))

    def test_fractional_scale_is_not_distortion(self):
        r = self.rules_for(lambda f: f.image("art/s/a.png", build.block()).draw("art/s/a.png", 2.5, 2.5))
        self.assertIn(("fractional-scale", "review"), r)
        self.assertNotIn(("aspect-distortion", "hard"), r)

class Behaviour(Base):
    def test_exit_codes(self):
        f = self.project(build.ok_sheet)
        self.assertEqual(0, self.main(f, "baseline"))
        self.assertEqual(0, self.main(f, "check"))
        build.sheet(cols=3).save(os.path.join(f.root, "art/people/a.png"))
        self.assertEqual(1, self.main(f, "check"), "a new hard failure must return 1")
        self.assertEqual(0, self.main(f, "baseline"))
        self.assertEqual(0, self.main(f, "check"), "baselined debt must not fail")

    def test_broken_tool_returns_2(self):
        import subprocess
        f = self.project(build.ok_sheet)
        f.put("art-direction/validation/profiles/scyld.v1.json", "{ not json")
        p = subprocess.run([sys.executable, os.path.join(HERE, "..", "artcheck"), "check", "--root", f.root], capture_output=True)
        self.assertEqual(2, p.returncode)

    def test_output_is_deterministic(self):
        f = self.project(build.bad_alpha)
        read = lambda: [open(os.path.join(f.root, "art-direction/validation/reports", n), "rb").read() for n in ("findings.json", "summary.json", "transforms.json", "REPORT.md")]
        self.main(f, "check"); a = read()
        self.main(f, "check"); b = read()
        self.main(f, "check", "--no-cache"); c = read()
        self.assertEqual(a, b)
        self.assertEqual(a, c)

    def test_cache_follows_file_and_profile(self):
        f = self.project(build.ok_sheet)
        self.assertEqual((0, 1), self.run_on(f)[4])
        self.assertEqual((1, 0), self.run_on(f)[4])
        build.sheet(bottom=29).save(os.path.join(f.root, "art/people/a.png"))
        self.assertEqual((0, 1), self.run_on(f)[4], "changed file is remeasured")
        f.layouts[0]["grid"] = [2, 2]
        f.write()
        self.assertEqual((0, 1), self.run_on(f)[4], "changed layout is remeasured")

    def test_render_code_change_marks_traces_stale(self):
        f = self.project(build.scale_case(1.9))
        sys.path.insert(0, os.path.join(HERE, "..", "artcheck"))
        import core
        f.put("art-direction/validation/data/trace_provenance.json", '{"code_sha256": "%s"}' % core.tree_hash(f.root))
        self.assertEqual("current", self.run_on(f)[2]["trace_data"])
        f.put("src/draw.lua", "-- changed\n")
        _, found, summary, _, _ = self.run_on(f)
        self.assertTrue(summary["trace_data"].startswith("stale"))
        self.assertIn("trace-stale", {x["source"] for x in found if x["rule"] == "aspect-distortion"})

    def test_unseen_is_not_unused(self):
        summary = self.run_on(self.project(build.ok_sheet))[2]
        self.assertEqual(1, summary["not_seen_in_captures"])
        self.assertIn("does not mean unused", summary["not_seen_note"])

class FootOffsetExperiment(unittest.TestCase):
    """The reversible render-offset patch must still apply to the real source, exactly once per site."""
    def test_patch_sites_match_current_source(self):
        root = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
        if not os.path.exists(os.path.join(root, "src", "painted.lua")):
            self.skipTest("game source not present (archive copy)")
        sys.path.insert(0, os.path.join(HERE, "..", "runtime"))
        import foot_offset
        for rel, old, new in foot_offset.PATCHES:
            with open(os.path.join(root, rel), encoding="utf-8") as fh:
                self.assertEqual(1, fh.read().count(old), rel)

class Installed(unittest.TestCase):
    """A rejected picture stops counting only while the approved bytes are in place."""
    def test_approved_bytes_only(self):
        import hashlib, types, project_checks
        d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, d)
        with open(os.path.join(d, "a.png"), "wb") as fh:
            fh.write(b"approved")
        row = {"target": "a.png", "installed_sha256": hashlib.sha256(b"approved").hexdigest()}
        prj = types.SimpleNamespace(abs=lambda p: os.path.join(d, p), decisions={"approved_files": [row]})
        self.assertTrue(project_checks.installed(prj, "a.png"))
        self.assertFalse(project_checks.installed(prj, "missing.png"))
        self.assertFalse(project_checks.installed(prj, None))
        with open(os.path.join(d, "a.png"), "wb") as fh:
            fh.write(b"something else")
        self.assertFalse(project_checks.installed(prj, "a.png"))

if __name__ == "__main__":
    unittest.main()

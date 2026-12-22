# SCYLD art validation (Sprint 3)

`artcheck` checks the art the game ships against a versioned profile, keeps existing faults as a baseline, and
fails only on new ones. It never writes to `art/`.

## Run

From the repository root. Python 3.11+ with Pillow and NumPy; LuaJIT for painted-room prop data (skipped and
reported if absent). The tests use only the standard library's `unittest`.

```bash
python3 art-direction/validation/artcheck check
```
```bash
python3 art-direction/validation/artcheck test
```
```bash
python3 art-direction/validation/artcheck baseline
```
```bash
python3 art-direction/validation/artcheck review CAPTUREDIR
```
```bash
python3 art-direction/validation/artcheck requests CAPTUREDIR
```
```bash
python3 art-direction/validation/artcheck package SCYLD-Art-Validation-03.zip
```

`CAPTUREDIR` is optional and holds `shots/<run>/*.png` from `art-direction/tools/capture.py`; without it the
strips say they are offline. Exit codes for `check`: **0** no new hard failure, **1** new hard failure, **2**
the tool broke. `baseline` accepts the present state as debt: run it only on purpose.

The runtime experiment (LÖVE 11.5 and xvfb, about 25 minutes):

```bash
python3 art-direction/validation/runtime/foot_offset.py WORKDIR
```
```bash
python3 art-direction/validation/runtime/compare.py WORKDIR
```

## What is where

| path | contents |
|---|---|
| `profiles/scyld.v1.json` | rules' settings: layouts per asset, alpha classes, exemptions, thresholds |
| `data/` | mode-scoped aliases, approved decisions, trace provenance |
| `baseline/baseline.v1.json` | accepted debt, keyed by stable id (repository path), rule and evidence |
| `reports/` | `REPORT.md`, `findings.json`, `summary.json`, `transforms.json`, `props.json`, test and runtime results |
| `review/` | five evidence strips |
| `requests/` | prioritised art requests for ChatGPT |
| `fixtures/build.py` | synthetic block patterns for the tests (never production art) |

## Rules

**Hard** (fail the run when new): `decode`, `dimensions`, `frame-count`, `alpha`, `locked-palette`,
`empty-pose`, `clipped-quad`, `reference`, `alias-collision`, `aspect-distortion`, `shared-face`,
`superseded-identity`. Each has a passing and a failing fixture.

**Review** (listed, never fail): `baseline`, `proportion`, `repeated-steps`, `jitter`, `palette-drift`,
`contrast`, `edge-sliver`, `fractional-scale`, `faction-colour`, `oversized-prop`, `placeholder-name`,
`same-person-pictures`, `alias-scoped`, `alias-ambiguous`.

**Controls that must stay quiet:** bitmap-glyph separator columns, a label containing "blankets", intentional
duplicate files, layered and nine-slice interface art, kneeling and prone poses, full-height frames touching
across a border.

## How data is labelled

Each finding carries a `source`: `measured` (from file pixels), `trace` (seen being drawn),
`declared:profile` or `declared:manifest`, `inferred` (a guess from a name or a crop), or `trace-stale` when
render code has changed since the captures. Layouts come from the profile, then manifests, then traced quads,
else are **missing**; no grid is assumed. A cell inferred from a trace never fails a dimension rule.

## Caching

Per-file measurements are cached in `.cache/` under file hash, layout, thresholds, palette and tool version.
Rules are never cached, so a changed rule, mapping or decision applies on the next run. A change to any `.lua`
under `src`, `data`, `modes` or `maps` marks trace-based results stale until the captures are redone.

## Limits

- `locked-palette` has nothing to check: no palette has been supplied.
- `reference` sees literal paths only, not paths assembled at run time.
- `empty-pose` applies only to layouts that name their required poses (character sheets). Effect and tile
  strips with blank cells are not judged.
- Head size is not measured automatically; `proportion` is visible standing height only.
- Contrast is against one floor picture's median brightness: a screening number, not a legibility test.
- Transforms and `clipped-quad` know only what the captures drew. **Not seen is not unused.**
- Prop classes come from file names; footprint is mostly missing, and the anchor is the sort baseline.
- Same-person pictures are only listed. A human has to compare them.
- Not captured: web build, Windows, macOS, real GPU, phone portrait layout; painted fortress, keep and battles
  at sizes other than 1280x720; sieges two to six, dawn, victory and defeat; most later restoration and
  newcomer art; save-dependent screens (see `../audit/SCREENS.md`).

## Results (2026-12-22, branch `art/validation-03`)

- Start: `515f86e` on `art/direction-02`. Since the audit at `71ef99a` only `art-direction/` and `DESIGN.md`
  had changed; no game code or art.
- Tests: 40 pass (`reports/test_results.txt`).
- Production art: 5628 files, 2132 findings baselined, 50 of them hard; 0 new.

| hard debt | n | examples (inventory id) |
|---|---|---|
| `aspect-distortion` | 36 | A0053, A0056 dialogue plates; A0931, A0936-A0938 siege board buttons |
| `shared-face` | 6 | A4782, A4783, A4784, A4793, A4806, A4829 |
| `superseded-identity` | 5 | A0007 Halvar, A0011 Wenna, A4782 Beorn, A4783 Hrefna, A4784 Brand |
| `alpha` | 3 | A4647, A4657, A4659 |

- Painted fortress: the captain reaches a 1280x720 screen at 2.5x (x4, then 0.625), a fractional scale the
  audit had not reported.
- Captain lift: see `reports/runtime_foot_offset.md`.
- `contrast` (101) and `fractional-scale` (1805) are broad screening lists and have not been triaged.

## Open before art replacement

1. Which eye Beorn's patch covers. The only source shows his left.
2. The captain's portrait brief.
3. Erik's eye on the lifted captain (ground contact), then a separate decision to apply it.
4. Approval of a prop height guide.
5. Lua's `pairs` order makes the painted check's leftover message differ between runs. It does not fail the
   check, but it adds noise to screenshot comparisons. Not fixed (no gameplay changes this sprint).

## Changes outside `validation/`

Documents in `art-direction/` and `DESIGN.md`; a new root `CLAUDE.md` and a short ownership section appended to
`.claude/agents/*.md`; `art-direction/tools/docs.py` (approved directions) and `capture.py` (main guard).
No file under `art/`, `src/`, `data/`, `modes/`, `maps/` or `.github/` changed.

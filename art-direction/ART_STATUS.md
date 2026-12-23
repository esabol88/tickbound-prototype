# ART_STATUS

Last updated: 2026-12-22. Code audited: commit `71ef99a`.

## Sprint 3: technical validation

**State: tooling built and run. Directions D1-D15 recorded; `approved_files` is empty. No production art or game code changed.**

Run `python3 art-direction/validation/artcheck check`. Existing debt is baselined in `validation/baseline/`.
Art requests for ChatGPT are in `validation/requests/`. See `validation/README.md` for results and blockers.

**2026-12-23:** x3 accepted as the working scale for 48 px frames (D16; evidence `validation/review/6-scale-x3-runtime.png`). Nothing integrated.

**2026-12-23, file approval:** ten files approved (P1-P5, C2, C3, W1-W3); C1 returned; P6 pending. This supersedes any line above saying `approved_files` is empty. Nothing integrated.

**2026-12-23, integration 01:** the ten approved files are installed on `art/integration-01` (not merged or deployed). This supersedes any line above saying nothing is integrated. See `validation/review/integration/`.

## Sprint 2: Artistic Constitution and canonical reference selection

**State: accepted. D1-D15 answered in Sprint 3.**

| item | state |
|---|---|
| A. `DESIGN.md` (repository root) | proposed |
| B. Category standards | proposed (`standards/`) |
| C, D. Character boards, candidates with asset ids | done (`sprint2/boards/characters/`) |
| E. Identity registry | done (`registry/`); ages and traits are visual judgements |
| F. Measurements | done (`sprint2/measurements/`); head and chin landmarks hand-marked on 5 sprites only |
| G. Scale boards | done; painted composites show object files, not room positions |
| H. Style boards | done |
| I. Reference manifest | proposed (`references/manifest.json`); no file is approved yet |
| J. Decisions with alternatives | done (`decisions/DECISIONS.md`) |
| K. Decision log | started (`decisions/LOG.md`) |

Major identity conflicts: Hrefna, Beorn, Wenna, Halvar, Brand.
Sprint 1 correction: the keep archer is Hrefna, not Freawyn.

Then: approved entries move from `proposed` to `approved` in the manifest and
the log; only then plan migration.

## Sprint 1: Visual asset inventory and audit

| item | state |
|---|---|
| Repository, entry point, loaders, rendering, tools identified | done (`audit/CODEBASE.md`) |
| Inventory of images, fonts, shaders, procedural graphics | done (`inventory/`) |
| Asset to code relationships | done for drawn assets (verified by trace); static only for the rest |
| Dimensions, transparency, colours, bounds, duplicates, placeholders | done; frame sizes only where drawn or declared |
| Contact sheets | done (one tile per distinct image) |
| Consistency and scaling findings | done (`audit/AUDIT.md`), reviewed on samples and screens, not every image |
| Screenshots | done for reachable screens; gaps listed in `audit/SCREENS.md` |
| Existing art, code, saves | unchanged |

## Observed: open issues

| id | issue | weight |
|---|---|---|
| C1 | Two portrait renderings of the same characters | high |
| C2 | Several sprite proportion and outline families | high |
| C4 | Painted HD scenes mixed with enlarged pixel art | high |
| S1 | Uneven scaling (0.69x, 0.67x, 2.4x, 2.9x) of pixel-style art | high |
| C3, C5 | Portrait backgrounds and interface styles differ | medium |
| S2 | Siege watch scene squashed about 6% | medium |
| S4, S5 | Other window sizes; chronicle and war board layout | medium |
| S3, S6 | Small distortions; sprite frames touching cell edges | low |
| - | Placeholder tiles and title wordmark | known |

## Sprint 1 record: decisions first proposed

1. Canonical portrait rendering, and a fixed trait sheet per named character.
2. One sprite proportion and outline rule for people, and which older sets are retired.
3. Art pixel size per screen family, so scaling can be a whole number; or an explicit choice to treat
   the large packs as painted art and filter them smoothly.
4. How painted backgrounds and pixel sprites are meant to sit together.
5. One interface language.

## Sprint 1 record: recommended next steps

1. **External review** of this audit; record decisions 1 to 5 in `art-direction/decisions/`.
2. **Sprint 2:** a style guide with a few approved reference images per category, each cited by asset id.
3. Save-state fixtures to capture the screens not yet reached.
4. An automatic check for new assets: size on grid, frame cell divides image, scale is a whole number
   (rules to be set only after step 1).
5. Fix the clear technical faults (S2, chronicle layout) as ordinary bugs, if wanted.

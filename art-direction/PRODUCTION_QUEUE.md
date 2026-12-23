## 05B clan infantry review

See incoming/05B for five additional clan melee roles. Walk, hit and collapse only. 05A v2 is provisionally accepted. Revisit rear sword carry in polish. No runtime changes.

## 05A defender crowd review

See incoming/05A for five defender walk, hit and collapse sets. Use 04G Captain sword geometry. No approval or runtime changes yet.

## Recovery v2 accepted for now • 04G review kit

Preserve rise v2 timing and poses. Sleeve mismatch with standing idle deferred. No raised arms. Run node pack.cjs in incoming/04G-review to build the offline review and sprite folders, then sha256sum -c sheets.sha256. Review equipped stance transitions and runtime scale before integration. Earlier notes below.

## 04G recovery v2 • review

End recovery at standing idle. Victory gesture rejected and removed. See incoming/04G-rise/SCYLD-Rise.gif. Earlier notes below.

## 04G recovery and victory • pending review

See incoming/04G-rise/SCYLD-Rise.gif. Separate actions. Rise frames 0, 5 and 9 match collapse v4 frames 9, 4 and 0. No runtime changes.

## 04G collapse v4 approved • 2026-12-22

Erik approved all ten collapse sheets at 8812a81. Verify with `sha256sum -c approved-v4.sha256` inside incoming/04G-collapse. Preserve frame 9 for recovery starts and 4 for kneeling in both profiles. Earlier notes below.

## 04G collapse • pending review

See incoming/04G-collapse/SCYLD-Collapse.gif. Ten side profile pairs, hold 4 kneeling and 9 down. Starts at directions idle. No runtime changes.

## 04G sword and axe recovery approved • 2026-12-22

Erik approved the revised profiles for Captain, Beorn, Clan Sword Guard and Halvar at fe7d259. Verify with `sha256sum -c approved-blades.sha256` inside incoming/04G-attack. Next up are collapse, kneeling and incapacitation poses. Earlier notes below.

## 04G side attack review

See incoming/04G-attack/SCYLD-Attack.gif. Ten characters, two profiles. Equipment provisional. 96×64 action cells, unchanged actor scale. No runtime changes.

## 04G hit and recovery • review pending

See incoming/04G-hit/SCYLD-Hit.gif. Ten characters, four directions, one baked tint frame. No runtime changes.

## 04G four-way brace • review pending

See incoming/04G-brace/SCYLD-Brace.gif. Ten characters, front brace preserved, hip carry v3 retained following feedback. No production changes. Prior notes below.

## Spear Watch profile correction • review pending

Forward grip rejected. Both side grips now at hip level with upright shaft centered over hip. See incoming/04G-directions/Spear-Watch.gif. Front, back and nine other sheets unchanged.

## Four-way movement candidates • 04G

Review incoming/04G-directions/SCYLD-Directions.gif and SCYLD-Turns.png. All ten sheets pass 360 cell checks. Separate left and right art. Original front pixels retained. See manifest.json and README.md. Next get Erik's feedback on the directional walk before expanding actions. Runtime scale and engine integration still pending. No production changes.

## Front motion B approved • 2026-12-22

Erik approved the idle, blink, forward march and brace cycles for Brand, Garmund, Halvar, Hrefna and Wenna at adb3bd8. Verify incoming/04G-motion-B/approved.sha256 in that directory. Preserve the approved frames. Next plan directional movement across the ten characters. Original five motion and runtime scale remain separate decisions. Earlier status notes below are historical.

## 04G front motion B • Awaiting review

Wenna, Hrefna, Brand, Halvar and Garmund now have front idle, march and brace candidates in incoming/04G-motion-B. See README.md, Proof.png and SCYLD-Motion-B.gif. Base c3ad49b. All ten stances remain approved. Motion in both groups and runtime scale await review. Next check the short stride, blink and guarded posture with Erik before directional cycles. No production edits.

## 04G standing approval • 2026-12-22

Erik approved Wenna, Hrefna, Brand, Halvar and Garmund at d0625c8. Preserve these five 48×48 stances alongside the original five. Verify approved.sha256 in each of 04G-study and 04G-roster. Next prepare motion tests using the new five. March v4, runtime scale and integration remain pending. Earlier review requests below are historical.

## 04G roster • review pending

Read incoming/04G-roster/README.md and Board.png first. Base 31bb48e verified upstream. Five approved stances unchanged. Wenna, Hrefna, Brand, Halvar and Garmund are new 48×48 standing candidates. See roles.csv for mode-specific mappings. Motion preview covers the original five only. Next collect Erik's stance and March v4 feedback separately. Resolve the four siege substitutes before wiring new side views. No production changes or automatic approvals. Earlier transfer notes below are historical.

# SCYLD • Art production 04

## 04G approved character direction • 22 December 2026

Erik approved the five 48×48 standing references in incoming/04G-study for the entire roster across game modes, including both guards. See approved.sha256 for the exact files. The 32 px studies and 04F are historical comparisons. Keep the originals.

Use stocky bodies, expressive faces, short limbs and grounded stances. No raised arms. Preserve the Captain’s navy hair and red cape, Beorn’s black patch over his left eye (viewer right), Osric’s smile and straw hat, the Spear Watch’s red armor accents and the Clan Sword Guard’s dark green.

Motion v4 with anchored sleeves, stable marching belts and boot cuffs ready for Erik in incoming/04G-motion. Review idle, front march and brace at 4×. Animated frames remain candidates. Claude Code handles runtime integration.

## Historical batch notes

Candidate files only. Erik approves art. Claude Code handles engine integration. See validation/requests for briefs.
 
01 Brand, 02 Wenna, 03 Hrefna, 04 Beorn, 05 Halvar, 06 Osric painted portraits ready for review. Single transparent 1254×1254 originals inspected together at 112 px. Brand age and coloring proposed. Check Wenna needle scale and Osric stubble/age. Hrefna's bow visible, arm outside crop. Some silhouettes reach canvas edges.
 
04, 06, 07 and 08 now staged for review. 09 strips retain binary alpha. See the batch record below.
 
## Candidate files and Git blob IDs
- art-direction/incoming/brand/painted.png 17e48a1d95d8b2a6f12eeb4ab69effc6e95a4fa3
- art-direction/incoming/wenna/painted.png 06a20c473f80c3e3a1e6cef27a76bf16da92a0ed
- art-direction/incoming/hrefna/painted.png fe41a29ce2afdef00e8d95b6fb256b45a4a8f29d
- art-direction/incoming/beorn/painted.png 84c367b1c3341e19a4e964212adbc81209368852
- art-direction/incoming/halvar/painted.png 77bb12f1a904704927f713936ab3c67e921a4e3b
- art-direction/incoming/osric/painted.png 9e8c6f0e5d5c4851c847bd7f0697b35454638246
- art-direction/incoming/people8/23-work.png edb97f55a9293b90e6a439b6e2294d250fc12f71
- art-direction/incoming/people8/30-work.png 7e2cf901b2c177370a7d5e549799f3b4651ab67c
- art-direction/incoming/people8/31-work.png db60a54048c09f2a2fc70dedd3fe524b6a8f5cac

05 Halvar v2 replaces the pipe-like horn from 84ab088. Original keep reference A0212 carried that shape. At full resolution two rings support a tapered ox horn on a leather sling. Bell and taper read at 360 and 112 px on dark ground. Mouthpiece bore is not visible. Transparent 1254×1254. Pending Erik's review, no engine test.

## Production 04 • second batch, pending Erik

Branch art/production-04 from 1aa7b06. New paths under art-direction/incoming are beorn/compact.png, beorn/sheet.png, osric/compact.png, garmund/compact.png, garmund/sheet.png, factions/Spear-Watch.png and factions/Clan-Sword-Guard.png. See review/Integration.md for all targets and review/checks.txt for SHA-256 and cell results. Review boards are faces.png, compact.png, world.png, pilot.png and work.png in review/.

- Six paintings retained. Cuthred A4703 and Garmund A4875 anchor the set. Brand’s frayed collar and hollow face suit the survivor. Proposed brown hair and stubble remain open. Alternatives if rejected are an older greying father or a younger clean-shaven father. Wenna’s two long needles sit in a stitched loop but the tips are exposed. Hrefna’s string meets the limb and the quiver sits behind her shoulder. Grip and Beorn’s axe suspension are off crop. His axe head meets the haft. Halvar v2 has rings and a hollow bell. Osric’s stubble may read older at card size. No obvious reason to repaint.
- Beorn and Osric use painting-derived pixel clusters with palette and feature edits. Beorn’s patch is on viewer right frontally. Right-side profiles keep his visible eye. Garmund retains the keep pose as requested, facing opposite the painting. Beard shadows follow A4875. Discarded the first faction mask because helmet steel picked up red. Final pilot retains helmet, fur and source poses. Green recedes on stone. No faction expansion.
- 104 cells preserve masks. Both faction sheets ground at 30. Source exceptions in checks.txt retained for face-only work. Production artcheck measured 5628 files, zero new hard issues, 50 existing. Incoming checks separate. No game captures or approval yet.
- Next obtain Erik’s decisions on the five boards. Keep Captain on hold. Claude Code receives only approved paths. Compare matched captures using review/Compare.html.

## Subsequent queue

6A • After height guide approval, pilot one stool and barrel beside A5402. Furnishings.png cells (5,2) and (4,3) currently 1.07 and 1.10 captain heights. Test 12–20 px seating and 17–23 px barrels. Preserve contact points and perspective. Then table (14,3), crate (7,3) and sword (8,10). Compare beds 208–211 at 29–38 px long, doors 44–58 px clear opening and stair landings against actor feet. Check inn circulation, quarters, fortress work areas and restored states. Keep walkable surfaces at captain density. Preserve distant vistas.

7A • Test D12 on real scenes first. Minimal upper-left HUD, low contextual messages, dialogue fade, thin gold on navy. Resolve nine-slices and watch aspect before redesign. Compare schematic upgrades and fallen walls using shape cues. Then roster, deployment, reports, company and champion cut-ins, wall collapse, menus and ceremonial title. No duel.

8 • Expand only after pilot approval and matched runtime review. Derivatives first, then named roster, inhabitants, troops, enemies, rooms, restoration and UI in independently reviewed batches.

## 04B • art/production-04 • supersedes earlier compact, cheers and faction pilot
Erik flagged Beorn’s eye and patch, broken cheers and the mismatch across modes. Review incoming/revision/boards and incoming/revision/README.md. Exact 23 candidate paths and production mappings in incoming/revision/targets.txt. 92 revised cells passed coverage, connectivity, margins and row 30 checks. No game captures yet. Next obtain Erik’s review of face, cheers and pilot motion before migration. Older 04 integration mapping yields to 04B where targets overlap.

## 04C • current on art/production-04
Erik rejected long raised arms. Prior 04B cheer and faction sheets superseded. Review incoming/04C/SCYLD-Scale.png and SCYLD-Standing.png. Exact 103 candidate paths, base paths and hashes in incoming/04C/manifest.tsv. 101 idle substitutions verified, two original pilots byte matched. Three 32 px studies under incoming/04C/study are exploratory only. Next Erik selects proportions before animation. No runtime checks or production changes.

## 04D • art/production-04 • movement pilot pending review
Erik authorized the slimmer Wall Watch trial. Captain, Beorn and Osric sheets and exact hashes in incoming/04D/manifest.csv. Open incoming/04D/SCYLD-Frame-Review.html and see README.md. 290 frame slots verified including study sheets. Rejected clipping, detached prone head and row 31 variants corrected. Verify eye readability, grip, contact and runtime pacing. Additional left/axe strips need lookup support. No expansion until review. 04C neutral poses and original guards remain current elsewhere.

## 04E • art/production-04 • proportions
Erik flagged heavy 04D center sprites. Pending comparison of incoming/04E/Captain.png, Beorn.png and Osric.png with untouched guard pair. See incoming/04E/README.md for counts, verification and next work. Comparison sheets only. No runtime approvals.

## 04F • art/production-04 • ready for pilot review
04E proportions carried forward. 30 sheets and exact paths under incoming/04F/manifest.csv, 359 slots verified. See README.md for rejected artifacts and seven open contrast checks. Captain, Beorn and Osric only. No raised arms. Superseded by 04G.


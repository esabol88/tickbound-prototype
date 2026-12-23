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

# SCYLD • art/production-04

## 04G approved character direction • 22 December 2026

Erik approved the five 48×48 standing references in incoming/04G-study for the entire roster across game modes, including both guards. See approved.sha256 for the exact files. The 32 px studies and 04F are historical comparisons. Keep the originals.

Use stocky bodies, expressive faces, short limbs and grounded stances. No raised arms. Preserve the Captain’s navy hair and red cape, Beorn’s black patch over his left eye (viewer right), Osric’s smile and straw hat, the Spear Watch’s red armor accents and the Clan Sword Guard’s dark green.

Motion v4 with anchored sleeves, stable marching belts and boot cuffs ready for Erik in incoming/04G-motion. Review idle, front march and brace at 4×. Animated frames remain candidates. Claude Code handles runtime integration.

Last observed remote d8d820f. Check remote before transfer. Captain painting awaits Erik’s brief.

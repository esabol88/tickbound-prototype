# Validation report

Full data: `findings.json`, `transforms.json`, `summary.json`.

| rule | severity | count |
|---|---|---|
| alias-ambiguous | review | 3 |
| alias-scoped | review | 2 |
| alpha | hard | 3 |
| aspect-distortion | hard | 36 |
| aspect-exempt | info | 21 |
| baseline | review | 34 |
| contrast | review | 101 |
| faction-colour | review | 36 |
| fractional-scale | review | 1805 |
| jitter | review | 6 |
| oversized-prop | review | 50 |
| placeholder-name | review | 1 |
| proportion | review | 33 |
| same-person-pictures | review | 11 |
| shared-face | hard | 6 |
| superseded-identity | hard | 5 |

## New hard failures: 0


## Existing debt (baselined hard findings): 50

- `alpha` A4647 art/people8/people/23/work.png: 71 semi-transparent pixels in a world-sprite
- `alpha` A4657 art/people8/people/30/work.png: 78 semi-transparent pixels in a world-sprite
- `alpha` A4659 art/people8/people/31/work.png: 62 semi-transparent pixels in a world-sprite
- `aspect-distortion` A0053 art/dialogue/Default.png@src/render/board.lua: drawn at 0.8964 x 1.3301 on 1280x720
- `aspect-distortion` A0056 art/dialogue/Selected.png@src/render/board.lua: drawn at 0.8964 x 1.3301 on 1280x720
- `aspect-distortion` A0931 art/outworks/ui/end_turn.png@src/bells/board.lua: drawn at 0.5203 x 0.4796, 0.5203 x 0.8207, 0.6662 x 0.4796, 0.6662 x 0.8207, 0.8207 x 0.4796, 0.8933 x 0.7918 on 1280x720
- `aspect-distortion` A0936 art/outworks/ui/selected.png@src/bells/board.lua: drawn at 0.6051 x 0.5685, 0.6051 x 0.8933, 0.8933 x 0.5685 on 1280x720
- `aspect-distortion` A0937 art/outworks/ui/slot.png@src/bells/board.lua: drawn at 0.6051 x 0.5685, 0.6051 x 0.8933, 0.8933 x 0.5685 on 1280x720
- `aspect-distortion` A0938 art/outworks/ui/undo.png@src/bells/board.lua: drawn at 0.6979 x 0.4796, 0.6979 x 0.8207, 0.8207 x 0.4796, 0.8255 x 0.4796, 0.8255 x 0.8207, 0.9106 x 0.4796 on 1280x720
- `aspect-distortion` A4945 art/siege2/fx/victory_rays.png@src/bells/siege_art.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4948 art/siege2/icons/target_attack_body.png@src/bells/board.lua: drawn at 0.6753 x 0.6432 on 1280x720
- `aspect-distortion` A4956 art/siege2/icons/target_threat_body.png@src/bells/board.lua: drawn at 0.6753 x 0.6432 on 1280x720
- `aspect-distortion` A4962 art/siege2/ui/hover_panel.png@src/bells/siege_art.lua: drawn at 0.6886 x 0.4055, 0.6886 x 0.5356, 0.6886 x 0.6427, 0.7316 x 0.4055, 0.7316 x 0.5356, 0.7316 x 0.6427 on 1280x720
- `aspect-distortion` A4963 art/siege2/ui/outcome_panel.png@src/bells/siege_art.lua: drawn at 0.8813 x 0.8514, 0.8813 x 0.8933, 0.8933 x 0.8514 on 1280x720
- `aspect-distortion` A4966 art/siege3/atmosphere/watch_campfires.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4967 art/siege3/atmosphere/watch_cloud_far.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4968 art/siege3/atmosphere/watch_cloud_near.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4969 art/siege3/atmosphere/watch_sunbeams.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4970 art/siege3/atmosphere/watch_twinkle.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4978 art/siege3/board/watch_grade_01.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4979 art/siege3/board/watch_grade_02.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4980 art/siege3/board/watch_grade_03.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4982 art/siege3/board/watch_grade_05.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4983 art/siege3/board/watch_grade_06.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4984 art/siege3/board/watch_grade_07.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4985 art/siege3/far/watch_far_01.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4991 art/siege3/far/watch_far_07.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4992 art/siege3/mid/watch_mid_01.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A4998 art/siege3/mid/watch_mid_07.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A5006 art/siege3/numbers/watch_host_small.png@art/siege3/watch.lua: drawn at 0.536 x 0.3752, 0.8218 x 0.938, 1.0184 x 1.072, 1.1434 x 0.9826 on 1280x720
- `aspect-distortion` A5010 art/siege3/numbers/watch_wound_small.png@art/siege3/watch.lua: drawn at 0.536 x 0.3752, 0.8218 x 0.938, 0.9201 x 0.8754, 1.0184 x 1.072, 1.1434 x 0.9826 on 1280x720
- `aspect-distortion` A5011 art/siege3/sky/watch_sky_01.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A5017 art/siege3/sky/watch_sky_07.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A5018 art/siege3/stage/watch_stage_01.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A5024 art/siege3/stage/watch_stage_07.png@art/siege3/watch.lua: drawn at 0.6886 x 0.6464 on 1280x720
- `aspect-distortion` A5032 art/siege3/tracker/watch_track.png@src/bells/board.lua: drawn at 0.8397 x 0.8933 on 1280x720
- `aspect-distortion` A5047 art/siege3/ui/watch_header.png@art/siege3/watch.lua: drawn at 0.6886 x 0.9073 on 1280x720
- `aspect-distortion` A5272 art/siege6/ui/undo_spent.png@art/siege6/siege6.lua: drawn at 0.7215 x 0.5862 on 1280x720
- `aspect-distortion` A5397 art/ui16/frames.png@src/render/menus.lua: drawn at 2 x 4, 2 x 8, 2 x 22, 2 x 44, 2 x 56, 2 x 88 on 1280x720
- `shared-face` A4782 art/roster/portraits/08.png: one portrait serves beorn, siege hero Sigeric
- `shared-face` A4783 art/roster/portraits/09.png: one portrait serves hrefna, siege hero Leofwine
- `shared-face` A4784 art/roster/portraits/10.png: one portrait serves brand, siege hero Aelfwyn
- `shared-face` A4793 art/roster/portraits/19.png: one portrait serves hunlaf, rusk
- `shared-face` A4806 art/roster/portraits/32.png: one portrait serves freawyn, siege hero Eadgyth
- `shared-face` A4829 art/roster/portraits/55.png: one portrait serves eadwig, siege hero Heahmund
- `superseded-identity` A4782 beorn:art/roster/portraits/08.png: art/roster/portraits/08.png is still wired to Beorn although D6: Beorn uses his keep identity
- `superseded-identity` A4784 brand:art/roster/portraits/10.png: art/roster/portraits/10.png is still wired to Brand although D7: Brand needs his own portrait matching his written role
- `superseded-identity` A0007 halvar:art/bells/07.png: art/bells/07.png is still wired to Halvar although D5: Halvar is the hooded gatekeeper
- `superseded-identity` A4783 hrefna:art/roster/portraits/09.png: art/roster/portraits/09.png is still wired to Hrefna although D6: Hrefna uses her keep identity
- `superseded-identity` A0011 wenna:art/bells/42.png: art/bells/42.png is still wired to Wenna although D4: Wenna is the herbwoman

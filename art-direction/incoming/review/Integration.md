# Claude Code • integration prompt

Pending Erik’s file-by-file approval. Use only files Erik explicitly approves. Read DESIGN.md, CLAUDE.md and art-direction/validation/requests. Confirm each approved file against art-direction/incoming/review/checks.txt. Work on an integration branch and preserve originals. Do not generate, recolour, mirror, or substitute artwork. Leave unapproved slots unchanged.

Paths below are relative to art-direction/incoming and art respectively. IDs identify existing sources or slots, never newly assigned catalog numbers.

| Candidate | Production target | Source and lookup |
|---|---|---|
| brand/painted.png | portraits/Brand.png | dell, bypass A4784 roster 10 for Brand only. Keep Aelfwyn separate |
| wenna/painted.png | bells/42.png | A0011, herbwoman A0247 |
| hrefna/painted.png | portraits/Hrefna.png | sella, archer A0182, bypass A4783 roster 09. Keep Freawyn separate |
| beorn/painted.png | portraits/Beorn.png | bram, axe, bypass A4782 roster 08 |
| halvar/painted.png | bells/07.png | A0007, gatekeeper A0212, use v2 |
| osric/painted.png | siege/heroes/Osric.png | tam A4876 |
| beorn/compact.png | keep5/people/axe/portrait.png | A0192 |
| beorn/sheet.png | keep5/people/axe/sheet.png | A0193 |
| osric/compact.png | keep5/people/osric/portrait.png | A0232 |
| garmund/compact.png | keep5/people/garm/portrait.png | aldo A0207, keep painting A4875 |
| garmund/sheet.png | keep5/people/garm/sheet.png | A0208 |
| factions/Spear-Watch.png | crowd/Spear-Watch.png | A0046 |
| factions/Clan-Sword-Guard.png | crowd/Clan-Sword-Guard.png | A0036 |
| people8/23-work.png | people8/people/23/work.png | A4647 |
| people8/30-work.png | people8/people/30/work.png | A4657 |
| people8/31-work.png | people8/people/31/work.png | A4659 |

Trace board.lua portraitPath and dialogue, muster and recruitment fallbacks by name. Preserve other characters using shared slots. Fit transparent 1254² paintings proportionately into the 360² bells slots and test 112 px cards. Preserve original masters. Keep 512² compact art opaque and teal. Use whole-pixel positioning, nearest filtering for pixel art and proportional smooth filtering for paintings. Check all transforms through final canvas.

Keep sheets use opaque #00FF00 key, 4×4 of 32². Preserve source indexing, including fourth-column kneels and final special row. Do not reflect Beorn. His anatomical left eye is covered. Request dedicated opposite poses where needed. Inspect side kneels and Beorn’s fallen pose on row 31. Test a reversible one-pixel lift where appropriate before changing anchors. Check separate walk/jog/work and residents/garm.png loads. Request missing approved derivatives before switching an entire animation set. Crowd pilots use 4×9, strips 2×1, transparent 32² cells. Preserve animation tables. Remove overriding blue/red tints on pilot paths only. Check watch-scene aspect and dialogue frame stretching independently. Preserve mechanics.

Run python3 art-direction/validation/artcheck check and the existing regression suite before and after. Report new failures and existing debt separately. Capture matched scenes using the checklist below. Return captures and paths to ChatGPT for visual review. Do not merge, release or deploy.

## Sprint 5 • capture checklist

Use identical seed, save, camera, frame, UI state and resolution per pair. Repeat at 1280×720, 1920×1080 and one supported non-16:9 size. Record actual viewport and canvas scale. For each pair record build IDs, scene, actor, source, before/after filenames, issue class (source, lookup, transform, animation), severity and outcome.

- Inn, fortress and exploration — compare feet, stairs, collisions, back and side turns, kneels, work loops, death and prone poses. Step through frame boundaries.
- Dialogue and gate recruitment — Brand’s introduction, Halvar’s bell, Wenna’s kit, Osric’s expression, clipping, text wrap and alpha edges.
- Muster and war table — locked and recruited Hrefna and Beorn, Garmund’s beard, faction markings in grayscale, upgrades and broken walls.
- Siege deployment, watch, company close-ups and cinematic clashes — check both teams, weapons, dark scenery, portraits, destruction, reports and deaths. No standalone duel.
- Roster, pause, title and relevant menus — check identity, focus, action hierarchy and safe margins.

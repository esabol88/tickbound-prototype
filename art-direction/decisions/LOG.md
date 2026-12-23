# Artistic decision log

Newest last. `directed` = stated by the creative director. `proposed` = auditor's recommendation.
`open` = waiting. Never edit a past line; add a new one that supersedes it.

| date | id | status | entry |
|---|---|---|---|
| 2026-12-22 | S1 | directed | Sprint 1 accepted as the initial inventory and technical baseline. |
| 2026-12-22 | A1 | directed | Painted PS1-era portraits are the identity of named characters. |
| 2026-12-22 | A2 | directed | The original red-caped captain is the primary world-sprite reference. |
| 2026-12-22 | A3 | directed | 32x32 world grid; believable object scale. |
| 2026-12-22 | A4 | directed | Crimson defenders, near-black green attackers. |
| 2026-12-22 | A5 | directed | Pixel tactical portraits allowed if faithful; one construction system; selective use of painted portraits; detailed distant backgrounds, coherent density up close; preserve aspect ratios. |
| 2026-12-22 | A6 | directed | No production art replaced during Sprint 2. |
| 2026-12-22 | D1-D15 | open | See DECISIONS.md. Recommendations recorded there are `proposed` only. |
| 2026-12-22 | D1 | directed | Painted portraits define faces (soft painted rendering). Supersedes `open`. No file approved. |
| 2026-12-22 | D2 | directed | Garmund keeps the dark beard. Supersedes `open`. No file approved. |
| 2026-12-22 | D3 | directed | Osric is a young adult farmer with a straw hat and an understated smile. The painting stays as a likeness reference. He is not aged to set him apart from Pell. Supersedes `open`. No file approved. |
| 2026-12-22 | D4 | directed | Wenna is the herbwoman. Supersedes `open`. No file approved. |
| 2026-12-22 | D5 | directed | Halvar uses the hooded gatekeeper design. Supersedes `open`. No file approved. |
| 2026-12-22 | D6 | directed | Hrefna and Beorn use their keep identities. Beorn's eyepatch is retained consistently once its side is confirmed. Supersedes `open`. No file approved. |
| 2026-12-22 | D7 | directed | Brand needs a portrait of his own matching his written role. Supersedes `open`. No file approved. |
| 2026-12-22 | D8 | directed | Crimson defenders and near-black green clans, through markings, silhouettes and heraldry; individual clothing stays; no blanket tint. Supersedes `open`. No file approved. |
| 2026-12-22 | D9 | directed | The captain / keepers construction is shared. Supersedes `open`. No file approved. |
| 2026-12-22 | D10 | directed | Zero-based foot row 30 for grounded human frames. Test a reversible 1 px render offset before any migration; airborne and prone art is not shifted mechanically. Supersedes `open`. No file approved. |
| 2026-12-22 | D11 | directed | The painted fortress sets the immediate environment's pixel density; distant painted vistas are preserved. Supersedes `open`. No file approved. |
| 2026-12-22 | D12 | directed | Option 2, thin gold rules on deep navy, for ordinary play; option 1 ornament only for ceremonial moments; option 3's restrained portrait fade allowed in dialogue. Strategic states legible without hue. Test real scenes before rebuilding UI. Supersedes `open`. No file approved. |
| 2026-12-22 | D13 | directed | Filtering by asset class; report final transforms including off-screen canvases; fractional scale is reported separately from distortion; documented nine-slices, transient effects and intentional perspective are exempt; no automatic resampling. Supersedes `open`. No file approved. |
| 2026-12-22 | D14 | directed | The plain-caped in-game captain is the construction reference. Supersedes `open`. No file approved. |
| 2026-12-22 | D15 | directed | One identity per named character; a story character's face is not shared. Supersedes `open`. No file approved. |
| 2026-12-22 | A7 | directed | Erik approves; ChatGPT creates art; Claude Code tools, packages, implements and tests. |
| 2026-12-22 | D6 | canonical | Beorn's eyepatch covers his anatomical left eye (viewer's right when he faces the viewer). Supersedes the side left unconfirmed above. No file approved. |
| 2026-12-23 | D16 | directed | 48 px character frames draw at x3 on the painted fortress canvas (working scale). Accepted from an in-engine test on a throwaway copy; approves no art file and integrates nothing. |
| 2026-12-23 | files | approved | P1-P5, C2, C3, W1-W3 from art/production-04 at 831504e (hashes in manifest). C1 returned: eyes missing. P6 pending. Not integrated. |
| 2026-12-23 | files | integrated | P1-P5, C2, C3, W1-W3 installed on art/integration-01. Not merged or deployed. |

2026-12-23 | 04G integrated on art/sprites-04g for review (not merged). Exceptions: art-direction/validation/review/sprites-04g/EXCEPTIONS.md
2026-12-23 | Motion review: 39 04G sheets approved (M1-M39). Returned: Wenna and Brand attack (needs a punch).
2026-12-23 | Wenna and Brand punch attacks approved (M40, M41) and installed on art/sprites-04g.
2026-12-23 | Erik: E01 barracks keeps the campaign floor plan, with 64 px of extra back wall. Bunk placement open until the concept painting.
2026-12-23 | Erik (on ChatGPT E01 review): 1:1 art pixels at 2x, oblique projection, no extra tier bunks, seven projects preserved. E01b geometry revision proposed.
2026-12-23 | Erik: E01 barracks has eight bunks (centre bunk removed), 44x50.

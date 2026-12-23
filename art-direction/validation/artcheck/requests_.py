"""Requests for ChatGPT: what art is missing or wrong, with sources, an exact output spec, a destination and an
in-game example. Nothing here generates or edits art."""
import os
from PIL import Image

PAINTED = "PNG, 1254x1254, RGBA, transparent background, bust in three-quarter view, soft painted finish with visible grain and warm rim light (match the reference paintings). No text, frame or ground shadow."
COMPACT = "PNG, 512x512, opaque, flat dark teal ground exactly as in the reference, hard-edged pixel-cluster finish. Copy the approved painting's face, hair, clothing and facing; do not invent details."

# priority, slug, title, status, identity, references [(id, path)], specs [(what, spec, delivery, intended production path)], example frame, notes
R = [
 (1, "brand", "Brand: a portrait that matches his written role", "ready",
  ["Man. Verified from data/stories.lua: 'His name is Brand', 'his daughter, Tilde' is held by the host; the host sent him to count the walls.",
   "First seen at the gate: coat burned at the hem, hands black with soot; 'eats like a man who has not eaten in days'.",
   "data/recruits.lua: 'a man from a burned village'. If kept, he brings two dozen men from burned villages.",
   "Not stated anywhere: age (a father with a daughter old enough to be named; do not assume more), hair, beard, eye colour. Offer 2-3 options for these."],
  [("A0019", "art/board16/portraits.png"), ("A4875", "art/siege/heroes/Garmund.png"), ("A4703", "art/portraits/Cuthred.png")],
  [("painted portrait", PAINTED, "art-direction/incoming/brand/painted.png", "art/portraits/Brand.png (src/render/board.lua portraitPath looks here first)")],
  None, "The current picture (art/roster/portraits/10.png) is another person. The 16 px face is only a hint of hair colour."),
 (2, "wenna", "Wenna the herbwoman: painted portrait", "ready",
  ["Woman, about 30s, lean, strong brows; dark brown braided hair under a cream headscarf; green dress, leather strap, needles.", "Story text: 'She can tell a plant by the taste of its root'; came from the hill farms; stitches up the wounded."],
  [("A0247", "art/keep5/people/wenna/portrait.png"), ("A0248", "art/keep5/people/wenna/sheet.png")],
  [("painted portrait", PAINTED, "art-direction/incoming/wenna/painted.png", "art/bells/42.png replacement (siege board and muster; that file is 360x360, Claude Code will fit it)")],
  ('siege_muster/muster-full.png', 'The muster: her card is second row, first.'), "The siege board and muster currently show a balding male surgeon under her name."),
 (3, "hrefna", "Hrefna: painted portrait", "ready",
  ["Woman, 20s, slim; auburn braid over the shoulder; olive-green cloak with round brooch; bow and quiver.", "Must read as a different archer from Freawyn: Hrefna = auburn, quiver visible, bow arm high; Freawyn = brown hair, hooded olive cloak, no quiver at the shoulder. Keep both cloaks olive."],
  [("A0182", "art/keep5/people/archer/portrait.png"), ("A0183", "art/keep5/people/archer/sheet.png"), ("A4704", "art/portraits/Freawyn.png")],
  [("painted portrait", PAINTED, "art-direction/incoming/hrefna/painted.png", "art/portraits/Hrefna.png")],
  ('siege_muster/muster-full.png', "The muster shows the keep-style face (second row, third). The war board's wrong face was not captured."), "The war board shows a bald old man (roster 09) under her name."),
 (4, "beorn", "Beorn: painted portrait with eyepatch", "ready",
  ["Man, 30s-40s, broad; full dark beard; brown hooded cloak with brooch; great axe.",
   "CANONICAL (Erik, 2026-12-22): the eyepatch covers Beorn's anatomical LEFT eye, which is on the viewer's right when he faces the viewer. art/bells/71.png shows it correctly.",
   "Every view must keep that side: visible from the front and in a profile showing his left; no patch over an eye in a profile showing his right or from behind. Never mirror a frame to make another direction."],
  [("A0192", "art/keep5/people/axe/portrait.png"), ("A0013", "art/bells/71.png"), ("A0193", "art/keep5/people/axe/sheet.png")],
  [("painted portrait", PAINTED, "art-direction/incoming/beorn/painted.png", "art/portraits/Beorn.png"),
   ("compact portrait with the patch", COMPACT, "art-direction/incoming/beorn/compact.png", "art/keep5/people/axe/portrait.png replacement"),
   ("walk sheet with the patch", "Same size and layout as the source sheet (128x128, 32 px cells, pure #00FF00 ground, column 3 kneel). Change only the face. Feet on row 30.", "art-direction/incoming/beorn/sheet.png", "art/keep5/people/axe/sheet.png replacement; walk.png and jog.png to follow once this is accepted")],
  ('siege_muster/muster-full.png', 'The muster: his card is locked here (second row, fourth). His portrait itself was not captured in play.'), "Also replaces the war board's long-haired noble (roster 08)."),
 (5, "halvar", "Halvar the gatekeeper: painted portrait", "ready",
  ["Man, 30s, broad; stubble, narrow eyes; dark hair under a brown hood; brown hooded cloak with brooch; signal horn."],
  [("A0212", "art/keep5/people/hal/portrait.png"), ("A0213", "art/keep5/people/hal/sheet.png")],
  [("painted portrait", PAINTED, "art-direction/incoming/halvar/painted.png", "art/bells/07.png replacement (360x360, Claude Code will fit it)")],
  ('siege_muster/muster-full.png', 'The muster: second row, second, shows the armoured captain.'), "The siege board shows an armoured, moustached captain under his name."),
 (6, "osric", "Osric: painted portrait as a young adult", "compact sent back (eyes missing); painting awaiting Erik",
  ["Young adult farmer (not a boy, not aged up); shaggy sandy-blond hair; straw hat; crimson wrap with round brooch over a pale shirt; an understated, closed-mouth smile.",
   "Use the existing painting for likeness only. Do not age him to set him apart from Pell."],
  [("A4876", "art/siege/heroes/Osric.png"), ("A0232", "art/keep5/people/osric/portrait.png"), ("A0237", "art/keep5/people/pell/portrait.png")],
  [("painted portrait", PAINTED, "art-direction/incoming/osric/painted.png", "art/siege/heroes/Osric.png replacement"),
   ("compact portrait, quieter smile", COMPACT, "art-direction/incoming/osric/compact.png", "art/keep5/people/osric/portrait.png replacement")],
  ('painted/q_talk.png', 'The keep talk box with the compact portrait being revised.'), "Correction, 2026-12-23: the delivered compact has no eyes. Restore both eyes with irises and brows, keep the understated closed-mouth smile, and match the line and pixel-cluster finish of the other compact portraits."),
 (7, "garmund", "Garmund: dark beard in the keep portrait and keep sprite", "ready",
  ["Keep the dark beard of the painting. Nothing else changes."],
  [("A4875", "art/siege/heroes/Garmund.png"), ("A0207", "art/keep5/people/garm/portrait.png"), ("A0208", "art/keep5/people/garm/sheet.png")],
  [("compact portrait", COMPACT, "art-direction/incoming/garmund/compact.png", "art/keep5/people/garm/portrait.png replacement"),
   ("walk sheet", "128x128, 32 px cells, pure #00FF00 ground, identical poses; only the beard colour changes. Feet on row 30.", "art-direction/incoming/garmund/sheet.png", "art/keep5/people/garm/sheet.png replacement")],
  ('siege_muster/muster-full.png', "The muster's dark-bearded Garmund (top left) is the colour to match. The grey portrait in the keep talk box was not captured for him."), "walk.png, jog.png, work.png and residents/garm.png must follow once the sheet is accepted."),
 (8, "factions-pilot", "Faction colours: a two-figure pilot before any batch", "ready as a pilot only",
  ["Defender: crimson accent on cloak, tabard or shield; individual clothing stays. Clan: near-black green cloth with fur and horn silhouettes. No blanket tint.",
   "The two must be distinguishable in greyscale by silhouette and markings, not hue."],
  [("A0046", "art/crowd/Spear-Watch.png"), ("", "art/crowd/Clan-Sword-Guard.png")],
  [("defender sheet", "128x288, 4x9 grid of 32 px cells, transparent, same poses as source, feet on row 30.", "art-direction/incoming/factions/Spear-Watch.png", "art/crowd/Spear-Watch.png replacement"),
   ("clan sheet", "Same spec.", "art-direction/incoming/factions/Clan-Sword-Guard.png", "art/crowd/Clan-Sword-Guard.png replacement")],
  ("siege_closeup/closeup-2.png", "A siege close-up with both sides."), "The batch (crowd, siege2 companies, siege6 units, banners) is requested only after the pilot is approved."),
 (9, "work-strips-alpha", "Three work strips with soft edges", "ready, low priority",
  ["Re-export with fully opaque or fully transparent pixels; do not redraw."],
  [("", "art/people8/people/23/work.png"), ("", "art/people8/people/30/work.png"), ("", "art/people8/people/31/work.png")],
  [("three strips", "64x32, two 32 px frames, RGBA, alpha 0 or 255 only.", "art-direction/incoming/people8/<n>-work.png", "same paths")],
  None, "Found by the alpha rule: 62-78 semi-transparent pixels each."),
]
NOT_YET = """## Not requested yet

| item | waiting for |
|---|---|
| Captain painted portrait | Erik's brief (none exists; nothing to copy) |
| Smaller barrels, crates, stools, tables, sword | Erik to approve a prop height guide; see review strip 4 |
| Nine-slice dialogue plates (`art/dialogue/Default.png`, `Selected.png` are stretched unevenly) | code decision: re-layout or new slices |
| Siege watch scene squash | a code fix, not art |
| Walk/jog/work sheets for revised characters | acceptance of each pilot sheet |
"""

def main(prj, captures=None):
    out = os.path.join(prj.val, "requests")
    ex = os.path.join(out, "examples")
    os.makedirs(ex, exist_ok=True)
    index = ["# Requests for ChatGPT, in priority order", "",
             "Claude Code makes no art. Deliver into `art-direction/incoming/`; nothing goes into `art/` until Erik approves the file.", "",
             "| # | request | status |", "|---|---|---|"]
    for n, slug, title, status, ident, refs, specs, frame, note in R:
        name = "%02d-%s.md" % (n, slug)
        index.append("| %d | [%s](%s) | %s |" % (n, title, name, status))
        md = ["# %s" % title, "", "**Status:** %s. **Approval:** creative approval is Erik's; a delivered file is not approved by delivery." % status, "", "## Identity", ""]
        md += ["- " + x for x in ident]
        md += ["", "## Source files (originals stay unchanged)", ""]
        for aid, p in refs:
            if not os.path.exists(prj.abs(p)):
                raise FileNotFoundError(p)
            md.append("- `%s` %s" % (prj.asset_id(p) or aid or "no id", p))
        md += ["", "## Output", "", "| deliverable | exact spec | deliver to | intended production path |", "|---|---|---|---|"]
        md += ["| %s | %s | `%s` | `%s` |" % (a, b, c, d) for a, b, c, d in specs]
        md += ["", "## In-game example", ""]
        frame, caption = frame or (None, "")
        src = os.path.join(captures, "shots", frame) if captures and frame else None
        jpg = "examples/%02d-%s.jpg" % (n, slug)
        if src and os.path.exists(src):
            im = Image.open(src).convert("RGB")
            im.thumbnail((960, 960))
            im.save(os.path.join(out, jpg), quality=85)
        if frame and os.path.exists(os.path.join(out, jpg)):
            md.append("Runtime capture. %s\n\n![where it appears](%s)" % (caption, jpg))
        else:
            md.append("No runtime capture available for this request.")
        md += ["", note, ""]
        with open(os.path.join(out, name), "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(md))
    with open(os.path.join(out, "README.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(index) + "\n\n" + NOT_YET)
    print("%d requests written" % len(R))
    return 0

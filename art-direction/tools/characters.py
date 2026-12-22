"""Every named character and every picture the game has of them, taken from the game's own lookup code.
`used` says where the code puts that picture; "not wired" means no lookup found for this character."""
F = "art/bells/faces.png"
def face(c, r): return (F, (c * 512, r * 512, c * 512 + 512, r * 512 + 512))
def b16(i): return ("art/board16/portraits.png", (i * 16, 0, i * 16 + 16, 16))
def s32(p, row=0, col=0): return (p, (col * 32, row * 32, col * 32 + 32, row * 32 + 32))
def whole(p): return (p, None)
def keep(k): return [("pixel", whole(f"art/keep5/people/{k}/portrait.png"), "keep, painted fortress dialogue"),
                     ("sprite", s32(f"art/keep5/people/{k}/sheet.png"), "painted fortress, keep"),
                     ("sprite", s32(f"art/keep5/residents/{k}.png"), "keep resident")]
def roster(n, used, sused=None): return [("painted", whole(f"art/roster/portraits/{n}.png"), used),
                                        ("sprite", s32(f"art/roster/{n}.png"), sused or used)]
BD = "war board and prologue dialogue"
# representation: (class, (path, crop), where used)   class: painted | pixel | face16 | sprite
CHARACTERS = [
 ("captain", "The captain (player; default name Ecgwulf)", "data/tiles.lua hero*", [
   ("sprite", s32("art/upper/Actor/captain32.png"), "painted fortress, quarters"),
   ("sprite", s32("art/hero/captain32.png"), "tile world, keep, prologue"),
   ("sprite", s32("tools/atlas_src/captain_sheet_src.png") if False else ("tools/atlas_src/captain_sheet_src.png", (0, 0, 314, 314)), "source sheet (not loaded)"),
   ("sprite", ("art/hero/captain16.png", (0, 0, 16, 16)), "16 px views, menus"),
   ("sprite", ("art/hero/captain.png", (0, 0, 8, 8)), "8 px (legacy)")]),
 ("garmund", "Garmund", "recruit id aldo", [
   ("painted", whole("art/siege/heroes/Garmund.png"), BD),
   ("pixel", face(2, 0), "siege board and muster"),
   ("face16", b16(0), "war board 16 px face"),
   ("sprite", s32("art/people32/garmund.png"), "prologue, siege close-ups"),
   ("sprite", s32("art/siege/cast/Garmund.png"), "old duel kit")] + keep("garm")),
 ("osric", "Osric", "recruit id tam", [
   ("painted", whole("art/siege/heroes/Osric.png"), BD),
   ("pixel", face(0, 1), "siege board and muster"),
   ("face16", b16(2), "war board 16 px face"),
   ("sprite", s32("art/people32/osric.png"), "prologue, siege close-ups"),
   ("sprite", s32("art/siege/cast/Osric.png"), "old duel kit")] + keep("osric")),
 ("freawyn", "Freawyn", "recruit id mirel", [
   ("painted", whole("art/portraits/Freawyn.png"), BD),
   ("face16", b16(1), "war board 16 px face"),
   ("sprite", s32("art/people32/freawyn.png"), "prologue"),
   ("sprite", s32("art/siege/cast/Freawyn-bow.png"), "old duel kit"),
   ("sprite", s32("art/roster/32.png"), "war board / resident figure"),
   ("painted", whole("art/roster/portraits/32.png"), "shares her figure; also 'Eadgyth' in Siege Mode")]),
 ("cuthred", "Cuthred", "recruit id cuthred", [
   ("painted", whole("art/portraits/Cuthred.png"), BD),
   ("painted", whole("art/bells/06.png"), "siege board and muster"),
   ("sprite", s32("art/people32/cuthred.png"), "prologue, siege close-ups")] + keep("cuth")),
 ("ealhstan", "Ealhstan (Old Ealhstan)", "recruit id hesk", [
   ("painted", whole("art/roster/portraits/62.png"), BD),
   ("pixel", face(1, 0), "siege board and muster"),
   ("face16", b16(3), "war board 16 px face"),
   ("sprite", s32("art/people32/old_ealhstan.png"), "prologue, siege close-ups"),
   ("sprite", s32("art/siege/cast/Ealhstan.png"), "old duel kit"),
   ("sprite", s32("art/roster/62.png"), "war board figure")] + keep("old")),
 ("hrefna", "Hrefna", "recruit id sella; keep sheet 'archer'", [
   ("pixel", face(0, 0), "siege board and muster"),
   ("face16", b16(5), "war board 16 px face"),
   ("sprite", s32("art/crowd/Bow-Scout.png", 8, 1), "siege close-ups (generic soldier)")]
   + roster("09", "war board dialogue; also 'Leofwine' in Siege Mode", "war board figure; also 'Leofwine'") + keep("archer")),
 ("beorn", "Beorn", "recruit id bram; keep sheet 'axe'", [
   ("painted", whole("art/bells/71.png"), "siege board and muster"),
   ("face16", b16(4), "war board 16 px face"),
   ("sprite", s32("art/crowd/Axe-Forester.png", 8, 1), "siege close-ups (generic soldier)")]
   + roster("08", "war board dialogue; also 'Sigeric' in Siege Mode", "war board figure; also 'Sigeric'") + keep("axe")),
 ("wenna", "Wenna", "keep sheet 'wenna'", [
   ("painted", whole("art/bells/42.png"), "siege board and muster"),
   ("face16", b16(10), "war board 16 px face"),
   ("sprite", s32("art/crowd/Man-Crofter.png", 8, 1), "siege close-ups (generic soldier)"),
   ("sprite", ("art/people16/wenna.png", (0, 0, 16, 16)), "16 px views")] + keep("wenna")),
 ("halvar", "Halvar", "keep sheet 'hal'", [
   ("painted", whole("art/bells/07.png"), "siege board and muster"),
   ("sprite", s32("art/crowd/Sword-Captain.png", 8, 1), "siege close-ups (generic soldier)")] + keep("hal")),
 ("hanna", "Hanna (keep cook)", "keep sheet 'hanna'; war board id 'hanna' is a different person, Eadburh", [
   ("sprite", ("art/people16/hanna.png", (0, 0, 16, 16)), "16 px views"),
   ("face16", b16(8), "war board id 'hanna' (Eadburh)")] + keep("hanna")),
 ("eadburh", "Eadburh", "war board recruit id hanna", roster("48", BD)),
 ("bram", "Bram (keep joiner)", "keep sheet 'bram'; war board id 'bram' is Beorn", [
   ("sprite", ("art/people16/bram.png", (0, 0, 16, 16)), "16 px views")] + keep("bram")),
 ("hild", "Hild", "keep sheet 'hild'", [("face16", b16(9), "war board 16 px face"),
   ("sprite", ("art/people16/hild.png", (0, 0, 16, 16)), "16 px views")] + keep("hild")),
 ("asta", "Asta", "keep", keep("asta")),
 ("rusk", "Rusk (Old Rusk, gardener)", "keep", keep("rusk") + [("painted", whole("art/roster/portraits/19.png"), "roster 19 is named 'Old Rusk' but is used for Old Hunlaf")]),
 ("pell", "Pell", "keep", keep("pell")),
 ("eadwig", "Eadwig the innkeeper", "prologue speaker", [("sprite", s32("art/people32/eadwig.png"), "prologue")]
   + roster("55", "prologue dialogue; also 'Heahmund' in Siege Mode")),
 ("hunlaf", "Old Hunlaf", "prologue speaker", [("sprite", s32("art/people32/old_hunlaf.png"), "prologue")]
   + roster("19", "prologue dialogue")),
 ("hildeburh", "Hildeburh", "prologue", [("sprite", s32("art/people32/hildeburh.png"), "prologue")]),
 ("brand", "Brand", "war board recruit id dell", [("face16", b16(6), "war board 16 px face")] + roster("10", BD + "; also 'Aelfwyn'")),
 ("eormen", "Eormen", "war board recruit id ruk", [("face16", b16(7), "war board 16 px face")]),
 ("sixfingers", "Sixfingers (Hama)", "foe captain", [
   ("pixel", face(2, 1), "siege board and muster"),
   ("sprite", s32("art/siege/cast/Hama-guard.png"), "old duel kit")]),
 ("swerting", "Black Swerting", "foe leader", [
   ("pixel", ("art/siege6/leaders/swerting/portrait.png", None), "siege board and muster"),
   ("painted", whole("art/bells/72.png"), "fallback if the round 6 pack is missing")]),
]
for k, n in (("hrothmund", "Hrothmund"), ("sorhwine", "Sorhwine"), ("dunnmaw", "Dunnmaw"), ("ulfkell", "Ulfkell"),
             ("aesc", "Æsc"), ("wyrdwyn", "Wyrdwyn"), ("cuthwulf", "Cuthwulf")):
    CHARACTERS.append((k, n, "Unsung (secret hero)", [
        ("pixel", whole(f"art/siege7/portraits/portrait_{k}.png"), "siege board and muster"),
        ("pixel", whole(f"art/keep7/people/{k}/portrait.png"), "keep (same picture)"),
        ("sprite", s32(f"art/keep7/people/{k}/sheet.png"), "keep, siege close-ups")]))
ROSTER_HEROES = ["05", "08", "09", "10", "11", "12", "14", "16", "17", "18", "21", "23", "25", "26", "27", "28", "30", "31", "32", "36", "38", "43", "49", "55", "65", "67"]

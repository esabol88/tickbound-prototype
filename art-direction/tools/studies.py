#!/usr/bin/env python3
"""Landmark, scale, style and decision boards. Usage (repository root): python3 art-direction/tools/studies.py WORKDIR
Anything recoloured or composited here is a review mock-up, labelled as one; no production file is touched."""
import colorsys, json, os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from boards import ART, OUT, F, BG, FG, DIM, HEAD, PICK, WARN, IDS, load, wrap

WORK = os.path.abspath(sys.argv[1])
M = {r["key"]: r for r in json.load(open(os.path.join(ART, "sprint2", "measurements", "sprites.json")))}
CAP = "art/upper/Actor/captain32.png"
CAP_H = M["captain (painted fortress)"]["visible_h"]

def shot(name):
    return Image.open(os.path.join(WORK, "shots", name)).convert("RGBA")

def spr(path, col=0, row=0, size=32):
    return load(path, (col * size, row * size, col * size + size, row * size + size))

def up(im, z):
    return im.resize((im.width * z, im.height * z), Image.NEAREST)

def paste(S, im, x, y):
    S.paste(im, (int(x), int(y)), im)

def canvas(w, h, title, sub=""):
    S = Image.new("RGB", (w, h), BG); d = ImageDraw.Draw(S)
    d.text((16, 10), title, font=F(26, True), fill=HEAD)
    y = wrap(d, 16, 46, sub, F(14), w - 32, DIM)
    return S, d, y + 8

def save(S, name, height=None):
    if height:
        S = S.crop((0, 0, S.width, height))
    S.save(os.path.join(OUT, name + ".jpg"), quality=88)

# ---------------------------------------------------------------- landmarks
def landmarks():
    keys = ["captain (painted fortress)", "captain (tile world)", "osric", "freawyn", "roster 16"]
    Z = 14
    S, d, y = canvas(len(keys) * (32 * Z + 40) + 20, 32 * Z + 190, "Hand-marked anatomical landmarks",
                     "Red: top of head (hair or hat). Yellow: chin. Green: soles. Marked by eye, accurate to about 1 px. Where a beard or helm hides the chin, no landmark was recorded.")
    for i, k in enumerate(keys):
        r = M[k]; x = 30 + i * (32 * Z + 40)
        d.rectangle([x, y, x + 32 * Z, y + 32 * Z], fill=(120, 120, 130))
        paste(S, up(spr(r["path"]), Z), x, y)
        L = r["landmarks"]
        for row, c in ((L["head_top"], (255, 60, 60)), (L["chin"] + 1, (255, 230, 0)), (r["baseline_row"] + 1, (60, 255, 90))):
            d.line([x, y + row * Z, x + 32 * Z, y + row * Z], fill=c, width=2)
        d.text((x, y + 32 * Z + 8), "%s  %s" % (k, r["asset_id"]), font=F(15, True), fill=FG)
        d.text((x, y + 32 * Z + 30), "head %d of %d px = %.2f, %.1f heads tall" % (L["head_px"], r["visible_h"], L["head_share_of_height"], L["heads_tall"]), font=F(14), fill=DIM)
    save(S, "landmarks")

def construction():
    groups = [("A. captain", ["captain (painted fortress)"]), ("B. people32", ["garmund", "osric", "freawyn", "cuthred"]),
              ("C. keep5", ["garm", "archer", "hanna", "bram"]), ("D. keep7", ["hrothmund", "ulfkell", "wyrdwyn", "dunnmaw"]),
              ("E. roster", ["roster 05", "roster 16", "roster 32", "roster 48"]), ("F. crowd / host", ["Man-Crofter", "Spear-Watch", "Woman-Weaver", "thralls"]),
              ("G. 16 px", ["captain16"])]
    Z = 7
    S, d, y = canvas(1300, 120 + len(groups) * 300, "Sprite construction families, same enlargement, shared baseline",
                     "Red line: the captain's soles (row 31 of a 32 px cell). Everyone else stands on row 30.")
    for name, keys in groups:
        d.text((16, y), name, font=F(18, True), fill=HEAD)
        base = y + 24 + 32 * Z
        for i, k in enumerate(keys):
            r = M[k]; x = 210 + i * (32 * Z + 30)
            paste(S, up(spr(r["path"], 0, 8 if r["group"] == "crowd" else 0, r["cell"]), Z), x, base - r["cell"] * Z)
            d.text((x, base + 6), "%s  %s  %dx%d" % (k.split(" (")[0], r["asset_id"], r["visible_w"], r["visible_h"]), font=F(13), fill=DIM)
        d.line([200, base, 1284, base], fill=(255, 70, 70))
        y = base + 36
    save(S, "construction-families", y)

# ---------------------------------------------------------------- scale
def scale_board(name, title, sub, items, z, cap_scale, unit):
    """items: (label, image at canvas pixels, asset id). cap_scale: how the game scales the captain there."""
    cap = up(spr(CAP), cap_scale)
    bb = cap.getbbox(); cap = cap.crop(bb)
    ch = cap.height
    S, d, y = canvas(1600, 4000, title, sub)
    x, rowh = 16, 0
    for label, im, aid in items:
        im = im.crop(im.getbbox())
        w = (cap.width + im.width) * z + 40
        cell_w = max(w, 190)
        h = max(ch, im.height) * z
        if x + cell_w > 1584:
            x, y, rowh = 16, y + rowh + 74, 0
        hrow = max(ch, im.height, 0) * z
        base = y + max(hrow, rowh)
        d.rectangle([x, y, x + cell_w - 8, base + 2], fill=(74, 74, 88))
        paste(S, up(cap, z), x + 8, base - ch * z)
        paste(S, up(im, z), x + 16 + cap.width * z, base - im.height * z)
        d.line([x, base, x + cell_w - 8, base], fill=(255, 70, 70))
        d.text((x, base + 6), label, font=F(14, True), fill=FG)
        d.text((x, base + 24), "%s  %dx%d %s" % (aid, im.width, im.height, unit), font=F(12), fill=DIM)
        d.text((x, base + 40), "%.2f x captain height" % (im.height / ch), font=F(12), fill=DIM)
        x += cell_w + 8
        rowh = max(rowh, hrow)
    save(S, name, y + rowh + 74)

def scales():
    env = "art/env32/Furnishings.png"
    cell = lambda c, r, w=1, h=1: load(env, (c * 32, r * 32, (c + w) * 32, (r + h) * 32))
    items = [(n, cell(*a), IDS[env] + " %d,%d" % a[:2]) for n, a in (
        ("barrels", (4, 3)), ("crate", (7, 3)), ("stool", (5, 2)), ("table", (14, 3)), ("writing desk", (8, 13)), ("red bed", (1, 13)),
        ("bunk", (12, 3)), ("closed chest", (12, 13)), ("wardrobe", (10, 13)), ("bookcase", (4, 13)), ("lit hearth", (14, 13)),
        ("sword rack", (6, 2)), ("sword", (8, 10)), ("shield", (7, 10)), ("throne", (2, 0, 1, 2)), ("pillar", (0, 0, 1, 2)), ("stair door", (13, 6, 2, 4)))]
    scale_board("scale-tileworld", "Scale: tile world (32 px grid)", "The captain and env32 furnishings exactly as the game draws them: both 1:1 on the 640x360 canvas. Captain visible height %d px. Objects stand on his baseline for comparison." % CAP_H, items, 5, 1, "px")
    ps = [("north door, shut (160)", "art/painted/Shared/doors/north_160_shut.png"), ("north door, open (192)", "art/painted/Shared/doors/north_192_open.png"),
          ("north door, shut (256)", "art/painted/Shared/doors/north_256_shut.png"), ("east door", "art/painted/Shared/doors/east_220_shut.png"),
          ("shield rack (weapons)", "art/painted/Scenes/town_barracks/decor/shield_rack_lion.png"), ("candle stands", "art/painted/Scenes/town_chapel/decor/candle_stands_lion.png"),
          ("reading lamp", "art/painted/Scenes/keep_library/decor/reading_lamp_lion.png"), ("sleeper, bunk", "art/painted/Shared/sleep/bunk.png"),
          ("sleeper, cot", "art/painted/Shared/sleep/cot.png"), ("sleeper, pallet", "art/painted/Shared/sleep/pallet.png"),
          ("lit brazier (strip)", "art/painted/Shared/fixtures/brazier_lit.png"), ("bed (quarters prototype)", "art/upper/Restoration/After.png")]
    items = []
    for n, p in ps:
        im = load(p)
        if n.endswith("(strip)"):
            im = im.crop((0, 0, min(im.width, im.height), im.height))
        items.append((n, im, IDS[p]))
    scale_board("scale-painted", "Scale: painted fortress (4 px grid)", "Object files at their native canvas size beside the captain at x4, as src/painted.lua draws him (visible height %d canvas px). Composite for review: objects are not shown in their room positions." % (CAP_H * 4), items, 1, 4, "canvas px")
    # in-situ: the game's own frames
    S, d, y = canvas(1600, 1500, "Scale in place: the game's own painted frames", "Unaltered captures, cropped. These show objects where the game puts them.")
    views = ["p_keep_quarters_3", "p_keep_hall_3", "p_town_joinery_3", "p_keep_warroom_3"]
    for i, v in enumerate(views):
        im = shot("painted/%s.png" % v).convert("RGB"); im.thumbnail((780, 460))
        S.paste(im, (16 + (i % 2) * 792, y + (i // 2) * 470))
        d.text((16 + (i % 2) * 792, y + (i // 2) * 470 + im.height + 4), v, font=F(13), fill=DIM)
    save(S, "scale-in-place", y + 950)

# ---------------------------------------------------------------- style comparisons
def grid(name, title, sub, items, cols=3, tw=520, th=300):
    S, d, y = canvas(16 + cols * (tw + 12), 4000, title, sub)
    for i, (label, src, note) in enumerate(items):
        x, yy = 16 + (i % cols) * (tw + 12), y + (i // cols) * (th + 76)
        im = shot(src).convert("RGB"); im.thumbnail((tw, th))
        S.paste(im, (x, yy))
        d.text((x, yy + th + 4), "%d. %s" % (i + 1, label), font=F(16, True), fill=HEAD)
        wrap(d, x, yy + th + 26, note, F(12), tw, DIM, 2)
    save(S, name, y + ((len(items) + cols - 1) // cols) * (th + 76))

def styles():
    grid("style-architecture", "Competing architecture styles", "Game captures. Numbers are used in the decision log.", [
        ("Painted fortress", "painted/p_keep_hall_3.png", "art/painted. Exact 4 px grid: same pixel size as the captain at x4."),
        ("Tile keep (keep8)", "keep_survey/before.png", "art/keep8, env32. 32 px tiles 1:1 with the captain."),
        ("Quarters prototype", "quarters/q_restored.png", "art/upper. Full-resolution painting with pixel look; no consistent pixel grid."),
        ("Siege walls (outworks)", "siege_closeup/board.png", "art/outworks. Painted at 1536x1024, scaled 0.689x."),
        ("War board wall", "screens_tour/05_war_board.png", "art/siege. Third stone treatment."),
        ("Prologue gate", "screens_tour/18_the_outer_wall.png", "art/env32, tiles32. Plain tile construction.")])
    grid("style-environment", "Competing exterior and background styles", "Direction 6 allows detailed distant backgrounds; immediate ground must match the characters.", [
        ("Prologue snow", "screens_tour/09_prologue_chapter_2.png", "Pixel tiles: coherent with sprites."),
        ("Lookout vista", "screens_tour/20_lookout.png", "Drawn in code (src/render/vista.lua): flat, low detail."),
        ("War board vista", "screens_tour/05_war_board.png", "Painted dusk mountains."),
        ("Siege close-up", "siege_closeup/closeup-2.png", "Painted vista, but the wall walk the figures stand on is finer than the figures."),
        ("Beacon (painted fortress)", "painted/p_zone1_beacon_3.png", "Distant painted valley behind 4 px-grid walls."),
        ("Intro film", "front/04_intro_film_later.png", "Painted film; not pixel art.")])
    grid("style-interface", "Competing interface styles", "Five visual languages are live.", [
        ("Title menu", "front/05_title.png", "Flat dark panel, thin gold rule, serif."),
        ("Siege muster", "front/11_siege_mode.png", "Ornamented navy frames with cyan and gold (art/siege4)."),
        ("Keep HUD (keep8ui)", "keep_survey/before.png", "Pixel navy frames with gold corners."),
        ("Keep pop-up", "keep_survey/accounts.png", "Plain flat box and buttons."),
        ("War board", "screens_tour/05_war_board.png", "Flat side panel, gold primary button."),
        ("Painted fortress talk", "painted/q_talk.png", "Portrait in a gradient dialogue panel."),
        ("Painted fortress card", "painted/q_card.png", "Before-and-after restoration card."),
        ("Captain card", "screens_tour/22_captain_aldo.png", "War-table pop-up."),
        ("Prologue message", "screens_tour/06_prologue.png", "Small outlined box at the foot.")])

# ---------------------------------------------------------------- decisions
def options(name, title, question, opts, rec, tile=(420, 420)):
    """opts: (label, [images], note). rec: 1-based recommended option, or 0."""
    tw, th = tile
    S, d, y = canvas(1600, 4000, title, question)
    for i, (label, ims, note) in enumerate(opts, 1):
        pick = i == rec
        d.text((16, y), "OPTION %d: %s%s" % (i, label, "   (recommended)" if pick else ""), font=F(19, True), fill=PICK if pick else FG)
        y = wrap(d, 16, y + 28, note, F(14), 1560, DIM) + 4
        x, rowh = 16, 0
        for im in ims:
            k = min(tw / im.width, th / im.height)
            im = up(im, max(1, int(k))) if im.width <= 64 else im.resize((max(1, round(im.width * min(1, k))), max(1, round(im.height * min(1, k)))), Image.LANCZOS)
            if x + im.width > 1584:
                x, y, rowh = 16, y + rowh + 8, 0
            d.rectangle([x, y, x + im.width, y + im.height], fill=(78, 78, 90))
            paste(S, im.convert("RGBA"), x, y)
            x += im.width + 10; rowh = max(rowh, im.height)
        y += rowh + 22
    save(S, os.path.join("decisions", name), y)

def shift(im, rule):
    out = im.copy(); px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            n = rule(h * 360, s, v)
            if n:
                c = colorsys.hsv_to_rgb(n[0] / 360, n[1], n[2])
                px[x, y] = tuple(int(q * 255) for q in c) + (a,)
    return out

def decisions():
    os.makedirs(os.path.join(OUT, "decisions"), exist_ok=True)
    w = lambda p: load(p)
    face = lambda c, r: load("art/bells/faces.png", (c * 512, r * 512, c * 512 + 512, r * 512 + 512))
    k5 = lambda k: w("art/keep5/people/%s/portrait.png" % k)
    k5s = lambda k: spr("art/keep5/people/%s/sheet.png" % k)
    painted = [w("art/siege/heroes/Garmund.png"), w("art/siege/heroes/Osric.png"), w("art/portraits/Cuthred.png"), w("art/portraits/Freawyn.png")]
    options("D01-portrait-style", "D1. Which portrait rendering is canonical?", "Direction 1 says painted PS1-era portraits. Two renderings could be meant.", [
        ("soft painted", painted, "Grain and soft shading. Pixel portraits become derivatives that must copy these faces. Missing for Hrefna, Beorn, Wenna, Halvar, the keep folk and the Unsung: about 20 new paintings."),
        ("hard-edged pixel-cluster painting", [k5("garm"), k5("osric"), k5("cuth"), k5("archer")], "Exists for every keep resident and Unsung, and is what the painted fortress and siege show. Freawyn has none.")], 1, (300, 300))
    options("D02-garmund", "D2. Garmund: what colour is the beard?", "The only trait conflict between his otherwise matching pictures.", [
        ("dark", [w("art/siege/heroes/Garmund.png"), face(2, 0)], "The painting and the siege board agree."),
        ("grey", [k5("garm"), k5s("garm")], "Keep portrait and keep sprite. Reads as older.")], 1, (320, 320))
    options("D03-osric", "D3. Osric: how old is he?", "", [
        ("older, stubbled", [w("art/siege/heroes/Osric.png"), spr("art/people32/osric.png")], "Follows the painting, per direction 1. 'Farmer with a pike'."),
        ("young, freckled", [face(0, 1), k5("osric"), k5s("osric")], "What most screens show today. Sits close to Pell.")], 1, (320, 320))
    options("D04-wenna", "D4. Who is Wenna?", "Two different people carry the name. Story text calls Wenna 'she'.", [
        ("the herbwoman", [k5("wenna"), k5s("wenna")], "Matches the story text and the keep. The siege board and muster need a new picture later."),
        ("the surgeon", [w("art/bells/42.png")], "Would contradict the story text."),
        ("both, as two people", [k5("wenna"), w("art/bells/42.png")], "Keep both; the surgeon needs a new name.")], 1, (300, 300))
    options("D05-halvar", "D5. Who is Halvar?", "", [
        ("hooded gatekeeper with horn", [k5("hal"), k5s("hal")], "Matches his keep role ('the gatekeeper') and has a sprite."),
        ("armoured, moustached captain", [w("art/bells/07.png")], "Matches the siege ability (strikes leaders). Has no sprite of his own.")], 1, (300, 300))
    options("D06-hrefna-beorn", "D6. Hrefna and Beorn: retire the borrowed roster faces?", "The war board shows two other people under their names.", [
        ("keep-art identities", [k5("archer"), k5s("archer"), k5("axe"), k5s("axe"), w("art/bells/71.png")], "Auburn-braid archer and hooded axeman. They match the story ('she', 'his axe'). Open sub-question: does Beorn wear the eyepatch of bells/71?"),
        ("war-board faces", [w("art/roster/portraits/09.png"), w("art/roster/portraits/08.png")], "Contradicts 'she' for Hrefna; both faces are already other Siege Mode heroes.")], 1, (240, 240))
    options("D07-brand", "D7. Brand: the picture does not match the story", "Data text: 'His name is Brand... his daughter'.", [
        ("new portrait of a man", [spr("art/board16/portraits.png", 6, 0, 16)], "Story stands; the 16 px face is the only hint of his look. No painting is proposed."),
        ("change the story to fit the picture", [w("art/roster/portraits/10.png")], "A writing change, and this face is also 'Aelfwyn'.")], 1, (260, 260))
    crowd = lambda n: spr("art/crowd/%s.png" % n, 0, 8)
    keepers, clans = ["Spear-Watch", "Shield-Guard", "Bow-Warden"], ["Clan-Sword-Guard", "Clan-Shield-Bear", "Clan-Spear-Rider"]
    crimson = lambda h, s, v: (352, max(s, .65), v) if 190 <= h <= 250 and s > .3 else None
    green = lambda h, s, v: (135, max(.45, s * .8), v * .6) if (h < 14 or h > 335) and s > .45 else None
    strip = lambda ims: [up(i, 6) for i in ims]
    options("D08-factions", "D8. Faction colours: the direction and the art disagree", "The direction names crimson defenders and near-black green attackers. The code and art give the keep BLUE and the clans RED AND FUR (src/render/board.lua). Under 0.2% of attacker pixels measured are green.", [
        ("as the art is now", strip([crowd(n) for n in keepers + clans]), "Blue keep soldiers (left three), red-and-fur clans (right three)."),
        ("as the direction states (MOCK-UP)", strip([shift(crowd(n), crimson) for n in keepers] + [shift(crowd(n), green) for n in clans]), "Automatic hue swap for review only; real art would be redrawn. Affects crowd, company sheets, siege units and banners."),
        ("crimson defenders, attackers dark but not green (MOCK-UP)", strip([shift(crowd(n), crimson) for n in keepers] + [shift(crowd(n), lambda h, s, v: (25, s * .5, v * .65) if (h < 14 or h > 335) and s > .45 else None) for n in clans]), "Removes the red clash with less repainting.")], 2, (192, 192))
    options("D09-construction", "D9. Which construction do all people share?", "See also boards/construction-families.jpg.", [
        ("captain / people32 / keep5", [up(spr(M[k]["path"]), 6) for k in ("captain (painted fortress)", "garmund", "archer", "hanna")], "29 px tall, 2.2 heads, near-black outline, three-quarter shading. Direction 3 names the captain."),
        ("roster chibi", [up(spr(M[k]["path"]), 6) for k in ("roster 05", "roster 16", "roster 48")], "Flat, few colours, front-facing."),
        ("slim crowd figures", [up(crowd(n), 6) for n in ("Man-Crofter", "Spear-Watch", "Woman-Weaver")], "Small head, long body. Most soldiers and villagers today: the largest amount of rework under option 1.")], 1, (192, 192))
    options("D10-baseline", "D10. Where do feet sit in the 32 px cell?", "The captain stands on row 31; every other measured character stands on row 30.", [
        ("row 30 (move the captain up 1 px later)", [up(spr(CAP), 8), up(spr("art/people32/garmund.png"), 8)], "One character changes instead of dozens of sheets."),
        ("row 31 (the captain is the reference)", [up(spr(CAP), 8)], "Every other sheet moves down 1 px; the draw anchors need checking.")], 1, (256, 256))
    s = lambda n: shot(n)
    options("D11-environment", "D11. Which environment is the reference for immediate surroundings?", "", [
        ("painted fortress (4 px grid)", [s("painted/p_keep_hall_3.png")], "Measured to match the captain's pixel size exactly."),
        ("32 px tiles (keep8 / env32)", [s("keep_survey/before.png")], "Also matches pixel size; flatter and tighter view."),
        ("full-resolution painting (quarters, outworks)", [s("quarters/q_restored.png")], "Pixel size does not match the characters; would be allowed only for distance.")], 1, (640, 360))
    options("D12-interface", "D12. Which interface language is canonical?", "", [
        ("ornamented navy and gold (keep8ui, siege)", [s("front/11_siege_mode.png"), s("keep_survey/before.png")], "The largest existing component set."),
        ("flat panel with thin gold rule", [s("front/05_title.png"), s("screens_tour/05_war_board.png")], "Simpler and sharper at small sizes."),
        ("painted-fortress gradient and serif", [s("painted/q_talk.png"), s("painted/q_card.png")], "Suits portraits; few components.")], 1, (640, 360))
    options("D13-scaling", "D13. What happens to art made at 1536x1024 and 1920x1080?", "It reaches the 1280x720 window at 0.689x or 0.667x.", [
        ("backgrounds: smooth filtering; sprites, icons, frames: re-export at whole-number scale", [s("front/11_siege_mode.png")], "Treats large paintings as paintings and protects pixel art."),
        ("re-author everything on a pixel grid", [s("siege_closeup/board.png")], "Most coherent, most work."),
        ("leave as is", [s("siege_closeup/closeup-2.png")], "Uneven dropped rows remain.")], 1, (640, 360))

    from characters import CHARACTERS
    src = next(r for c, r_ in [(c, c[3]) for c in CHARACTERS if c[0] == "captain"] for r in r_ if "captain_sheet_src" in r[1][0])
    options("D14-captain-master", "D14. Which file is the master captain?", "Direction 3 names the original red-caped captain. The game files are cut from his first source sheet.", [
        ("game sprite, plain cape", [up(spr(CAP), 8)], "art/upper/Actor/captain32.png. The same pixels as art/hero/captain32.png in the three shared directions; adds a fourth row. Measurements in this package use it."),
        ("source sheet, gold tower on the cape", [load(*src[1])], "tools/atlas_src/captain_sheet_src.png. Not loaded by the game; large, green-screen source.")], 1, (384, 384))
    options("D15-exclusive-faces", "D15. May a story character share a face with a Siege Mode hero?", "Five faces or figures are used twice. Freawyn also has two different paintings.", [
        ("no: story characters own their face", [w("art/portraits/Freawyn.png"), w("art/roster/portraits/55.png")], "Freawyn keeps the braided painting; reused roster faces get a replacement or the Siege Mode hero does, later."),
        ("yes: allow sharing across modes", [w("art/roster/portraits/32.png"), w("art/roster/portraits/10.png")], "No new art, but one face carries two names.")], 1, (320, 320))

def main():
    landmarks(); construction(); scales(); styles(); decisions()
    print("done")

if __name__ == "__main__":
    main()

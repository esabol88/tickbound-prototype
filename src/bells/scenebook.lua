-- Drawing the siege's set pieces (src/bells/scenes.lua picks them), in the board's own space (1184 x 806; the
-- field is 1184 x 677 under the header) with the board's fonts and colours (D, from
-- src/bells/board.lua). The company close-up uses the 32 px figures: our heroes as they walk the prologue
-- (art/people32) or from Erik's crowd (art/crowd), the host from the crowd's clansmen. The champions' clash uses
-- the board's painted portraits, turned to face each other, with the old duel's pictures (art/siege/duels).
local W = require("src.bells.rules")
local A = require("src.bells.siege_art") -- the second art pack (art/siege2: INTEGRATION.md 5 and 6)
local WA = require("art.siege3.watch") -- the third: the seven watches behind the scenes, the ribbons, numbers, stamps
local book = W.book
local L = love.graphics

local SB = {}

local imgs = {}
local function image(path, smooth)
  if imgs[path] == nil then
    local ok, im = pcall(L.newImage, path)
    if ok then im:setFilter(smooth and "linear" or "nearest", smooth and "linear" or "nearest"); imgs[path] = im
    else imgs[path] = false end
  end
  return imgs[path] or nil
end
local quads = {}
local function quad(path, col, row, im)
  local key = path .. col .. "/" .. row
  if not quads[key] then quads[key] = L.newQuad(col * 32, row * 32, 32, 32, im:getDimensions()) end
  return quads[key]
end

-- Who stands for whom. Our heroes: their prologue figure if they have one, else a soldier of the keep. Their men
-- and the host's ranks: crowd figures by kind.
local PEOPLE = { g = "garmund", o = "osric", e = "old_ealhstan", c = "cuthred" }
local HERO_CROWD = { f = "Bow-Scout", m = "Axe-Forester", d = "Man-Crofter", k = "Sword-Captain" }
local MEN = {
  g = { "Spear-Watch", "Shield-Sentry", "Spear-Veteran" }, o = { "Man-Porter", "Spear-Watch", "Man-Crofter" },
  e = { "Sword-Recruit", "Shield-Guard", "Sword-Captain" }, c = { "Man-Beggar", "Shield-Sentry", "Man-Porter" },
  f = { "Bow-Warden", "Bow-Scout", "Bow-Warden" }, m = { "Axe-Sergeant", "Axe-Forester", "Axe-Sergeant" },
  d = { "Shield-Guard", "Woman-Weaver", "Shield-Sentry" }, k = { "Shield-Sentry", "Sword-Recruit", "Shield-Guard" },
}
local FOES = {
  s = { "Clan-Spear-Rider", "Clan-Spear-Elder", "Clan-Shield-Wolf", "Clan-Spear-Rider" },
  a = { "Clan-Sword-Guard", "Clan-Shield-Bear", "Clan-Sword-Chief", "Clan-Sword-Guard" },
  b = { "Clan-Bow-Stalker", "Clan-Bow-Raider", "Clan-Sling-Runner", "Clan-Sling-Veteran" },
  t = { "Clan-Shield-Bear", "Clan-Shield-Wolf", "Clan-Shield-Bear", "Clan-Shield-Wolf" },
  r = { "Clan-Sword-Chief", "Clan-Spear-Rider", "Clan-Sword-Guard", "Clan-Spear-Elder" },
  H = { "Clan-Sword-Chief", "Clan-Shield-Wolf", "Clan-Spear-Rider", "Clan-Shield-Bear" },
  B = { "Clan-Sword-Chief", "Clan-Sword-Guard", "Clan-Shield-Bear", "Clan-Spear-Elder" },
}

-- One figure, feet at (x, y), z screen pixels to an art pixel. right: facing right (ours) or left (the host).
-- pose: "stand", or "run" with frame i; tilt: a lean about the feet (radians); rot: lying fallen.
local C48 = require("src.chars48")
local function name48(who)
  local n = who.c48 or (who.crowd and not who.named and who.crowd)
  return n and C48.has(n) and n or nil
end
local function shadow(x, y, z, alpha)
  L.setColor(0.04, 0.03, 0.1, 0.5 * (alpha or 1))
  L.ellipse("fill", x, y, 11 * z, 2.5 * z)
end
local function figure(who, x, y, z, right, pose, i, rot, dim, alpha, tilt)
  if who.c48 then -- one of the ten: standing, side on
    shadow(x, y, z, alpha)
    local v = dim or 1
    L.setColor(v, v, v, alpha or 1)
    C48.walk(who.c48, right and "right" or "left", nil, x, y, C48.scale(z))
    return
  end
  local path, col, row
  local run = pose == "run"
  if who.people or who.sheet then
    path = who.sheet or ("art/people32/" .. who.people .. ".png")
    col, row = run and ((i or 0) % 2 == 0 and 1 or 2) or 0, 1 -- the roster layout: row 1 faces right; strides 1, 2
  else
    path = "art/crowd/" .. who.crowd .. ".png"
    if run then col, row = (i or 0) % 4, right and 5 or 7 else col, row = right and 1 or 3, 8 end -- run, or standing
  end
  local im = image(path)
  if not im then return end
  local flip = (who.people or who.sheet) and not right
  local v = dim or 1
  L.setColor(0.04, 0.03, 0.1, 0.5 * (alpha or 1))
  L.ellipse("fill", x, y, 11 * z, 2.5 * z)
  L.setColor(v, v, v, alpha or 1)
  L.draw(im, quad(path, col, row, im), x, y - (rot and 6 * z or 0), rot or tilt or 0, flip and -z or z, z, 16, rot and 16 or 32)
end

-- The rank and file as the pack's company sheets (art/siege2/company: {side}_{weapon}_{action}, facing right, feet at
-- the bottom centre): the weapon read from the crowd figure that stood for them. The named heroes keep their own.
local WEAPONS = { Spear = "spear", Sword = "sword", Shield = "shield", Bow = "bow", Axe = "axe", Sling = "bow" }
local function company(crowd)
  local clan, weapon = crowd:match("^(Clan)%-(%a+)")
  if clan then return "clan_" .. (WEAPONS[weapon] or "spear"):gsub("axe", "sword") end
  return "militia_" .. (WEAPONS[crowd:match("^(%a+)")] or "spear")
end
local function troop(name, action, age, x, y, z, right, alpha, hold)
  L.setColor(0.04, 0.03, 0.1, 0.5 * (alpha or 1))
  L.ellipse("fill", x, y, 11 * z, 2.5 * z)
  L.setColor(1, 1, 1, alpha or 1)
  if not A.draw(name .. "_" .. action, age, x, y, right and z or -z, z, 0, hold) then
    A.draw(name .. "_attack", 0, x, y, right and z or -z, z) -- (between actions: attack cell 0, the ready stance)
  end
end

local function heroFigure(t)
  if book[t] and book[t].sheet then return { sheet = book[t].sheet, named = true } end -- (a recruit's own figure)
  if C48.has(C48.book[t]) then return { c48 = C48.book[t], named = true } end
  return PEOPLE[t] and { people = PEOPLE[t], named = true } or { crowd = HERO_CROWD[t] or "Spear-Watch", named = true }
end

-- The picture filling (x, y, w, h) and cropped to it (no spill past the board onto the panel).
local function cover(im, x, y, w, h, a)
  local iw, ih = im:getDimensions()
  local s = math.max(w / iw, h / ih)
  local sw, sh = w / s, h / s
  local q = L.newQuad((iw - sw) / 2, (ih - sh) * 0.6, sw, sh, iw, ih)
  L.setColor(1, 1, 1, a or 1)
  L.draw(im, q, x, y, 0, s, s)
end

local function ease(t) t = math.max(0, math.min(1, t)); return 1 - (1 - t) * (1 - t) end

-- The board's portrait for t, d pixels square, at (x, y); flip: mirrored. (src/bells/board.lua face, turnable)
local NUMS = { "06", "42", "07", "35", "13", "70", "39", "71", "72" }
local F6 = require("src.bells.faces6")
local function portrait(t, x, y, d, flip, alpha)
  local n = book[t][2]
  if F6.draw(t, x, y, d, flip, alpha) then return end
  L.setColor(1, 1, 1, alpha or 1)
  if n <= 5 then
    local im = image("art/bells/faces.png", true)
    local q = L.newQuad(n % 3 * 512 + 3, math.floor(n / 3) * 512 + 3, 506, 506, im:getDimensions())
    local s = d / 506
    if flip then L.draw(im, q, x + d, y, 0, -s, s) else L.draw(im, q, x, y, 0, s, s) end
  else
    local im = image("art/bells/" .. NUMS[n - 5] .. ".png", true)
    local sx, sy = d / im:getWidth(), d / im:getHeight()
    if flip then L.draw(im, x + d, y, 0, -sx, sy) else L.draw(im, x, y, 0, sx, sy) end
  end
end
-- Which way each portrait looks as painted (to the viewer's right): turned so the two face each other. Checked one by
-- one at size (2026-12-17; Sixfingers, Beorn, the surgeon and the bows were first read wrong): only Black Swerting
-- and the berserkers look left.
SB.LOOKS_RIGHT = { f = true, e = true, g = true, o = true, c = true, k = true, s = true, a = true, t = true,
                   H = true, m = true, d = true, b = true }
-- Mirror the portrait? The left one must look right (toward the other), the right one left.
function SB.flip(t, onLeft)
  local right = SB.LOOKS_RIGHT[t] or false
  if onLeft then return not right end
  return right
end

local X0, Y0, BW, BH = 0, 65, 1184, 741 -- the field, full width and to the foot (src/bells/board.lua CW, CH)
local OX = (BW - 1024) / 2 -- the close-up was laid out for 1024: centred

-- The headline over a set piece: one line on a dark band (no wall name, no tags: Erik, 2026-12-17).
local function header(D, head, a)
  D.box(X0, Y0, BW, 110, "05040d", 0.72 * a)
  D.text(head, X0, Y0 + 34, 32, "f7ead4", BW, "center")
end

-- The headline in the pack's ribbon (art/siege3: steel for a company, red and gold for a champion), in Cinzel.
local function ribbon(D, head, champ, t, dur)
  local key = champ and "watch_champion" or "watch_company"
  local rem = dur - t
  L.setColor(1, 1, 1, math.max(0, math.min(1, math.min(t, rem) * 10)))
  if t < 8 / 24 then WA.draw(key .. "_open", t, 592, Y0 + 46, 0.86)
  elseif rem < 8 / 24 then WA.draw(key .. "_close", 8 / 24 - rem, 592, Y0 + 46, 0.86, 0.86, 0, true)
  else WA.draw(key .. "_lintel", 0, 592, Y0 + 46, 0.86) end
  local a = math.max(0, math.min(1, (math.min(t, rem) - 0.14) * 8))
  if a > 0 then
    D.text("", 0, 0, 27) -- (sets the face)
    D.col(champ and "ffe3a0" or "f7ead4", a)
    L.printf(head, 592 - 306, Y0 + 46 - 18, 612, "center")
  end
end

-- The scene behind a set piece: the walk at this round's hour, nightfall to dawn (art/siege3: sky, far, mid, stage).
WA.braziers = false -- (Erik: no braziers on the walk; painted out of the stage art too)
local function watch(sc, a)
  L.setColor(0.02, 0.02, 0.05, 1); L.rectangle("fill", X0, Y0, BW, BH)
  WA.world(sc.round or 1, love.timer.getTime(), X0, Y0, BW, BH, a)
end
local FEET = 52 -- (the troops' feet onto the watch's walk: its back at y 740 of 1024)
local function closeUp(sc, D)
  local t = sc.t
  local a = math.min(1, t / 0.25, (sc.dur - t) / 0.25)
  watch(sc, a)
  local h, v = sc.hero, sc.foe
  -- Run in (0-0.6), strike (ours at 0.6, theirs a beat later), then the aftermath: they settle, the side that
  -- was hit is knocked back a step and flashes, the dead topple.
  local RUN, HIT = 0.6, 1.0
  local come = ease(t / RUN)
  local clashed = t >= 0.9
  local fallen = t >= 0.95
  -- how many fall on each side: all if broken, else as much as the blow took
  local function falls(u, n)
    if u.after <= 0 then return n end
    return math.min(n - 1, math.floor((u.before - u.after) / u.max * n + 0.5))
  end
  local hf, vf = falls(h, 4), falls(v, 4)
  local Z = 5
  local LEFT = { { 400 + OX, 620 + FEET }, { 300 + OX, 585 + FEET }, { 225 + OX, 640 + FEET }, { 150 + OX, 575 + FEET } }
  local RIGHT = { { 624 + OX, 620 + FEET }, { 724 + OX, 585 + FEET }, { 800 + OX, 640 + FEET }, { 874 + OX, 575 + FEET } }
  local draws, slashes = {}, {}
  -- one side's men: run, strike, settle
  local function side(list, whoOf, right, start, hurt, downOf)
    local dir = right and 1 or -1
    for i, p in ipairs(list) do
      local who = whoOf(i)
      local down = fallen and downOf(i)
      draws[#draws + 1] = { y = p[2], f = function()
        local x, y = p[1] - dir * (1 - come) * 300, p[2]
        local pose, frame, tilt = "stand", nil, nil
        if t < RUN then pose, frame = "run", math.floor(t * 14) + i
        elseif not down then
          local k = (t - start - i * 0.04) / 0.3
          if k > 0 and k < 1 then
            local swing = math.sin(k * math.pi)
            x, tilt = x + dir * swing * 28, dir * swing * 0.22
            if who.named then slashes[#slashes + 1] = { x = x + dir * 10 * Z, y = y - 16 * Z, dir = dir, age = t - start - i * 0.04 } end
          end
          if hurt and t >= HIT then x = x - dir * ease((t - HIT) / 0.25) * 16 end
        end
        local ten = name48(who)
        if ten then
          -- the 04G sheets: no run art (the walk, faster); the swing starts with the strike, contact a beat later
          local side, z3 = right and "right" or "left", C48.scale(Z)
          local k = t - start - i * 0.04
          shadow(x, y, Z, a)
          L.setColor(1, 1, 1, a)
          if t < RUN then C48.walk(ten, side, t * 2 + i * 0.13, x, y, z3)
          elseif down then C48.play(ten, "collapse", t - 0.95 - i * 0.03, side, x, y, z3)
          elseif hurt and t >= HIT and C48.play(ten, "hit", t - HIT, side, x, y, z3) then
          elseif k >= 0 and C48.play(ten, "attack", k * 2, side, x, y, z3) then
          else C48.walk(ten, side, nil, x, y, z3) end
          return
        end
        if who.crowd and not who.named then -- run, strike, take a blow, fall: the company's own frames
          local name = company(who.crowd)
          if t < RUN then
            troop(name, "run", t + i * 0.07, x, y, Z, right, a)
            L.setColor(1, 1, 1, 0.8 * a); A.draw("charge_kick", t - i * 0.11, x - dir * 4 * Z, y, right and Z * 0.6 or -Z * 0.6, Z * 0.6)
          elseif down then troop(name, "death", t - 0.95 - i * 0.03, x, y, Z, right, a, true)
          elseif hurt and t >= HIT and t < HIT + 0.2 then troop(name, "hit", t - HIT, x, y, Z, right, a)
          else
            local k = t - start - i * 0.04
            troop(name, "attack", (k >= 0 and k < 0.3) and k or -1, x, y, Z, right, a)
          end
        else
          figure(who, x, y, Z, right, pose, frame, down and dir * -math.pi / 2 or nil, down and 0.5 or nil, a, tilt)
        end
        if hurt and t >= 0.82 and t < 0.95 and not down and (who.named or not who.crowd) then
          L.setBlendMode("add"); figure(who, x, y, Z, right, "stand", nil, nil, nil, 0.5 * a, tilt); L.setBlendMode("alpha")
        end
      end }
    end
  end
  local men = MEN[h.t] or MEN.g
  local foes = FOES[v.t] or FOES.s
  side(LEFT, function(i) return i == 1 and heroFigure(h.t) or { crowd = men[(i - 2) % #men + 1] } end, true, RUN,
    h.after < h.before, function(i) return h.after <= 0 or (i > 1 and i - 1 <= hf) end)
  side(RIGHT, function(i) return { crowd = foes[(i - 1) % #foes + 1] } end, false, RUN + 0.12,
    v.after < v.before, function(i) return i <= vf end)
  table.sort(draws, function(p, q) return p.y < q.y end)
  for _, d in ipairs(draws) do d.f() end
  -- the blows: a slash sweeping in front of each striker, and sparks where the two lines meet
  for _, sl in ipairs(slashes) do -- the heroes' blows (their walking figures have no strike of their own)
    L.setColor(1, 1, 1, a); A.draw("slash_2", sl.age, sl.x, sl.y, sl.dir * 0.9, 0.9)
  end
  -- where the two lines meet: the blow's impact, then the other side's a beat later
  local cx, cy = (LEFT[1][1] + RIGHT[1][1]) / 2, 520 + FEET
  L.setColor(1, 1, 1, a)
  A.draw("impact_1", t - 0.76, cx, cy, 1.1)
  A.draw("impact_2", t - 0.9, cx + 18, cy - 24, 0.9)
  ribbon(D, sc.head, false, t, sc.dur)
  -- what the blow cost each side: the number, then the stamp (broken, fallen, holds), no words
  if clashed then
    if h.after < h.before then WA.result(h, false, 303, t - 0.9, a) end
    if v.after < v.before then WA.result(v, true, 881, t - 0.9, a) end
  end
end

local function champion(sc, D)
  local t = sc.t
  local a = math.min(1, t / 0.25, (sc.dur - t) / 0.25)
  watch(sc, a * 0.85)
  local h, v = sc.hero, sc.foe
  local come = ease(t / 0.45)
  local d = 300
  local lx, rx, py = 60 - (1 - come) * 300, BW - 60 - d + (1 - come) * 300, Y0 + 175
  -- the hero on the left looking right, the champion on the right looking left
  local function card(t2, x, flip, u, colour)
    D.box(x - 6, py - 6, d + 12, d + 12, "150c1a", a)
    local dead = u.after <= 0 and t > 1.3
    portrait(t2, x, py, d, flip, dead and 0.45 * a or a)
    local S7 = D.S7; local id = S7 and book[t2] and book[t2].unsung
    if id then -- an Unsung: the legend border round the portrait (art/siege7 legend_token, scaled to it)
      local k = d / 96
      L.push(); L.translate(x - 16 * k, py - 16 * k); L.scale(k, k); L.setColor(1, 1, 1, a)
      local f = S7.spec("legend_token")
      S7.draw("legend_token", 0, 0, 0)
      S7.draw("legend_gem", love.timer.getTime(), f.gemAt[1], f.gemAt[2], (f.gemSize or 24) / 24)
      S7.draw("legend_sigil", book[t2].sigil, f.sigilAt[1], f.sigilAt[2], (f.sigilSize or 32) / 32)
      L.pop()
    end
    if t >= 0.78 and t < 0.95 and u.after < u.before then D.box(x, py, d, d, "e45137", 0.45 * a) end
    D.box(x, py, d, d, colour, a, true)
    local nm, k = book[t2][1], 26 -- (shrunk to one line: Father Cynewald, Brother Eormund)
    while k > 16 and D.face_of and D.face_of(k):getWidth(nm) > d do k = k - 1 end
    D.text(nm, x, py + d + 16 + (26 - k) / 2, k, colour, d, "center")
    if t >= 0.8 and u.after < u.before then WA.number(u.after - u.before, colour == "ff9683", true, x + d / 2, py + d + 84, t - 0.8, a) end
  end
  L.setColor(1, 1, 1, a); A.draw("clash_speed", t - 0.7, BW / 2, py + d / 2, 1.3)
  card(h.t, lx, SB.flip(h.t, true), h, "82e4c5")
  card(v.t, rx, SB.flip(v.t, false), v, "ff9683")
  -- the blow: the old duel's picture, opening as they meet, a flash, closing before the line
  local pop = math.min(1, (t - 0.55) / 0.2, (sc.dur - 0.35 - t) / 0.2)
  if pop > 0 then
    local im = image("art/siege/duels/" .. sc.picture .. ".png", true)
    local w, hh = 300, 200
    local cx, cy = BW / 2, py + d / 2
    L.push(); L.translate(cx, cy); L.scale(pop, pop); L.translate(-cx, -cy)
    D.box(cx - w / 2 - 6, cy - hh / 2 - 6, w + 12, hh + 12, "170f1d", a)
    if im then cover(im, cx - w / 2, cy - hh / 2, w, hh, a) end
    D.box(cx - w / 2, cy - hh / 2, w, hh, "f0c479", a, true)
    L.pop()
    -- the blades meeting: a ring and the clash over the painting's point of contact
    local my = sc.picture == "01-strike-strike" and py + d / 2 - 52 or py + d / 2
    L.setColor(1, 1, 1, a)
    A.draw("clash_ring", t - 0.7, cx, my, 1)
    A.draw("champion_clash", t - 0.72, cx, my, 1)
  end
  ribbon(D, sc.title, true, t, sc.dur)
end

-- Dawn, after a siege is won: the one view with a horizon. The sun comes up over the pass (art/siege2 victory_sky
-- and victory_rays), the walkway in the foreground (the close-up's own), and the heroes still standing on it.
function SB.dawn(D, age, s, alpha)
  L.setColor(0.02, 0.02, 0.05, alpha); L.rectangle("fill", X0, Y0, BW, BH)
  WA.world(7, love.timer.getTime(), X0, Y0, BW, BH, alpha) -- the seventh watch: the sun at the pass
  local k = BW / 1536
  L.setBlendMode("add"); L.setColor(1, 0.9, 0.7, alpha * 0.8)
  A.draw("victory_rays", age - 0.3, X0 + 768 * k, Y0 + 500 * (BH / 1024), k, BH / 1024, 0, true)
  L.setBlendMode("alpha")
  -- the heroes still standing, along the parapet, looking out at it
  local alive = {}
  for _, u in ipairs(s.heroes) do if u.h > 0 then alive[#alive + 1] = u end end
  local n = #alive
  for i, u in ipairs(alive) do
    local x = X0 + BW / 2 + (i - (n + 1) / 2) * 120
    figure(heroFigure(u.t), x, Y0 + BH - 70 + (i % 2) * 14, 5, i <= n / 2, "stand", nil, nil, 0.9, alpha)
  end
end

function SB.draw(sc, D)
  if sc.kind == "close" then closeUp(sc, D) else champion(sc, D) end
end

-- The campaign's lines for this siege (src/bells/scenes.lua storyNote): a strip between the two walls in view, in
-- and out. Nothing else goes here: the board shows the round, the wall and who has come up.
function SB.note(n, D)
  local a = math.min(1, n.t / 0.4, (n.dur - n.t) / 0.7)
  if a <= 0 then return end
  local y = 266
  L.setColor(1, 1, 1, a); require("src.bells.siege_art").panel("story_band", X0 + 132, y, BW - 264, 48)
  D.text(n.text, X0 + 152, y + 13, 18, "f7ead4", BW - 304, "center")
end

return SB

-- Drawing the siege's set pieces (src/bells/scenes.lua picks them), in the board's own space (1184 x 806; the
-- field is 1184 x 677 under the header) with the board's fonts and colours (D, from
-- src/bells/board.lua). The company close-up uses the 32 px figures: our heroes as they walk the prologue
-- (art/people32) or from Erik's crowd (art/crowd), the host from the crowd's clansmen. The champions' clash uses
-- the board's painted portraits, turned to face each other, with the old duel's pictures (art/siege/duels).
local W = require("src.bells.rules")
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
local function figure(who, x, y, z, right, pose, i, rot, dim, alpha, tilt)
  local path, col, row
  local run = pose == "run"
  if who.people then
    path = "art/people32/" .. who.people .. ".png"
    col, row = run and ((i or 0) % 2 == 0 and 1 or 2) or 0, 1 -- the roster layout: row 1 faces right; strides 1, 2
  else
    path = "art/crowd/" .. who.crowd .. ".png"
    if run then col, row = (i or 0) % 4, right and 5 or 7 else col, row = right and 1 or 3, 8 end -- run, or standing
  end
  local im = image(path)
  if not im then return end
  local flip = who.people and not right
  local v = dim or 1
  L.setColor(0.04, 0.03, 0.1, 0.5 * (alpha or 1))
  L.ellipse("fill", x, y, 11 * z, 2.5 * z)
  L.setColor(v, v, v, alpha or 1)
  L.draw(im, quad(path, col, row, im), x, y - (rot and 6 * z or 0), rot or tilt or 0, flip and -z or z, z, 16, rot and 16 or 32)
end

local function heroFigure(t) return PEOPLE[t] and { people = PEOPLE[t] } or { crowd = HERO_CROWD[t] or "Spear-Watch" } end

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
local function portrait(t, x, y, d, flip, alpha)
  local n = book[t][2]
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

local X0, Y0, BW, BH = 0, 65, 1184, 677 -- the field, full width (src/bells/board.lua CW)
local OX = (BW - 1024) / 2 -- the close-up was laid out for 1024: centred

local function header(D, tag, head, sub, a)
  D.box(X0, Y0, BW, 150, "05040d", 0.72 * a)
  D.text(tag:upper(), X0, Y0 + 14, 16, "ffcf83", BW, "center")
  D.text(head, X0, Y0 + 40, 32, "f7ead4", BW, "center")
  if sub then D.text(sub, X0, Y0 + 100, 19, "bdc7d7", BW, "center") end
end

local function closeUp(sc, D)
  local t = sc.t
  local a = math.min(1, t / 0.25, (sc.dur - t) / 0.25)
  L.setColor(0.02, 0.02, 0.05, 1); L.rectangle("fill", X0, Y0, BW, BH)
  local bg = image("art/siege/Duel.png", true)
  if bg then cover(bg, X0, Y0, BW, BH, a) end
  D.box(X0, Y0, BW, BH, "040a19", 0.25)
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
  local LEFT = { { 400 + OX, 620 }, { 300 + OX, 585 }, { 225 + OX, 640 }, { 150 + OX, 575 } }
  local RIGHT = { { 624 + OX, 620 }, { 724 + OX, 585 }, { 800 + OX, 640 }, { 874 + OX, 575 } }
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
            if k > 0.2 and k < 0.8 then slashes[#slashes + 1] = { x = x + dir * 8 * Z, y = y - 18 * Z, dir = dir, k = (k - 0.2) / 0.6 } end
          end
          if hurt and t >= HIT then x = x - dir * ease((t - HIT) / 0.25) * 16 end
        end
        figure(who, x, y, Z, right, pose, frame, down and dir * -math.pi / 2 or nil, down and 0.5 or nil, a, tilt)
        if hurt and t >= 0.82 and t < 0.95 and not down then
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
  for _, sl in ipairs(slashes) do
    local a0 = sl.dir > 0 and -1.4 or math.pi + 1.4
    local a1 = a0 + sl.dir * 2.4 * sl.k
    L.setLineWidth(6); L.setColor(1, 0.97, 0.88, 0.75 * (1 - sl.k) * a)
    L.arc("line", "open", sl.x, sl.y, 16 * Z, math.min(a0, a1), math.max(a0, a1))
    L.setLineWidth(1)
  end
  if t >= 0.7 and t < 0.95 then
    local k = (t - 0.7) / 0.25
    local cx, cy = (LEFT[1][1] + RIGHT[1][1]) / 2, 520
    for j = 1, 14 do
      local ang = j * 2.4 + t * 3
      local r0, r1 = 20 + k * 70, 34 + k * 110
      L.setColor(1, 0.8 - (j % 3) * 0.15, 0.35, (1 - k) * a)
      L.setLineWidth(3); L.line(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0, cx + math.cos(ang) * r1, cy + math.sin(ang) * r1)
    end
    L.setLineWidth(1)
  end
  header(D, sc.wall or "", sc.head, nil, a)
  -- the two sides' names, and what the blow cost each
  local hn, vn = book[h.t][1], book[v.t][1]
  D.box(60 + OX, Y0 + 170, 330, 42, "110f20", 0.9 * a); D.text(hn .. "'s " .. (require("src.bells.scenes").MEN[h.t] or "company"), 60 + OX, Y0 + 179, 19, "82e4c5", 330, "center")
  D.box(634 + OX, Y0 + 170, 330, 42, "110f20", 0.9 * a); D.text(vn, 634 + OX, Y0 + 179, 19, "ff9683", 330, "center")
  if clashed then
    local k = math.min(1, (t - 0.9) / 0.2)
    if h.after < h.before then D.box(185 + OX, Y0 + 225, 80, 40, "111420", 0.9 * a * k); D.text("−" .. (h.before - h.after), 185 + OX, Y0 + 228, 26, "ff9683", 80, "center") end
    if v.after < v.before then D.box(759 + OX, Y0 + 225, 80, 40, "111420", 0.9 * a * k); D.text("−" .. (v.before - v.after), 759 + OX, Y0 + 228, 26, "82e4c5", 80, "center") end
    if h.after <= 0 and t > 1.1 then D.text(hn .. " falls", 60 + OX, Y0 + 278, 22, "ff9683", 330, "center") end
    if v.after <= 0 and t > 1.1 then D.text("The " .. vn .. " are broken", 634 + OX, Y0 + 278, 22, "82e4c5", 330, "center") end
  end
end

local function champion(sc, D)
  local t = sc.t
  local a = math.min(1, t / 0.25, (sc.dur - t) / 0.25)
  L.setColor(0.02, 0.02, 0.05, 1); L.rectangle("fill", X0, Y0, BW, BH)
  local bg = image("art/siege/Duel.png", true)
  if bg then cover(bg, X0, Y0, BW, BH, a * 0.8) end
  D.box(X0, Y0, BW, BH, "07050f", 0.45)
  local h, v = sc.hero, sc.foe
  local come = ease(t / 0.45)
  local d = 300
  local lx, rx, py = 60 - (1 - come) * 300, BW - 60 - d + (1 - come) * 300, Y0 + 175
  -- the hero on the left looking right, the champion on the right looking left
  local function card(t2, x, flip, u, colour)
    D.box(x - 6, py - 6, d + 12, d + 12, "150c1a", a)
    local dead = u.after <= 0 and t > 1.3
    portrait(t2, x, py, d, flip, dead and 0.45 * a or a)
    if t >= 0.78 and t < 0.95 and u.after < u.before then D.box(x, py, d, d, "e45137", 0.45 * a) end
    D.box(x, py, d, d, colour, a, true)
    D.text(book[t2][1], x, py + d + 16, 26, colour, d, "center")
    if t >= 0.8 and u.after < u.before then D.text("−" .. (u.before - u.after), x, py + d + 58, 24, "ff9683", d, "center") end
  end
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
    if t < 0.82 then L.setBlendMode("add"); D.box(cx - w / 2, cy - hh / 2, w, hh, "ffe6b3", 0.5); L.setBlendMode("alpha") end
    L.pop()
  end
  header(D, (sc.wall or "") .. "   ·   champions", sc.title, nil, a)
  if t >= 0.85 then D.text(sc.line, X0, Y0 + BH - 70, 24, "ffcf83", BW, "center") end
end

function SB.draw(sc, D)
  if sc.kind == "close" then closeUp(sc, D) else champion(sc, D) end
end

-- The round's line: a strip between the two walls in view, in and out.
function SB.banner(bn, D)
  local a = math.min(1, bn.t / 0.35, (bn.dur - bn.t) / 0.6)
  if a <= 0 then return end
  -- in the gap between the two walls in view, so it covers no one's name
  local h = bn.sub and 76 or 44
  local y = 290 - h / 2
  D.box(X0 + 112, y, BW - 224, h, "0b0d18", 0.92 * a)
  D.box(X0 + 112, y, BW - 224, h, "ffcf83", a, true)
  D.text(bn.text, X0 + 112, y + 10, 20, "ffcf83", BW - 224, "center")
  if bn.sub then D.text(bn.sub, X0 + 132, y + 41, 17, "f7ead4", BW - 264, "center") end
end

return SB

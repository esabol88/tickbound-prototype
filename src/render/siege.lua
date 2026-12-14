-- The war board, after the owner's Siege and Duel art kit (2026-12; SCYLD-Siege-Duel: Screens/02-07,
-- Preview.html, Duels.html). Laid out in the kit's 1600 x 900 (src/render/hd.lua):
--   the head (0-100): the wall, its strength, the six walls as a track, the wave and the orders left;
--   the scene (0, 100, 1120 x 630): the wall with its companies, the host on the ground before it, a ladder
--     when a band is on it; a notice across the top; the clash inset when two meet hand to hand;
--   the roster (0, 730, 1120 x 170): a card per company;
--   the side panel (1120, 100, 480 x 800): the phase, the captain picked, what the company does there, its
--     orders as cards, the band coming at the wall, and the main button;
--   single combat: the duel scene full width (0, 100, 1600 x 480), the champion's words and three moves below,
--     and each exchange shown in the kit's popup with one of its twelve pictures (art/siege/duels).
-- The rules and the beats of a round are src/board.lua and src/render/board.lua's; this only draws them.
local K = require("src.render.kit")
local HD = require("src.render.hd")
local Render = K.Render
local U, R = K.U, K.R
local C = HD.C

-- The kit's figures (art/siege/cast, 32 px): by recruit, by the host's kind, by champion.
local CAST = { tam = "Osric", mirel = "Freawyn-bow", aldo = "Garmund", hesk = "Ealhstan" }
local CAST_STRIKE = { mirel = "Freawyn-lunge" }
local HOST = { host_spearman = "Clan-spearman", host_axeman = "Clan-axeman" }
local CHAMPION = { ["Hama Sixfingers"] = { idle = "Hama-guard", strike = "Hama-charge" } }
local function castImage(name) return name and HD.image("art/siege/cast/" .. name .. ".png") or nil end

function Render:kitReady() return HD.image("art/siege/Siege.png") ~= nil end

local function short(u) return u.recruit and (u.recruit.short or u.name:match("^%S+")) or u.name end
local function titleCase(s) return (tostring(s or ""):gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)) end
local function cap(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function plain(t) return (tostring(t or ""):gsub("{%w+}", "")) end

---------------------------------------------------------------------------
-- Figures
---------------------------------------------------------------------------
-- The picture for a unit: a kit figure, or nil (then the 16 px sheets stand in).
function Render:kitFigureImage(u, strike)
  if u.side == "ally" then return castImage(strike and CAST_STRIKE[u.rid] or CAST[u.rid]) end
  if u.champion and CHAMPION[u.champion] then return castImage(CHAMPION[u.champion][strike and "strike" or "idle"]) end
  if u.champion then return nil end
  return castImage(HOST[u.kind])
end

-- One figure with its feet at (x, y), z kit pixels to an art pixel (3 on the wall, 7 in a duel).
-- o: strike, hit (a flash), alpha, rot (fallen), dim, champion (draw u as its champion).
function Render:kitFigure(u, x, y, z, o)
  o = o or {}
  local a = o.alpha or 1
  local img = self:kitFigureImage(u, o.strike)
  local function draw(r, g, b2, al, dx, dy)
    love.graphics.setColor(r, g, b2, al)
    if img then
      if o.rot then love.graphics.draw(img, x + dx, y + dy, o.rot, z, z, 16, 32)
      else love.graphics.draw(img, math.floor(x - 16 * z + dx), math.floor(y - 32 * z + dy), 0, z, z) end
      return
    end
    -- the 16 px stand-ins, at twice the scale
    local k = 2 * z
    local sheet = self:figureSheet(u)
    if sheet and not u.champion then
      self.kitQuad = self.kitQuad or love.graphics.newQuad(0, 0, 16, 16, 1, 1)
      self.kitQuad:setViewport((o.strike and 5 or 0) * 16, 32, 16, 16, sheet:getDimensions())
      local flip = u.side ~= "ally"
      local sx = flip and -k or k
      local px = math.floor(x - 8 * k + dx) + (flip and 16 * k or 0)
      if o.rot then love.graphics.draw(sheet, self.kitQuad, x + dx, y + dy, o.rot, sx, k, 8, 16)
      else love.graphics.draw(sheet, self.kitQuad, px, math.floor(y - 16 * k + dy), 0, sx, k) end
    else
      local kind = u.champion and "champion" or (self:troopKind(u) or "clan_spear")
      self:troop(kind, o.strike and 3 or 1, u.champion and "blood" or u.def.ramp, x + dx, y + dy, u.side ~= "ally",
        r < 0.5 and 0.15 or (o.dim or false), false, al, k, o.rot)
    end
  end
  if not o.rot then draw(0.04, 0.03, 0.1, 0.55 * a, 0, 4) end -- the kit's drop shadow
  local v = o.dim or 1
  draw(v, v, v, a, 0, 0)
  if o.hit then
    love.graphics.setBlendMode("add")
    draw(1, 1, 1, 0.6 * a, 0, 0)
    love.graphics.setBlendMode("alpha")
  end
end

-- A face for the cards: the kit figure cropped (the kit's portrait: the sprite at 140%, centred), or the
-- 16 px face; on the kit's radial ground in a thin bronze frame.
function Render:kitPortrait(u, x, y, w, h, alpha)
  alpha = alpha or 1
  HD.rect(x, y, w, h, "211c31", alpha)
  for i = 6, 1, -1 do -- radial-gradient(#5f5060, #211c31)
    love.graphics.setColor(HD.rgb("5f5060", alpha * 0.18))
    love.graphics.ellipse("fill", x + w / 2, y + h / 2, w * i / 10, h * i / 10)
  end
  HD.clip(x, y, w, h, function()
    local img = self:kitFigureImage(u)
    love.graphics.setColor(1, 1, 1, alpha)
    if img then
      local z = w * 1.4 / 32
      love.graphics.draw(img, x + (w - 32 * z) / 2, y, 0, z, z)
    else
      local sheet = self:figureSheet(u)
      if sheet then
        self.kitQuad = self.kitQuad or love.graphics.newQuad(0, 0, 16, 16, 1, 1)
        self.kitQuad:setViewport(0, 32, 16, 16, sheet:getDimensions())
        local z = w * 1.4 / 16
        love.graphics.draw(sheet, self.kitQuad, x + (w - 16 * z) / 2, y, 0, z, z)
      else
        HD.rect(x + 8, y + 8, w - 16, h - 16, "b03cff", alpha) -- no art yet: the garish placeholder
      end
    end
  end)
  HD.frame(x, y, w, h, "89725b", 1, alpha)
end

---------------------------------------------------------------------------
-- Where things stand in the scene (kit pixels: feet)
---------------------------------------------------------------------------
local SCENE_Y = 100
local WALL_Y, GROUND_Y = SCENE_Y + 319, SCENE_Y + 576
function Render:kitSlotXY(b, wi, s, field)
  if field then
    local fs = b.walls[wi].field.size
    return 560 + (fs - s) * 112, GROUND_Y
  end
  local n = b.walls[wi].size
  local step = n > 1 and math.min(160, 320 / (n - 1)) or 0
  return 414 - (s - 1) * step, WALL_Y
end

-- Every unit shown at wall wi, with where it should stand. Returns the list, and the count of bands beyond.
function Render:kitPlaces(b, wi)
  local list, more = {}, 0
  local w = b.walls[wi]
  if not w then return list, 0 end
  for s = 1, w.size do
    local u = w.slots[s]
    if u then local x, y = self:kitSlotXY(b, wi, s, false); list[#list + 1] = { u = u, x = x, y = y } end
  end
  local fieldN = 0
  if w.field then
    for s = 1, w.field.size do
      local u = w.field.slots[s]
      if u then fieldN = fieldN + 1; local x, y = self:kitSlotXY(b, wi, s, true); list[#list + 1] = { u = u, x = x, y = y } end
    end
  end
  local nT, nF, nG = 0, 0, 0
  local gx = 622 + (fieldN > 0 and 112 * w.field.size or 0)
  for _, e in ipairs(b:enemiesAt(wi)) do
    if e.health > 0 or self.boardFade[e] then
      local st = self:stageOf(e)
      if st == "wall" then list[#list + 1] = { u = e, x = 492 + nT * 34, y = WALL_Y - nT * 6 }; nT = nT + 1
      elseif st == "foot" then list[#list + 1] = { u = e, x = 590 + nF * 70, y = GROUND_Y - nF * 8, foot = true }; nF = nF + 1
      else
        local x = gx + (nF > 0 and 70 or 0) + nG * 124
        if x <= 1080 then list[#list + 1] = { u = e, x = x, y = GROUND_Y }
        else more = more + 1 end
        nG = nG + 1
      end
    end
  end
  return list, more, nT + nF > 0, nF
end

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------
local function card(x, y, w, h, hot, alpha)
  HD.rect(x, y, w, h, C.card, alpha)
  HD.frame(x, y, w, h, hot and C.sel or C.cardRim, hot and 2 or 1, alpha)
end
local function selPlate(x, y, w, h)
  HD.grad(x, y, w, h, "544032", "292133", true)
  HD.frame(x, y, w, h, C.sel, 2)
end
-- The main button: gold, with the kit's double inset rule; label left, key right.
local function goldButton(x, y, w, h, label, key, hot)
  HD.grad(x, y, w, h, hot and "ffe7a8" or "ffde91", hot and "e2ae63" or "d7a258")
  HD.frame(x, y, w, h, "643f26", 3)
  HD.frame(x + 3, y + 3, w - 6, h - 6, "ffdf9f", 2)
  HD.text(label, x + 23, y + (h - 44) / 2, "serif", 31, "281921")
  if key then HD.kbd(key, x + w - 23, y + (h - 34) / 2, "281921", "right") end
end
-- A notice across the top of a scene: centred at cx, its top at y. parts: { text, face, size, colour, gap }.
local function notice(cx, y, parts)
  local w, hmax = 0, 0
  for i, p in ipairs(parts) do
    p.w = HD.width(p.face, p.size, p.text, p.track)
    w = w + p.w + (i > 1 and (p.gap or 28) or 0)
    hmax = math.max(hmax, p.size)
  end
  local bw, bh = w + 52, hmax * 1.25 + 28
  local x = cx - bw / 2
  HD.shadow(x, y, bw, bh, 14, 0.35, 3)
  HD.rect(x, y, bw, bh, "110f20", 0.94)
  HD.frame(x, y, bw, bh, "d3a961", 1)
  local tx = x + 26
  for i, p in ipairs(parts) do
    if i > 1 then tx = tx + (p.gap or 28) end
    HD.text(p.text, tx, y + 14 + (hmax - p.size) * 0.62, p.face, p.size, p.colour, nil, p.track)
    tx = tx + p.w
  end
  return bh
end
Render.kitNotice = function(_, ...) return notice(...) end

---------------------------------------------------------------------------
-- The head
---------------------------------------------------------------------------
function Render:kitHead(b, ui, duel)
  HD.grad(0, 0, HD.W, 100, "2c2537", "171524")
  HD.rect(0, 98, HD.W, 2, "ab7d47")
  local crest = HD.image("art/siege/icons/crest.png")
  if crest then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(crest, 38, 34, 0, 1, 1) end
  local wi = U.clamp(ui.bw or 1, 1, #b.walls)
  local w = b.walls[wi]
  HD.tag(b.tabletop and "A game of siege" or "Fortress defense", 102, 22)
  HD.text(titleCase(w.name), 102, 40, "serif", 32, C.gold)
  local hp = math.floor((self.wallShown and self.wallShown[wi]) or w.hp)
  local max = w.max_hp
  HD.text(("%d / %d"):format(hp, max), 343, 26, "bold", 23, duel and C.green or C.cream)
  local pw = max > 10 and math.max(6, math.floor((196 - (max - 1) * 3) / max)) or 16
  HD.pips(343, 61, hp, max, pw, 11, max > 10 and 3 or 4, duel)
  -- The walls as a track, the keep's end on the left; the one shown is lit.
  local n, nw, gap = #b.walls, 45, 18
  local total = n * nw + (n - 1) * gap
  local x0 = 916 - total / 2
  HD.rect(x0, 48, total, 2, "836442")
  self.kitTrack = {}
  for i = n, 1, -1 do
    local x = x0 + (n - i) * (nw + gap)
    local on = i == wi
    if on then selPlate(x, 26, nw, 46)
    else HD.rect(x, 26, nw, 46, "272638"); HD.frame(x, 26, nw, 46, "806c59", 1) end
    local lost = b.walls[i].lost or b:breached(i)
    HD.text(tostring(i), x + nw / 2, 36, "bold", 23, on and C.gold or (lost and "6a6170" or "c8bfd0"), "center")
    if lost then HD.rect(x + 8, 49, nw - 16, 2, "b42137") end
    self:kitHit(x, 26, nw, 46, { kind = "map", wall = i })
  end
  -- The wave, and the orders left as diamonds (hollow when spent).
  local waves = b.def.waves
  local wave = math.max(1, math.min(waves, b.wave + (b.phase == "deploy" and 1 or 0)))
  HD.text(("Wave %d / %d"):format(wave, waves), 1430, 32, "serif", 32, C.gold, "right")
  HD.rect(1451, 25, 1, 50, "635666")
  HD.tag("Orders", 1477, 26)
  local orders = b.G.board_order_points + (b.leaderOrders or 0)
  local live = (b.phase == "orders" or b.phase == "challenge" or b.phase == "duel") and b.points or 0
  for i = 1, orders do HD.diamond(1487 + (i - 1) * 25, 61, 9, C.gold, i <= live) end
end

-- A hit box for the mouse, in kit pixels (Render:boardPick reads them back, last drawn first).
function Render:kitHit(x, y, w, h, pick)
  self.kitHits = self.kitHits or {}
  self.kitHits[#self.kitHits + 1] = { x = x, y = y, w = w, h = h, pick = pick }
end

---------------------------------------------------------------------------
-- The scene
---------------------------------------------------------------------------
-- k: which ladder (1 = against the outer place, nearest); further ladders stand behind it, a little aside and
-- in shadow, so three ladders read as three.
function Render:kitLadder(k)
  k = k or 1
  local x, y, w, h = 507 + (k - 1) * 22, SCENE_Y + 295 - (k - 1) * 10, 44, 294
  local dim = 1 - (k - 1) * 0.22
  local sk = math.tan(math.rad(11))
  local function px(ax, ay) return x + ax - (ay - h / 2) * sk, y + ay end
  local function quad(ax, ay, aw, ah, colour)
    local x1, y1 = px(ax, ay); local x2, y2 = px(ax + aw, ay)
    local x3, y3 = px(ax + aw, ay + ah); local x4, y4 = px(ax, ay + ah)
    HD.col(colour); love.graphics.polygon("fill", x1, y1, x2, y2, x3, y3, x4, y4)
  end
  local function shade(hex)
    local r, g, b2 = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
    return ("%02x%02x%02x"):format(math.floor(r * dim), math.floor(g * dim), math.floor(b2 * dim))
  end
  quad(-3, -3, w + 6, h + 6, "251925")
  for ry = 0, h - 10, 27 do quad(8, ry, w - 16, 5, shade("bd8252")); quad(8, ry + 5, w - 16, 5, shade("51321f")) end
  quad(0, 0, 8, h, shade("795033")); quad(w - 8, 0, 8, h, shade("795033"))
end

function Render:kitScene(b, ui)
  local bg = HD.image("art/siege/Siege.png")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(bg, 0, SCENE_Y, 0, 1120 / bg:getWidth(), 630 / bg:getHeight())
  local wi = U.clamp(ui.bw or 1, 1, #b.walls)
  local list, more, ladder, onLadders = self:kitPlaces(b, wi)
  if ladder then for k = math.max(1, onLadders), 1, -1 do self:kitLadder(k) end end -- the furthest first
  local sel = b:unitAt(ui.bw, ui.bs, ui.bf)
  local bt = self.beat
  local dt = love.timer.getDelta()
  self.kitPos = self.kitPos or {}
  -- the empty places on the wall (and the killing ground), for picking and dropping
  local w = b.walls[wi]
  for s = 1, w.size do
    local x, y = self:kitSlotXY(b, wi, s, false)
    self:kitHit(x - 70, y - 120, 140, 150, { kind = "slot", wall = wi, slot = s, field = false })
    if not w.slots[s] and (b.phase == "deploy" or b.phase == "orders") then
      HD.diamond(x, y - 14, 7, C.gold, false, ui.bs == s and not ui.bf and 0.9 or 0.35)
    end
  end
  if w.field then
    for s = 1, w.field.size do
      local x, y = self:kitSlotXY(b, wi, s, true)
      self:kitHit(x - 56, y - 120, 112, 150, { kind = "slot", wall = wi, slot = s, field = true })
      if not w.field.slots[s] and (b.phase == "deploy" or b.phase == "orders") then
        HD.diamond(x, y - 14, 7, C.gold, false, ui.bs == s and ui.bf and 0.9 or 0.3)
      end
    end
  end
  table.sort(list, function(p, q) return p.y < q.y end)
  for _, p in ipairs(list) do
    local u = p.u
    local pos = self.kitPos[u]
    if not pos then pos = { x = p.x + (u.side == "ally" and 0 or 200), y = p.y }; self.kitPos[u] = pos end
    local f = 1 - math.exp(-dt * 6)
    pos.x, pos.y = pos.x + (p.x - pos.x) * f, pos.y + (p.y - pos.y) * f
    local lunge = self.boardLunge[u]
    local lx = 0
    if lunge then lx = (u.side == "ally" and 1 or -1) * 34 * math.sin(math.min(1, lunge.t / math.max(1, lunge.life)) * math.pi) end
    local shown = self:shown(u)
    local alpha = self.boardFade[u] and self.boardFade[u] / 24 or (shown > 0 and 1 or 0)
    if alpha > 0 then
      local x, y = pos.x + lx, pos.y
      self:kitFigure(u, x, y, 3, { strike = lunge ~= nil, hit = self.boardFlash[u] ~= nil, alpha = alpha })
      if u == sel then HD.diamond(x, y - 108, 10, "ffe587", true, alpha) end
      if u.side ~= "ally" then self:kitHit(x - 50, y - 100, 100, 130, { kind = "band", unit = u }) end
      -- the pips under it, on a dark plate; a gold rim on the one acting, a red one on the one struck
      local have = math.max(0, math.ceil(shown / b:pipSize(u) - 1e-9))
      local max = b:maxPips(u)
      local per = math.min(max, 10)
      local rows = math.ceil(max / per)
      local pw = per * 12 - 3
      local bx, by = x - pw / 2 - 6, y + 2
      HD.rect(bx, by, pw + 12, rows * 11 + 9, "100d1c", alpha)
      if bt and bt.actor == u then HD.frame(bx, by, pw + 12, rows * 11 + 9, C.sel, 2, alpha)
      elseif bt and bt.target == u then HD.frame(bx, by, pw + 12, rows * 11 + 9, "ff7772", 2, alpha) end
      for r = 0, rows - 1 do
        local n = math.min(per, max - r * per)
        HD.pips(bx + 6, by + 5 + r * 11, math.max(0, math.min(n, have - r * per)), n, 9, 8, 3, u.side ~= "ally", alpha)
      end
      if u.wounded and u.side == "ally" then HD.text("Wounded", x, by + rows * 11 + 12, "bold", 15, "ff9990", "center", 1, alpha) end
    end
  end
  if more > 0 then
    HD.rect(1040, GROUND_Y - 60, 64, 36, "100d1c", 0.9); HD.frame(1040, GROUND_Y - 60, 64, 36, "4a3d5c", 1)
    HD.text("+" .. more, 1072, GROUND_Y - 54, "bold", 20, C.green, "center")
  end
  -- Across the top: what is happening.
  if bt and bt.caption then
    local text = plain(bt.caption)
    local main, n, rest = text:match("^(.-):%s*(%d+) pips?(.*)$")
    local parts
    if main then
      rest = rest:gsub("%.$", ""):gsub("^%s*%((.-)%)", " (%1)")
      parts = { { text = main .. (rest ~= "" and rest or "") .. ".", face = "serif", size = 24, colour = C.cream },
                { text = "–" .. n .. (n == "1" and " pip" or " pips"), face = "serif", size = 24, colour = C.cream, gap = 30 } }
    else
      parts = { { text = text, face = "serif", size = 24, colour = C.cream } }
    end
    if HD.width("serif", 24, text) > 980 then for _, p in ipairs(parts) do p.size = 19 end end
    notice(560, 126, parts)
  elseif b.phase == "orders" then
    local counts, order, bands = {}, {}, 0
    for _, e in ipairs(b.enemies) do
      if e.health > 0 then
        bands = bands + 1
        local nm = e.def.name:gsub("^clan ", "")
        if not counts[nm] then counts[nm] = 0; order[#order + 1] = nm end
        counts[nm] = counts[nm] + b:size(e)
      end
    end
    if bands > 0 then
      local parts = { { text = ("%d band%s"):format(bands, bands == 1 and "" or "s"):upper(), face = "bold", size = 17, colour = C.gold, track = 2 } }
      for i, nm in ipairs(order) do
        if i > 1 then parts[#parts + 1] = { text = "·", face = "sans", size = 23, colour = C.cream, gap = 26 } end
        parts[#parts + 1] = { text = ("%d %s"):format(counts[nm], b.plural(nm, counts[nm])), face = "sans", size = 23,
                              colour = C.cream, gap = i == 1 and 52 or 26 }
      end
      notice(560, 126, parts)
    end
  elseif b.phase == "won" or b.phase == "lost" then
    local won = b.phase == "won"
    local text = b.tabletop and (won and "The beans are off the board. Hunlaf's walls hold." or "The beans are over the last wall.")
      or (won and "The last wave breaks. The keep stands." or "The fortress falls.")
    notice(560, 126, { { text = text,
                         face = "serif", size = 26, colour = C.gold } })
  end
  if bt and bt.type == "cut" and bt.cut then self:kitInset(b, bt) end
end

-- Hand to hand: the inset across the foot of the scene, the company's men from the left and the band from the
-- right, a figure for each pip; they charge, they meet, and a man falls for each pip the blow took.
function Render:kitInset(b, bt)
  local c, m = bt.cut, bt.melee
  local X, Y, W, H = 28, SCENE_Y + 348, 1064, 630 - 348 - 23
  local slide = c.carryOn and 1 or math.min(1, bt.age / 8)
  Y = Y + (1 - slide) * 30
  HD.rect(X - 8, Y - 8, W + 16, H + 16, "120f1a", 0.88)
  HD.grad(X - 8, Y - 50, W + 16, 42, "100e1c", "100e1c", false, 0, 0.6)
  local duel = HD.image("art/siege/Duel.png")
  HD.cover(duel, X, Y, W, H, 0.5, 0.78)
  local t = math.min(1, bt.age / math.max(1, bt.land))
  local ease = 1 - (1 - t) * (1 - t)
  local clashed = bt.age >= bt.land
  local ally, band = c.ally, c.band
  HD.clip(X, Y, W, H, function()
    local function side(n, u, isAlly, down, fall)
      local attacking = (m.from == ally) == isAlly
      local off = (attacking and not c.carryOn) and (1 - ease) * (isAlly and -160 or 160) or 0
      for i = n, 1, -1 do
        local fx, fy
        if isAlly then fx, fy = X + 37 + (n - i) * 49, Y + 172 + ((n - i) % 2) * 28
        else fx, fy = X + 596 + (i - 1) * 62, Y + 194 - ((i - 1) % 2) * 14 end
        if i <= down or (clashed and i <= down + fall) then
          self:kitFigure(u, fx, fy + 6, 3, { rot = isAlly and -math.pi / 2 or math.pi / 2, dim = 0.6 })
        else
          local strike = clashed and attacking and bt.age < bt.dur and (i % 2 == math.floor(bt.age / 8) % 2)
          self:kitFigure(u, fx + off, fy, 3, { strike = strike, hit = clashed and not attacking and bt.age < bt.land + 6 })
        end
      end
    end
    side(c.nB, band, false, c.downB, c.fallB)
    side(c.nA, ally, true, c.downA, c.fallA)
  end)
  HD.rect(X, Y, W, 46, "120e20", 0.93)
  local left = ally.recruit.solitary and ally.name or ("%s's %s"):format(short(ally), ally.def.name)
  HD.text(left, X + 20, Y + 10, "serif", 22, C.cream)
  HD.text(b:bandName(band), X + W - 20, Y + 10, "serif", 22, C.green, "right")
  HD.frame(X, Y, W, H, "d0a767", 2)
end

---------------------------------------------------------------------------
-- The roster
---------------------------------------------------------------------------
function Render:kitRoster(b, ui)
  HD.rect(0, 730, 1120, 2, "946c41")
  local sel = b:unitAt(ui.bw, ui.bs, ui.bf)
  local order = {}
  for _, u in ipairs(self:rosterOrder(b)) do if not u.secondOf then order[#order + 1] = u end end
  if b.phase ~= "deploy" then
    local front, here = b:frontWall(), {}
    for _, u in ipairs(order) do if u.health > 0 and (u.wall == front or u == sel) then here[#here + 1] = u end end
    if #here > 0 then order = here end
  end
  local n = math.max(1, #order)
  local cw = (1120 - 42 - 12 * (n - 1)) / n
  for i, u in ipairs(order) do
    local x, y, h = 21 + (i - 1) * (cw + 12), 753, 126
    local picked = sel == u or (ui.drag and ui.drag.unit == u)
    local alive = u.health > 0
    local a = alive and 1 or 0.4
    if picked then selPlate(x, y, cw, h) else HD.rect(x, y, cw, h, "231f31", a); HD.frame(x, y, cw, h, "514658", 1, a) end
    local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    local max = b:maxPips(u)
    if cw >= 210 then
      self:kitPortrait(u, x + 14, y + 21, 80, 84, a)
      HD.text(short(u), x + 105, y + 33, "serif", 26, C.gold, nil, nil, a)
      local per = math.min(max, math.max(4, math.floor((cw - 120) / 12)))
      for r = 0, math.ceil(max / per) - 1 do
        local k = math.min(per, max - r * per)
        HD.pips(x + 105, y + 82 + r * 14, math.max(0, math.min(k, have - r * per)), k, 9, 11, 3, false, a)
      end
    else
      self:kitPortrait(u, x + (cw - 60) / 2, y + 8, 60, 62, a)
      HD.text(short(u), x + cw / 2, y + 74, "serif", 20, C.gold, "center", nil, a)
      local per = math.min(max, math.max(3, math.floor((cw - 16) / 9)))
      local pw = HD.pipsWidth(per, 6, 3)
      for r = 0, math.min(1, math.ceil(max / per) - 1) do
        local k = math.min(per, max - r * per)
        HD.pips(x + (cw - pw) / 2, y + 104 + r * 10, math.max(0, math.min(k, have - r * per)), k, 6, 8, 3, false, a)
      end
    end
    if u.second and alive then self:kitPortrait(u.second, x + cw - 40, y + 8, 32, 32, 1) end
    self:kitHit(x, y, cw, h, { kind = "card", unit = u })
  end
end

---------------------------------------------------------------------------
-- The side panel
---------------------------------------------------------------------------
local PHASE_TAG = { deploy = "Deployment", orders = "Command phase", event = "Between waves", won = "Victory",
                    lost = "Defeat", challenge = "A challenge", duel = "Single combat" }

function Render:kitPanel(b, ui)
  local X, Y, W = 1120, 100, 480
  HD.grad(X, Y, W, 800 * 0.9, "282237", "151422")
  HD.rect(X, Y + 720, W, 80, "151422")
  HD.rect(X, Y, 2, 800, "977249")
  local px, pw = X + 32, W - 62
  local busy = self:boardBusy()
  local y = Y + 30
  HD.tag(busy and "Combat report" or (PHASE_TAG[b.phase] or ""), px, y)
  y = y + 36
  local bottom = 740 -- the main button's top, less a gap
  local hot = self.kitHover
  local function hover(x, yy, w, h) return hot and hot[1] >= x and hot[1] <= x + w and hot[2] >= yy and hot[2] <= yy + h end
  if b.phase == "event" and b.event and not busy then
    HD.text(b.event.title, px, y, "serif", 32, C.gold)
    y = y + 54
    y = y + HD.para(plain(b.event.text), px, y, pw, "sans", 22, C.body) + 18
    for i, ch in ipairs(b.event.choices) do
      local h = 26 + HD.paraHeight(ch.label, pw - 90, "serif", 26, 1.25)
      card(px, y, pw, h, hover(px, y, pw, h))
      HD.kbd(tostring(i), px + 16, y + (h - 34) / 2, C.cream)
      HD.para(ch.label, px + 70, y + 13, pw - 90, "serif", 26, C.cream, 1.25)
      self:kitHit(px, y, pw, h, { kind = "button", action = "choice" .. i })
      y = y + h + 14
    end
    return
  end
  local u = b:unitAt(ui.bw, ui.bs, ui.bf)
  local wi = U.clamp(ui.bw or 1, 1, #b.walls)
  local wall = b.walls[wi]
  if u then
    self:kitPortrait(u, px, y, 96, 96, u.health > 0 and 1 or 0.4)
    HD.text(short(u), px + 116, y + 4, "serif", 40, C.gold)
    HD.text(cap(u.recruit.title or u.def.name), px + 116, y + 62, "sans", 22, C.body)
    y = y + 112
    local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    local max = b:maxPips(u)
    local per = math.min(max, 20)
    for r = 0, math.ceil(max / per) - 1 do
      local k = math.min(per, max - r * per)
      HD.pips(px, y + r * 16, math.max(0, math.min(k, have - r * per)), k, 16, 11, 4)
    end
    y = y + math.ceil(max / per) * 16 + 12
    if u.second then
      HD.text("Second: " .. u.second.name, px, y - 4, "sans", 18, C.mute)
      y = y + 22
    end
  else
    local title = ui.bf and "The killing ground" or (ui.bs == 1 and "The vanguard's place" or (ui.bs <= b:ladderCount(wi) and "A ladder's place" or "An empty place"))
    HD.text(title, px, y, "serif", 34, C.gold)
    y = y + 56
  end
  HD.rect(px, y, pw, 1, C.rule)
  y = y + 18
  if wall then
    local title, text = self:roleOf(b, u, wi, ui.bs, ui.bf)
    if not u then
      if not ui.bf and ui.bs <= b:ladderCount(wi) then title, text = ui.bs == 1 and "Vanguard" or "A ladder's place", "Empty: the band on this ladder will climb."
      else text = "Drag a company here, or pick one below." end
    end
    local traits = { title }
    if u and b:armoured(u) then traits[#traits + 1] = "Armoured" end
    if u and u.wounded then traits[#traits + 1] = "Wounded" end
    HD.tag(table.concat(traits, "   /   "), px, y)
    y = y + 26
    if u and b.phase == "orders" and u.moved then text = text .. " Has moved this round." end
    y = y + HD.para(text, px, y, pw, "sans", 22, C.body) + 16
  end
  -- Order cards.
  local function order(title, text, cost, key, action, spent)
    local th = HD.paraHeight(text, pw - 30, "sans", 22)
    local h = 30 + 34 + th
    if y + h > bottom - 8 then return end
    local a = spent and 0.45 or 1
    local live = action and not spent
    card(px, y, pw, h, live and hover(px, y, pw, h), a)
    HD.text(title, px + 15, y + 12, "serif", 27, C.gold, nil, nil, a)
    local chip = spent and "Used" or (cost == 0 and "Free") or (cost == 1 and "1 order" or ("%d orders"):format(cost))
    local kx = px + pw - 15
    if key and not spent then kx = kx - HD.kbd(key, kx, y + 13, C.cream, "right") - 18 end
    HD.tag(chip, kx, y + 21, C.gold, "right")
    HD.para(text, px + 15, y + 56, pw - 30, "sans", 22, C.body, nil, nil, a)
    if live then self:kitHit(px, y, pw, h, { kind = "button", action = action }) end
    y = y + h + 14
  end
  if not busy and b.phase == "orders" and u and u.recruit.ability then
    local ab = b.D.abilities[u.recruit.ability]
    order(ab.name, ab.text, ab.cost, "A", "ability", u.used or b.points < ab.cost)
  end
  if not busy and b.phase == "orders" and u and u.second and u.second.recruit.ability then
    local ab = b.D.abilities[u.second.recruit.ability]
    order(("%s: %s"):format(short(u.second), ab.name), ab.text, ab.cost, "S", "ability2", u.second.used or b.points < ab.cost)
  end
  if not busy and b.phase == "deploy" and u and not u.recruit.solitary then
    local text = u.second and ("%s stands beside %s, with their men and their order. Next company, or none."):format(u.second.name, short(u))
      or ("Join another company to %s's. They share men, orders and fate."):format(short(u))
    order(u.second and "Second: " .. short(u.second) or "Take a second", text, 0, "S", "second", false)
  end
  local f = wall and not ui.bf and wall.fitting
  if f and f.def.effect and not busy and b.phase == "orders" then
    order(("%s  %d/%d"):format(f.def.name, f.charges, f.def.charges), (f.def.text:gsub("^Order: ", "")), f.def.cost, "O",
      "fitting", f.charges <= 0 or b.points < f.def.cost)
  elseif f and b.phase == "deploy" then
    order(f.def.name, f.def.text, 0, "F", nil, false)
  end
  if not busy and b.phase == "orders" and wall and not ui.bf and not wall.lost and wall.hp < wall.max_hp then
    order("Mend the wall", ("Masons patch it before the host strikes: +%d."):format(b.G.board_repair),
      b.G.board_repair_cost, "M", "repair", wall.repaired or b.points < b.G.board_repair_cost)
  end
  -- The band coming at this wall.
  local top, foot, ground = {}, {}, {}
  if wall then top, foot, ground = b:column(wi) end
  local e = (busy and self.beat and ((self.beat.target and self.beat.target.side ~= "ally" and self.beat.target)
    or (self.beat.actor and self.beat.actor.side ~= "ally" and self.beat.actor))) or top[1] or foot[1] or ground[1]
  if hot and self.kitHoverPick and self.kitHoverPick.kind == "band" then e = self.kitHoverPick.unit end
  if e and e.health > 0 and (b.phase == "orders" or b.phase == "deploy") then
    local st = self:stageOf(e)
    local where = (st == "wall" and "On the wall") or (st == "foot" and "On the ladders") or "In the column"
    local behind = #top + #foot + #ground - 1
    local what = b:bandName(e) .. (b:armoured(e) and "   ·   Armoured" or "")
    local intent = self:intentWords(b, e) or (st == "ground" and "Advance to the foot of the wall.") or ""
    intent = intent ~= "" and cap(intent):gsub("([^%.])$", "%1.") or ""
    local h = 30 + 30 + HD.paraHeight(what, pw - 30, "sans", 22) + (intent ~= "" and HD.paraHeight(intent, pw - 30, "sans", 22) + 6 or 0)
    if y + h <= bottom - 8 then
      card(px, y, pw, h, false)
      HD.tag(where .. (behind > 0 and ("   ·   %d behind"):format(behind) or ""), px + 15, y + 17, C.green)
      local yy = y + 46
      yy = yy + HD.para(what, px + 15, yy, pw - 30, "sans", 22, C.body)
      if intent ~= "" then HD.para(intent, px + 15, yy + 6, pw - 30, "sans", 22, C.green) end
      y = y + h + 14
    end
  elseif b.phase == "deploy" and y + 70 < bottom then
    HD.para("Place companies and fittings before the " .. (b.wave == 0 and "first" or "next") .. " wave begins.", px, y + 10, pw, "sans", 22, C.body)
  end
  -- The main button, and the keys under it.
  local label = busy and "Next" or (b.phase == "deploy" and (b.wave == 0 and "Begin wave" or "Next wave"))
    or (b.phase == "orders" and "Fight") or ((b.phase == "won" or b.phase == "lost") and (b.inRun and "Continue" or "Again")) or nil
  if label then
    local bx, by, bw, bh = px, 757, pw + 2, 76
    local action = (b.phase == "won" or b.phase == "lost") and not busy and "end" or "go"
    goldButton(bx, by, bw, bh, label, (action == "end" and not b.inRun) and "R" or "Space", hover(bx, by, bw, bh))
    self:kitHit(bx, by, bw, bh, { kind = "button", action = action })
  end
  local hint = busy and "Hold Space to run   ·   Enter to skip"
    or (b.tabletop and "Esc   Leave the game") or (b.inRun and "Esc   Title (the campaign is lost)" or "R   Restart        Esc   Title")
  HD.text(hint, px + pw / 2, 848, "sans", 18, C.mute, "center")
  if busy then self:kitHit(px, 840, pw, 30, { kind = "button", action = "skip" }) end
end

---------------------------------------------------------------------------
-- Single combat
---------------------------------------------------------------------------
-- The kit's twelve pictures (art/siege/duels): the player's move first, then the champion's.
local OUTCOME = {
  ["strike-strike"] = { "01-strike-strike", "Blade clash", "Both blades bite. Each draws blood." },
  ["strike-guard"] = { "02-strike-guard", "Enemy counter", "{c} catches {a}'s strike and counters." },
  ["strike-feint"] = { "03-strike-feint", "Clean hit", "{a} strikes through {c}'s feint." },
  ["guard-strike"] = { "04-guard-strike", "Guard and counter", "{a} turns {c}'s blade aside." },
  ["guard-guard"] = { "05-guard-guard", "Standoff", "Both fighters hold their guard." },
  ["guard-feint"] = { "06-guard-feint", "Enemy feint", "{c} slips past {a}'s guard." },
  ["feint-strike"] = { "07-feint-strike", "Enemy strike", "{c} strikes before {a} can finish the feint." },
  ["feint-guard"] = { "08-feint-guard", "Guard broken", "{a} slips past {c}'s guard." },
  ["feint-feint"] = { "09-feint-feint", "Mutual evasion", "Both fighters pull clear." },
  ["killing-blow"] = { "12-killing-blow", "Killing blow", "{w} ends the duel." },
}
local FPS = 24
local MOVE_ICON = { strike = "blade", guard = "crest", feint = "knife" }

-- Watch the duel: each new exchange starts the kit's parry timing (81 frames at 24 a second).
function Render:kitWatchDuel(b)
  local d = b.duel or b.duelDone
  if not d then return end
  if self.kitDuelOf ~= d then self.kitDuelOf, self.kitDuelSeen, self.kitChamp = d, d.exchange, d.foe.champion; return end
  if d.exchange > (self.kitDuelSeen or 0) and d.last then
    self.kitDuelSeen = d.exchange
    local l = d.last
    local over = d.hpA <= 0 or d.hpB <= 0
    local key = over and "killing-blow" or (l.mine .. "-" .. l.his)
    self.kitDuel = { t = 0, d = d, last = l, over = over, key = key,
                     hpA0 = d.hpA + l.hitA, hpB0 = d.hpB + l.hitB, hpA = d.hpA, hpB = d.hpB }
  end
end
-- While an exchange plays, the board is busy: Space or Enter ends it.
local baseBusy = Render.boardBusy
function Render:boardBusy() return baseBusy(self) or (self.kitDuel ~= nil and self:kitReady()) end
local baseNext, baseSkip = Render.nextBeat, Render.skipBeats
function Render:nextBeat() if not self.beat and self.kitDuel then self.kitDuel = nil; return end; return baseNext(self) end
function Render:skipBeats() self.kitDuel = nil; return baseSkip(self) end

function Render:kitDuelScreen(b, ui)
  local kd = self.kitDuel
  local d = (kd and kd.d) or b.duel
  local ch = b.challenge
  local ally = (d and d.ally) or (ch and ch.called)
  local foe = d and d.foe or (ch and ch.band)
  local champ = (foe and foe.champion) or self.kitChamp or "The champion"
  local f = kd and (15 + kd.t * FPS) or 0
  -- The scene.
  local duelImg = HD.image("art/siege/Duel.png")
  HD.cover(duelImg, 0, 100, HD.W, 480, 0.5, 0.67)
  HD.grad(0, 100, HD.W, 190, "0c0a19", "0c0a19", false, 0.93, 0)
  -- The two of them: at 7x, apart; in an exchange the winner closes in, then both settle back.
  local close = kd and (math.max(0, math.min(1, (f - 22) / 7)) - math.max(0, math.min(1, (f - 44) / 10))) or 0
  local lungeA, lungeB = false, false
  if kd then
    local l = kd.last
    lungeA = f >= 20 and f < 54 and (l.hitB > 0 or l.mine ~= "guard")
    lungeB = f >= 20 and f < 54 and (l.hitA > 0 or l.his == "strike")
  end
  local ax, bx = 573 + 90 * close, 1027 - 90 * close
  local flashA = kd and f >= 30 and f < 36 and kd.last.hitA > 0
  local flashB = kd and f >= 30 and f < 36 and kd.last.hitB > 0
  if ally then self:kitFigure(ally, ax, 515, 7, { strike = lungeA, hit = flashA, alpha = (kd and kd.over and kd.hpA <= 0 and f > 46) and 0.35 or 1 }) end
  if foe then self:kitFigure(foe, bx, 515, 7, { strike = lungeB, hit = flashB, alpha = (kd and kd.over and kd.hpB <= 0 and f > 46) and 0.35 or 1 }) end
  -- Names and wounds; "Single combat" between.
  local landed = not kd or f >= 30
  local hpA = d and (kd and (landed and kd.hpA or kd.hpA0) or d.hpA) or 0
  local hpB = d and (kd and (landed and kd.hpB or kd.hpB0) or d.hpB) or 0
  if ally and not d then -- called out: their wounds for the duel to come
    local wounds = b.G.duel_wounds[ally.recruit.arms or 2] or 4
    HD.text(short(ally), 66, 118, "serif", 36, C.red)
    HD.pips(66, 164, wounds, wounds, 36, 13, 4)
  elseif ally then
    HD.text(short(ally), 66, 118, "serif", 36, C.red)
    HD.pips(66, 164, hpA, d.maxA, 36, 13, 4)
  else
    HD.text("Who will answer?", 66, 118, "serif", 36, C.red)
  end
  if foe then
    HD.text(champ, 1534, 118, "serif", 36, C.host, "right")
    if d then HD.pips(1534 - HD.pipsWidth(d.maxB, 36, 4), 164, hpB, d.maxB, 36, 13, 4, true) end
  end
  local tw = HD.width("bold", 17, "SINGLE COMBAT", 2)
  HD.tag("Single combat", 800, 140, C.gold, "center")
  HD.diamond(800 - tw / 2 - 22, 151, 4, C.gold); HD.diamond(800 + tw / 2 + 22, 151, 4, C.gold)
  -- The answer: below the scene.
  HD.rect(0, 580, HD.W, 2, "aa8247")
  local function word(t) return (t:gsub("{a}", ally and short(ally) or ""):gsub("{c}", (champ:match("^%S+")))
    :gsub("{w}", kd and (kd.hpB <= 0 and (ally and short(ally) or "") or champ:match("^%S+")) or "")) end
  if kd and f >= 30 then
    -- the outcome, under the popup
    local o = OUTCOME[kd.key]
    local tw2 = HD.width("bold", 17, o[2]:upper(), 2)
    HD.tag(o[2], 800, 608, C.gold, "center")
    HD.diamond(800 - tw2 / 2 - 22, 619, 4, C.gold); HD.diamond(800 + tw2 / 2 + 22, 619, 4, C.gold)
    HD.text(word(o[3]), 800, 648, "serif", 35, C.gold, "center")
    local l = kd.last
    local res
    if kd.over then res = kd.hpB <= 0 and "The host goes back down the pass." or "The host comes on."
    elseif l.hitA > 0 and l.hitB > 0 then res = "−1 pip each."
    elseif l.hitB > 0 then res = ("−1 pip to %s."):format(champ:match("^%S+"))
    elseif l.hitA > 0 then res = ("−1 pip to %s."):format(short(ally))
    else res = "No damage taken." end
    HD.text(res, 800, 714, "sans", 22, C.body, "center")
  else
    local text, choices
    if b.phase == "challenge" and ch then
      text = b:challengeText(b.D.duels.challenge)
      choices = {}
      local u = b:duelists()[1]
      if u then
        choices[1] = { key = "1", label = ("%s answers the challenge"):format(short(u)), action = "challenge1", unit = u }
      end
      choices[#choices + 1] = { key = "0", label = ("Refuse: %d more bands join the column"):format(b.G.duel_refused_bands),
                                action = "challenge0", icon = "door" }
    elseif d then
      text = d.tell or ""
      choices = {}
      for i, id in ipairs(b.D.duels.order) do
        choices[#choices + 1] = { key = tostring(i), label = b.D.duels.moves[id].text, action = "duel_" .. id, icon = MOVE_ICON[id], move = id }
      end
    end
    HD.tag(champ, 800, 606, C.gold, "center")
    local y = 640
    if text then
      local size = b.phase == "challenge" and 27 or 35
      y = y + HD.para(plain(text):gsub('^"', '“'), 140, y, 1320, "serif", size, "fff0d4", 1.3, "center") + 18
    end
    local per = math.max(1, math.min(3, #choices))
    local rows = math.ceil(#choices / per)
    local ch_h = rows > 1 and math.min(64, (870 - y - (rows - 1) * 12) / rows) or 93
    y = math.max(y, rows > 1 and y or 705)
    local cw = (1508 - 20 * (per - 1)) / per
    local hot = self.kitHover
    for i, c in ipairs(choices) do
      local col, row = (i - 1) % per, math.floor((i - 1) / per)
      local x, yy = 46 + col * (cw + 20), y + row * (ch_h + 12)
      local over = hot and hot[1] >= x and hot[1] <= x + cw and hot[2] >= yy and hot[2] <= yy + ch_h
      HD.rect(x, yy, cw, ch_h, "282438")
      HD.frame(x, yy, cw, ch_h, over and C.sel or "8c724e", over and 2 or 1)
      local kw = HD.kbd(c.key, x + 24, yy + (ch_h - 34) / 2, C.cream)
      local lx = x + 24 + kw + 26
      if c.icon then
        local icon = HD.image("art/siege/icons/" .. c.icon .. ".png")
        if icon then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(icon, lx, yy + (ch_h - 48) / 2, 0, 1.5, 1.5) end
        lx = lx + 70
      elseif c.unit then
        self:kitPortrait(c.unit, lx, yy + 6, ch_h - 12, ch_h - 12)
        lx = lx + ch_h + 2
      end
      HD.text(c.label, lx, yy + (ch_h - (rows > 1 and 27 or 38)) / 2, "serif", rows > 1 and 20 or 28, C.cream)
      self:kitHit(x, yy, cw, ch_h, { kind = "button", action = c.action })
    end
    HD.text(b.phase == "challenge" and "1 to answer   ·   0 to refuse" or "Choose your move   ·   1 – 3",
      800, math.min(874, math.max(822, y + rows * (ch_h + 12) + 8)), "sans", 18, C.mute, "center")
    -- What the last exchange did, over the scene, until the next.
    local last = d and d.last
    if last and not kd and d.exchange > 0 then
      local key = last.mine .. "-" .. last.his
      local o = OUTCOME[key]
      if o then
        local pips = (last.hitB > 0 and last.hitA > 0) and "–1 pip each" or (last.hitB > 0 or last.hitA > 0) and "–1 pip" or nil
        local parts = { { text = word(o[3]), face = "sans", size = 23, colour = C.cream } }
        if pips then parts[2] = { text = pips, face = "serif", size = 24, colour = last.hitB > 0 and C.green or C.red, gap = 24 } end
        notice(800, 215, parts)
      end
    end
  end
  -- The exchange itself: the kit's popup, opening at frame 29, full with a flash at 30, closing at 45-46.
  if kd and f >= 29 and f < 46.5 then
    local t = math.min(1, (f - 28) / 2, (46 - f) / 2)
    if t > 0 then
      local o = OUTCOME[kd.key]
      local img = HD.image("art/siege/duels/" .. o[1] .. ".png", true)
      local cx, cy = 578 + 222, 198 + 151
      love.graphics.push()
      love.graphics.translate(cx, cy); love.graphics.scale(t, t); love.graphics.translate(-cx, -cy)
      HD.shadow(578, 198, 444, 302, 22, 0.6, 8)
      HD.rect(578 - 6, 198 - 6, 444 + 12, 302 + 12, "170f1d")
      HD.rect(578, 198, 444, 302, "150c1a")
      HD.frame(578, 198, 444, 302, "f0c479", 2)
      if img then HD.cover(img, 584, 204, 432, 290, 0.5, 0.5) end
      if f < 31 then
        love.graphics.setBlendMode("add")
        love.graphics.setColor(1, 0.9, 0.7, 0.45)
        love.graphics.rectangle("fill", 584, 204, 432, 290)
        love.graphics.setBlendMode("alpha")
      end
      love.graphics.pop()
    end
  end
  if kd then
    kd.t = kd.t + love.timer.getDelta()
    if 15 + kd.t * FPS >= 81 then self.kitDuel = nil end
  end
end

---------------------------------------------------------------------------
-- The whole board
---------------------------------------------------------------------------
function Render:drawSiegeHD(b, ui)
  if self.board ~= b then self:setBoard(b); self.kitPos, self.kitDuel, self.kitDuelOf = {}, nil, nil end
  local W, H = love.graphics.getDimensions()
  love.graphics.setCanvas()
  HD.col("0f101d"); love.graphics.rectangle("fill", 0, 0, W, H)
  HD.fit()
  HD.push()
  self.kitHits = {}
  -- where the pointer is, in kit pixels (ui.mx is in canvas pixels)
  self.kitHover = nil
  if ui.mx then
    local kx, ky = HD.toKit(self.ox + ui.mx * self.scale, self.oy + ui.my * self.scale)
    self.kitHover = { kx, ky }
  end
  HD.grad(0, 0, HD.W, HD.H, "211c30", "0f101d", true)
  self:kitWatchDuel(b)
  local duel = (b.phase == "duel" or b.phase == "challenge" or self.kitDuel) and not (self.beat and not self.kitDuel)
  self.kitHits = {}
  self:kitHead(b, ui, duel)
  if duel then
    self:kitDuelScreen(b, ui)
  else
    self:kitScene(b, ui)
    self:kitRoster(b, ui)
    self:kitPanel(b, ui)
  end
  -- what is under the pointer, for the panel next frame
  self.kitHoverPick = self.kitHover and self:kitPickAt(self.kitHover[1], self.kitHover[2]) or nil
  HD.pop()
  -- The held order's ring and the rest of main.lua's overlays draw over this as before.
end

function Render:kitPickAt(kx, ky)
  local hits = self.kitHits or {}
  for i = #hits, 1, -1 do
    local h = hits[i]
    if kx >= h.x and kx <= h.x + h.w and ky >= h.y and ky <= h.y + h.h then return h.pick end
  end
end

-- The mouse, in canvas pixels (main.lua), to what is under it on the kit's board.
local basePick = Render.boardPick
function Render:boardPick(b, cx, cy)
  if not self:kitReady() then return basePick(self, b, cx, cy) end
  local kx, ky = HD.toKit(self.ox + cx * self.scale, self.oy + cy * self.scale)
  return self:kitPickAt(kx, ky)
end

-- The war board draws itself from the kit when the kit's art is there.
local baseDraw = Render.drawBoard
function Render:drawBoard(b, ui)
  if self:kitReady() then return self:drawSiegeHD(b, ui) end
  return baseDraw(self, b, ui)
end

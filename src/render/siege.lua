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
      elseif st == "foot" then
        local k = e.ladderAt or (nF + 1) -- by its ladder: ladder 1 nearest the wall, as the places on the walk
        list[#list + 1] = { u = e, x = 590 + (k - 1) * 112, y = GROUND_Y, foot = k }; nF = math.max(nF, k)
      else
        local x = math.max(gx, 590 + nF * 112 + 20) + nG * 124
        if x <= 990 then list[#list + 1] = { u = e, x = x, y = GROUND_Y }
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
-- Certainty (2026-12-14 UX pass). The rules have no rolls, so the board shows what the round will do before
-- you end it: Board:forecast() played on a copy. Pips the round will take blink; each unit carries a chip with
-- what it will do (a glyph and its blow); a company that will break says so. Point at an order, or hold a
-- company over a place, and the picture shows the round as it would be with that order given.
---------------------------------------------------------------------------
local function pulse(speed) return 0.5 + 0.5 * math.sin(love.timer.getTime() * (speed or 7)) end

-- Small glyphs drawn in lines, centred at (x, y), s from the centre to the edge.
local function glyph(name, x, y, s, colour, alpha)
  HD.col(colour or C.cream, alpha)
  love.graphics.setLineWidth(math.max(2, s / 4))
  local L = love.graphics.line
  if name == "sword" then
    L(x - s * 0.8, y + s * 0.8, x + s * 0.8, y - s * 0.8)
    L(x - s * 0.75, y + s * 0.05, x - s * 0.05, y + s * 0.75)
  elseif name == "bow" then
    love.graphics.arc("line", "open", x - s * 0.55, y, s, -1.1, 1.1)
    L(x - s * 0.55 + s * math.cos(-1.1), y + s * math.sin(-1.1), x - s * 0.55 + s * math.cos(1.1), y + s * math.sin(1.1))
    L(x - s * 0.5, y, x + s * 0.8, y)
  elseif name == "axe" then
    L(x - s * 0.6, y + s * 0.9, x + s * 0.35, y - s * 0.6)
    love.graphics.polygon("fill", x + s * 0.05, y - s * 0.95, x + s * 0.95, y - s * 0.45, x + s * 0.55, y + s * 0.05)
  elseif name == "ladder" then
    L(x - s * 0.5, y - s, x - s * 0.5, y + s); L(x + s * 0.5, y - s, x + s * 0.5, y + s)
    for k = -1, 1 do L(x - s * 0.5, y + k * s * 0.6, x + s * 0.5, y + k * s * 0.6) end
  elseif name == "shield" then
    love.graphics.polygon("line", x - s * 0.75, y - s * 0.8, x + s * 0.75, y - s * 0.8, x + s * 0.7, y + s * 0.1, x, y + s, x - s * 0.7, y + s * 0.1)
  elseif name == "cross" then
    L(x - s * 0.7, y - s * 0.7, x + s * 0.7, y + s * 0.7); L(x - s * 0.7, y + s * 0.7, x + s * 0.7, y - s * 0.7)
  elseif name == "left" then -- the host goes on toward the keep
    L(x + s * 0.8, y, x - s * 0.7, y); L(x - s * 0.7, y, x - s * 0.15, y - s * 0.55); L(x - s * 0.7, y, x - s * 0.15, y + s * 0.55)
  elseif name == "keep" then
    love.graphics.rectangle("line", x - s * 0.6, y - s * 0.4, s * 1.2, s * 1.3)
    L(x - s * 0.6, y - s * 0.4, x - s * 0.6, y - s * 0.85); L(x, y - s * 0.4, x, y - s * 0.85); L(x + s * 0.6, y - s * 0.4, x + s * 0.6, y - s * 0.85)
  elseif name == "idle" then
    L(x - s * 0.6, y, x + s * 0.6, y)
  end
  love.graphics.setLineWidth(1)
end
Render.kitGlyph = function(_, ...) return glyph(...) end

-- A row of pips with the forecast: have now, after the round. Pips the round takes blink; pips it gives back
-- (a rally) blink gold.
local function fpips(x, y, have, after, max, w, h, gap, host, alpha)
  alpha = alpha or 1
  after = after or have
  local p = pulse()
  for i = 1, max do
    local px = x + (i - 1) * (w + gap)
    HD.rect(px, y + 2, w, h, "100d19", alpha)
    local function full(a)
      if host then HD.grad(px, y, w, h, "60be95", "124033", false, a, a)
      else HD.grad(px, y, w, h, "ff7772", "b42137", false, a, a) end
    end
    if i <= math.min(have, after) then full(alpha)
    elseif i <= have then
      HD.rect(px, y, w, h, "464050", alpha)
      full(alpha * (0.15 + 0.85 * p))
      HD.frame(px - 1, y - 1, w + 2, h + 2, "fff1d6", 1, alpha * (0.35 + 0.65 * p))
    elseif i <= after then
      HD.rect(px, y, w, h, "464050", alpha)
      HD.rect(px, y, w, h, C.gold, alpha * (0.3 + 0.7 * p))
    else
      HD.rect(px, y, w, h, "464050", alpha)
    end
  end
  return max * (w + gap) - gap
end
Render.kitPips = function(_, ...) return fpips(...) end

-- What can change the forecast, as a string: positions, strength, blocks, orders spent, the host's places.
local function sig(b)
  local t = { b.phase, b.round, b.wave, b.points }
  for _, u in ipairs(b.roster) do
    t[#t + 1] = tostring(u.wall) .. ":" .. tostring(u.slot) .. (u.field and "f" or "") .. ":" .. u.health .. ":" ..
      (u.blocks or 0) .. (u.used and "u" or "") .. (u.moved and "m" or "") .. (u.second and (u.second.used and "U" or "s") or "")
  end
  for _, e in ipairs(b.enemies) do
    t[#t + 1] = e.wall .. e.stage .. e.health .. ":" .. tostring(e.ladder) .. tostring(e.ladderAt) .. (e.setBack and "b" or "") .. (e.foreseen and "f" or "")
  end
  for _, w in ipairs(b.walls) do t[#t + 1] = w.hp .. (w.fitting and (w.fitting.id .. w.fitting.charges) or "") end
  for wi in pairs(b.repaired or {}) do t[#t + 1] = "r" .. wi end
  return table.concat(t, "|")
end

-- The forecast, kept until something changes. key and prep: an order to give first (see Board:forecast).
function Render:kitForecast(b, key, prep)
  if b.phase ~= "orders" then return nil end
  local s = sig(b)
  if self.kitFcSig ~= s then self.kitFcSig, self.kitFc = s, {} end
  key = key or ""
  local hit = self.kitFc[key]
  if not hit then
    local f, why = b:forecast(prep)
    hit = { f = f, why = why }
    self.kitFc[key] = hit
  end
  return hit.f, hit.why
end

-- The order the pointer or the held company is about to give, as a forecast key and prep.
function Render:kitOrderPrep(b, action, u, wi)
  if action == "ability" or action == "ability2" then
    if not u then return nil end
    local which = action == "ability2" and 2 or 1
    return action .. ":" .. tostring(u.rid), function(c, m) return c:useAbility(m[u], which) end
  elseif action == "repair" then
    return "repair:" .. wi, function(c) return c:repair(wi) end
  elseif action == "fitting" then
    return "fitting:" .. wi, function(c) return c:useFitting(wi) end
  end
end

function Render:kitMover(ui)
  return ui.held or (ui.drag and ui.drag.kind == "unit" and ui.drag.unit) or nil
end

-- Where the held (or dragged) company would go now: the place under the pointer, or the cursor's.
function Render:kitMoveTarget(b, ui)
  local m = self:kitMover(ui)
  if not m then return nil end
  if ui.drag then
    local p = self.kitHoverPick
    if p and p.kind == "slot" then return m, p.wall, p.slot, p.field or false end
    return m
  end
  return m, ui.bw, ui.bs, ui.bf or false
end

function Render:kitPreview(b, ui)
  if b.phase ~= "orders" or self:boardBusy() then return nil end
  local m, wall, slot, field = self:kitMoveTarget(b, ui)
  if m then
    if wall and b:canMove(m, wall, slot, field) then
      return ("move:%s>%d.%d%s"):format(tostring(m.rid), wall, slot, field and "f" or ""),
        function(c, map) return c:move(map[m], wall, slot, field) end
    end
    return nil
  end
  local p = self.kitHoverPick
  if p and p.kind == "button" then
    return self:kitOrderPrep(b, p.action, b:unitAt(ui.bw, ui.bs, ui.bf), U.clamp(ui.bw or 1, 1, #b.walls))
  end
end

-- A word that went wrong, at the foot of the scene for a moment (main.lua: refused orders, "Esc again").
function Render:kitToast(text, info)
  local t = cap(plain(text)):gsub("([^%.!?])$", "%1.")
  self.kitToastMsg = { text = t, at = love.timer.getTime(), info = info }
end

-- A chip over a unit: glyphs with numbers, centred at cx, its foot at y. items: { glyph, text, colour }.
local function chip(cx, y, items, alpha)
  if #items == 0 then return end
  local w = 10
  for _, it in ipairs(items) do it.w = 26 + (it.text and (HD.width("bold", 19, it.text) + 4) or 0); w = w + it.w end
  local x, h = cx - w / 2, 30
  HD.rect(x, y - h, w, h, "100d1c", 0.92 * alpha)
  HD.frame(x, y - h, w, h, items.rim or "4a3d5c", 1, alpha)
  local tx = x + 5
  for _, it in ipairs(items) do
    glyph(it.glyph, tx + 13, y - h / 2, 9, it.colour, alpha)
    if it.text then HD.text(it.text, tx + 26, y - h + 4, "bold", 19, it.colour, nil, nil, alpha) end
    tx = tx + it.w
  end
end

-- What a unit will do this round, as chip items, from the forecast (and a band's climb, from its intent).
function Render:kitChipItems(b, u, fc)
  local items = {}
  if not fc then return items end
  local ally = u.side == "ally"
  for _, a in ipairs(fc.acts[u] or {}) do
    if not a.now then
      local g = (a.to == "wall" and "axe") or (a.to == "keep" and "keep") or (a.ranged and "bow") or "sword"
      items[#items + 1] = { glyph = g, text = tostring(math.floor(a.amount + 0.5)), colour = ally and C.gold or "ff8a80" }
      break
    end
  end
  if ally then
    if #items == 0 and fc.idle[u] and fc.idle[u].what ~= "push" then items[#items + 1] = { glyph = "idle", colour = "8a8296" } end
    if (fc.blocked[u] or 0) > 0 then items[#items + 1] = { glyph = "shield", colour = C.cream } end
  else
    local it = u.intent
    if fc.foothold[u] then items[#items + 1] = { glyph = "ladder", text = "!", colour = "ff5d55" }
    elseif it and it.climb and u.ladder then items[#items + 1] = { glyph = "ladder", text = tostring(u.ladder), colour = "ffb3a8" }
    elseif it and it.act == "cross" then items[#items + 1] = { glyph = "left", colour = "ffb3a8" } end
  end
  return items
end

local EDGE_SHORT = { ladders = "Edge vs ladders", bowmen = "Edge vs bowmen", hounds = "Edge vs hounds",
                     crossing = "Edge vs the crossing", open = "Edge in the open", wall = "Edge vs walls" }
function Render:kitEdge(b, u)
  if u.side == "ally" and ((u.gear and u.gear.weapon) or (u.drill or 0) >= b.G.board_drill_edge) then return "Edge vs all" end
  local e = u.def.board and u.def.board.edge
  return e and EDGE_SHORT[e] or nil
end

-- What a company does at its place, in a few words: the role, and a warning when the place wastes it.
function Render:kitRole(b, u, wi, slot, field)
  local ladders = b:ladderCount(wi)
  if field then
    if b:unitsIn(wi)[1] ~= u and u then return "Killing ground, behind", "Out of reach.", true end
    return "Killing ground", "Fights the band crossing."
  end
  local ranged = u and R.rangedWeapon(b, u)
  if ranged then
    if slot <= ladders then return ("Ladder %d"):format(slot), "Archers cannot hold a ladder: the band on it will climb.", true end
    return "Archers", "Shoots bowmen first, then the head of the column."
  end
  if slot <= ladders then return slot == 1 and "Vanguard · Ladder 1" or ("Ladder %d"):format(slot), "Fights the band on this ladder." end
  return "Behind the ladders", "Out of reach.", true
end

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
  local fc = self.kitFcNow
  HD.tag(b.tabletop and "A game of siege" or "Fortress defense", 102, 22)
  HD.text(titleCase(w.name), 102, 40, "serif", 32, C.gold)
  local hp = math.floor((self.wallShown and self.wallShown[wi]) or w.hp)
  local max = w.max_hp
  local after = fc and fc.wall[wi] or hp
  local label = ("%d / %d"):format(hp, max)
  HD.text(label, 343, 26, "bold", 23, duel and C.green or C.cream)
  if after < hp then
    local x = 343 + HD.width("bold", 23, label) + 12
    HD.text(("−%d"):format(hp - after), x, 26, "bold", 23, "ff7772")
    if after <= 0 then HD.tag("Breach", x + HD.width("bold", 23, ("−%d"):format(hp - after)) + 12, 31, "ff5d55") end
  end
  local pw = max > 10 and math.max(6, math.floor((196 - (max - 1) * 3) / max)) or 16
  fpips(343, 61, hp, after, max, pw, 11, max > 10 and 3 or 4, duel)
  -- The keep, then the walls as a track (the keep's end on the left); the one shown is lit; a green mark under
  -- each place the host stands, with its bands.
  local n, nw, gap, kw = #b.walls, 45, 18, 70
  local total = kw + gap + n * nw + (n - 1) * gap
  local x0 = 916 - total / 2
  HD.rect(x0, 48, total, 2, "836442")
  local count = {}
  for _, e in ipairs(b.enemies) do if e.health > 0 then count[e.wall] = (count[e.wall] or 0) + 1 end end
  local function host(cx, k)
    if not k then return end
    HD.diamond(cx - 10, 85, 5, C.green)
    HD.text(tostring(k), cx - 1, 76, "bold", 16, C.green)
  end
  local pip = b.G.board_keep_pip
  local keepNow = math.floor((self.keepShown or b.keep.health) / pip + 0.5)
  local keepMax = math.floor(b.keep.max / pip + 0.5)
  local keepAfter = fc and math.floor(fc.keep / pip + 0.5) or keepNow
  HD.rect(x0, 26, kw, 46, "272638"); HD.frame(x0, 26, kw, 46, keepAfter < keepNow and "ff7772" or "806c59", 1)
  glyph("keep", x0 + 16, 50, 9, C.mute)
  HD.text(tostring(keepNow), x0 + 30, 36, "bold", 21, keepNow < keepMax and "ff9990" or C.cream)
  if keepAfter < keepNow then HD.text(("−%d"):format(keepNow - keepAfter), x0 + kw / 2, 76, "bold", 15, "ff7772", "center") end
  host(x0 + kw / 2 + 14, count[n + 1])
  self.kitTrack = {}
  for i = n, 1, -1 do
    local x = x0 + kw + gap + (n - i) * (nw + gap)
    local on = i == wi
    local lost = b.walls[i].lost or b:breached(i)
    local hurt = fc and not lost and fc.wall[i] < b.walls[i].hp
    if on then selPlate(x, 26, nw, 46)
    else HD.rect(x, 26, nw, 46, "272638"); HD.frame(x, 26, nw, 46, hurt and "ff7772" or "806c59", 1) end
    HD.text(tostring(i), x + nw / 2, 36, "bold", 23, on and C.gold or (lost and "6a6170" or "c8bfd0"), "center")
    if lost then HD.rect(x + 8, 49, nw - 16, 2, "b42137") end
    host(x + nw / 2 + 4, count[i])
    self:kitHit(x, 26, nw, 46, { kind = "map", wall = i })
  end
  -- The wave, and the orders left as diamonds (hollow when spent); those an order would spend blink.
  local waves = b.def.waves
  local wave = math.max(1, math.min(waves, b.wave + (b.phase == "deploy" and 1 or 0)))
  HD.text(("Wave %d / %d"):format(wave, waves), 1430, 32, "serif", 32, C.gold, "right")
  HD.rect(1451, 25, 1, 50, "635666")
  HD.tag("Orders", 1477, 26)
  local orders = b.G.board_order_points + (b.leaderOrders or 0)
  local live = (b.phase == "orders" or b.phase == "challenge" or b.phase == "duel") and b.points or 0
  local spend = self.kitSpend or 0
  local p = pulse(9)
  for i = 1, orders do
    local doomed = i <= live and i > live - spend
    HD.diamond(1487 + (i - 1) * 25, 61, 9, doomed and "fff1d6" or C.gold, i <= live, doomed and (0.25 + 0.75 * p) or 1)
  end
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
  local busy = self:boardBusy()
  local fc = self.kitFcNow
  local pick = self.kitHoverPick
  local dt = love.timer.getDelta()
  self.kitPos = self.kitPos or {}
  local mover = not busy and self:kitMover(ui) or nil
  local canPlace = b.phase == "deploy" or b.phase == "orders"
  local w = b.walls[wi]
  local ladders = b:ladderCount(wi)
  -- The places on the wall (and the killing ground): a hit box each; an empty place is a diamond; with a company
  -- held, the places it can go now blink, and nothing else is marked. A ladder's place carries its number.
  local function place(s, field)
    local x, y = self:kitSlotXY(b, wi, s, field)
    local h = field and w.field or w
    local here = h.slots[s]
    self:kitHit(x - (field and 56 or 70), y - 120, field and 112 or 140, 150, { kind = "slot", wall = wi, slot = s, field = field })
    if not field and s <= ladders then
      HD.rect(x - 17, y + 30, 34, 26, "100d1c", 0.85); HD.frame(x - 17, y + 30, 34, 26, "4a3d5c", 1, 0.85)
      glyph("ladder", x - 7, y + 43, 8, "c8bfd0", 0.9)
      HD.text(tostring(s), x + 4, y + 32, "bold", 17, "c8bfd0", nil, nil, 0.9)
    end
    if not canPlace or busy then return end
    local cursor = ui.bs == s and (ui.bf or false) == field and ui.bw == wi
    if mover then
      if here ~= mover and b:canMove(mover, wi, s, field) then
        local p = pulse()
        if here then
          HD.col(C.gold, 0.35 + 0.55 * p); love.graphics.setLineWidth(3)
          love.graphics.ellipse("line", x, y - 2, 46, 12); love.graphics.setLineWidth(1)
        else HD.diamond(x, y - 14, 10, C.gold, true, 0.35 + 0.55 * p) end
      elseif not here then HD.diamond(x, y - 14, 6, "6a6170", false, 0.5) end
    elseif not here then
      if cursor then HD.diamond(x, y - 14, 13, C.gold, true, 0.25 + 0.2 * pulse(4)) end
      HD.diamond(x, y - 14, 9, C.gold, false, cursor and 1 or 0.55)
    end
  end
  for s = 1, w.size do place(s, false) end
  if w.field then for s = 1, w.field.size do place(s, true) end end
  table.sort(list, function(p, q) return p.y < q.y end)
  local at = {}
  -- A move held over a place it may take: the company (and the one it swaps with) shown where they would stand.
  local ghost, legal = {}, false
  if mover then
    local _, mw, ms, mf = self:kitMoveTarget(b, ui)
    legal = mw and b:canMove(mover, mw, ms, mf) or false
    if legal and mw == wi then
      local gx, gy = self:kitSlotXY(b, wi, ms, mf)
      ghost[mover] = { x = gx, y = gy }
      local other = b:unitAt(mw, ms, mf)
      if other and mover.wall == wi then
        local ox, oy = self:kitSlotXY(b, wi, mover.slot, mover.field)
        ghost[other] = { x = ox, y = oy }
      end
    end
  end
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
      local lifted = u == mover and not ui.drag
      if ghost[u] then alpha = alpha * 0.25 elseif u == mover then alpha = alpha * 0.55 end
      at[u] = ghost[u] or { x = x, y = y }
      if u == sel and not busy then -- the one picked: a gold ring at its feet
        HD.col(C.sel, 0.9); love.graphics.setLineWidth(3)
        love.graphics.ellipse("line", x, y - 2, 44, 11); love.graphics.setLineWidth(1)
      end
      self:kitFigure(u, x, y - (lifted and 14 or 0), 3, { strike = lunge ~= nil, hit = self.boardFlash[u] ~= nil, alpha = alpha })
      if u.side ~= "ally" then self:kitHit(x - 50, y - 100, 100, 130, { kind = "band", unit = u }) end
      -- the pips under it, on a dark plate; a gold rim on the one acting, a red one on the one struck
      local have = math.max(0, math.ceil(shown / b:pipSize(u) - 1e-9))
      local after = (fc and not busy and fc.hp[u]) or have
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
        fpips(bx + 6, by + 5 + r * 11, math.max(0, math.min(n, have - r * per)), math.max(0, math.min(n, after - r * per)),
          n, 9, 8, 3, u.side ~= "ally", alpha)
      end
      if u.wounded and u.side == "ally" then HD.text("Wounded", x, by + rows * 11 + 12, "bold", 15, "ff9990", "center", 1, alpha) end
      if p.foot and self:stageOf(u) == "foot" then
        local ty = by + rows * 11 + 12
        HD.rect(x - 17, ty, 34, 24, "100d1c", 0.85 * alpha); HD.frame(x - 17, ty, 34, 24, "4a3d5c", 1, 0.85 * alpha)
        glyph("ladder", x - 7, ty + 12, 7, "c8bfd0", 0.9 * alpha)
        HD.text(tostring(p.foot), x + 4, ty + 2, "bold", 16, "c8bfd0", nil, nil, 0.9 * alpha)
      end
      -- Over its head: what it will do this round, and whether it breaks.
      if fc and not busy and have > 0 and not ghost[u] then
        local items = self:kitChipItems(b, u, fc)
        local top = y - 104
        if after <= 0 then
          if u.side == "ally" then
            local p = pulse()
            local tw = HD.width("bold", 17, "BREAKS", 2) + 22
            HD.rect(x - tw / 2, top - 64, tw, 28, "3a0d14", 0.92)
            HD.frame(x - tw / 2, top - 64, tw, 28, "ff5d55", 2, 0.4 + 0.6 * p)
            HD.tag("Breaks", x, top - 59, "ff5d55", "center")
          else items[#items + 1] = { glyph = "cross", colour = C.gold } end
        end
        chip(x, top, items, alpha)
      end
      if u.side == "ally" and b.phase == "orders" and u.moved and not busy then
        HD.text("Moved", x, by + rows * 11 + (u.wounded and 30 or 12), "bold", 15, C.mute, "center", 1, alpha)
      end
    end
  end
  if more > 0 then
    HD.rect(1040, GROUND_Y - 60, 64, 36, "100d1c", 0.9); HD.frame(1040, GROUND_Y - 60, 64, 36, "4a3d5c", 1)
    HD.text("+" .. more, 1072, GROUND_Y - 54, "bold", 20, C.green, "center")
  end
  -- Lines from the units in question to what they strike: the band or company pointed at, or the one picked.
  if fc and not busy then
    local focus = (pick and pick.kind == "band" and pick.unit) or (pick and pick.kind == "slot" and b:unitAt(pick.wall, pick.slot, pick.field))
      or (pick and pick.kind == "card" and pick.unit) or sel
    if focus and at[focus] then
      local moreAt = more > 0 and { x = 1072, y = GROUND_Y + 50 } or nil -- bands beyond the scene: from their "+N"
      local function line(from, to, amount, colour)
        local a = at[from] or (from.side ~= "ally" and from.wall == wi and moreAt) or nil
        local tx, ty
        if to == "wall" then tx, ty = 486, WALL_Y + 70
        elseif to ~= "keep" and at[to] then tx, ty = at[to].x, at[to].y - 60 end
        if not (a and tx) then return end
        local sx, sy = a.x, a.y - 110
        local mx, my = (sx + tx) / 2, math.min(sy, ty) - 40
        local pts = {}
        for i = 0, 16 do
          local t = i / 16
          pts[#pts + 1] = (1 - t) ^ 2 * sx + 2 * (1 - t) * t * mx + t * t * tx
          pts[#pts + 1] = (1 - t) ^ 2 * sy + 2 * (1 - t) * t * my + t * t * ty
        end
        HD.col("0c0a19", 0.6); love.graphics.setLineWidth(5); love.graphics.line(pts)
        HD.col(colour, 0.95); love.graphics.setLineWidth(2.5); love.graphics.line(pts)
        love.graphics.setLineWidth(1)
        love.graphics.circle("fill", tx, ty, 5)
      end
      for u, acts in pairs(fc.acts) do
        for _, a in ipairs(acts) do
          if not a.now and (u == focus or a.to == focus) then
            line(u, a.to, a.amount, u.side == "ally" and C.gold or "ff6f66")
            break
          end
        end
      end
    end
  end
  -- The company held: its ghost where it would go (and the one it swaps with), and the keys.
  if mover then
    for u, g in pairs(ghost) do
      self:kitFigure(u, g.x, g.y, 3, { alpha = 0.85 })
      if fc then chip(g.x, g.y - 104, self:kitChipItems(b, u, fc), 1) end
    end
    if not ghost[mover] then
      local _, mw, ms, mf = self:kitMoveTarget(b, ui)
      local gx, gy
      if ui.drag and self.kitHover then gx, gy = self.kitHover[1], self.kitHover[2] + 50
      elseif mw == wi and ms and not (mw == mover.wall and ms == mover.slot and mf == (mover.field or false)) then gx, gy = self:kitSlotXY(b, wi, ms, mf) end
      if gx then
        self:kitFigure(mover, gx, gy, 3, { alpha = 0.35 })
        if not ui.drag then glyph("cross", gx, gy - 50, 14, "ff5d55", 0.9) end
      end
    end
    if not ui.drag then
      notice(560, 186, { { text = short(mover), face = "serif", size = 22, colour = C.gold },
                         { text = "Enter  place", face = "sans", size = 19, colour = C.cream, gap = 26 },
                         { text = "Esc  cancel", face = "sans", size = 19, colour = C.cream, gap = 22 } })
    end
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
  -- A refused order, or "Esc again", for a moment.
  local t = self.kitToastMsg
  if t then
    t.round = t.round or b.round
    local age = love.timer.getTime() - t.at
    if age > 1.8 or t.round ~= b.round or busy then self.kitToastMsg = nil
    else
      notice(560, (mover and not ui.drag) and 246 or 186, { { text = t.text, face = "sans", size = 22, colour = t.info and C.cream or "ffb3a8" } })
    end
  end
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
    local mover = self:kitMover(ui)
    local picked = (mover and mover == u) or (not mover and sel == u)
    local alive = u.health > 0
    local a = alive and 1 or 0.4
    if picked then selPlate(x, y, cw, h) else HD.rect(x, y, cw, h, "231f31", a); HD.frame(x, y, cw, h, "514658", 1, a) end
    local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    local max = b:maxPips(u)
    local fc = not self:boardBusy() and self.kitFcNow
    local after = (fc and fc.hp[u]) or have
    if fc and alive and after <= 0 then HD.frame(x - 2, y - 2, cw + 4, h + 4, "ff5d55", 2, 0.4 + 0.6 * pulse()) end
    if cw >= 210 then
      self:kitPortrait(u, x + 14, y + 21, 80, 84, a)
      HD.text(short(u), x + 105, y + 33, "serif", 26, C.gold, nil, nil, a)
      local per = math.min(max, math.max(4, math.floor((cw - 120) / 12)))
      for r = 0, math.ceil(max / per) - 1 do
        local k = math.min(per, max - r * per)
        fpips(x + 105, y + 82 + r * 14, math.max(0, math.min(k, have - r * per)), math.max(0, math.min(k, after - r * per)), k, 9, 11, 3, false, a)
      end
    else
      self:kitPortrait(u, x + (cw - 60) / 2, y + 8, 60, 62, a)
      HD.text(short(u), x + cw / 2, y + 74, "serif", 20, C.gold, "center", nil, a)
      local per = math.min(max, math.max(3, math.floor((cw - 16) / 9)))
      local pw = HD.pipsWidth(per, 6, 3)
      for r = 0, math.min(1, math.ceil(max / per) - 1) do
        local k = math.min(per, max - r * per)
        fpips(x + (cw - pw) / 2, y + 104 + r * 10, math.max(0, math.min(k, have - r * per)), math.max(0, math.min(k, after - r * per)), k, 6, 8, 3, false, a)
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
  if b.phase == "orders" and not busy then HD.tag(("Round %d"):format(math.max(1, b.round - (self.waveRound or 1) + 1)), px + pw, y, C.mute, "right") end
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
  local mover = not busy and self:kitMover(ui)
  local u = mover or b:unitAt(ui.bw, ui.bs, ui.bf)
  local wi = U.clamp(ui.bw or 1, 1, #b.walls)
  local wall = b.walls[wi]
  local fc = not busy and self.kitFcNow or nil
  local have, after = 0, 0
  if u then
    self:kitPortrait(u, px, y, 96, 96, u.health > 0 and 1 or 0.4)
    HD.text(short(u), px + 116, y + 4, "serif", 40, C.gold)
    HD.text(cap(u.recruit.title or u.def.name), px + 116, y + 62, "sans", 22, C.body)
    y = y + 112
    have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    after = (fc and fc.hp[u]) or have
    local max = b:maxPips(u)
    local per = math.min(max, 20)
    for r = 0, math.ceil(max / per) - 1 do
      local k = math.min(per, max - r * per)
      fpips(px, y + r * 16, math.max(0, math.min(k, have - r * per)), math.max(0, math.min(k, after - r * per)), k, 16, 11, 4)
    end
    y = y + math.ceil(max / per) * 16 + 12
    if u.second then
      HD.text("Second: " .. u.second.name, px, y - 4, "sans", 18, C.mute)
      y = y + 22
    end
  else
    local title = ui.bf and "The killing ground" or (ui.bs <= b:ladderCount(wi) and ("Ladder %d"):format(ui.bs) or "An empty place")
    HD.text(title, px, y, "serif", 34, C.gold)
    y = y + 56
  end
  HD.rect(px, y, pw, 1, C.rule)
  y = y + 18
  -- Its place, its traits, and (in a wave) what it does this round and what it takes.
  if wall then
    local role, line, warn = self:kitRole(b, u, wi, ui.bs, ui.bf or false)
    if mover then
      local _, mw, ms, mf = self:kitMoveTarget(b, ui)
      local ok, cost = false, nil
      if mw then ok, cost = b:canMove(mover, mw, ms, mf) end
      local other = ok and b:unitAt(mw, ms, mf)
      if ok then
        role, line, warn = self:kitRole(b, mover, mw, ms, mf)
        role = (other and ("Swap with %s"):format(short(other)) or "Move") .. "  ·  " .. role
          .. (cost and cost > 0 and ("  ·  %d order%s"):format(cost, cost == 1 and "" or "s") or "")
      elseif cost ~= "already there" then
        role, line, warn = "Cannot go there", cap(tostring(cost or "Choose a place")):gsub("([^%.])$", "%1."), true
      else
        role, line, warn = self:kitRole(b, mover, mover.wall, mover.slot, mover.field or false)
      end
    end
    local traits = { role }
    if u and b:armoured(u) then traits[#traits + 1] = "Armoured" end
    if u then local et = self:kitEdge(b, u); if et then traits[#traits + 1] = et end end
    if u and u.wounded then traits[#traits + 1] = "Wounded" end
    if u then y = y + HD.para(table.concat(traits, "  ·  "):upper(), px, y, pw, "bold", 15, C.gold, 1.5) + 8 end
    if not u then
      if not ui.bf and ui.bs <= b:ladderCount(wi) then line, warn = "Empty: the band on this ladder will climb.", true
      else line, warn = "Empty.", false end
    end
    if u and fc then
      -- Out: the blow it strikes, or why it waits.
      local out
      for _, a in ipairs(fc.acts[u] or {}) do if not a.now then out = a; break end end
      if out then
        glyph(out.ranged and "bow" or "sword", px + 11, y + 13, 10, C.gold)
        local tgt = type(out.to) == "table" and b:bandName(out.to) or tostring(out.to)
        HD.text(tgt, px + 32, y, "sans", 22, C.body)
        HD.text(("−%d"):format(out.amount), px + pw, y, "bold", 22, C.gold, "right")
        y = y + 32
      elseif fc.idle[u] and fc.idle[u].what ~= "push" then
        glyph("idle", px + 11, y + 13, 10, "8a8296")
        local why = plain(fc.idle[u].text or ""):gsub("^.-:%s*", ""):gsub("%.$", "")
        HD.text(cap(why), px + 32, y, "sans", 22, C.mute)
        y = y + 32
      end
      -- In: what the round takes from it.
      if after <= 0 and have > 0 then
        glyph("cross", px + 11, y + 13, 9, "ff5d55")
        HD.text(u.recruit.solitary and "Falls" or "Breaks", px + 32, y, "bold", 22, "ff5d55")
        HD.text(("−%d"):format(have), px + pw, y, "bold", 22, "ff5d55", "right")
        y = y + 32
      elseif after < have then
        glyph("sword", px + 11, y + 13, 9, "ff9990")
        HD.text("Takes", px + 32, y, "sans", 22, C.body)
        HD.text(("−%d"):format(have - after), px + pw, y, "bold", 22, "ff7772", "right")
        y = y + 32
      elseif after > have then
        HD.text("Gains", px + 32, y, "sans", 22, C.body)
        HD.text(("+%d"):format(after - have), px + pw, y, "bold", 22, C.gold, "right")
        y = y + 32
      end
      if warn then y = y + HD.para(line, px, y, pw, "sans", 20, "ffb3a8") + 6 end
      y = y + 10
    else
      y = y + HD.para(line, px, y, pw, "sans", 21, warn and "ffb3a8" or C.mute) + 16
    end
  end
  -- Order cards: what it costs, its key, and why not when it cannot be given now.
  local function order(title, text, cost, key, action, why)
    local th = HD.paraHeight(text, pw - 30, "sans", 20)
    local h = 26 + 32 + th
    if y + h > bottom - 8 then return end
    local spent = why ~= nil
    local a = spent and 0.45 or 1
    local live = action and not spent
    card(px, y, pw, h, live and hover(px, y, pw, h), a)
    HD.text(title, px + 15, y + 10, "serif", 26, C.gold, nil, nil, a)
    local chip = why or (cost == 0 and "Free") or (cost == 1 and "1 order" or ("%d orders"):format(cost))
    local kx = px + pw - 15
    if key and not spent then kx = kx - HD.kbd(key, kx, y + 11, C.cream, "right") - 14 end
    HD.tag(chip, kx, y + 19, spent and "ffb3a8" or C.gold, "right", 15)
    HD.para(text, px + 15, y + 50, pw - 30, "sans", 20, C.body, nil, nil, a)
    if live then self:kitHit(px, y, pw, h, { kind = "button", action = action }) end
    y = y + h + 12
  end
  -- Why an order cannot be given now: spent, short of orders, or (from the forecast) nothing to do.
  local function whyNot(action, cost, used)
    if used then return "Used" end
    if b.points < cost then return ("Need %d"):format(cost) end
    local key, prep = self:kitOrderPrep(b, action, u, wi)
    if key then
      local f, why = self:kitForecast(b, key, prep)
      if not f then return why and (why:match("^nobody") and "No target" or why:match("^no enemy") and "No target"
        or why:match("whole") and "Whole" or why:match("already") and "Used" or "Not now") or "Not now" end
    end
  end
  if not busy and b.phase == "orders" and u and u.recruit.ability then
    local ab = b.D.abilities[u.recruit.ability]
    order(ab.name, ab.text, ab.cost, "A", "ability", whyNot("ability", ab.cost, u.used))
  end
  if not busy and b.phase == "orders" and u and u.second and u.second.recruit.ability then
    local ab = b.D.abilities[u.second.recruit.ability]
    order(("%s: %s"):format(short(u.second), ab.name), ab.text, ab.cost, "S", "ability2", whyNot("ability2", ab.cost, u.second.used))
  end
  if not busy and b.phase == "deploy" and u and not u.recruit.solitary then
    local text = u.second and "Pips, orders and fate shared. S: the next company, or none."
      or ("Another company joins %s's: pips, orders and fate shared."):format(short(u))
    order(u.second and "Second: " .. short(u.second) or "Take a second", text, 0, "S", "second")
  end
  local f = wall and not ui.bf and wall.fitting
  if f and f.def.effect and not busy and b.phase == "orders" then
    order(("%s  %d/%d"):format(f.def.name, f.charges, f.def.charges), (f.def.text:gsub("^Order: ", "")), f.def.cost, "O",
      "fitting", f.charges <= 0 and "Empty" or whyNot("fitting", f.def.cost, false))
  elseif b.phase == "deploy" and wall and not ui.bf and #b.stock > 0 and not busy then
    local kinds = {}
    for _, id in ipairs(U.keys(b.D.fittings)) do if b:fittingsFree(id, wi) > 0 then kinds[#kinds + 1] = b.D.fittings[id].name end end
    table.sort(kinds)
    local text = f and f.def.text:gsub("^Order: ", "") or (#kinds > 0 and ("F: " .. table.concat(kinds, ", ") .. ".") or "None left.")
    order(f and ("Fitting: " .. f.def.name) or "Fitting: none", text, 0, "F", "cycle_fitting")
  end
  if not busy and b.phase == "orders" and wall and not ui.bf and not wall.lost and wall.hp < wall.max_hp then
    order("Mend the wall", ("+%d to the wall."):format(b.G.board_repair), b.G.board_repair_cost, "M", "repair",
      (b.repaired and b.repaired[wi]) and "Used" or whyNot("repair", b.G.board_repair_cost, false))
  end
  -- The band pointed at, or the head of the column at this wall.
  local top, foot, ground = {}, {}, {}
  if wall then top, foot, ground = b:column(wi) end
  local e = (busy and self.beat and ((self.beat.target and self.beat.target.side ~= "ally" and self.beat.target)
    or (self.beat.actor and self.beat.actor.side ~= "ally" and self.beat.actor))) or top[1] or foot[1] or ground[1]
  if hot and self.kitHoverPick and self.kitHoverPick.kind == "band" then e = self.kitHoverPick.unit end
  if e and e.health > 0 and (b.phase == "orders" or b.phase == "deploy") then
    local st = self:stageOf(e)
    local where = (st == "wall" and "On the wall") or (st == "foot" and ("Ladder %d"):format(e.ladderAt or 1)) or "In the column"
    local behind = #top + #foot + #ground - 1
    local what = b:bandName(e) .. (b:armoured(e) and "  ·  Armoured" or "") .. (e.champion and ("  ·  " .. e.champion) or "")
    local intent = self:intentWords(b, e) or (st == "ground" and "Comes on up the pass.") or ""
    intent = intent ~= "" and cap(intent):gsub("([^%.])$", "%1.") or ""
    local h = 26 + 28 + HD.paraHeight(what, pw - 30, "sans", 21) + (intent ~= "" and HD.paraHeight(intent, pw - 30, "sans", 21) + 4 or 0)
    if y + h <= bottom - 8 then
      card(px, y, pw, h, false)
      HD.tag(where .. (behind > 0 and ("  ·  %d behind"):format(behind) or ""), px + 15, y + 15, C.green, nil, 15)
      local yy = y + 42
      yy = yy + HD.para(what, px + 15, yy, pw - 30, "sans", 21, C.body)
      if intent ~= "" then HD.para(intent, px + 15, yy + 4, pw - 30, "sans", 21, "ffb3a8") end
      y = y + h + 12
    end
  end
  -- The main button, and the keys under it.
  local label = busy and "Next" or (b.phase == "deploy" and (b.wave == 0 and "Begin wave" or "Next wave"))
    or (b.phase == "orders" and "Fight") or ((b.phase == "won" or b.phase == "lost") and (b.inRun and "Continue" or "Again")) or nil
  if label then
    local bx, by, bw, bh = px, 757, pw + 2, 76
    local action = (b.phase == "won" or b.phase == "lost") and not busy and "end" or "go"
    local ready = b.phase == "orders" and not busy and b.points <= 0
    if ready then HD.frame(bx - 4, by - 4, bw + 8, bh + 8, C.sel, 2, 0.3 + 0.7 * pulse(5)) end
    goldButton(bx, by, bw, bh, label, (action == "end" and not b.inRun) and "R" or "Space", hover(bx, by, bw, bh))
    self:kitHit(bx, by, bw, bh, { kind = "button", action = action })
  end
  local hint = busy and "Space  faster      Enter  skip the round"
    or (b.tabletop and "Esc   Leave the game") or (b.inRun and "Tab  next company      Esc  leave" or "Tab  next company      R  restart      Esc  title")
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
  -- The round as it stands, and as it would be with the order pointed at (or the move held) given.
  self.kitFcNow, self.kitSpend = nil, nil
  if b.phase == "orders" and not self:boardBusy() then
    local base = self:kitForecast(b)
    local key, prep = self:kitPreview(b, ui)
    local pv = key and self:kitForecast(b, key, prep)
    self.kitFcNow = pv or base
    if pv and pv.points then self.kitSpend = b.points - pv.points end
  end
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

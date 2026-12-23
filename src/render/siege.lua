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

-- The kit's figures (art/siege/cast, 32 px): by recruit (when they have no prologue figure), by champion.
local CAST = { tam = "Osric", mirel = "Freawyn-bow", aldo = "Garmund", hesk = "Ealhstan" }
local CAST_STRIKE = { mirel = "Freawyn-lunge" }
local CHAMPION = { ["Hama Sixfingers"] = { idle = "Hama-guard", strike = "Hama-charge" } }
local function castImage(name) return name and HD.image("art/siege/cast/" .. name .. ".png") or nil end

-- The men in the ranks, from Erik's crowd (data/crowd.lua, art/crowd), by the kind of unit (2026-12-15): the keep's
-- blue for our companies (the militia and the burned villagers are folk), the clans' red and furs for the host.
-- Each company and band draws its own men from its pool, so no two bands of a kind look the same.
local CROWD_POOL = {
  infantry_company = { "Spear-Watch", "Shield-Sentry", "Spear-Veteran", "Shield-Guard" },
  archer_company = { "Bow-Scout", "Bow-Warden" },
  militia_company = { "Man-Porter", "Man-Crofter", "Spear-Watch", "Man-Beggar" },
  guard_company = { "Sword-Recruit", "Shield-Guard", "Sword-Captain", "Shield-Sentry" },
  axe_company = { "Axe-Forester", "Axe-Sergeant" },
  hunter_company = { "Bow-Warden", "Bow-Scout" },
  burned_company = { "Man-Beggar", "Woman-Weaver", "Man-Porter", "Woman-Forager" },
  host_spearman = { "Clan-Spear-Rider", "Clan-Shield-Wolf", "Clan-Spear-Elder", "Clan-Shield-Bear" },
  host_axeman = { "Clan-Sword-Guard", "Clan-Shield-Bear", "Clan-Sword-Chief", "Clan-Shield-Wolf" },
  host_bowman = { "Clan-Bow-Stalker", "Clan-Sling-Runner", "Clan-Bow-Raider", "Clan-Sling-Veteran" },
}
-- The jth man of u (0 is the first): a crowd id, the same every frame for that unit.
function Render:kitCrowdId(u, j)
  local pool = CROWD_POOL[u.kind]
  if not pool or u.champion then return nil end
  self.kitSeeds = self.kitSeeds or setmetatable({}, { __mode = "k" })
  if not self.kitSeeds[u] then
    self.kitSeedNext = (self.kitSeedNext or 0) + 1
    self.kitSeeds[u] = self.kitSeedNext
  end
  return pool[(self.kitSeeds[u] + j - 1) % #pool + 1]
end

function Render:kitReady() return HD.image("art/siege/Siege.png") ~= nil end

local function short(u) return u.recruit and (u.recruit.short or u.name:match("^%S+")) or u.name end
local function titleCase(s) return (tostring(s or ""):gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end)) end
local function cap(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
local function plain(t) return (tostring(t or ""):gsub("{%w+}", "")) end

---------------------------------------------------------------------------
-- Figures
---------------------------------------------------------------------------
-- The picture for a unit, and the frame in it (a quad, or nil for a picture that is one figure):
--   our captains in the figures they wear in the prologue (data/tiles.lua TL.drawn32, art/people32: side on,
--     standing, or the first stride for a blow), so the war board and the walk are one look (2026-12-15);
--   a champion in the kit's own figure (art/siege/cast);
--   anyone else, and a crowd id when given, as a man from Erik's crowd (kitCrowdId): the host's bands and the
--     companies with no figure of their own. Nil when there is none (then the 16 px sheets stand in).
function Render:kitQuad(key, col, row, img)
  self.kitQuads = self.kitQuads or {}
  local q = self.kitQuads[key]
  if not q then
    q = love.graphics.newQuad(col * 32, row * 32, 32, 32, img:getDimensions())
    self.kitQuads[key] = q
  end
  return q
end
function Render:kitFigureImage(u, strike, crowdId)
  if not crowdId then
    if u.side == "ally" then
      local TL = require("data.tiles")
      local file = TL.drawn32 and TL.drawn32[u.rid]
      local img = file and HD.image("art/people32/" .. file .. ".png")
      if img then
        local col = strike and 1 or 0
        return img, self:kitQuad("p32" .. file .. col, col, 1, img)
      end
      local cast = castImage(strike and CAST_STRIKE[u.rid] or CAST[u.rid])
      if cast then return cast end
    end
    if u.champion then
      if CHAMPION[u.champion] then return castImage(CHAMPION[u.champion][strike and "strike" or "idle"]) end
      return nil
    end
    crowdId = self:kitCrowdId(u, 0)
  end
  local img = crowdId and HD.image("art/crowd/" .. crowdId .. ".png")
  if not img then return nil end
  -- facing the enemy: ours look right, the host left; standing (row 8: right is column 1, left 3), or for a blow
  -- the run's first frame (rows 5 and 7)
  local face = u.side == "ally" and 1 or 3
  local row, col = 8, face
  if strike then row, col = face + 4, 0 end
  return img, self:kitQuad("c" .. crowdId .. row .. col, col, row, img)
end
-- The unit's man as one of the ten (src/chars48.lua), or nil: its captain by recruit, a man in the ranks by crowd id.
local C48 = require("src.chars48")
function Render:kit48(u, crowdId)
  if not crowdId and u.side == "ally" then
    local name = C48.recruit[u.rid]
    if name then return C48.has(name) and name or nil end
    local TL = require("data.tiles")
    if (TL.drawn32 and TL.drawn32[u.rid]) or CAST[u.rid] then return nil end
  end
  if not crowdId then
    if u.champion then return nil end
    crowdId = self:kitCrowdId(u, 0)
  end
  return C48.has(crowdId) and crowdId or nil
end
local function drawFig(img, quad, ...)
  if quad then love.graphics.draw(img, quad, ...) else love.graphics.draw(img, ...) end
end

-- One figure with its feet at (x, y), z kit pixels to an art pixel (3 on the wall, 7 in a duel).
-- o: strike, hit (a flash), alpha, rot (fallen), dim, crowd (draw this crowd id, one of u's men).
function Render:kitFigure(u, x, y, z, o)
  o = o or {}
  local a = o.alpha or 1
  local name = self:kit48(u, o.crowd)
  if name then
    -- side on: ours look right, the host left. o.age: seconds into the blow, the hit or the fall.
    local side, z48 = u.side == "ally" and "right" or "left", C48.scale(z)
    local function draw48(r, g, b2, al, dy)
      love.graphics.setColor(r, g, b2, al)
      if o.fall then C48.play(name, "collapse", o.fall, side, x, y + dy, z48)
      elseif o.swing and C48.play(name, "attack", o.swing, side, x, y + dy, z48) then return
      elseif o.struck and C48.play(name, "hit", o.struck, side, x, y + dy, z48) then return
      elseif o.braced then C48.play(name, "brace", o.braced, side, x, y + dy, z48)
      else C48.walk(name, side, o.march, x, y + dy, z48) end
    end
    if not o.fall then draw48(0.04, 0.03, 0.1, 0.55 * a, 4) end
    local v = o.dim or 1
    draw48(v, v, v, a, 0)
    return
  end
  local img, quad = self:kitFigureImage(u, o.strike, o.crowd)
  local function draw(r, g, b2, al, dx, dy)
    love.graphics.setColor(r, g, b2, al)
    if img then
      if o.rot then drawFig(img, quad, x + dx, y + dy, o.rot, z, z, 16, 32)
      else drawFig(img, quad, math.floor(x - 16 * z + dx), math.floor(y - 32 * z + dy), 0, z, z) end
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
    local img, quad = self:kitFigureImage(u)
    love.graphics.setColor(1, 1, 1, alpha)
    local name = self:kit48(u)
    if name then
      local z = math.max(1, math.floor(w / 32))
      C48.walk(name, "down", nil, x + w / 2, y + 44 * z, z)
    elseif img then
      local z = w * 1.4 / 32
      drawFig(img, quad, x + (w - 32 * z) / 2, y, 0, z, z)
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
  local step = n > 1 and math.min(122, 366 / (n - 1)) or 0
  return 431 - (s - 1) * step, WALL_Y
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
        list[#list + 1] = { u = e, x = 598 + (k - 1) * 121, y = GROUND_Y, foot = k }; nF = math.max(nF, k)
      else
        local x = math.max(gx, 598 + nF * 121) + nG * 121
        if x <= 990 then list[#list + 1] = { u = e, x = x, y = GROUND_Y, reserve = nG == 0 }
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
    local word = ("−%d %s"):format(hp - after, after <= 0 and "breach" or "forecast")
    HD.text(word, x + 8, 26, "sans", 23, "ff9982")
  end
  local pw = max > 10 and math.max(6, math.floor((196 - (max - 1) * 3) / max)) or 16
  fpips(343, 61, hp, after, max, pw, 11, max > 10 and 3 or 4, duel)
  -- The keep, then the walls as a track (the keep's end on the left); the one shown is lit; a green mark under
  -- each place the host stands, with its bands.
  local n, nw, gap, kw = #b.walls, 45, 18, 98
  local total = kw + gap + n * nw + (n - 1) * gap
  local x0 = 916 - total / 2
  HD.rect(x0, 48, total, 2, "836442")
  local count = {}
  for _, e in ipairs(b.enemies) do if e.health > 0 then count[e.wall] = (count[e.wall] or 0) + 1 end end
  local function host() end
  local pip = b.G.board_keep_pip
  local keepNow = math.floor((self.keepShown or b.keep.health) / pip + 0.5)
  local keepMax = math.floor(b.keep.max / pip + 0.5)
  local keepAfter = fc and math.floor(fc.keep / pip + 0.5) or keepNow
  HD.rect(x0, 26, kw, 46, "272638"); HD.frame(x0, 26, kw, 46, keepAfter < keepNow and "ff7772" or "806c59", 1)
  HD.text("Keep " .. keepNow, x0 + kw / 2, 37, "bold", 20, keepNow < keepMax and "ff9990" or "d1c9db", "center")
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
    HD.diamond(1493 + (i - 1) * 31, 58, 11, doomed and "fff1d6" or C.gold, i <= live, doomed and (0.25 + 0.75 * p) or 1)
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

-- A small boxed label (the First Wall kit: bold 15 px, letter-spaced, on #110f20 with a bronze rim), centred
-- at cx, its top at y. Returns its width.
local function tagBox(cx, y, text, colour, rim, alpha, minw, diamond)
  alpha = alpha or 1
  local tw = HD.width("bold", 15, text, 1) + (diamond and 20 or 0)
  local w = math.max(minw or 96, tw + 16)
  HD.rect(cx - w / 2, y, w, 28, "110f20", 0.93 * alpha)
  HD.frame(cx - w / 2, y, w, 28, rim or "997149", 1, alpha)
  local tx = cx - tw / 2
  if diamond then HD.diamond(tx + 5, y + 14, 5, colour or C.gold, true, alpha); tx = tx + 20 end
  HD.text(text, tx, y + 6, "bold", 15, colour or C.gold, nil, 1, alpha)
  return w
end

-- A company's place, in the kit's short form: BOW, L1..L3, KG (the killing ground), BACK.
function Render:kitCode(b, u, wi, slot, field)
  if field then return "KG" end
  if slot <= b:ladderCount(wi) then return "L" .. slot end
  if u and R.rangedWeapon(b, u) then return "BOW" end
  return "BACK"
end

-- The blow a unit strikes this round, from the forecast (the round's, not an order's own), or nil.
local function blowOf(fc, u)
  for _, a in ipairs(fc and fc.acts[u] or {}) do if not a.now then return a end end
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
  local fc = not busy and self.kitFcNow or nil
  local pick = self.kitHoverPick
  local dt = love.timer.getDelta()
  self.kitPos = self.kitPos or {}
  local mover = not busy and self:kitMover(ui) or nil
  local canPlace = b.phase == "deploy" or b.phase == "orders"
  local w = b.walls[wi]
  local report = bt and bt.type == "cut" and bt.cut
  -- The places: a hit box each; an empty one a diamond; with a company held, the places it can take blink.
  local function place(s, field)
    local x, y = self:kitSlotXY(b, wi, s, field)
    local h = field and w.field or w
    local here = h.slots[s]
    self:kitHit(x - (field and 56 or 61), y - 130, field and 112 or 122, 160, { kind = "slot", wall = wi, slot = s, field = field })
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
      tagBox(x, y - 128, self:kitCode(b, nil, wi, s, field), cursor and C.gold or "8f8296", cursor and C.gold or "5a4a5e", 0.9, 60)
    end
  end
  for s = 1, w.size do place(s, false) end
  if w.field then for s = 1, w.field.size do place(s, true) end end
  table.sort(list, function(p, q) return p.y < q.y end)
  local at = {}
  -- A move held over a place it may take: the company (and the one it swaps with) shown where they would stand.
  local ghost = {}
  if mover then
    local _, mw, ms, mf = self:kitMoveTarget(b, ui)
    if mw and b:canMove(mover, mw, ms, mf) and mw == wi then
      local gx, gy = self:kitSlotXY(b, wi, ms, mf)
      ghost[mover] = { x = gx, y = gy, slot = ms, field = mf }
      local other = b:unitAt(mw, ms, mf)
      if other and mover.wall == wi then
        local ox, oy = self:kitSlotXY(b, wi, mover.slot, mover.field)
        ghost[other] = { x = ox, y = oy, slot = mover.slot, field = mover.field or false }
      end
    end
  end
  -- A company's label over its head: its place and its blow this round (BREAKS in red when the round breaks it).
  local function allyLabel(u, x, y, slot, field, alpha)
    local code = self:kitCode(b, u, wi, slot, field)
    local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    local after = (fc and fc.hp[u]) or have
    local a = fc and blowOf(fc, u)
    local text = code .. (a and ("   " .. math.floor(a.amount + 0.5)) or "")
    if fc and (fc.blocked[u] or 0) > 0 then text = text .. "   BLOCKS" end
    if fc and after <= 0 and have > 0 then
      tagBox(x, y - 128, code .. "   BREAKS", "ff6f66", "ff5d55", alpha * (0.55 + 0.45 * pulse()), 96, u == sel)
    else
      tagBox(x, y - 128, text, C.gold, u == sel and C.gold or "997149", alpha, 96, u == sel)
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
    local alpha = self.boardFade[u] and math.min(1, self.boardFade[u] / 24) or (shown > 0 and 1 or 0)
    if alpha > 0 then
      local x, y = pos.x + lx, pos.y
      if ghost[u] then alpha = alpha * 0.25 elseif u == mover then alpha = alpha * 0.55 end
      at[u] = ghost[u] or { x = x, y = y }
      if u == sel and not busy then -- the one picked: a gold ring at its feet
        HD.col(C.sel, 0.9); love.graphics.setLineWidth(3)
        love.graphics.ellipse("line", x, y - 2, 44, 11); love.graphics.setLineWidth(1)
      end
      local lift = (u == mover and not ui.drag and not ghost[u]) and 14 or 0
      -- Two of its men behind it, a step back and to either side, a little in shadow (CROWD_POOL).
      -- timing for the ten: the swing follows the lunge (contact at half), a hit and a fall run from when they begin
      local now = self.game.frame
      self.kit48t = self.kit48t or setmetatable({}, { __mode = "k" })
      local k48 = self.kit48t[u] or {}
      self.kit48t[u] = k48
      if self.boardFlash[u] and not k48.flash then k48.hit = now end
      k48.flash = self.boardFlash[u] ~= nil
      if shown <= 0 then k48.fall = k48.fall or now else k48.fall = nil end
      if u.braced then k48.brace = k48.brace or now else k48.brace = nil end
      local swing = lunge and lunge.t / math.max(1, lunge.life) or nil
      local struck = k48.hit and (now - k48.hit) / 60 or nil
      local braced = k48.brace and (now - k48.brace) / 60 or nil
      if not u.champion and self:kitCrowdId(u, 1) then
        local back = u.side == "ally" and -1 or 1
        for j, d in ipairs({ { -34, -10 }, { 32, -7 } }) do
          self:kitFigure(u, x + d[1] + back * 8, y + d[2] - lift, 3, { crowd = self:kitCrowdId(u, j), dim = 0.78,
            strike = lunge ~= nil and j == 1, hit = self.boardFlash[u] ~= nil, alpha = alpha,
            swing = j == 1 and swing or nil, struck = struck, braced = braced, fall = k48.fall and (now - k48.fall) / 60 })
        end
      end
      self:kitFigure(u, x, y - lift, 3, { strike = lunge ~= nil, hit = self.boardFlash[u] ~= nil, alpha = alpha,
        swing = swing, struck = struck, braced = braced, fall = k48.fall and (now - k48.fall) / 60 })
      local have = math.max(0, math.ceil(shown / b:pipSize(u) - 1e-9))
      local after = (fc and fc.hp[u]) or have
      local max = b:maxPips(u)
      local per = math.min(max, 10)
      local rows = math.ceil(max / per)
      local pw = per * 8 - 1
      local acting = bt and bt.actor == u
      local struck = bt and bt.target == u
      local rim = acting and C.sel or (struck and "ff7772" or "997149")
      if u.side == "ally" then
        -- its label over its head, and its pips under its feet
        if not ghost[u] then allyLabel(u, x, y, u.slot, u.field or false, alpha) end
        local bw = math.max(96, pw + 14)
        local by = y + 6
        HD.rect(x - bw / 2, by, bw, rows * 9 + 12, "110f20", 0.93 * alpha)
        HD.frame(x - bw / 2, by, bw, rows * 9 + 12, rim, (acting or struck) and 2 or 1, alpha)
        for r = 0, rows - 1 do
          local n = math.min(per, max - r * per)
          fpips(x - pw / 2, by + 5 + r * 9, math.max(0, math.min(n, have - r * per)), math.max(0, math.min(n, after - r * per)), n, 7, 7, 1, false, alpha)
        end
        local ny = by + rows * 9 + 16
        if u.wounded then HD.text("Wounded", x, ny, "bold", 15, "ff9990", "center", 1, alpha); ny = ny + 18 end
        if b.phase == "orders" and u.moved and not busy then HD.text("Moved", x, ny, "bold", 15, C.mute, "center", 1, alpha) end
      else
        self:kitHit(x - 50, y - 100, 100, 140, { kind = "band", unit = u })
        -- its label under its feet: where it stands (a ladder, the wall, the first in reserve) and its pips
        local st = self:stageOf(u)
        local code = (st == "foot" and ("L" .. (u.ladderAt or 1))) or (st == "wall" and "WALL") or (p.reserve and "RESERVE") or nil
        local up = fc and fc.foothold[u]
        local bw = math.max(96, pw + 14)
        local bh = rows * 9 + 12 + (code and 20 or 0)
        local by = y + 1
        HD.rect(x - bw / 2, by, bw, bh, "110f20", 0.93 * alpha)
        HD.frame(x - bw / 2, by, bw, bh, up and "ff5d55" or rim, (acting or struck or up) and 2 or 1, alpha)
        local py = by + 5
        if code then
          HD.text(code .. (up and "  ·  UP" or ""), x, by + 3, "bold", 15, up and "ff6f66" or C.green, "center", 1, alpha)
          py = py + 20
        end
        for r = 0, rows - 1 do
          local n = math.min(per, max - r * per)
          fpips(x - pw / 2, py + r * 9, math.max(0, math.min(n, have - r * per)), math.max(0, math.min(n, after - r * per)), n, 7, 7, 1, true, alpha)
        end
      end
    end
  end
  if more > 0 then
    HD.rect(1038, GROUND_Y - 61, 52, 40, "110f20", 0.93); HD.frame(1038, GROUND_Y - 61, 52, 40, "997149", 1)
    HD.text("+" .. more, 1064, GROUND_Y - 53, "sans", 21, C.cream, "center")
  end
  -- One callout for the blow that matters: the band pointed at, else the one striking the company picked, else
  -- the hardest blow coming at this wall. "LADDER 2   Spearmen → Osric   2 pips".
  if fc and not mover then
    local focus = pick and pick.kind == "band" and pick.unit
    local best, bestA
    local function consider(e)
      local a = blowOf(fc, e)
      if a and (not bestA or a.amount > bestA.amount) then best, bestA = e, a end
    end
    if focus then best, bestA = focus, blowOf(fc, focus)
    else
      for _, e in ipairs(b:enemiesAt(wi)) do
        local a = blowOf(fc, e)
        if a and sel and a.to == sel then consider(e) end
      end
      if not best then for _, e in ipairs(b:enemiesAt(wi)) do consider(e) end end
    end
    if best then
      local st = best.stage
      local where = (st == "foot" and ("LADDER " .. (best.ladderAt or 1))) or (st == "wall" and "ON THE WALL") or "IN THE COLUMN"
      local who = cap((b:bandPlural(best):gsub("^clan ", "")))
      local parts = { { text = where, face = "sans", size = 21, colour = C.green } }
      if bestA then
        local tgt = (bestA.to == "wall" and "the wall") or (bestA.to == "keep" and "the keep") or short(bestA.to)
        local n = math.floor(bestA.amount + 0.5)
        parts[#parts + 1] = { text = who .. " → " .. tgt, face = "sans", size = 21, colour = C.cream, gap = 26 }
        parts[#parts + 1] = { text = n == 1 and "1 pip" or (n .. " pips"), face = "bold", size = 21, colour = "ff9982", gap = 26 }
      elseif fc.foothold[best] then
        parts[#parts + 1] = { text = who .. " climb onto the wall", face = "sans", size = 21, colour = "ff9982", gap = 26 }
      elseif best.intent and best.intent.climb and best.ladder then
        parts[#parts + 1] = { text = ("%s climb in %d"):format(who, best.ladder), face = "sans", size = 21, colour = C.cream, gap = 26 }
      else
        parts[#parts + 1] = { text = who .. " wait", face = "sans", size = 21, colour = C.mute, gap = 26 }
      end
      notice(800, SCENE_Y + 388, parts)
    end
  end
  -- The company held: its ghost where it would go (and the one it swaps with), and the keys.
  if mover then
    for u, g in pairs(ghost) do
      self:kitFigure(u, g.x, g.y, 3, { alpha = 0.85 })
      allyLabel(u, g.x, g.y, g.slot, g.field, 1)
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
  if report then
    self:kitInset(b, bt)
  elseif bt and bt.caption then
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
    notice(560, 118, parts)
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
      local parts = { { text = ("%d band%s"):format(bands, bands == 1 and "" or "s"):upper(), face = "sans", size = 21, colour = C.green } }
      for i, nm in ipairs(order) do
        parts[#parts + 1] = { text = "·", face = "sans", size = 21, colour = C.cream, gap = 26 }
        parts[#parts + 1] = { text = ("%d %s"):format(counts[nm], b.plural(nm, counts[nm])), face = "sans", size = 21,
                              colour = C.cream, gap = 26 }
      end
      notice(560, 118, parts)
    end
  elseif b.phase == "won" or b.phase == "lost" then
    local won = b.phase == "won"
    local text = b.tabletop and (won and "The beans are off the board. Hunlaf's walls hold." or "The beans are over the last wall.")
      or (won and "The last wave breaks. The keep stands." or "The fortress falls.")
    notice(560, 118, { { text = text, face = "serif", size = 26, colour = C.gold } })
  end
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

---------------------------------------------------------------------------
-- The report (the First Wall kit's second screen): a blow hand to hand fills the scene. The duel ground, the
-- company's men from the left and the band from the right, a figure for each pip, at 5x; a headline for what
-- happened and a line for how much; a tag over each side with its pips; Blocked or the pips taken between.
---------------------------------------------------------------------------
local function pipsWord(n) return n == 1 and "1 pip" or (n .. " pips") end

-- The words of a hand-to-hand beat, worked out once when it starts (the picture's pips are the ones before).
function Render:kitReport(b, bt)
  if bt.rep then return bt.rep end
  local c, m = bt.cut, bt.melee
  local ally, band = c.ally, c.band
  local amount, blocked, broken = 0, false, false
  for _, e in ipairs(bt.events) do
    if e.kind == "strike" then amount = math.floor(e.amount + 0.5) end
    if e.kind == "block" and e.unit == ally then blocked = true end
    if e.kind == "broken" and e.unit == ally then broken = true end
  end
  local allyBefore = math.max(0, math.ceil(self:shown(ally) / b:pipSize(ally) - 1e-9))
  local bandBefore = math.max(0, math.ceil(self:shown(band) / b:pipSize(band) - 1e-9))
  local n = m.pips or 0
  local r = { ally = ally, band = band, amount = amount, blocked = blocked, n = n, allyHit = m.to == ally }
  local men0 = math.max(1, math.ceil(self:shown(band) / band.def.health - 1e-9))
  r.bandLabel = ("%d %s"):format(men0, b.plural(band.def.name, men0)) -- as the band stood before the blow
  local st = band.stage
  r.where = (band.ladderAt and st ~= "wall" and ("Ladder " .. band.ladderAt)) or (st == "wall" and "On the wall") or "The killing ground"
  local kind = cap(ally.def.name)
  local them = cap(b.plural(band.def.name, 2)) -- the band as a kind: "Clan axemen"
  local men = ally.recruit.solitary and ally.name or ("%s's %s"):format(short(ally), ally.def.name)
  if r.allyHit then
    local after = math.max(0, allyBefore - n)
    r.allyAfter, r.bandAfter = after, bandBefore
    if blocked and n == 0 then
      r.head, r.sub = ("%s's shields hold"):format(short(ally)), ("%s strike for %s. The shields absorb it."):format(them, pipsWord(amount))
      r.panel = kind .. " intact"
    elseif broken or after <= 0 then
      r.head, r.sub = ("%s's company breaks"):format(short(ally)), ("%s strike for %s."):format(them, pipsWord(n))
      r.panel = "Company broken"
    else
      r.head, r.sub = ("%s strike %s"):format(them, short(ally)), ("%s lost. %d of %d left."):format(cap(pipsWord(n)), after, b:maxPips(ally))
      r.panel = n == 0 and (kind .. " intact") or ("%s: %d of %d pips"):format(kind, after, b:maxPips(ally))
    end
    r.text = (n == 0 and ("All %d %s pips remain."):format(after, ally.def.name) or ("%s lost; %d remain."):format(cap(pipsWord(n)), after))
  else
    local after = math.max(0, bandBefore - n)
    r.allyAfter, r.bandAfter = allyBefore, after
    if after <= 0 then
      r.head, r.sub = ("The %s fall"):format(b.plural(band.def.name, 2)), ("%s strike for %s."):format(cap(men), pipsWord(n))
      r.panel = them .. " destroyed"
      r.text = ("The band on %s is gone."):format(r.where:lower())
    else
      r.head, r.sub = ("%s strike"):format(cap(men)), ("%s lose %s. %s left."):format(them, pipsWord(n), cap(pipsWord(after)))
      r.panel = ("%s: %s left"):format(them, pipsWord(after))
      local left = math.max(1, math.ceil(after * b:pipSize(band) / band.def.health - 1e-9))
      r.text = ("%d %s still %s."):format(left, b.plural(band.def.name, left),
        st == "wall" and (left == 1 and "holds the wall" or "hold the wall") or "on the ladder")
    end
  end
  local top, foot, ground = b:column(band.wall or 1)
  r.behind = math.max(0, #top + #foot + #ground - 1)
  bt.rep = r
  return r
end

function Render:kitInset(b, bt)
  local c, m = bt.cut, bt.melee
  local r = self:kitReport(b, bt)
  local X, Y, W, H = 0, SCENE_Y, 1120, 630
  local t = math.min(1, bt.age / math.max(1, bt.land))
  local ease = 1 - (1 - t) * (1 - t)
  local clashed = bt.age >= bt.land
  local ally, band = c.ally, c.band
  local fadeIn = c.carryOn and 1 or math.min(1, bt.age / 6)
  HD.clip(X, Y, W, H, function()
    HD.cover(HD.image("art/siege/Duel.png"), X, Y, W, H, 0.5, 0, fadeIn)
    HD.grad(X, Y, W, H * 0.44, "100c1b", "100c1b", false, 0.85 * fadeIn, 0)
    local function side(n, u, isAlly, down, fall)
      local attacking = (m.from == ally) == isAlly
      local off = (attacking and not c.carryOn) and (1 - ease) * (isAlly and -200 or 200) or 0
      local lost = down + (clashed and fall or 0)
      for j = 0, n - 1 do
        local row, col = math.floor(j / 4), j % 4
        local fx, fy
        if isAlly then fx, fy = 69 + col * 105 + row * 48 + 80, Y + 346 + row * 55 + 160
        else fx, fy = 682 + col * 105 - row * 30 + 80, Y + 393 - (j % 2) * 46 + row * 50 + 160 end
        local fallen = j >= n - lost -- the front ones fall
        -- each man his own figure (CROWD_POOL); our captain leads his company as himself
        local man = (isAlly and j == 0) and nil or self:kitCrowdId(u, j)
        if fallen then
          self:kitFigure(u, fx, fy - 20, 5, { crowd = man, rot = isAlly and -math.pi / 2 or math.pi / 2, dim = 0.55, alpha = fadeIn,
            fall = j >= n - down and 1 or math.max(0, bt.age - bt.land) / 60 })
        else
          local strike = clashed and attacking and bt.age < bt.dur and (j % 2 == math.floor(bt.age / 8) % 2)
          local swing = attacking and (bt.age - bt.land) / 60 + 0.5 - (j % 3) / 12 or nil
          self:kitFigure(u, fx + off, fy, 5, { crowd = man, strike = strike, hit = clashed and not attacking and bt.age < bt.land + 6, alpha = fadeIn,
            swing = swing and swing >= 0 and swing or nil, struck = clashed and not attacking and (bt.age - bt.land) / 60 or nil })
        end
      end
    end
    side(c.nB, band, false, c.downB, c.fallB)
    side(c.nA, ally, true, c.downA, c.fallA)
  end)
  -- the words: where, what happened, how much
  local tw = HD.width("bold", 17, r.where:upper(), 2)
  HD.tag(r.where, 560, Y + 43, C.gold, "center")
  HD.diamond(560 - tw / 2 - 24, Y + 54, 4, C.gold); HD.diamond(560 + tw / 2 + 24, Y + 54, 4, C.gold)
  HD.text(r.head, 562, Y + 70, "serif", 46, "0c0a19", "center")
  HD.text(r.head, 560, Y + 68, "serif", 46, "fff0da", "center")
  HD.text(r.sub, 560, Y + 135, "sans", 21, "fff0da", "center")
  -- the two sides, and between them what the blow did
  local aPips = clashed and r.allyAfter or (r.allyHit and r.allyAfter + r.n or r.allyAfter)
  local bPips = clashed and r.bandAfter or (r.allyHit and r.bandAfter or r.bandAfter + r.n)
  local function sideTag(x, label, pips, max, host)
    local lw = HD.width("sans", 21, label)
    local pw = HD.pipsWidth(math.min(max, 12), 15, 3)
    local w = lw + pw + 50
    HD.rect(x, Y + 264, w, 42, "110f20", 0.93); HD.frame(x, Y + 264, w, 42, "997149", 1)
    HD.text(label, x + 16, Y + 273, "sans", 21, host and C.green or C.cream)
    HD.pips(x + 32 + lw, Y + 280, math.min(pips, 12), math.min(max, 12), 15, 10, 3, host)
  end
  local men = ally.recruit.solitary and ally.name or ("%s's %s"):format(short(ally), ally.def.name)
  sideTag(145, men, aPips, b:maxPips(ally), false)
  sideTag(701, r.bandLabel, bPips, b:maxPips(band), true)
  if clashed then
    local mid = (r.blocked and r.n == 0) and "Blocked" or ("−" .. r.n)
    local mw = HD.width("serif", 30, mid) + 34
    HD.rect(618 - mw / 2, Y + 355, mw, 58, "110f20", 0.93); HD.frame(618 - mw / 2, Y + 355, mw, 58, "997149", 1)
    HD.text(mid, 618, Y + 363, "serif", 30, (r.blocked and r.n == 0) and C.gold or (r.allyHit and "ff9982" or C.green), "center")
  end
end

---------------------------------------------------------------------------
-- The roster (the First Wall kit): a card per company, its face on the left, its place in small capitals over
-- its name, its pips under; the one picked in deep red with a gold rim.
---------------------------------------------------------------------------
function Render:kitRoster(b, ui)
  HD.rect(0, 730, 1120, 2, "786045")
  local sel = b:unitAt(ui.bw, ui.bs, ui.bf)
  local order = {}
  for _, u in ipairs(self:rosterOrder(b)) do if not u.secondOf then order[#order + 1] = u end end
  if b.phase ~= "deploy" then
    local front, here = b:frontWall(), {}
    for _, u in ipairs(order) do if u.health > 0 and (u.wall == front or u == sel) then here[#here + 1] = u end end
    if #here > 0 then order = here end
  end
  -- a hand-to-hand report lights the company in it
  local bt = self.beat
  local inReport = bt and bt.type == "cut" and bt.cut and bt.cut.ally
  local n = math.max(1, #order)
  local cw = (1120 - 40 - 12 * (n - 1)) / n
  local mover = self:kitMover(ui)
  local fc = not self:boardBusy() and self.kitFcNow
  for i, u in ipairs(order) do
    local x, y, h = 20 + (i - 1) * (cw + 12), 752, 126
    local picked = (inReport and inReport == u) or (not inReport and ((mover and mover == u) or (not mover and sel == u)))
    local alive = u.health > 0
    local a = alive and 1 or 0.4
    if picked then
      HD.grad(x, y, cw, h, "77283a", "31202b", true)
      HD.frame(x + 2, y + 2, cw - 4, h - 4, "251923", 4)
      HD.frame(x, y, cw, h, C.gold, 2)
    else HD.rect(x, y, cw, h, "221e30", a); HD.frame(x, y, cw, h, "4c4051", 1, a) end
    local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    local max = b:maxPips(u)
    local after = (fc and fc.hp[u]) or have
    if fc and alive and after <= 0 then HD.frame(x - 2, y - 2, cw + 4, h + 4, "ff5d55", 2, 0.4 + 0.6 * pulse()) end
    local wide = cw >= 200
    local img, quad = self:kitFigureImage(u)
    local fz = wide and 3 or 2
    love.graphics.setColor(1, 1, 1, a)
    local name = self:kit48(u)
    if name then
      local z = C48.scale(fz)
      C48.walk(name, "down", nil, x + 1 + (wide and 0 or (cw - 64) / 2) + 16 * fz, y + (wide and 15 or 4) + 31 * fz, z)
    elseif img then drawFig(img, quad, x + 1 + (wide and 0 or (cw - 64) / 2), y + (wide and 15 or 4), 0, fz, fz)
    else self:kitFigure(u, x + 49, y + 111, fz, { alpha = a }) end
    local role = u.wall and (u.wall == (ui.bw or u.wall) and select(1, self:kitRole(b, u, u.wall, u.slot, u.field or false)):gsub("^Vanguard · ", "")
      or ("Wall %d"):format(u.wall)) or ""
    if R.rangedWeapon(b, u) and not u.field and u.wall and u.slot > b:ladderCount(u.wall) then role = "Archers" end
    if wide then
      local tx = x + 99
      HD.text(role:upper(), tx, y + 34, "bold", 12, C.gold, nil, 1.4, a)
      HD.text(short(u), tx, y + 50, "serif", 23, "ffeece", nil, nil, a)
      local per = math.min(max, math.max(5, math.floor((cw - 110) / 13)))
      for r = 0, math.ceil(max / per) - 1 do
        local k = math.min(per, max - r * per)
        fpips(tx, y + 86 + r * 12, math.max(0, math.min(k, have - r * per)), math.max(0, math.min(k, after - r * per)), k, 10, 8, 3, false, a)
      end
    else
      HD.text(short(u), x + cw / 2, y + 74, "serif", 19, "ffeece", "center", nil, a)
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
-- The side panel (the First Wall kit): the captain's painted portrait over the siege, the phase and round, the
-- name and pips; under it the place, a plain sentence for the round, the orders as cards; the main button.
-- While a blow hand to hand plays: the company in it, what it lost or dealt, and the damage as rows.
---------------------------------------------------------------------------
local PHASE_TAG = { deploy = "Deployment", orders = "Command phase", event = "Between waves", won = "Victory",
                    lost = "Defeat", challenge = "A challenge", duel = "Single combat" }
local HERO = { aldo = "Garmund", tam = "Osric" } -- painted portraits (art/siege/heroes), by recruit
local EDGE_SAY = { ladders = "on ladders", bowmen = "against bowmen", hounds = "against hounds",
                   crossing = "against the crossing", open = "in the open", wall = "against walls" }

function Render:kitHero(b, u, X, Y, tag)
  local W, H = 480, 364
  HD.clip(X, Y, W, H, function()
    HD.cover(HD.image("art/siege/Siege.png"), X, Y, W, H, 0.5, 0.5)
    HD.grad(X, Y, W * 0.55, H, "191522", "351624", true, 1, 0.67)
    HD.grad(X + W * 0.55, Y, W * 0.45, H, "351624", "150f1c", true, 0.67, 0.27)
    if u then
      local path = (HERO[u.rid] and ("art/siege/heroes/" .. HERO[u.rid] .. ".png")) or (u.side == "ally" and self:portraitPath(u.recruit.name, u.rid))
      local img = path and HD.image(path, true)
      love.graphics.setColor(1, 1, 1, u.health > 0 and 1 or 0.45)
      if img then
        local s = 342 / img:getWidth()
        love.graphics.draw(img, X + W + 49 - 342, Y + H - img:getHeight() * s, 0, s, s)
      else
        local fig, quad = self:kitFigureImage(u)
        if fig then drawFig(fig, quad, X + W - 300, Y + H - 9 * 32 + 10, 0, 9, 9) end
      end
    end
    HD.grad(X, Y + H * 0.68, W, H * 0.32, "100d1b", "100d1b", false, 0, 0.97)
    HD.grad(X, Y, W * 0.56, H, "171322", "171322", true, 1, 0)
  end)
  HD.rect(X, Y + H - 1, W, 1, "786045")
  HD.tag(tag, X + 26, Y + 20)
  if u then
    HD.tag(u.recruit.title or u.def.name, X + 26, Y + 214)
    HD.text(short(u), X + 28, Y + 238, "serif", 45, "0c0a19")
    HD.text(short(u), X + 26, Y + 236, "serif", 45, "fff1d5")
    local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
    local fc = not self:boardBusy() and self.kitFcNow
    local after = (fc and fc.hp[u]) or have
    local max = b:maxPips(u)
    local per = math.min(max, 12)
    for r = 0, math.ceil(max / per) - 1 do
      local k = math.min(per, max - r * per)
      fpips(X + 26, Y + 302 + r * 14, math.max(0, math.min(k, have - r * per)), math.max(0, math.min(k, after - r * per)), k, 15, 10, 3)
    end
  end
end

function Render:kitPanel(b, ui)
  local X, Y, W = 1120, 100, 480
  HD.grad(X, Y, W, 800, "251c2c", "100f1d")
  HD.rect(X, Y, 2, 800, "786045")
  local px, pw = X + 26, W - 52
  local busy = self:boardBusy()
  local hot = self.kitHover
  local function hover(x, yy, w, h) return hot and hot[1] >= x and hot[1] <= x + w and hot[2] >= yy and hot[2] <= yy + h end
  local bt = self.beat
  local busy0 = self:boardBusy()
  -- while a round plays, the board has already moved on to the next: name the one being shown
  local shownRound = b.round - (self.waveRound or 1) + 1 - (busy0 and 1 or 0)
  local roundTag = (b.phase == "orders" or busy0) and ("   ·   Round %d"):format(math.max(1, shownRound)) or ""
  local bottom = 740 -- the main button's top, less a gap
  local rep = busy and bt and bt.type == "cut" and bt.cut and self:kitReport(b, bt)
  local function button()
    local label = busy and "Next" or (b.phase == "deploy" and (b.wave == 0 and "Begin wave" or "Next wave"))
      or (b.phase == "orders" and "Fight") or ((b.phase == "won" or b.phase == "lost") and (b.inRun and "Continue" or "Again")) or nil
    if label then
      local bx, by, bw, bh = px, 772, pw, 72
      local action = (b.phase == "won" or b.phase == "lost") and not busy and "end" or "go"
      if b.phase == "orders" and not busy and b.points <= 0 then HD.frame(bx - 4, by - 4, bw + 8, bh + 8, C.sel, 2, 0.3 + 0.7 * pulse(5)) end
      goldButton(bx, by, bw, bh, label, (action == "end" and not b.inRun) and "R" or "Space", hover(bx, by, bw, bh))
      self:kitHit(bx, by, bw, bh, { kind = "button", action = action })
    end
    local hint = busy and "Space   Faster        Enter   Skip round"
      or (b.tabletop and "Esc   Leave the game") or (b.inRun and "Tab   Next company        Esc   Leave" or "Tab   Next company        R   Restart        Esc   Title")
    HD.text(hint, X + W / 2, 862, "sans", 16, "c7bcd2", "center")
    if busy then self:kitHit(px, 856, pw, 30, { kind = "button", action = "skip" }) end
  end
  -- A blow hand to hand, playing: the report.
  if rep then
    self:kitHero(b, rep.ally, X, Y, "Combat report" .. roundTag)
    local y = Y + 364 + 24
    HD.tag(rep.where .. (rep.behind > 0 and ("   ·   %d band%s behind"):format(rep.behind, rep.behind == 1 and "" or "s") or ""), px, y)
    y = y + 28
    HD.text(rep.panel, px, y, "serif", 30, C.gold)
    y = y + 46
    local text = rep.text
    if rep.allyHit and rep.band.health > 0 then
      local nb = b:size(rep.band)
      text = text .. (" %s%s %s still %s."):format(cap(b:bandName(rep.band)), b:armoured(rep.band) and ", armoured," or "",
        nb == 1 and "is" or "are", rep.band.stage == "wall" and "on the wall" or "on the ladder")
    end
    y = y + HD.para(text, px, y, pw, "sans", 21, "e3dce5", 1.45) + 18
    local rows = rep.allyHit and { { "Incoming blow", pipsWord(rep.amount), C.cream } } or { { "Blow", pipsWord(rep.n), C.cream } }
    if rep.allyHit and rep.blocked then rows[#rows + 1] = { "Absorbed by shields", pipsWord(rep.amount - rep.n), C.green } end
    if rep.allyHit and rep.n > 0 then rows[#rows + 1] = { "Lost", pipsWord(rep.n), "ff9982" } end
    if not rep.allyHit then rows[#rows + 1] = { "Band left", pipsWord(rep.bandAfter), C.green } end
    local h = 46 + #rows * 30 + 10
    HD.grad(px, y, pw, h, "3e2b32", "211d2e", true); HD.frame(px, y, pw, h, "a58157", 1)
    HD.tag(rep.allyHit and "Damage taken" or "Damage dealt", px + 17, y + 15)
    for i, r in ipairs(rows) do
      HD.text(r[1], px + 17, y + 14 + i * 30, "sans", 20, C.cream)
      HD.text(r[2], px + pw - 17, y + 14 + i * 30, "sans", 20, r[3], "right")
    end
    button()
    return
  end
  -- Between waves: the war event and its choices.
  if b.phase == "event" and b.event and not busy then
    local y = Y + 30
    HD.tag(PHASE_TAG.event, px, y)
    y = y + 36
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
  self:kitHero(b, u, X, Y, (busy and "Combat report" or (PHASE_TAG[b.phase] or "")) .. roundTag)
  if not u then
    local title = ui.bf and "The killing ground" or (ui.bs <= b:ladderCount(wi) and ("Ladder %d"):format(ui.bs) or "An empty place")
    HD.text(title, px, Y + 236, "serif", 45, "fff1d5")
  end
  local y = Y + 364 + 24
  -- Its place and traits in small capitals, then the round in a plain sentence.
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
    if u and u.wounded then traits[#traits + 1] = "Wounded" end
    if u then y = y + HD.para(table.concat(traits, "   ·   "):upper(), px, y, pw, "bold", 15, C.gold, 1.5) + 6 end
    if not u then
      if not ui.bf and ui.bs <= b:ladderCount(wi) then line, warn = "Empty: the band on this ladder will climb.", true
      else line, warn = "Empty.", false end
    end
    local words = {}
    if u then
      local e = u.def.board and u.def.board.edge
      local all = u.side == "ally" and ((u.gear and u.gear.weapon) or (u.drill or 0) >= b.G.board_drill_edge)
      if all then words[#words + 1] = ("%s has the edge against every foe."):format(short(u))
      elseif e and EDGE_SAY[e] then words[#words + 1] = ("%s has the edge %s."):format(short(u), EDGE_SAY[e]) end
    end
    if u and fc then
      local have = math.max(0, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9))
      local after = fc.hp[u] or have
      local a = blowOf(fc, u)
      if a then
        local tgt = type(a.to) == "table" and b:bandName(a.to) or tostring(a.to)
        words[#words + 1] = ("Strikes %s for %s."):format(tgt, pipsWord(math.floor(a.amount + 0.5)))
      elseif fc.idle[u] and fc.idle[u].what ~= "push" then
        words[#words + 1] = cap((plain(fc.idle[u].text or ""):gsub("^.-:%s*", ""):gsub("([^%.])$", "%1.")))
      end
      if after <= 0 and have > 0 then words[#words + 1] = "Breaks this round."
      elseif after < have then words[#words + 1] = ("Takes %s."):format(pipsWord(have - after))
      elseif after > have then words[#words + 1] = ("Gains %s."):format(pipsWord(after - have))
      elseif (fc.blocked[u] or 0) > 0 then words[#words + 1] = "Shields take the blow."
      else words[#words + 1] = "Unhurt this round." end
    end
    if warn or not fc or #words == 0 then words[#words + 1] = line end
    local text = table.concat(words, " ")
    local breaks = u and fc and (fc.hp[u] or 1) <= 0 and self:shown(u) > 0
    y = y + HD.para(text, px, y, pw, "sans", 21, breaks and "ff9982" or (warn and "ffb3a8" or "e3dce5"), 1.45) + 16
  end
  -- Order cards: what it costs, its key, and why not when it cannot be given now.
  local function order(title, text, cost, key, action, why)
    local th = HD.paraHeight(text, pw - 34, "sans", 20, 1.35)
    local h = 26 + 36 + th
    if y + h > bottom - 8 then return end
    local spent = why ~= nil
    local a = spent and 0.45 or 1
    local live = action and not spent
    HD.grad(px, y, pw, h, "3e2b32", "211d2e", true, a, a)
    HD.frame(px, y, pw, h, live and hover(px, y, pw, h) and C.sel or "a58157", live and hover(px, y, pw, h) and 2 or 1, a)
    HD.text(title, px + 17, y + 11, "serif", 28, C.gold, nil, nil, a)
    local chip = why or (cost == 0 and "Free") or (cost == 1 and "1 order" or ("%d orders"):format(cost))
    local kx = px + pw - 15
    if key and not spent then kx = kx - HD.kbd(key, kx, y + 13, C.cream, "right") - 14 end
    HD.tag(chip, kx, y + 21, spent and "ffb3a8" or C.gold, "right", 15)
    HD.para(text, px + 17, y + 54, pw - 34, "sans", 20, C.cream, 1.35, nil, a)
    if live then self:kitHit(px, y, pw, h, { kind = "button", action = action }) end
    y = y + h + 12
  end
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
  button()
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

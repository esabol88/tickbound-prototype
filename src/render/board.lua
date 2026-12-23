-- The war board's picture. src/render.lua requires this file, which adds its methods to Render and
-- shares the core's locals through src.render.kit.
local K = require("src.render.kit")
local Render = K.Render
local U, R, CH, PANEL_X, PANEL_W, rgb = K.U, K.R, K.CH, K.PANEL_X, K.PANEL_W, K.rgb

local FRAMES = K.FRAMES

---------------------------------------------------------------------------
-- The war board (bible: Defense mode > The picture). The pass seen from the side, from the keep (left)
-- to the plain (right); the enemy comes from the right. The ground rises toward the keep, so each wall is
-- tall facing the enemy and a step high inside. A strip across the top shows the whole pass; the main
-- view follows the fighting; the roster along the bottom shows every recruit.
-- A round is played back one beat at a time (a volley, a clash, oil, the keep struck, everyone moving),
-- and health shown in the picture only drops when the blow lands. The picture never changes the rules.
---------------------------------------------------------------------------
local MAP_H, ROSTER_H = 44, 60         -- the top bar (the wall, the pass in miniature), the roster at the bottom
local STRIP_X0 = 182                   -- where the miniature pass starts in the top bar
local VIEW_BOT = CH - ROSTER_H
local BOARD_VIEW_H = VIEW_BOT - MAP_H
local SLOT_W, SLOT_H, WALL_PAD = 56, 44, 8
local KG_W, PLAIN_W, KEEP_W, YARD_W = 230, 260, 80, 80
local FIELD_X = 60                     -- killing-ground slots start this far in front of the wall
local RISE, STEP_UP = 56, 12           -- ground rise from one zone to the next; the inner step of a wall
local BASE_Y = 420                     -- world y of the plain
local CARD_W = 110
-- One unit acts per beat, with a pause after it to read the caption (bible: Defense mode > The picture).
local BEAT = { volley = { dur = 62, land = 24 }, clash = { dur = 58, land = 14 }, oil = { dur = 58, land = 14 },
               keep = { dur = 58, land = 14 }, move = { dur = 50, land = 1 }, idle = { dur = 44, land = 1 },
               cut = { dur = 84, land = 40 } } -- a melee blow, shown in the cutaway: the charge, then the clash

-- The board's interface in Mini Medieval's colours: dark plates with gold rims (bible: Defense mode > The picture).
local HEXC = {}
local function hex(h, a)
  local c = HEXC[h]
  if not c then
    c = { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
    HEXC[h] = c
  end
  love.graphics.setColor(c[1], c[2], c[3], a or 1)
end
local NIGHT, DUSK, GOLD, GOLD_D, GOLD_L = "181229", "2a2942", "ebb85b", "c78539", "fff1a9"
-- Plate styles: dark (the usual), hot (selected or under the pointer), gold (the main button), red (what Fight
-- will cost), warn (a band about to climb or cross), dim (spent, or a band that falls before it acts).
-- The "gilded night" look (tools/drawframes16.py): ink that darkens toward the foot, thin bronze and gold rims.
-- fill/foot: the gradient, top to bottom. button: the main button, ink lit by a gold sheen inside a double rule.
local PLATE = {
  dark = { fill = "231d36", foot = "120f1f", rim = "8a5a2e" }, hot = { fill = "2e2540", foot = "161226", rim = GOLD },
  night = { fill = "16122a", foot = "0e0b1a", rim = "6e4a2c" },
  gold = { fill = GOLD, rim = GOLD_D, shine = GOLD_L },
  button = { fill = "2a2140", foot = "110e1e", rim = GOLD, inner = "8a5a2e", sheen = true },
  red = { fill = "7a2849", foot = "4a1830", rim = "c23753" },
  warn = { fill = "c23753", rim = "e67a84" }, dim = { fill = "1c1828", foot = "121019", rim = "57525e" },
}
local plateMesh
local function hc(h) hex(h); return HEXC[h] end
local function vgrad(x, y, w, h, top, foot, across, a1, a2)
  plateMesh = plateMesh or love.graphics.newMesh(4, "fan", "stream")
  local a, b = hc(top), hc(foot)
  local ta, fa = a1 or 1, a2 or 1
  if across then
    plateMesh:setVertices({ { x, y, 0, 0, a[1], a[2], a[3], ta }, { x + w, y, 1, 0, b[1], b[2], b[3], fa },
      { x + w, y + h, 1, 1, b[1], b[2], b[3], fa }, { x, y + h, 0, 1, a[1], a[2], a[3], ta } })
  else
    plateMesh:setVertices({ { x, y, 0, 0, a[1], a[2], a[3], ta }, { x + w, y, 1, 0, a[1], a[2], a[3], ta },
      { x + w, y + h, 1, 1, b[1], b[2], b[3], fa }, { x, y + h, 0, 1, b[1], b[2], b[3], fa } })
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(plateMesh)
end
-- A framed plate: a night outline, a rim, a fill. thick: the rim's width.
local function plate(x, y, w, h, style, thick)
  local st = PLATE[style or "dark"]
  x, y = math.floor(x), math.floor(y)
  local t = thick or 1
  hex(NIGHT); love.graphics.rectangle("fill", x - 1, y - 1, w + 2, h + 2)
  hex(st.rim); love.graphics.rectangle("fill", x, y, w, h)
  if st.foot then vgrad(x + t, y + t, w - 2 * t, h - 2 * t, st.fill, st.foot)
  else hex(st.fill); love.graphics.rectangle("fill", x + t, y + t, w - 2 * t, h - 2 * t) end
  if st.shine then hex(st.shine); love.graphics.rectangle("fill", x + t, y + t, w - 2 * t, 1) end
  if st.sheen then -- gold light from the left, and a dim inner rule two pixels in
    vgrad(x + t, y + t, w - 2 * t, h - 2 * t, GOLD, GOLD, true, 0.32, 0)
    love.graphics.setColor(1, 1, 1, 1)
    hex(st.inner); love.graphics.rectangle("line", x + t + 1.5, y + t + 1.5, w - 2 * t - 3, h - 2 * t - 3)
  end
end
-- A ribbon with an arrowhead on its left end, pointing at the walls: what a band will do.
local function ribbon(x, y, w, h, style)
  local st = PLATE[style]
  x, y = math.floor(x), math.floor(y)
  local m, hh = y + h / 2, h / 2
  for pass, g in ipairs({ -1, 0, 1 }) do -- the outline, the rim, the fill: each a pixel inside the last
    hex(pass == 1 and NIGHT or pass == 2 and st.rim or st.fill)
    love.graphics.rectangle("fill", x + g, y + g, w - 2 * g, h - 2 * g)
    love.graphics.polygon("fill", x + g, y + g, x + g, y + h - g, x + g - (hh - g), m)
  end
end
-- The icons of tools/drawui16.py, by their place on the sheet. The first three and the last three are 8 px.
local ICONS = { sword = 0, heart = 1, armour = 2, crest = 3, chevron = 4, fight = 5, banner = 6, tower = 7, keep = 8,
                flag = 9, flag_blue = 10, diamond = 11, bow = 12, axe = 13, ladder = 14 }
function Render:uiIcon(name, x, y, k, alpha)
  if not self.uiIcons then
    local img = self:loadSheet("art/ui16/icons.png")
    self.uiIcons = { img = img, quad = love.graphics.newQuad(0, 0, 16, 16, img:getDimensions()) }
  end
  local I = self.uiIcons
  I.quad:setViewport(ICONS[name] * 16, 0, 16, 16, I.img:getDimensions())
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(I.img, I.quad, math.floor(x), math.floor(y), 0, k or 1, k or 1)
end
-- A text's width in canvas pixels.
function Render:textW(font, text) return font:getWidth((text:gsub("{%w+}", ""))) / self.scale end

-- A health bar on a night ground, in the board's own green (or red).
-- A unit's strength as a row of pips (bible: Defense mode > A round): lit for each pip left, dark for each lost.
-- Rows of `per`. Returns its width and height. ally: gold pips, else red.
local function pipRow(x, y, have, max, ally, per)
  per = per or 10
  local cols, rows = math.min(max, per), math.ceil(max / per)
  for i = 1, max do
    local c, r = (i - 1) % per, math.floor((i - 1) / per)
    local px, py = x + c * 4, y + r * 4
    if i <= have then
      hex(ally and "ebb85b" or "c23753"); love.graphics.rectangle("fill", px, py, 3, 3)
      hex(ally and "fff1a9" or "e67a84"); love.graphics.rectangle("fill", px, py, 3, 1)
    else
      hex("3e3458"); love.graphics.rectangle("fill", px, py, 3, 3)
    end
  end
  return cols * 4 - 1, rows * 4 - 1
end
Render.pipRow = function(_, ...) return pipRow(...) end
-- Why a blow takes an extra pip, in words, by the attacker's edge (data/actors.lua board.edge).
local EDGE_WORDS = { ladders = "the band on the ladders", bowmen = "bowmen", hounds = "war hounds",
                     crossing = "bands crossing the killing ground", open = "anyone in the open", wall = "walls" }
local EDGE_WHY = { ladders = "spears against the ladders", bowmen = "arrows against bowmen", hounds = "pikes against hounds",
                   crossing = "axes against the crossing", open = "in the open", wall = "axes against the stones" }
-- A captain's traits on the panel card: wounded, its edge, armoured.
function Render:captainTraits(b, u)
  local traits = {}
  if u.wounded then traits[#traits + 1] = "{warn}Wounded{quiet}" end
  local et = self:edgeText(b, u)
  if et then traits[#traits + 1] = et end
  if b:armoured(u) then traits[#traits + 1] = "Armoured" end
  return "{quiet}" .. table.concat(traits, ". ")
end

function Render:edgeText(b, u)
  if u.side == "ally" and ((u.gear and u.gear.weapon) or (u.drill or 0) >= b.G.board_drill_edge) then
    return "Edge: every foe"
  end
  local e = u.def.board and u.def.board.edge
  return e and ("Edge: " .. EDGE_WORDS[e]) or nil
end

local function hpBar(x, y, w, frac, col)
  x, y = math.floor(x), math.floor(y)
  hex(NIGHT); love.graphics.rectangle("fill", x - 1, y - 1, w + 2, 5)
  hex(DUSK); love.graphics.rectangle("fill", x, y, w, 3)
  hex(col or "6dba79"); love.graphics.rectangle("fill", x, y, math.floor(w * U.clamp(frac, 0, 1) + 0.5), 3)
end

function Render:frameName(n) return self.sprites[n .. "_1"] and n .. "_1" or n end

-- Where everything is along the pass, in world pixels. Zone k is the ground in front of wall k + 1
-- (zone 0 is the plain; zone n is the yard before the keep).
function Render:passLayout(b)
  if self.pass and self.pass.board == b then return self.pass end
  local n = #b.walls
  local L = { board = b, walls = {}, zone = {}, n = n }
  local x = 10
  L.keep = { x0 = x, x1 = x + KEEP_W }
  x = x + KEEP_W + YARD_W
  for i = n, 1, -1 do
    local w = b.walls[i].size * SLOT_W + 2 * WALL_PAD
    L.walls[i] = { x0 = x, x1 = x + w }
    x = x + w + (i > 1 and KG_W or 0)
  end
  L.width = x + PLAIN_W
  function L.ground(k) return BASE_Y - k * RISE end
  for i = 1, n do L.walls[i].top = L.ground(i) - STEP_UP end
  L.zone[0] = { L.walls[1].x1, L.width }
  for k = 1, n - 1 do L.zone[k] = { L.walls[k + 1].x1, L.walls[k].x0 } end
  L.zone[n] = { L.keep.x1, L.walls[n].x0 }
  -- Where a walker's feet are at world x: on a wall's walk, or on the ground of the zone it is in.
  function L.floorAt(wx)
    for i = 1, n do if wx >= L.walls[i].x0 and wx <= L.walls[i].x1 then return L.walls[i].top end end
    for k = 0, n do if wx >= L.zone[k][1] and wx <= L.zone[k][2] then return L.ground(k) end end
    return wx > L.walls[1].x1 and L.ground(0) or L.ground(n)
  end
  self.pass = L
  return L
end

-- World to canvas.
function Render:V(wx, wy) return wx - self.camX, wy - self.camY + MAP_H end

-- A slot's centre and floor in world pixels: on the walkway (slot 1 at the outer end), or on the killing
-- ground in front of the wall (slot 1 nearest the enemy).
function Render:slotXY(b, wi, s, field)
  local L = self:passLayout(b)
  local w = L.walls[wi]
  if field then
    local fs = b.walls[wi].field.size
    return w.x1 + FIELD_X + (fs - s + 0.5) * SLOT_W, L.ground(wi - 1)
  end
  return w.x1 - WALL_PAD - (s - 0.5) * SLOT_W, w.top
end

-- Where each living unit should stand, in world pixels: { x = centre, y = feet }.
function Render:boardTargets(b)
  local L, t = self:passLayout(b), {}
  local BAND_DX = Render.HD and 44 or 12 -- bands at one place stand this far apart (16 px figures need the room)
  local COLUMN_DX = Render.HD and 46 or 24 -- one band of the column behind the next
  for _, u in ipairs(b.units) do
    local x, y = self:slotXY(b, u.wall, u.slot, u.field)
    t[u] = { x = x, y = y }
  end
  for wi = 1, #b.walls + 1 do
    local nG, nF, nT = 0, 0, 0
    for _, e in ipairs(b:enemiesAt(wi)) do
      if wi > #b.walls then
        t[e] = { x = L.keep.x1 + 30 + nG * BAND_DX, y = L.ground(#b.walls) - nG * 6 }; nG = nG + 1
      else
        local w, gy = L.walls[wi], L.ground(wi - 1)
        -- Several bands at one place stand in depth: each further back is higher up and a little aside.
        local st = self:stageOf(e)
        if st == "wall" then -- over the parapet (16 px: cresting it at the ladder's top, clear of the walk's companies)
          if Render.HD then t[e] = { x = w.x1 + 24 + nT * 10, y = math.floor((w.top + gy) / 2) + 24 }
          else t[e] = { x = w.x1 + 16 + nT * BAND_DX, y = w.top - nT * 4 } end
          nT = nT + 1
        elseif st == "foot" then t[e] = { x = w.x1 + 24 + nF * BAND_DX, y = gy - nF * 6 }; nF = nF + 1
        else
          -- The column: queued back down the pass behind the band at the foot (or behind the band held on the
          -- killing ground), one band every COLUMN_DX, walking over the walls the host has already taken.
          local f = b.walls[wi].field
          local x = (f and #b:unitsIn(wi) > 0) and (w.x1 + FIELD_X + f.size * SLOT_W + 26) or (w.x1 + 24 + COLUMN_DX)
          local cx = x + nG * COLUMN_DX
          t[e] = { x = cx, y = L.floorAt(cx) }; nG = nG + 1
        end
      end
    end
  end
  return t
end

-- Point the camera at a wall and the ground in front of it (wi > #walls: the keep).
function Render:focusX(b, wx)
  local L = self:passLayout(b)
  self.camGoalX = U.clamp(wx - PANEL_X / 2, 0, L.width - PANEL_X)
end
function Render:focusWall(b, wi)
  local L = self:passLayout(b)
  local cx, gy
  if wi > #b.walls then cx, gy = L.keep.x1 + 120, L.ground(#b.walls)
  else cx, gy = L.walls[wi].x1 + 10, L.ground(wi - 1) end
  self:focusX(b, cx)
  self.camGoalY = gy - BOARD_VIEW_H + 60 -- room under the feet for the plates
end

function Render:scrollBoard(b, dx)
  local L = self:passLayout(b)
  self.camGoalX = U.clamp((self.camGoalX or 0) + dx, 0, L.width - PANEL_X)
end

function Render:setBoard(b)
  self.board, self.pass = b, nil
  self.boardFloaters, self.boardFlash, self.boardPos, self.boardLunge, self.boardArrows = {}, {}, {}, {}, {}
  self.boardShown, self.boardFade, self.beatQueue, self.beat, self.boardOil = {}, {}, {}, nil, nil
  self.boardFrame, self.lastFocus, self.buttons, self.cards = 0, nil, {}, {}
  self.heardPhase, self.drumT, self.drumN = nil, 0, 0
  self:focusWall(b, 1)
  self.camX, self.camY = self.camGoalX, self.camGoalY
  for u, p in pairs(self:boardTargets(b)) do self.boardPos[u] = { x = p.x, y = p.y }; self.boardShown[u] = u.health end
end

function Render:boardBusy() return self.beat ~= nil or #(self.beatQueue or {}) > 0 end

-- Where the picture shows a band (on the ground, on its ladders, on the wall). The rules settle a whole round at
-- once; the picture keeps a band where it was until the beat that moves it plays.
function Render:stageOf(e)
  local s = self.shownStage and self.shownStage[e]
  return s or e.stage
end

-- The health the picture shows; it drops when a blow lands, not when the rules resolve it.
function Render:shown(u)
  local h = self.boardShown[u]
  if h == nil then h = u.health; self.boardShown[u] = h end
  return h
end

-- A beat lands: every unit it hit shows its loss at once, with one number for the beat.
function Render:landBeat(bt)
  local sums, order = {}, {}
  for _, e in ipairs(bt.events) do
    if e.kind == "hit" then
      if not sums[e.unit] then sums[e.unit] = 0; order[#order + 1] = e.unit end
      sums[e.unit] = sums[e.unit] + e.amount
    elseif e.kind == "keep" then
      self.keepShown = math.max(0, (self.keepShown or self.board.keep.max) - e.amount * self.board.G.board_keep_pip)
      bt.keepHit = (bt.keepHit or 0) + e.amount
    elseif e.kind == "wall" then
      self.wallShown = self.wallShown or {}
      local w = self.board.walls[e.wall]
      self.wallShown[e.wall] = math.max(0, (self.wallShown[e.wall] or w.max_hp) - e.amount)
      bt.wallHits = bt.wallHits or {}
      bt.wallHits[e.wall] = (bt.wallHits[e.wall] or 0) + e.amount
    end
  end
  local by = {}
  for _, e in ipairs(bt.events) do
    if e.kind == "strike" then by[e.to] = e.from.side == "ally" and (e.from.recruit.short or e.from.name:match("^%S+")) or nil end
  end
  for _, u in ipairs(order) do
    self.boardShown[u] = math.max(0, self:shown(u) - sums[u] * self.board:pipSize(u))
    if self.boardShown[u] <= 1e-6 then self.boardShown[u] = 0; self.boardFade[u] = self.kit48 and self:kit48(u) and 84 or 24 end
    self.boardFlash[u] = 10
    local p = self.boardPos[u]
    if p and sums[u] > 0 then
      self.boardFloaters[#self.boardFloaters + 1] = { x = p.x, y = p.y - 44, amount = sums[u], age = 0,
        ally = u.side == "ally", who = by[u] }
    end
  end
  for wi, amount in pairs(bt.wallHits or {}) do
    local L = self:passLayout(self.board)
    if amount > 0 then
      self.boardFloaters[#self.boardFloaters + 1] = { x = L.walls[wi].x1 - 24, y = L.walls[wi].top + 30, amount = amount,
        age = 0, ally = true }
    end
  end
  if bt.keepHit then
    local L = self:passLayout(self.board)
    self.boardFloaters[#self.boardFloaters + 1] = { x = L.keep.x1 - 30, y = L.ground(L.n) - 120, amount = bt.keepHit,
      age = 0, ally = true }
  end
end

function Render:startBeat(b, bt)
  local kind = "clash"
  local ranged, melee = 0, 0
  bt.movers = {}
  for _, e in ipairs(bt.events) do
    if e.kind == "move" then
      kind = "move"
      if e.unit then bt.movers[e.unit] = true else bt.all = true end
      self.shownStage = self.shownStage or {}
      if e.unit then self.shownStage[e.unit] = e.unit.stage
      else for _, x in ipairs(b.enemies) do self.shownStage[x] = x.stage end end
    elseif e.kind == "idle" then kind = "idle"
    elseif e.kind == "oil" then kind = "oil" elseif e.kind == "keep" then kind = "keep"
    elseif e.kind == "strike" then if e.ranged then ranged = ranged + 1 else melee = melee + 1 end end
  end
  self:caption(b, bt)
  for _, e in ipairs(bt.events) do if e.kind == "broken" or e.what == "climb" then bt.important = true end end
  if kind == "clash" and ranged > 0 and melee == 0 then kind = "volley" end
  if kind == "clash" and bt.melee and Render.HD then kind = "cut" end
  bt.cut = kind == "cut" and self:cutState(b, bt, self.lastCut) or nil
  self.lastCut = bt.cut -- a cutaway right after this one, between the same two, carries on from it
  bt.type, bt.age = kind, 0
  local T = BEAT[kind]
  bt.dur, bt.land = T.dur, T.land
  -- Show the place where it happens.
  local focus
  for _, e in ipairs(bt.events) do
    if e.kind == "strike" then
      local p = self.boardPos[e.to]
      if p then focus = p.x end
      if e.ranged then
        for k = 0, 4 do
          self.boardArrows[#self.boardArrows + 1] = { from = e.from, to = e.to, delay = k * 2, age = 0,
            life = T.land - 8, k = k, ally = e.from.side == "ally" }
        end
      else
        self.boardLunge[e.from] = { to = e.to, t = 0, life = T.land * 2 }
      end
    elseif e.kind == "wall" and e.from then
      self.boardLunge[e.from] = { keep = true, t = 0, life = T.land * 2 } -- a swing at the wall, toward the keep's side
      focus = self:passLayout(b).walls[e.wall].x1 + 40
    elseif e.kind == "keep" then
      self.boardLunge[e.from] = { keep = true, t = 0, life = T.land * 2 }
      focus = self:passLayout(b).keep.x1 + 60
    elseif e.kind == "oil" then
      self.boardOil = { wall = e.wall, to = e.to, age = 0, life = T.dur }
      focus = self:passLayout(b).walls[e.wall].x1 + 40
    end
  end
  if focus and (focus < self.camX + 70 or focus > self.camX + PANEL_X - 70) then self:focusX(b, focus) end
  self:boardCues(b, bt)
  self.beat = bt
end

---------------------------------------------------------------------------
-- Sound (data/sounds.lua). The rules make no sound: each beat lists what it sounds like, with the frame each
-- sound plays on (bt.cues), and tickBoard plays them as the beat's age passes them. Frames are ticks (40 a second).
---------------------------------------------------------------------------
function Render:sfx(name, vol, pitch)
  if self.sound then self.sound:play(name, 0, vol, pitch) end
end

-- key: the sound that tells what happened; it still plays when Space jumps to the end of the beat.
local function cue(bt, at, name, vol, pitch, key)
  bt.cues[#bt.cues + 1] = { at = math.max(0, math.floor(at)), name = name, vol = vol, pitch = pitch, key = key }
end

function Render:boardCues(b, bt)
  bt.cues = {}
  local rnd = love.math.random
  local land = bt.land
  local edge, champ, wallHit, hacks, shots, hurt, oilOn = false, false, 0, 0, 0, 0, nil
  for _, e in ipairs(bt.events) do
    if e.kind == "strike" then
      edge = edge or e.edge; champ = champ or e.from.champion
      if e.ranged then shots = shots + 1 end
    elseif e.kind == "wall" and e.from then wallHit = wallHit + (e.amount or 0); hacks = hacks + 1
    elseif e.kind == "hit" then hurt = hurt + e.amount
    elseif e.kind == "oil" then oilOn = e end
  end
  local kind = bt.type
  if kind == "cut" and bt.cut then
    local c, m = bt.cut, bt.melee
    local allyHits = m.from == c.ally
    local fighters = allyHits and (c.nA - c.downA) or (c.nB - c.downB)
    if c.carryOn then
      cue(bt, land - 12, "grunt", 0.6) -- they strike back from where they stand
    else
      cue(bt, 1, "shout", 0.7, allyHits and 1 or 0.85)
      for f = 4, land - 4, 5 do cue(bt, f + rnd(0, 2), "tramp", 0.35 + 0.3 * f / land) end
    end
    local n = U.clamp(math.ceil(fighters / 2), 2, 6)
    for i = 0, n - 1 do
      cue(bt, land + i * 2 + (i > 0 and rnd(0, 2) or 0), i % 3 == 2 and "shield" or "clash", 0.8 - i * 0.07, nil, i == 0)
    end
    if edge then cue(bt, land, "edge", 0.9, nil, true) end
    if champ then cue(bt, land + 1, "heavy", 0.9, nil, true) end
    local falls = math.min(6, c.fallA + c.fallB)
    for i = 1, falls do
      cue(bt, land + 4 + i * 4 + rnd(0, 2), "fall", 0.75)
      if i <= 2 then cue(bt, land + 5 + i * 5, "grunt", 0.45) end
    end
  elseif kind == "volley" then
    for i = 0, math.min(6, shots * 3) - 1 do cue(bt, i * 2, "bow", 0.6 - i * 0.05) end
    cue(bt, 3, "flight", 0.7)
    for i = 0, 5 do cue(bt, land - 2 + i * 2 + rnd(0, 1), "arrow_hit", 0.6 - i * 0.06, nil, i == 0) end
    if edge then cue(bt, land, "edge", 0.6) end
    for i = 1, math.min(3, hurt) do cue(bt, land + 4 + i * 5, "fall", 0.55) end
  elseif kind == "clash" then
    if hacks > 0 then
      cue(bt, land - 2, "hack", 0.75, nil, true); cue(bt, land + 8, "hack", 0.6)
      if wallHit > 0 then cue(bt, land + 3, "stone", 0.6) end
    end
    if bt.melee then
      cue(bt, land, "clash", 0.8, nil, true); cue(bt, land + 3, "shield", 0.6)
      if edge then cue(bt, land, "edge", 0.8) end
      if champ then cue(bt, land, "heavy", 0.8) end
      for i = 1, math.min(4, hurt) do cue(bt, land + 4 + i * 4, "fall", 0.65) end
    end
  elseif kind == "keep" then
    cue(bt, land, "keep_hit", 0.9, nil, true); cue(bt, land + 2, "stone", 0.5)
  elseif kind == "oil" then
    cue(bt, 0, "slosh", 0.8, nil, true); cue(bt, land, "hiss", 0.8)
    if oilOn and oilOn.to then cue(bt, land + 8, "scream", 0.6); for i = 1, math.min(3, hurt) do cue(bt, land + 14 + i * 6, "fall", 0.5) end end
  end
  -- Ladders, climbers, the host on the move, the ladders pushed off.
  for _, e in ipairs(bt.events) do
    if e.what == "ladder_set" then cue(bt, 6, "wood", 0.7, nil, true); cue(bt, 14, "wood", 0.55); cue(bt, 20, "creak", 0.6)
    elseif e.what == "ladder" then cue(bt, 4, "creak", 0.6, nil, true); cue(bt, 12, "wood", 0.45)
    elseif e.what == "climb" then cue(bt, 2, "creak", 0.6, nil, true); cue(bt, 10, "tramp", 0.5); cue(bt, 16, "tramp", 0.5); cue(bt, 22, "wood", 0.5)
    elseif e.what == "push" then cue(bt, 4, "grunt", 0.5); cue(bt, 8, "creak", 0.6, nil, true); cue(bt, 24, "wood", 0.7); cue(bt, 26, "fall", 0.6)
    elseif e.what == "cross" then for f = 0, 36, 6 do cue(bt, f + rnd(0, 2), "tramp", 0.45) end end
  end
  if bt.brokenText then cue(bt, math.min(bt.dur - 8, land + 26), "broken", 0.9, nil, true) end
  table.sort(bt.cues, function(a, c) return a.at < c.at end)
end

function Render:playCues(bt, all)
  for _, q in ipairs(bt.cues or {}) do
    if not q.done and (bt.age >= q.at or (all and q.key)) then q.done = true; self:sfx(q.name, q.vol, q.pitch) end
  end
  if all then for _, q in ipairs(bt.cues or {}) do q.done = true end end
end

-- Under the board: wind, the men behind the fighting yelling (low, louder while a wave is on), the host's drums
-- while a wave is on (quicker as it goes on), and the horns.
local HOLLERS = { "holler", "holler_down", "hey", "hey" }
function Render:boardAmbience(b, busy)
  local s = self.sound
  if not s then return end
  s:ambience("wind", 0.12) -- far down: the men and the drums are the siege's sound
  local fighting = b.phase == "orders" or (busy and b.phase ~= "deploy")
  local over = b.phase == "won" or b.phase == "lost"
  s:ambience("crowd", over and 0 or (fighting and 0.5 or 0.18))
  if not over then
    self.hollerT = (self.hollerT or 30) - 1
    if self.hollerT <= 0 then
      self.hollerT = love.math.random(fighting and 10 or 30, fighting and 45 or 110)
      local v = (fighting and 0.4 or 0.22) * (0.6 + 0.4 * love.math.random())
      if s.bus.amb > 0 then self:sfx(HOLLERS[love.math.random(#HOLLERS)], v) end
    end
  end
  if not busy then
    local key = b.phase .. b.wave
    if self.heardPhase and key ~= self.heardPhase then
      local was = self.heardPhase:match("^%a+")
      if b.phase == "orders" and was ~= "orders" then self:sfx("horn_start", 0.9); self.waveRound = b.round
      elseif b.phase == "won" then self:sfx("horn_victory", 0.9)
      elseif b.phase == "lost" then self:sfx("horn_lost", 0.9)
      elseif was == "orders" then self:sfx("horn_won", 0.9) end
    end
    self.heardPhase = key
  end
  if b.phase == "orders" or (busy and b.phase ~= "deploy") then
    -- two beats and a rest: DUM .. DUM DUM ....
    local every = math.max(10, 18 - (b.round - (self.waveRound or b.round)))
    self.drumT = self.drumT + 1
    if self.drumT >= every then
      self.drumT = 0
      self.drumN = self.drumN % 6 + 1
      if self.drumN == 1 then self:sfx("drum", 0.75)
      elseif self.drumN == 3 or self.drumN == 4 then self:sfx("drum_hi", 0.5) end
    end
  end
end

-- Space while a round plays: show the rest at once.
-- A beat's caption: who did what to whom, and for how much; or why a company waited; or where the host moved.
-- Also notes who acts (bt.actor) and on whom (bt.target), to light their plates.
function Render:caption(b, bt)
  local function who(u)
    if u.side == "ally" then return u.recruit.short or u.name:match("^%S+") end
    return "the " .. b:bandPlural(u)
  end
  local tidy = require("src.board").tidy -- "the green bows' archers", never "bows's"
  local function cap(t) return (tidy(t):gsub("^%l", string.upper)) end
  local function v(u, many, one) return (u.side ~= "ally" and b:size(u) == 1) and one or many end
  local hits = {}
  for _, e in ipairs(bt.events) do if e.kind == "hit" then hits[e.unit] = (hits[e.unit] or 0) + e.amount end end
  local function pips(n) return n == 1 and "1 pip" or ("%d pips"):format(n) end
  for _, e in ipairs(bt.events) do
    if e.kind == "strike" then
      bt.actor, bt.target = e.from, e.to
      local n = hits[e.to] or 0
      local why = e.edge and (e.from.side == "ally" and ((e.from.gear and e.from.gear.weapon) or (e.from.drill or 0) >= b.G.board_drill_edge)
        and "forged and drilled" or EDGE_WHY[e.from.def.board and e.from.def.board.edge or ""])
      local tail = (why and n > 1) and (" (" .. why .. ")") or ""
      if e.from.champion then tail = " (a champion leads them)" end
      if e.from.side == "ally" then
        local alone = e.from.recruit and e.from.recruit.solitary -- a solitary champion strikes in person
        bt.caption = (e.ranged and "%s's archers shoot %s: %s%s." or (alone and "%s strikes %s: %s%s." or "%s's men strike %s: %s%s."))
          :format(who(e.from), who(e.to), pips(n), tail)
        bt.caption = tidy(bt.caption)
      else
        bt.caption = cap(("%s %s %s: %s%s."):format(who(e.from), e.ranged and v(e.from, "shoot", "shoots") or v(e.from, "fight", "fights"), who(e.to), pips(n), tail))
      end
      bt.melee = not e.ranged and { from = e.from, to = e.to, pips = n }
    elseif e.kind == "wall" and e.from then
      bt.actor, bt.caption = e.from, cap(("%s %s at the %s: %s."):format(who(e.from), v(e.from, "hack", "hacks"), b.walls[e.wall].name:lower(), pips(e.amount)))
    elseif e.kind == "keep" then
      bt.actor, bt.caption = e.from, cap(("%s %s the keep: %s."):format(who(e.from), v(e.from, "strike", "strikes"), pips(e.amount)))
    elseif e.kind == "oil" then
      bt.target, bt.caption = e.to, e.to and cap(("Burning oil pours onto %s."):format(who(e.to))) or "Burning oil pours down."
    elseif e.kind == "broken" then
      local u = e.unit
      bt.brokenText = u.second and ("%s's company breaks. %s and %s are carried off."):format(who(u), who(u), u.second.recruit.short or u.second.name:match("^%S+"))
        or ("%s's company breaks. %s is carried off%s."):format(who(u), who(u), u.dead and ", and does not get up" or ", wounded")
      bt.brokenText = tidy(bt.brokenText)
    elseif (e.kind == "idle" or e.kind == "move") and e.text then
      bt.actor, bt.caption = e.unit, e.text
    end
  end
  -- A blow turned aside by a brace or a shield wall: say so in place of "0 pips".
  for _, e in ipairs(bt.events) do
    if e.kind == "block" then bt.caption = (bt.caption and bt.caption:gsub(": 0 pips%.", ".") .. " " or "") .. e.text end
  end
  if bt.brokenText then bt.caption = (bt.caption and (bt.caption .. " ") or "") .. bt.brokenText end
end

-- Space during a round: finish the action playing, or go on to the next.
function Render:nextBeat()
  local bt = self.beat
  if not bt then return end
  if bt.waiting then self.beat = nil; self:sfx("ui_tick"); return end
  self:playCues(bt, true)
  if not bt.landed then bt.landed = true; self:landBeat(bt) end
  bt.age = bt.dur
  if bt.caption then bt.waiting = true else self.beat = nil end
end

function Render:skipBeats()
  if self.beat or #(self.beatQueue or {}) > 0 then self:sfx("clash", 0.5) end -- the rest of the round, at once
  self.beat, self.beatQueue, self.lastCut = nil, {}, nil
  self.boardArrows, self.boardLunge, self.boardOil = {}, {}, nil
end

function Render:tickBoard(b, ui)
  if self.board ~= b then self:setBoard(b) end
  self.boardFrame = self.boardFrame + 1
  -- Gather the board's events into beats.
  for _, e in ipairs(b.events) do
    local last = self.beatQueue[#self.beatQueue]
    if not last or last.id ~= e.beat then last = { id = e.beat, events = {} }; self.beatQueue[#self.beatQueue + 1] = last end
    last.events[#last.events + 1] = e
  end
  b.events = {}
  -- A company that only waits was shown waiting before the round (its chip on the war board): no beat for it.
  local function quiet(q)
    for _, e in ipairs(q.events) do if e.kind ~= "idle" or e.what then return false end end
    return true
  end
  while not self.beat and #self.beatQueue > 0 and quiet(self.beatQueue[1]) do table.remove(self.beatQueue, 1) end
  if not self.beat and #self.beatQueue > 0 then self:startBeat(b, table.remove(self.beatQueue, 1)) end
  local bt = self.beat
  -- Each action plays, holds its caption a moment (longer for a company breaking or a band on the wall), and the
  -- next one starts. Space ends the one playing at once (nextBeat); holding Space runs on; Enter skips the round.
  local down = love.keyboard and love.keyboard.isDown and love.keyboard.isDown("space")
  self.spaceHeld = down and (self.spaceHeld or 0) + 1 or 0
  local runOn = self.spaceHeld > 24
  if bt then
    bt.age = bt.age + (runOn and 3 or 1)
    self:playCues(bt)
    if not bt.landed and bt.age >= math.max(1, bt.land) then bt.landed = true; self:landBeat(bt) end
    if bt.age >= bt.dur then
      if bt.caption and not runOn then
        bt.waiting = true
        bt.hold = (bt.hold or 0) + 1
        if bt.hold >= (bt.important and 72 or 28) then self.beat = nil end
      else self.beat = nil end
    end
  end
  local busy = self:boardBusy()
  self:boardAmbience(b, busy)
  if not busy then
    -- Between rounds the picture agrees with the rules exactly.
    for u in pairs(self.boardShown) do
      if u.health > 0 then self.boardShown[u] = u.health elseif self.boardShown[u] > 0 then self.boardShown[u] = 0; self.boardFade[u] = self.kit48 and self:kit48(u) and 84 or 24 end
    end
    self.keepShown = b.keep.health
    self.shownStage = {}
    for _, e in ipairs(b.enemies) do self.shownStage[e] = e.stage end
    self.wallShown = {}
    for wi, w in ipairs(b.walls) do self.wallShown[wi] = w.hp end
    -- A new selection moves the view to it, but not in the middle of a drag.
    if ui and not ui.drag and ui.bw ~= self.lastFocus then self.lastFocus = ui.bw; self:focusWall(b, ui.bw) end
  end
  self.camX = U.lerp(self.camX, self.camGoalX, 0.08)
  self.camY = U.lerp(self.camY, self.camGoalY, 0.08)
  -- Units walk to where they stand only between beats or in the round's last beat (moves, climbs, crossings).
  local walkAll = not busy or (bt and bt.type == "move" and bt.all)
  self.boardGoal = self:boardTargets(b)
  for u, p in pairs(self.boardGoal) do
    local d = self.boardPos[u]
    if not d then d = { x = p.x + (u.side == "enemy" and 160 or 0), y = p.y }; self.boardPos[u] = d end
    local walk = walkAll or (bt and bt.type == "move" and bt.movers[u])
    if walk or not self.boardShown[u] then d.x, d.y = U.lerp(d.x, p.x, 0.07), U.lerp(d.y, p.y, 0.07) end
  end
  for k = #self.boardArrows, 1, -1 do
    local a = self.boardArrows[k]
    if a.delay > 0 then a.delay = a.delay - 1 else a.age = a.age + 1 end
    if a.age > a.life then table.remove(self.boardArrows, k) end
  end
  for u, l in pairs(self.boardLunge) do l.t = l.t + 1; if l.t >= l.life then self.boardLunge[u] = nil end end
  if self.boardOil then self.boardOil.age = self.boardOil.age + 1; if self.boardOil.age > self.boardOil.life then self.boardOil = nil end end
  for u, t in pairs(self.boardFlash) do self.boardFlash[u] = t > 1 and t - 1 or nil end
  for u, t in pairs(self.boardFade) do self.boardFade[u] = t > 1 and t - 1 or nil end
  for k = #self.boardFloaters, 1, -1 do
    local f = self.boardFloaters[k]
    f.age = f.age + 1
    if f.age > 60 then table.remove(self.boardFloaters, k) end
  end
end

local function bar(self, x, y, w, frac, ramp)
  rgb(self.P.ramp[ramp][1]); love.graphics.rectangle("fill", x, y, w, 2)
  rgb(self.P.ramp[ramp][3]); love.graphics.rectangle("fill", x, y, w * U.clamp(frac, 0, 1), 2)
end

local function anim(self, name)
  local f = name .. "_" .. (math.floor(self.boardFrame / 24) % 2 + 1)
  return self.sprites[f] and f or self:frameName(name)
end

-- How far a unit leans into its blow: out toward the target until the blow lands, then back.
function Render:lungeOffset(u)
  local l = self.boardLunge[u]
  if not l then return 0 end
  local p0 = self.boardPos[u]
  local dir
  if l.keep then dir = -1
  else
    local p1 = self.boardPos[l.to]
    if not p0 or not p1 then return 0 end
    dir = U.sign(p1.x - p0.x)
  end
  return dir * math.sin(math.min(1, l.t / l.life) * math.pi) * 14
end

-- The board's soldiers (tools/drawtroops16.py): one row per kind, columns stand, step, strike. Their tabards
-- and sashes are painted in key colours, swapped here for the unit's ramp (one image per ramp, made once).
local TROOP_ROW = { spear = 0, bow = 1, axe = 2, clan_spear = 3, clan_bow = 4, clan_axe = 5, hound = 6, champion = 7 }
local TROOP_KIND = { soldier = "spear", bowman = "bow", axeman = "axe", hound = "hound" }
function Render:troopKind(u, champ)
  if champ then return "champion" end
  local k = TROOP_KIND[u.def.sprite]
  if not k then return nil end
  if u.side ~= "ally" and k ~= "hound" then k = "clan_" .. k end
  return k
end
function Render:troopImage(ramp)
  self.troopImg = self.troopImg or {}
  if not self.troopImg[ramp] then
    local d = love.image.newImageData("art/board16/troops.png")
    local r = self.P.ramp[ramp] or self.P.ramp.stone
    local key = { [140] = r[1], [200] = r[2], [255] = r[3] }
    d:mapPixel(function(_, _, R, G, B, A)
      local c = A > 0 and G == 0 and R == B and key[math.floor(R * 255 + 0.5)]
      if c then return c[1], c[2], c[3], A end
      return R, G, B, A
    end)
    local img = love.graphics.newImage(d)
    img:setFilter("nearest", "nearest")
    self.troopImg[ramp] = img
  end
  return self.troopImg[ramp]
end
-- One soldier, feet at (x, y) canvas, frame 1 stand, 2 step, 3 strike; facing right unless flip.
function Render:troop(kind, frame, ramp, x, y, flip, dim, hit, alpha, k, rot)
  k = k or 2
  local img, qx, qy = self:troopImage(ramp), (frame - 1) * 16, TROOP_ROW[kind] * 16
  self.troopQuad = self.troopQuad or love.graphics.newQuad(0, 0, 16, 16, 1, 1)
  self.troopQuad:setViewport(qx, qy, 16, 16, img:getDimensions())
  local dx, sx = math.floor(x - 8 * k), k
  if flip then dx, sx = dx + 16 * k, -k end
  local v = type(dim) == "number" and dim or (dim and 0.85 or 1)
  love.graphics.setColor(v, v, v * 1.05, alpha)
  local dy = math.floor(y - 16 * k)
  if rot then -- fallen: on its side, feet toward the enemy
    love.graphics.draw(img, self.troopQuad, math.floor(x), math.floor(y), rot, sx, k, 8, 16)
    return
  end
  love.graphics.draw(img, self.troopQuad, dx, dy, 0, sx, k)
  if hit then
    love.graphics.setBlendMode("add")
    love.graphics.setColor(1, 1, 1, 0.6 * alpha)
    love.graphics.draw(img, self.troopQuad, dx, dy, 0, sx, k)
    love.graphics.setBlendMode("alpha")
  end
end

-- The board's heroes (bible: Defense mode > The picture): one figure stands for a whole unit. A company is its
-- captain (art/people16, the figure the fortress shows) under the company's standard, with its second at its
-- shoulder; a band is one clan soldier (art/people16 host_*, art/beasts16), a champion's band its champion under
-- a red flag. Sheets: 16 px cells, columns 0 idle, 1-4 walk, 5 lunge, 6 hurt; rows 0 down, 1 up, 2 right.
local FIGURE = { host_spearman = "art/people16/host_spearman.png", host_axeman = "art/people16/host_axeman.png",
                 host_bowman = "art/people16/host_bowman.png", war_hound = "art/beasts16/war_hound.png" }
function Render:figureSheet(u)
  local path = u.side == "ally" and ("art/people16/" .. u.rid .. ".png") or FIGURE[u.kind]
  if not path then return nil end
  self.figImg = self.figImg or {}
  if self.figImg[path] == nil then
    local ok, img = pcall(love.graphics.newImage, path)
    if ok then img:setFilter("nearest", "nearest") end
    self.figImg[path] = ok and img or false
  end
  return self.figImg[path] or nil
end
-- One figure of unit u, feet at (x, y), k canvas px to an art px; col: the sheet's column.
function Render:figure(u, col, x, y, flip, alpha, hit, k, dim)
  local img = self:figureSheet(u)
  if not img then return false end
  k = k or 2
  self.figQuad = self.figQuad or love.graphics.newQuad(0, 0, 16, 16, 1, 1)
  self.figQuad:setViewport(col * 16, 32, 16, 16, img:getDimensions())
  local dx, sx = math.floor(x - 8 * k), k
  if flip then dx, sx = dx + 16 * k, -k end
  local v = dim or 1
  love.graphics.setColor(v, v, v * 1.04, alpha)
  love.graphics.draw(img, self.figQuad, dx, math.floor(y - 16 * k), 0, sx, k)
  if hit then
    love.graphics.setBlendMode("add")
    love.graphics.setColor(1, 1, 1, 0.55 * alpha)
    love.graphics.draw(img, self.figQuad, dx, math.floor(y - 16 * k), 0, sx, k)
    love.graphics.setBlendMode("alpha")
  end
  return true
end
-- The column of the sheet to show: striking, hurt, walking or standing.
function Render:figureCol(u)
  if self.boardLunge[u] then return 5 end
  if self.boardFlash[u] then return 6 end
  local d, p = self.boardPos[u], self.boardGoal and self.boardGoal[u]
  if d and p and math.abs(d.x - p.x) + math.abs(d.y - p.y) > 3 then return 1 + math.floor(self.boardFrame / 6) % 4 end
  return 0
end
-- A standard: a pole with the company's crest at its head (or a champion's red flag).
function Render:standard(x, y, h, u, alpha, red)
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  hex(NIGHT, alpha); love.graphics.rectangle("fill", x - 1, y - h - 1, 4, h + 1)
  hex("764032", alpha); love.graphics.rectangle("fill", x, y - h, 2, h)
  if red then
    hex(NIGHT, alpha); love.graphics.rectangle("fill", x + 1, y - h - 1, 14, 11)
    hex("c23753", alpha); love.graphics.rectangle("fill", x + 2, y - h, 12, 9)
    hex("e67a84", alpha); love.graphics.rectangle("fill", x + 2, y - h, 12, 2)
    love.graphics.setShader(shader)
    return x + 8, y - h
  end
  love.graphics.setShader(shader)
  self:crest(u, x + 1, y - h - 2, alpha)
  return x + 1, y - h - 2
end

-- One unit as one figure. Returns the canvas y above it, for the marks over it.
function Render:hero16(b, u, x, y, alpha)
  local shown, hitT, ally = self:shown(u), self.boardFlash[u], u.side == "ally"
  if self.boardFade[u] then alpha = alpha * self.boardFade[u] / 24 end
  if shown <= 0 and not self.boardFade[u] then return y - 32 end
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  local col = self:figureCol(u)
  local fx, fy = x, y
  if not ally then
    local st = self:stageOf(u)
    local lx, ly, ltx, lty = self:ladderEnds(b, u)
    if lx and st == "wall" then fx, fy = ltx - 8, lty + 6 -- on the parapet
    elseif lx and st == "foot" and u.def.sprite ~= "hound" then
      fx, fy = ltx + (lx - ltx) * 0.45 + 6, lty + (ly - lty) * 0.45 + 8 -- on the rungs
      if col == 0 then col = 1 + math.floor(self.boardFrame / 14) % 2 * 2 end -- climbing
    end
  end
  if ally then
    -- the standard at its back, the second at its shoulder, then the captain
    local sx, sy = self:standard(x - 14, y - 2, 46, u, alpha)
    self.crestAt = self.crestAt or {}
    self.crestAt[u] = { sx + 4, sy }
    if u.second then self:figure(u.second, col == 5 and 5 or 0, x - 12, y - 3, false, alpha, hitT ~= nil, 2, 0.8) end
    self:figure(u, col, x + 2, y, false, alpha, hitT ~= nil, 2)
  elseif u.champion then
    self:standard(fx + 14, fy - 2, 42, u, alpha, true)
    self:troop("champion", col == 5 and 3 or (math.floor(self.boardFrame / 24) % 2 + 1), "blood", fx, fy, true, false, hitT ~= nil, alpha)
  elseif not self:figure(u, col, fx, fy, true, alpha, hitT ~= nil, 2) then
    self:troop(self:troopKind(u) or "clan_spear", col == 5 and 3 or 1, u.def.ramp, fx, fy, true, false, hitT ~= nil, alpha)
  end
  love.graphics.setShader(shader)
  return (ally and y - 64) or fy - 34
end

-- The old picture (without the 16 px art): a crowd of small figures for a unit.
function Render:crowd(b, u, x, y, alpha)
  alpha = alpha or 1
  x = x + self:lungeOffset(u)
  if Render.HD then return self:hero16(b, u, x, y, alpha) end
  local shown = self:shown(u)
  if self.boardFade[u] then alpha = alpha * self.boardFade[u] / 24 end
  local hitT = self.boardFlash[u]
  local ally = u.side == "ally"
  local n = ally and U.clamp(math.ceil(shown / 25), shown > 0 and 1 or 0, 4)
                 or U.clamp(math.ceil(shown / u.def.health), shown > 0 and 1 or 0, 12)
  local lead = (not ally and u.champion) and 1 or 0 -- a champion takes the front place
  local total = n + lead
  local perRow = math.min(total, 4)
  local spacing = ally and 10 or 9
  for i = total, 1, -1 do
    local row = math.floor((i - 1) / perRow) -- 0 = front row; rows behind stand higher and dimmer
    local col = (i - 1) % perRow
    if not ally then col = perRow - 1 - col end -- a band's front is on the left, toward the defenders
    local champ = lead == 1 and i == 1
    local fx = x - (perRow - 1) * spacing / 2 + col * spacing + row * 4
    local fy = y - 24 - row * 5
    local name = champ and "champion" or u.def.sprite
    local frame = name .. "_" .. ((math.floor(self.boardFrame / 24) + i) % 2 + 1)
    if not self.sprites[frame] then frame = self:frameName(name) end
    local hit = hitT ~= nil and (i + hitT) % 3 == 0 -- a hit flashes a few figures
    self:sprite(frame, math.floor(fx - 12), math.floor(fy), champ and "blood" or u.def.ramp, champ and 0 or math.min(row, 1),
      false, not ally, hit, alpha, 2)
  end
  if ally and u.recruit.crest then self:crest(u, x, y - 44, alpha) end
end

-- A recruit's crest: a small shield in the company's colours with its device.
function Render:crest(u, x, y, alpha)
  local r = self.P.ramp[u.def.ramp]
  local sx, sy = math.floor(x - 5), math.floor(y)
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  rgb(self.P.rgb.black, alpha)
  love.graphics.rectangle("fill", sx - 1, sy - 1, 12, 11)
  love.graphics.rectangle("fill", sx + 1, sy + 10, 8, 2)
  love.graphics.rectangle("fill", sx + 3, sy + 12, 4, 1)
  rgb(r[2], alpha)
  love.graphics.rectangle("fill", sx, sy, 10, 10)
  love.graphics.rectangle("fill", sx + 2, sy + 10, 6, 1)
  rgb(r[3], alpha)
  local d = u.recruit.crest
  if d == "bar" then love.graphics.rectangle("fill", sx, sy + 4, 10, 3)
  elseif d == "pale" then love.graphics.rectangle("fill", sx + 4, sy, 2, 11)
  elseif d == "cross" then love.graphics.rectangle("fill", sx + 4, sy, 2, 11); love.graphics.rectangle("fill", sx, sy + 4, 10, 2)
  elseif d == "chevron" then
    for k = 0, 4 do
      love.graphics.rectangle("fill", sx + k, sy + 7 - k, 2, 2)
      love.graphics.rectangle("fill", sx + 8 - k, sy + 7 - k, 2, 2)
    end
  end
  love.graphics.setShader(shader)
end

-- Canvas position to a thing on the board: a panel or event button, a roster card, the overview strip,
-- a slot (on a walkway or a killing ground), a wall's fitting, or a wall.

function Render:boardPick(b, cx, cy)
  for _, bt in ipairs(self.buttons or {}) do
    if cx >= bt.x and cx <= bt.x + bt.w and cy >= bt.y and cy <= bt.y + bt.h then return { kind = "button", action = bt.action } end
  end
  if cx < 0 or cx >= PANEL_X or cy < 0 or cy > CH then return nil end
  if cy < MAP_H then return cx >= STRIP_X0 and { kind = "map", wall = self:mapWall(b, cx) } or nil end
  if cy >= VIEW_BOT then
    for _, c in ipairs(self.cards or {}) do
      if cx >= c.x and cx <= c.x + c.w then return { kind = "card", unit = c.unit } end
    end
    return nil
  end
  local wx, wy = cx + self.camX, cy - MAP_H + self.camY
  local L = self:passLayout(b)
  for _, e in ipairs(b.enemies) do -- a band: its figures and the plate under them
    local p = self.boardPos[e]
    if p and e.health > 0 and math.abs(wx - p.x) <= 20 and wy >= p.y - 44 and wy <= p.y + 30 then
      return { kind = "band", unit = e }
    end
  end
  for wi = 1, #b.walls do
    local w = L.walls[wi]
    if b.walls[wi].fitting and wx >= w.x0 + 2 and wx <= w.x0 + 30 and wy >= w.top + 4 and wy <= w.top + 22 then
      return { kind = "fitting", wall = wi }
    end
    for _, field in ipairs({ false, true }) do
      local h = b:holder(wi, field)
      for s = 1, h and h.size or 0 do
        local sx, sy = self:slotXY(b, wi, s, field)
        if math.abs(wx - sx) <= SLOT_W / 2 and wy >= sy - SLOT_H and wy <= sy + 4 then
          return { kind = "slot", wall = wi, slot = s, field = field }
        end
      end
    end
    if wx >= w.x0 and wx <= w.x1 and wy >= w.top - SLOT_H then return { kind = "wall", wall = wi } end
  end
end

-- The overview strip: world x to strip x, and a strip x to the nearest wall.
local function mapX(L, wx) return STRIP_X0 + 4 + wx / L.width * (PANEL_X - STRIP_X0 - 16) end
function Render:mapWall(b, cx)
  local L = self:passLayout(b)
  local best, bd
  for wi = 1, #b.walls do
    local w = L.walls[wi]
    local d = math.abs(mapX(L, (w.x0 + w.x1) / 2 + 40) - cx)
    if not bd or d < bd then best, bd = wi, d end
  end
  return best
end

-- Slots the selected or dragged company may move to now: any before a wave; during one, a free slot
-- next to it, if it has not moved this round.
function Render:legalSlots(b, u)
  local ok = {}
  if not u or u.side ~= "ally" or (b.phase ~= "deploy" and b.phase ~= "orders") then return ok end
  local places = b:places(u)
  for i, p in ipairs(places) do
    if b.phase == "deploy" then ok[#ok + 1] = p
    elseif not u.moved and b.points >= b.G.board_move_cost and not b:unitAt(p.wall, p.slot, p.field) then
      local prev, nxt = places[i - 1], places[i + 1]
      local function isU(q) return q and q.wall == u.wall and q.slot == u.slot and q.field == u.field end
      if isU(prev) or isU(nxt) then ok[#ok + 1] = p end
    end
  end
  return ok
end

-- The board's scenery in side view, one 32 px piece per canvas cell: Erik's environment collection
-- (art/env32/Pass.png), which keeps the 16 px sheet's order (tools/drawboard16.py, art/board16/pass.png).
local BOARD_PIECES = { "stone", "coping", "merlon", "lip", "broken", "grass1", "grass2", "grass3", "earth1", "earth2",
                       "keep", "keep_window", "keep_top", "stake", "banner" }
local BP = 32                          -- one piece on the canvas
local BOARD_ART, BOARD_CELL = "art/env32/Pass.png", 32
function Render:piece(name, x, y, flip)
  if not self.boardArt then
    self.boardArt = { img = self:loadSheet(BOARD_ART), quads = {} }
    local w, h = self.boardArt.img:getDimensions()
    for i, n in ipairs(BOARD_PIECES) do
      self.boardArt.quads[n] = love.graphics.newQuad((i - 1) * BOARD_CELL, 0, BOARD_CELL, BOARD_CELL, w, h)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  local img, q = self.boardArt.img, self.boardArt.quads[name]
  local k = BP / BOARD_CELL
  if flip then love.graphics.draw(img, q, math.floor(x) + BP, math.floor(y), 0, -k, k)
  else love.graphics.draw(img, q, math.floor(x), math.floor(y), 0, k, k) end
end
-- Fill a canvas rectangle with pieces on a grid anchored at (ax, ay), picking among `names` by cell.
function Render:pieces(names, x0, y0, x1, y1, ax, ay)
  if x1 <= x0 or y1 <= y0 then return end
  local sx, sy, sw, sh = love.graphics.getScissor()
  love.graphics.intersectScissor(math.floor(x0), math.floor(y0), math.ceil(x1 - x0), math.ceil(y1 - y0))
  local i0, j0 = math.floor((x0 - ax) / BP), math.floor((y0 - ay) / BP)
  for j = j0, math.floor((y1 - ay) / BP) do
    for i = i0, math.floor((x1 - ax) / BP) do
      local n = type(names) == "string" and names or names[(i * 7 + j * 13) % #names + 1]
      self:piece(n, ax + i * BP, ay + j * BP)
    end
  end
  if sx then love.graphics.setScissor(sx, sy, sw, sh) else love.graphics.setScissor() end
end

-- The sky over the pass and the mountains either side of it, in Mini Medieval's dusk colours, at the art's
-- pixel size (2 canvas px). The sky lightens in steps toward the horizon, dithered where two steps meet; two
-- ridges drift at different speeds behind the pass, the far one with snow on its peaks.
-- The sky at dusk, fixed on the screen while the pass scrolls under it: night above, a glow at the horizon,
-- streaks of cloud lit from below, two ridges of mountains and a line of pines, each layer drifting slower
-- the farther it is. Values step down from the far ridge to the pines, so each layer stands off the next.
-- (The sky's middle steps and the ridges are blends between the pack's colours: the sky is only a backdrop.)
local SKY = { { "2a2942", 0.22 }, { "3e3458", 0.48 }, { "534664", 0.68 }, { "7a4f6e", 0.84 }, { "c0677a", 1 } }
local FAR, FAR_LIT, NEAR, PINE, PINE_TOP = "3e3458", "7a4f6e", "2a2942", "1f1a33", "24505f"
local function tri(x) local f = x - math.floor(x); return 1 - math.abs(f * 2 - 1) end
local function ridge(x, seed) -- jagged peaks: triangle waves of three lengths, summed
  return tri(x / 173 + seed) * 0.55 + tri(x / 71 + seed * 1.7) * 0.3 + tri(x / 29 + seed * 2.3) * 0.15
end
function Render:drawPassSky(bottom)
  local top, horizon = MAP_H, MAP_H + 150
  local y0 = top
  for k, c in ipairs(SKY) do
    local y1 = math.floor(top + (horizon - top) * c[2])
    hex(c[1]); love.graphics.rectangle("fill", 0, y0, PANEL_X, y1 - y0 + 1)
    if k > 1 then -- a dithered seam: every other pixel of the band above, for three rows
      hex(SKY[k - 1][1])
      for x = 0, PANEL_X, 4 do
        love.graphics.rectangle("fill", x, y0, 2, 2); love.graphics.rectangle("fill", x + 2, y0 + 2, 2, 2)
        if k == #SKY then love.graphics.rectangle("fill", x, y0 + 4, 2, 2) end
      end
    end
    y0 = y1
  end
  hex(SKY[#SKY][1]); love.graphics.rectangle("fill", 0, horizon, PANEL_X, bottom - horizon)
  -- Clouds: three rows of streaks, thick where two waves agree; lit pink or orange on their undersides.
  for row, c in ipairs({ { 0.06, "2a2942", "3e3458" }, { 0.18, "3e3458", "7a4f6e" }, { 0.42, "6a4f72", "e67a84" }, { 0.66, "8c5a78", "e67a84" },
                         { 0.86, "c0677a", "e67146" } }) do
    local cy = math.floor((top + (horizon - top) * c[1]) / 2) * 2
    local shift = self.camX * (0.03 + row * 0.02) + row * 97
    for x = 0, PANEL_X, 2 do
      local wx = math.floor((x + shift) / 2) * 2
      local n = tri(wx / 263 + row * 0.31) * 0.65 + tri(wx / 89 + row * 0.77) * 0.35 -- long, thin streaks
      if n > 0.7 then
        local th = math.min(6, math.floor((n - 0.7) * 16) * 2)
        if th > 0 then
          hex(c[2]); love.graphics.rectangle("fill", x, cy - th, 2, th)
          hex(c[3]); love.graphics.rectangle("fill", x, cy, 2, 2)
        end
      end
    end
  end
  -- The ridges.
  for layer = 1, 2 do
    local speed, base, height, seed = 0.15, horizon + 10, 120, 0.37
    if layer == 2 then speed, base, height, seed = 0.3, horizon + 60, 100, 0.81 end
    local shift = self.camX * speed
    local prev
    for x = 0, PANEL_X, 2 do
      local wx = math.floor((x + shift) / 2) * 2
      local h = math.floor(ridge(wx, seed) * height / 2) * 2
      local y = base - h
      hex(layer == 1 and FAR or NEAR); love.graphics.rectangle("fill", x, y, 2, bottom - y)
      if layer == 1 and prev and y < prev then -- the sunward slopes catch the last light
        hex(FAR_LIT); love.graphics.rectangle("fill", x, y, 2, 2)
      end
      prev = y
    end
  end
  -- The pines: a ragged line of triangles, their tips touched with green.
  local shift = self.camX * 0.5
  local base = horizon + 64
  for x = 0, PANEL_X, 2 do
    local wx = math.floor((x + shift) / 2) * 2
    local cell = math.floor(wx / 12)
    local tall = 10 + ((cell * 7919) % 5) * 4
    local h = math.floor((tall - math.abs((wx % 12) - 6) * tall / 7) / 2) * 2
    local y = base - math.max(4, h)
    hex(PINE); love.graphics.rectangle("fill", x, y, 2, bottom - y)
    if h >= tall - 4 then hex(PINE_TOP); love.graphics.rectangle("fill", x, y, 2, 2) end
  end
end

-- A siege ladder from its foot (fx, fy) to its top (tx, ty), in canvas pixels, on the art's 2 px grid: two
-- outlined wooden rails and a rung every 10 px, so it reads as a ladder and not as two lines.
-- Where a band's ladder stands, in canvas pixels: foot (fx, fy), top (tx, ty); nil when the band has none.
-- The bands the picture still shows at a wall: the rules drop a band the moment the round resolves, but the
-- picture keeps it (and its ladder) until the blow that kills it lands.
function Render:bandsShownAt(b, wi)
  local out = {}
  for _, e in ipairs(b.enemies) do
    if e.wall == wi and (e.health > 0 or self:shown(e) > 0 or self.boardFade[e]) then out[#out + 1] = e end
  end
  return out
end

function Render:ladderEnds(b, e)
  local p = (self.boardGoal and self.boardGoal[e]) or self.boardPos[e]
  if not p or self:stageOf(e) == "ground" or not b.walls[e.wall] then return nil end
  local L = self:passLayout(b)
  local w, k = L.walls[e.wall], 0
  for i, o in ipairs(self:bandsShownAt(b, e.wall)) do if o == e then k = i end end
  k = e.ladderAt or k
  -- Each band on its own ladder, from where it stands: several ladders fan out from the wall's face.
  local x1, top = self:V(w.x1, w.top)
  local fx, fy = self:V(p.x + 4, L.ground(e.wall - 1))
  return fx, fy, x1 + 2 + (k - 1) * 6, top - 6 + (k - 1) * 10
end

function Render:ladder(fx, fy, tx, ty)
  local OUT, RAIL, RUNG = { 0x18, 0x12, 0x29 }, { 0x76, 0x40, 0x32 }, { 0xa1, 0x5c, 0x34 }
  local function col(c) love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1) end
  local len = math.max(2, fy - ty)
  local function at(y, off) return math.floor((fx + (tx - fx) * (fy - y) / len + off) / 2) * 2 end
  local W = 8 -- between the rails
  for pass = 1, 2 do -- the outline first, then the wood over it
    col(pass == 1 and OUT or RAIL)
    for y = math.floor(ty / 2) * 2, fy, 2 do
      for _, off in ipairs({ 0, W }) do
        local x = at(y, off)
        if pass == 1 then love.graphics.rectangle("fill", x - 2, y - 2, 6, 6) else love.graphics.rectangle("fill", x, y, 2, 2) end
      end
    end
    for y = math.floor((fy - 6) / 2) * 2, ty + 4, -10 do
      local x0, x1 = at(y, 0), at(y, W)
      if pass == 1 then love.graphics.rectangle("fill", x0, y - 2, x1 - x0 + 2, 6)
      else col(RUNG); love.graphics.rectangle("fill", x0 + 2, y, x1 - x0 - 2, 2); col(RAIL) end
    end
  end
end

function Render:drawPass(b, ui)
  local P, L = self.P, self:passLayout(b)
  local bottom = VIEW_BOT
  love.graphics.setScissor(0, MAP_H * 1, PANEL_X, BOARD_VIEW_H) -- scissor in canvas pixels
  -- Sky, and the mountains either side of the pass (they drift slower than the pass).
  self:drawPassSky(bottom)
  -- Ground, one zone at a time, rising toward the keep; range stakes on the killing grounds.
  for k = 0, L.n do
    local z = L.zone[k]
    local x0 = self:V(z[1], 0)
    local x1, gy = self:V(z[2], L.ground(k))
    if k == L.n then x0 = self:V(0, 0) end
    local ax = -self.camX
    self:pieces({ "grass1", "grass2", "grass3" }, x0, gy - 4, x1, gy + 28, ax, gy - 4)
    self:pieces({ "earth1", "earth2" }, x0, gy + 28, x1, bottom, ax, gy + 28)
    if k > 0 and k < L.n then
      for sx = z[2] - 20, z[1] + 30, -40 do
        local px, py = self:V(sx, L.ground(k))
        self:piece("stake", px - 16, py - 30)
      end
    end
  end
  -- The keep.
  do
    local x0, top = self:V(L.keep.x0, L.ground(L.n) - 110)
    local x1 = self:V(L.keep.x1, 0)
    self:pieces("keep_top", x0, top - BP, x1, top, x0, top - BP)
    self:pieces("keep", x0, top, x1, bottom, x0, top)
    self:piece("keep_window", x0 + 24, top + 16)
    rgb(P.rgb.black); love.graphics.rectangle("fill", x1 - 2, top - BP + 16, 2, bottom - top + BP)
    bar(self, x0, top - 40, x1 - x0, (self.keepShown or b.keep.health) / b.keep.max, "gold")
  end
  -- Walls: a solid block from the walkway down, a parapet on the outer edge, courses of stone.
  for wi = 1, L.n do
    local w = L.walls[wi]
    local x0, top = self:V(w.x0, w.top)
    local x1 = self:V(w.x1, 0)
    -- Stone from the walk down, the walk's coping on top, the parapet on the outer (right) edge and a kerb on
    -- the inner. A wall lost in an earlier siege is broken along the top and flies the host's banner.
    local lost = b.walls[wi].lost
    local breached = not lost and b:breached(wi)
    self:pieces((lost or breached) and "broken" or "coping", x0, top, x1, top + BP, x0, top)
    self:pieces("stone", x0, top + BP, x1, bottom, x0, top)
    rgb(P.rgb.black)
    love.graphics.rectangle("fill", x0, top, 2, bottom - top)
    love.graphics.rectangle("fill", x1 - 2, top, 2, bottom - top)
    if lost then self:piece("banner", x0 + (x1 - x0) / 2 - 8, top - BP + 6)
    else
      if not breached then self:piece("merlon", x1 - BP, top - 26) end
      self:piece("lip", x0, top - 28)
      -- The wall's own health, on its outer face below the walk.
      local wall = b.walls[wi]
      local shownHp = (self.wallShown and self.wallShown[wi]) or wall.hp
      if shownHp < wall.max_hp then
        rgb(P.rgb.black); love.graphics.rectangle("fill", x1 - 44, top + 38, 40, 6)
        bar(self, x1 - 42, top + 40, 36, shownHp / wall.max_hp, "bone")
      end
    end
    -- Ladders under bands at the foot or on the wall, leaning on the parapet.
    for _, e in ipairs(self:bandsShownAt(b, wi)) do
      local fx, fy, tx, ty = self:ladderEnds(b, e)
      if fx then self:ladder(fx, fy, tx, ty) end
    end
  end
  -- Slots. Empty ones are faint outlines; the selected one pulses; where the selected or dragged company
  -- may go now is outlined in blue; the drop target is bright.
  local drop = ui.drag and ui.mx and self:boardPick(b, ui.mx, ui.my)
  local mover = (ui.drag and ui.drag.kind == "unit" and ui.drag.unit) or b:unitAt(ui.bw, ui.bs, ui.bf)
  local legal = {}
  if not self:boardBusy() and (b.phase == "orders" or (ui.drag and ui.drag.kind == "unit")) then
    for _, p in ipairs(self:legalSlots(b, mover)) do legal[p.wall .. ":" .. p.slot .. ":" .. tostring(p.field)] = true end
  end
  for wi = 1, L.n do
    for _, field in ipairs({ false, true }) do
      local h = b:holder(wi, field)
      for s = 1, h and h.size or 0 do
        local sx, sy = self:slotXY(b, wi, s, field)
        local x, y = self:V(sx - SLOT_W / 2 + 2, sy - SLOT_H)
        local here = h.slots[s]
        local key = wi .. ":" .. s .. ":" .. tostring(field)
        if drop and drop.kind == "slot" and drop.wall == wi and drop.slot == s and drop.field == field then
          rgb(P.uiRGB.white); love.graphics.rectangle("line", x + 0.5, y + 0.5, SLOT_W - 5, SLOT_H - 1)
        elseif ui.bw == wi and ui.bs == s and (ui.bf or false) == field then
          rgb(P.uiRGB.c1, 0.55 + 0.3 * math.sin(self.boardFrame / 6))
          love.graphics.rectangle("line", x + 0.5, y + 0.5, SLOT_W - 5, SLOT_H - 1)
        elseif legal[key] and not here and mover then
          rgb(P.uiRGB.c2, 0.8); love.graphics.rectangle("line", x + 2.5, y + 4.5, SLOT_W - 9, SLOT_H - 7)
        elseif not here then
          -- An empty place: four faint corners, not a box, so the scenery shows through.
          rgb(P.uiRGB.white, field and 0.25 or 0.35)
          local bx, by, bw, bh = x + 4, y + 12, SLOT_W - 12, SLOT_H - 14
          for _, c in ipairs({ { bx, by, 1, 1 }, { bx + bw - 1, by, -1, 1 }, { bx, by + bh - 1, 1, -1 }, { bx + bw - 1, by + bh - 1, -1, -1 } }) do
            love.graphics.rectangle("fill", math.min(c[1], c[1] + 4 * c[3]) + (c[3] < 0 and 1 or 0), c[2], 4, 1)
            love.graphics.rectangle("fill", c[1], math.min(c[2], c[2] + 4 * c[4]) + (c[4] < 0 and 1 or 0), 1, 4)
          end
        end
      end
    end
    if drop and ui.drag and ui.drag.kind == "fitting" and drop.wall == wi and not drop.field then
      local w = L.walls[wi]
      local x0, top = self:V(w.x0, w.top)
      rgb(P.uiRGB.c2); love.graphics.rectangle("line", x0 + 0.5, top + 0.5, w.x1 - w.x0 - 1, 26)
    end
  end
  -- Oil pouring down the outer face.
  local oil = self.boardOil
  if oil then
    local w = L.walls[oil.wall]
    local x1, top = self:V(w.x1, w.top)
    local _, gy = self:V(0, L.ground(oil.wall - 1))
    local fade = 1 - oil.age / oil.life
    rgb(P.ramp.gold[3], fade)
    love.graphics.rectangle("fill", x1 + 2, top - 4, 4, (gy - top) * math.min(1, oil.age / 12))
    local p = self.boardPos[oil.to]
    if p and oil.age > 10 then
      local px = self:V(p.x, 0)
      rgb(P.ramp.blood[3], fade)
      love.graphics.rectangle("fill", px - 18, gy - 8 - (oil.age % 4), 50, 6)
    end
  end
  -- Units and fittings.
  love.graphics.setShader(self.shader)
  self:sendFixed()
  do
    local kx, ky = self:V(L.keep.x0 + 28, L.ground(L.n) - 60)
    self:sprite("shrine", kx, ky, "gold", 0)
  end
  -- Draw from the back (left, higher) to the front so nearer crowds overlap farther ones.
  local order = {}
  for u, p in pairs(self.boardPos) do
    if self:shown(u) > 0 or self.boardFade[u] then order[#order + 1] = u end
  end
  table.sort(order, function(a, c)
    local pa, pc = self.boardPos[a], self.boardPos[c]
    if pa.y ~= pc.y then return pa.y < pc.y end
    return pa.x > pc.x
  end)
  for _, u in ipairs(order) do
    local p = self.boardPos[u]
    local dragged = ui.drag and ui.drag.kind == "unit" and ui.drag.unit == u
    local x, y = self:V(p.x, p.y)
    if x > -80 and x < PANEL_X + 80 then self:crowd(b, u, x, y, dragged and 0.35 or 1) end
  end
  for wi = 1, L.n do
    local f = b.walls[wi].fitting
    if f then
      local x0, top = self:V(L.walls[wi].x0, L.walls[wi].top)
      local alpha = (ui.drag and ui.drag.kind == "fitting" and ui.drag.wall == wi) and 0.35 or 1
      if f.def.effect then
        for k = 1, f.def.charges do
          self:sprite("potion", x0 + 2 + (k - 1) * 13, top + 6, k <= f.charges and "gold" or "stone", 0, false, false, false, alpha, 1)
        end
      else
        self:sprite("i_blade", x0 + 4, top + 6, "bone", 0, false, false, false, alpha, 1)
      end
    end
  end
  love.graphics.setShader()
  local sel = b:unitAt(ui.bw, ui.bs, ui.bf)
  local ca = sel and self.crestAt and self.crestAt[sel]
  if ca and self:shown(sel) > 0 then self:uiIcon("diamond", ca[1] - 4, ca[2] - 10 + math.floor(math.sin(self.boardFrame / 10) * 1.5)) end
  self:boardLabels(b, order, sel)
  -- Arrows in flight: a handful of shafts on an arc, each pointing along it.
  love.graphics.setLineWidth(2)
  for _, a in ipairs(self.boardArrows) do
    local p0, p1 = self.boardPos[a.from], self.boardPos[a.to]
    if p0 and p1 and a.delay <= 0 then
      rgb(a.ally and P.ramp.bone[3] or P.ramp.ember[3])
      local f = a.age / a.life
      local function at(g)
        return self:V(U.lerp(p0.x + (a.k - 2) * 3, p1.x + (a.k - 2) * 6, g),
                      U.lerp(p0.y - 30, p1.y - 14 + (a.k % 2) * 4, g) - math.sin(g * math.pi) * 40)
      end
      local x1, y1 = at(f)
      local x0, y0 = at(math.max(0, f - 0.06))
      local dx, dy = x1 - x0, y1 - y0
      local len = math.max(0.01, math.sqrt(dx * dx + dy * dy))
      love.graphics.line(x1 - dx / len * 8, y1 - dy / len * 8, x1, y1)
    end
  end
  love.graphics.setLineWidth(1)
  self:drawCutaway(b)
  -- What is being dragged follows the pointer.
  if ui.drag and ui.mx then
    love.graphics.setShader(self.shader)
    if ui.drag.kind == "unit" then self:crowd(b, ui.drag.unit, ui.mx, ui.my + 20, 0.85)
    else
      local f = b.walls[ui.drag.wall].fitting
      if f then self:sprite(f.def.effect and "potion" or "i_blade", ui.mx - 6, ui.my - 6, f.def.effect and "gold" or "bone", 0, false, false, false, 0.85, 1) end
    end
    love.graphics.setShader()
  end
  love.graphics.setScissor()
end

-- The top bar: on the left the selected wall's crest, name and health (written by drawBoardText); on the right
-- the whole pass in miniature: the keep, a tower for each wall (a blue flag where your companies hold it, a red
-- one where the host took it), pips for companies (blue) and bands (red), and a gold frame round the part the
-- main view shows.
function Render:drawStrip(b, ui)
  local L = self:passLayout(b)
  hex(NIGHT); love.graphics.rectangle("fill", 0, 0, PANEL_X, MAP_H)
  plate(2, 2, PANEL_X - 4, MAP_H - 5, "dark", 2)
  self:uiIcon("crest", 6, 6, 2)
  self:uiIcon("armour", 44, 26)
  hex(GOLD_D); love.graphics.rectangle("fill", STRIP_X0 - 6, 8, 1, MAP_H - 17)
  local x0, x1, y0, y1 = STRIP_X0, PANEL_X - 8, 6, MAP_H - 9
  love.graphics.setScissor(x0, y0, x1 - x0, y1 - y0)
  hex("534664"); love.graphics.rectangle("fill", x0, y0, x1 - x0, y1 - y0)
  local gk = L.ground(L.n) -- the keep's ground, the highest: towers stand clear of the bar's top
  local function my(wy) return y0 + 18 + (wy - gk) / (BASE_Y - gk) * (y1 - y0 - 22) end
  for k = 0, L.n do
    local z = L.zone[k]
    local zx0 = k == L.n and x0 or mapX(L, z[1])
    local gy = math.floor(my(L.ground(k)))
    hex("56642e"); love.graphics.rectangle("fill", zx0, gy, mapX(L, z[2]) - zx0 + 1, y1 - gy)
    hex("7e9432"); love.graphics.rectangle("fill", zx0, gy, mapX(L, z[2]) - zx0 + 1, 1)
  end
  self:uiIcon("keep", mapX(L, (L.keep.x0 + L.keep.x1) / 2) - 8, my(L.ground(L.n)) - 15)
  for wi = 1, L.n do
    local w = L.walls[wi]
    local tx, ty = mapX(L, (w.x0 + w.x1) / 2) - 8, math.floor(my(w.top)) - 13
    self:uiIcon("tower", tx, ty)
    if b.walls[wi].lost then self:uiIcon("flag", tx + 7, ty - 3)
    elseif #b:unitsOn(wi) > 0 then self:uiIcon("flag_blue", tx + 7, ty - 3) end
  end
  for u, p in pairs(self.boardPos) do
    if self:shown(u) > 0 then
      hex(NIGHT); love.graphics.rectangle("fill", mapX(L, p.x) - 2, my(p.y) - 5, 4, 4)
      hex(u.side == "ally" and "6dba79" or "c23753"); love.graphics.rectangle("fill", mapX(L, p.x) - 1, my(p.y) - 4, 2, 2)
    end
  end
  love.graphics.setScissor()
  local fx0, fx1 = math.floor(mapX(L, self.camX)), math.floor(mapX(L, self.camX + PANEL_X))
  hex(NIGHT); love.graphics.rectangle("line", fx0 - 0.5, y0 - 1.5, fx1 - fx0 + 1, y1 - y0 + 3)
  hex(GOLD); love.graphics.rectangle("line", fx0 + 0.5, y0 - 0.5, fx1 - fx0 - 1, y1 - y0 + 1)
end

-- The roster: one card per recruit, in the order their companies stand along the pass, left to right as
-- on screen (the keep's end first); the fallen at the end. Cards slide when companies change places.
function Render:rosterOrder(b)
  local rank = {}
  for i, p in ipairs(b:places()) do rank[p.wall .. ":" .. p.slot .. ":" .. tostring(p.field)] = i end
  local order = {}
  for i, u in ipairs(b.roster) do order[i] = u end
  local function key(u)
    if u.health <= 0 or not u.wall then return -1 end
    return rank[u.wall .. ":" .. u.slot .. ":" .. tostring(u.field)] or 0
  end
  table.sort(order, function(a, c)
    local ka, kc = key(a), key(c)
    if ka ~= kc then return ka > kc end
    return a.rid < c.rid
  end)
  return order
end

-- A captain's 16 px face (tools/drawportraits16.py) in a frame of the company's colour, 36 canvas px square.
-- False when the captain has no 16 px face.
local PORTRAIT16 = { portrait_aldo = 0, portrait_mirel = 1, portrait_tam = 2, portrait_hesk = 3, portrait_bram = 4,
                     portrait_sella = 5, portrait_dell = 6, portrait_ruk = 7, portrait_hanna = 8,
                     portrait_hild = 9, portrait_wenna = 10, portrait_corran = 11 }
function Render:portrait16(u, x, y, alive, k)
  k = k or 2
  local size = 16 * k + 4
  local col = PORTRAIT16[u.recruit.portrait or ""]
  if not col then return false end
  self.portrait16Img = self.portrait16Img or self:loadSheet("art/board16/portraits.png")
  self.portrait16Quad = self.portrait16Quad or love.graphics.newQuad(0, 0, 16, 16, self.portrait16Img:getDimensions())
  self.portrait16Quad:setViewport(col * 16, 0, 16, 16, self.portrait16Img:getDimensions())
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  local r = self.P.ramp[u.def.ramp] or self.P.ramp.stone
  local a = alive and 1 or 0.35
  hex(NIGHT, a); love.graphics.rectangle("fill", x - 1, y - 1, size + 2, size + 2)
  rgb(r[2], a); love.graphics.rectangle("fill", x, y, size, size)
  rgb(r[1], a); love.graphics.rectangle("fill", x + 2, y + 2, size - 4, size - 4)
  love.graphics.setColor(1, 1, 1, a)
  love.graphics.draw(self.portrait16Img, self.portrait16Quad, x + 2, y + 2, 0, k, k)
  if self.boardFlash[u] then
    love.graphics.setBlendMode("add"); love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.draw(self.portrait16Img, self.portrait16Quad, x + 2, y + 2, 0, k, k)
    love.graphics.setBlendMode("alpha")
  end
  love.graphics.setShader(shader)
  return true
end

-- The roster: a card per recruit with the captain's face, name and crest, the company's pips, a mark if the
-- captain is wounded, and its second's face. The selected card has a gold rim and a gold diamond over it. Cards narrow to fit every company;
-- narrow cards (compact) show a smaller face and the name below it.
function Render:drawRoster(b, ui)
  hex(NIGHT); love.graphics.rectangle("fill", 0, VIEW_BOT, PANEL_X, ROSTER_H)
  hex(GOLD_D); love.graphics.rectangle("fill", 0, VIEW_BOT, PANEL_X, 1)
  self.cards = {}
  self.cardX = self.cardX or {}
  local sel = b:unitAt(ui.bw, ui.bs, ui.bf)
  local order = self:rosterOrder(b)
  do local kept = {}; for _, u in ipairs(order) do if not u.secondOf then kept[#kept + 1] = u end end; order = kept end
  if b.phase ~= "deploy" then -- during a wave: only the companies at the wall under attack (and the one picked)
    local front, here = b:frontWall(), {}
    for _, u in ipairs(order) do if u.health > 0 and not u.secondOf and (u.wall == front or u == sel) then here[#here + 1] = u end end
    if #here > 0 then order = here end
  end
  local cw = math.min(CARD_W, math.floor((PANEL_X - 4) / math.max(1, #order)) - 4)
  for i, u in ipairs(order) do
    local goal = 4 + (i - 1) * (cw + 4)
    self.cardX[u] = self.cardX[u] and U.lerp(self.cardX[u], goal, 0.2) or goal
    if math.abs(self.cardX[u] - goal) < 0.5 then self.cardX[u] = goal end
    local c = { x = math.floor(self.cardX[u] + 0.5), y = VIEW_BOT + 4, w = cw, h = ROSTER_H - 7, unit = u,
                compact = cw < 100 }
    self.cards[#self.cards + 1] = c
    local picked = sel == u or (ui.drag and ui.drag.unit == u)
    local alive = u.health > 0
    plate(c.x, c.y, c.w, c.h, picked and "hot" or (alive and "dark" or "dim"), picked and 2 or 1)
    local k = c.compact and 2 or 3
    local face = 16 * k + 4
    c.face = face
    if not (Render.HD and self:portrait16(u, c.x + 2, c.y + 2, alive, k)) then
      love.graphics.setShader(self.shader)
      self:sprite(u.recruit.portrait or self:frameName(u.def.sprite), c.x + 3, c.y + 3, u.def.ramp, 0, false,
        false, self.boardFlash[u] ~= nil, alive and 1 or 0.3, 3)
      love.graphics.setShader()
    end
    if alive and u.recruit.crest then
      if c.compact then self:crest(u, c.x + face - 4, c.y + face - 12, 1) else self:crest(u, c.x + c.w - 9, c.y + 4, 1) end
    end
    if alive then
      local sx = c.compact and c.x + face + 5 or c.x + face + 6
      local sy = c.compact and c.y + 6 or c.y + 17
      local room = math.max(3, math.floor((c.x + c.w - 4 - sx) / 4))
      local max = b:maxPips(u)
      pipRow(sx, sy, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9), max, true, math.min(room, max > 10 and math.ceil(max / 2) or max))
      if u.second then self:portrait16(u.second, c.x + c.w - 22, c.y + c.h - 22, true, 1) end
    end
    if picked then self:uiIcon("diamond", c.x + c.w - 12, c.y - 6) end
  end
end

-- What a company does where it stands, for the panel: a name, a line, an icon.
function Render:roleOf(b, u, wi, slot, field)
  if field then
    if slot ~= 1 and b:unitsIn(wi)[1] ~= u then
      return "Behind on the ground", "Cannot reach the band crossing. Move it to the front place (1 order) to fight.", "fight"
    end
    return "Killing ground", "Strikes the band crossing before this wall.", "fight"
  end
  local ladder = slot <= b:ladderCount(wi)
  if u and R.rangedWeapon(b, u) then
    if ladder then return "Archers at a ladder", "Shoot, but cannot push a ladder off: the band on it will climb. Swap a spear or axe company here.", "sword" end
    return "Archers", "Shoot enemy bowmen first; else the head of the column.", "sword"
  end
  if slot == 1 then return "Vanguard", "Holds the first ladder. Fresh men strike harder: rotate tired companies out.", "chevron" end
  if ladder then return "At a ladder", "Fights the band on this ladder and pushes it off. Fresh men strike harder.", "chevron" end
  return "Behind the ladders", "No ladder here; fights a foothold if it is nearest. Swap it forward (1 order) to fight.", "tower"
end

-- The side panel, as cards: the wave and the orders left; the selected captain; what the company does there;
-- an order card for each thing it can do now (click, or its key); the band coming at this wall; and the main
-- button. Frames are drawn here and kept in self.panelCards; drawBoardText writes in them.
function Render:drawBoardPanel(b, ui)
  local X, W = PANEL_X + 8, PANEL_W - 16
  local s = self.scale
  hex(NIGHT); love.graphics.rectangle("fill", PANEL_X, 0, PANEL_W, CH)
  plate(PANEL_X + 2, 2, PANEL_W - 4, CH - 4, "night", 2)
  local cards = {}
  self.panelCards, self.buttons = cards, {}
  local function lines(font, text, w)
    local _, wrapped = font:getWrap((text:gsub("{%w+}", "")), w * s)
    return #wrapped * font:getHeight() * font:getLineHeight() / s
  end
  local function over(x, y, w, h) return ui.mx and ui.mx >= x and ui.mx <= x + w and ui.my >= y and ui.my <= y + h end
  -- The wave, between two gold rules with diamonds at their ends; the orders left as gold squares.
  local head = ("Wave %d / %d"):format(math.max(1, b.wave + (b.phase == "deploy" and 1 or 0)), b.def.waves)
  local hw = self:textW(self.midFont, head)
  cards[#cards + 1] = { kind = "head", text = head, x = X + (W - hw) / 2, y = 6 }
  for _, side in ipairs({ { X, X + (W - hw) / 2 - 6 }, { X + (W + hw) / 2 + 6, X + W } }) do
    hex(GOLD_D); love.graphics.rectangle("fill", side[1] + 4, 12, side[2] - side[1] - 8, 1)
    self:uiIcon("diamond", side[1] - 1, 9, 1, 0.9); self:uiIcon("diamond", side[2] - 7, 9, 1, 0.9)
  end
  cards[#cards + 1] = { kind = "orders", x = X, y = 28 }
  for i = 1, b.G.board_order_points + (b.leaderOrders or 0) do -- the leader's extra orders get pips too
    local px = X + 82 + (i - 1) * 14
    hex(NIGHT); love.graphics.rectangle("fill", px - 1, 28, 12, 12)
    hex(i <= b.points and GOLD or DUSK); love.graphics.rectangle("fill", px, 29, 10, 10)
    if i <= b.points then hex(GOLD_L); love.graphics.rectangle("fill", px, 29, 10, 1) end
  end
  hex(GOLD_D); love.graphics.rectangle("fill", X, 46, W, 1)
  -- The captain, or the empty place.
  local busy = self:boardBusy()
  local u = b:unitAt(ui.bw, ui.bs, ui.bf)
  local wall = b.walls[ui.bw]
  local y = 51
  local ch = 58 -- grows when the captain's traits run to more lines than fit
  if u then
    local ty = b:maxPips(u) > 10 and 42 or 39
    ch = math.max(58, ty + lines(self.smallFont, self:captainTraits(b, u), W - 50) + 5)
  end
  plate(X, y, W, ch, "dark")
  local c = { kind = "captain", x = X, y = y, w = W, h = ch, unit = u }
  cards[#cards + 1] = c
  if u then
    if not (Render.HD and self:portrait16(u, X + 4, y + 6, u.health > 0, 2)) then
      love.graphics.setShader(self.shader)
      self:sprite(u.recruit.portrait or self:frameName(u.def.sprite), X + 4, y + 6, u.def.ramp, 0, false, false, false, 1, 3)
      love.graphics.setShader()
    end
    hex(GOLD_D, 0.6); love.graphics.rectangle("fill", X + 46, y + 29, W - 52, 1)
    local max = b:maxPips(u)
    pipRow(X + 46, y + 33, math.ceil(self:shown(u) / b:pipSize(u) - 1e-9), max, true, max > 10 and math.ceil(max / 2) or max)
    if u.second then self:portrait16(u.second, X + W - 24, y + 4, true, 1) end
  else
    self:uiIcon(ui.bf and "fight" or "tower", X + 8, y + 14)
  end
  y = y + ch + 4
  -- What it does there.
  if wall then
    local title, text, icon = self:roleOf(b, u, ui.bw, ui.bs, ui.bf)
    if not u then
      if not ui.bf and ui.bs <= b:ladderCount(ui.bw) then title, text, icon = ui.bs == 1 and "Vanguard's place" or "A ladder's place", "Empty: the band on this ladder will climb.", "chevron"
      else title, text = "An empty place", "Drag a company here, or pick one below." end
    end
    if u and b.phase == "orders" and u.moved then text = text .. " Has moved this round." end
    local h = math.max(28, 14 + lines(self.smallFont, text, W - 30) + 3)
    plate(X, y, W, h, "dark")
    self:uiIcon(icon, X + 5, y + math.floor((h - 16) / 2))
    cards[#cards + 1] = { kind = "info", x = X, y = y, w = W, h = h, title = title, text = text }
    y = y + h + 4
  end
  -- Order cards: the company's own order, the wall's fitting, mending the wall.
  local function order(title, text, cost, key, action, icon, spent)
    local h = math.max(28, 14 + lines(self.smallFont, text, W - 30) + 3)
    local live = action and not spent
    local hot = live and over(X, y, W, h)
    plate(X, y, W, h, spent and "dim" or (hot and "hot" or "dark"))
    if icon == "potion" then
      love.graphics.setShader(self.shader)
      self:sprite("potion", X + 6, y + math.floor((h - 12) / 2), "gold", 0, false, false, false, spent and 0.4 or 1, 1)
      love.graphics.setShader()
    else self:uiIcon(icon, X + 5, y + math.floor((h - 16) / 2), 1, spent and 0.4 or 1) end
    local chip = spent and "Used" or (cost == 0 and "Free") or (cost == 1 and "1 order" or ("%d orders"):format(cost))
    local cwid = self:textW(self.smallFont, chip) + 6
    local kx = X + W - 14
    plate(kx - cwid - 3, y + 2, cwid, 11, "night")
    if key and not spent then plate(kx, y + 2, 10, 11, "gold") end
    cards[#cards + 1] = { kind = "order", x = X, y = y, w = W, h = h, title = title, text = text, chip = chip,
                          chipX = kx - cwid, key = (not spent) and key or nil, keyX = kx, spent = spent }
    if live then self.buttons[#self.buttons + 1] = { x = X, y = y, w = W, h = h, action = action } end
    y = y + h + 4
  end
  if not busy and b.phase == "orders" and u and u.recruit.ability then
    local ab = b.D.abilities[u.recruit.ability]
    order(ab.name, ab.text, ab.cost, "A", "ability", "crest", u.used or b.points < ab.cost)
  end
  if not busy and b.phase == "orders" and u and u.second and u.second.recruit.ability then
    local ab = b.D.abilities[u.second.recruit.ability]
    local short = u.second.recruit.short or u.second.name:match("^%S+")
    order(("%s: %s"):format(short, ab.name), ab.text, ab.cost, "S", "ability2", "crest", u.second.used or b.points < ab.cost)
  end
  if not busy and b.phase == "deploy" and u and u.recruit.solitary then
    local text = ("No second, and never a second to anyone. Moving costs two orders. Broken, %s dies."):format(
      u.recruit.short or u.name)
    local h = math.max(28, 14 + lines(self.smallFont, text, W - 30) + 3)
    plate(X, y, W, h, "dark")
    self:uiIcon("crest", X + 5, y + math.floor((h - 16) / 2))
    cards[#cards + 1] = { kind = "info", x = X, y = y, w = W, h = h, title = "Fights alone", text = text }
    y = y + h + 4
  elseif not busy and b.phase == "deploy" and u then
    local text = u.second and ("%s stands beside %s, with their men and their order. Next company, or none."):format(u.second.name, u.recruit.short or u.name:match("^%S+"))
      or "Join another company to this one: their men add up, both orders are its own, and both captains share its fate."
    order(u.second and "Second: " .. (u.second.recruit.short or u.second.name:match("^%S+")) or "Take a second", text, 0, "S", "second", "crest", false)
  end
  local f = wall and not ui.bf and wall.fitting
  if f and f.def.effect and not busy and b.phase == "orders" then
    order(("%s  %d/%d"):format(f.def.name, f.charges, f.def.charges), f.def.text:gsub("^Order: ", ""), f.def.cost, "O", "fitting",
      "potion", f.charges <= 0 or b.points < f.def.cost)
  elseif f and not f.def.effect then
    local h = math.max(28, 14 + lines(self.smallFont, f.def.text, W - 30) + 3)
    plate(X, y, W, h, "dark")
    self:uiIcon("tower", X + 5, y + math.floor((h - 16) / 2))
    cards[#cards + 1] = { kind = "info", x = X, y = y, w = W, h = h, title = f.def.name, text = f.def.text }
    y = y + h + 4
  end
  if not busy and b.phase == "orders" and wall and not ui.bf and not wall.lost and wall.hp < wall.max_hp then
    order("Mend the wall", ("Masons patch it before the host strikes: +%d."):format(b.G.board_repair),
      b.G.board_repair_cost, "M", "repair", "tower", wall.repaired or b.points < b.G.board_repair_cost)
  end
  -- The main button, and above it the band coming at this wall.
  local by = CH - 50
  local label = busy and "Next" or (b.phase == "deploy" and "Begin") or (b.phase == "orders" and "Fight") or nil
  if label then
    plate(X, by, W, 34, "button", over(X, by, W, 34) and 2 or 1)
    self:uiIcon("fight", X + 6, by + 1, 2)
    plate(X + W - 42, by + 11, 36, 12, "night")
    cards[#cards + 1] = { kind = "go", x = X, y = by, w = W, h = 34, text = label, key = "Space" }
    self.buttons[#self.buttons + 1] = { x = X, y = by, w = W, h = 34, action = "go" }
    if busy then self.buttons[#self.buttons + 1] = { x = X, y = CH - 15, w = W, h = 11, action = "skip" } end
  end
  local top, foot, ground = {}, {}, {}
  if wall then top, foot, ground = b:column(ui.bw) end
  local e = top[1] or foot[1] or ground[1]
  local p = ui.mx and self:boardPick(b, ui.mx, ui.my)
  local hover = p and p.kind == "band"
  if hover then e = p.unit end
  if not (e and (b.phase == "orders" or b.phase == "deploy")) then -- no band to show: the news fills the space
    if y + 10 < by - 6 then cards[#cards + 1] = { kind = "news", x = X, y = y, w = W, y1 = by - 6 } end
  else
    local where = (self:stageOf(e) == "wall" and "On the wall") or (self:stageOf(e) == "foot" and "On the ladders") or "In the column"
    local compact = by - 6 - 62 < y -- the orders filled the panel: the band in two lines
    local h = compact and 30 or 62
    local ny = by - 6 - h
    plate(X, ny, W, h, "dark")
    if e and compact then
      self:uiIcon("banner", X + 4, ny + 7)
      pipRow(X + W - 4 - b:maxPips(e) * 4, ny + 6, math.ceil(self:shown(e) / b:pipSize(e) - 1e-9), b:maxPips(e), false)
    elseif e then
      self:uiIcon("banner", X + 4, ny + 8, 2)
      pipRow(X + 42, ny + 27, math.ceil(self:shown(e) / b:pipSize(e) - 1e-9), b:maxPips(e), false)
    end
    local more = #top + #foot + #ground - 1
    cards[#cards + 1] = { kind = "band", x = X, y = ny, w = W, h = h, band = e, where = where, more = more, hover = hover,
                          compact = compact }
    -- Between the orders and the band: the latest news, newest at the foot.
    if ny - 6 > y + 10 then cards[#cards + 1] = { kind = "news", x = X, y = y, w = W, y1 = ny - 6 } end
  end
end

-- What a band will do, in a few plain words: "Shoots Garmund: 1 pip", "Hacks the wall: 2 pips; on the wall in 2 rounds".
function Render:intentWords(b, e)
  local it = e.intent
  if not it or it.act == "wait" then return it and it.text or nil end
  local function who(t) return t and (t.recruit.short or t.name:match("^%S+")) or "" end
  local w
  local function pips(n) return n == 1 and "1 pip" or ("%d pips"):format(n) end
  if it.act == "shoot" then w = ("Shoots %s: %s"):format(who(it.target), pips(it.dmg))
  elseif it.act == "fight" then w = ("Fights %s: %s"):format(who(it.target), pips(it.dmg))
  elseif it.act == "hack" then w = ("Hacks the wall: %s"):format(pips(it.dmg))
  elseif it.act == "keep" then w = ("Strikes the keep: %s"):format(pips(it.dmg))
  elseif it.act == "cross" then w = "Crosses to the next wall"
  else w = it.climb and "Climbs" or "Held off by the vanguard" end
  if it.climb then w = w .. ((e.ladder or 2) <= 1 and "; on the wall next round" or ("; on the wall in %d rounds"):format(e.ladder)) end
  return w
end
-- The mark for what a band will do, shown on its plate.
local INTENT_ICON = { shoot = "bow", hack = "axe", fight = "sword", keep = "axe", cross = "flag", climb = "ladder" }

-- Plates under every unit in the scene: its pips, and for a band a mark for what it will do (a bow, an axe, a
-- sword; "x2" when the blow has an edge; a ladder with the rounds until it is up). While a round plays, the unit acting has a
-- gold rim and the one it strikes a red one. Frames are drawn here and the words kept in self.labels for
-- drawBoardText. order: the units drawn, back to front.
function Render:boardLabels(b, order, sel)
  local labels = {}
  self.labels = labels
  local bt = self.beat
  local calm = not self:boardBusy() and b.phase == "orders"
  for _, u in ipairs(order) do
    local shown = self:shown(u)
    local p = self.boardPos[u]
    local x, y = self:V(p.x + self:lungeOffset(u), p.y)
    if shown > 0 and x > -30 and x < PANEL_X + 30 then
      local have = math.max(0, math.ceil(shown / b:pipSize(u) - 1e-9))
      local max = b:maxPips(u)
      local per = max > 10 and math.ceil(max / 2) or max
      local pw, ph = math.min(max, per) * 4 - 1, math.ceil(max / per) * 4 - 1
      local px, py = math.floor(x - pw / 2 - 3), math.floor(y + 4)
      local style, thick = "night", 1
      if bt and bt.actor == u then style, thick = "hot", 2
      elseif bt and bt.target == u then style, thick = "warn", 2
      elseif u == sel then style = "hot" end
      plate(px, py, pw + 6, ph + 6, style, thick)
      pipRow(px + 3, py + 3, have, max, u.side == "ally", per)
      if u.side ~= "ally" then
        local it = calm and u.intent
        local bx = px + pw + 7
        if it and INTENT_ICON[it.act] then
          plate(bx, py - 4, 10, 10, "night")
          self:uiIcon(INTENT_ICON[it.act], bx + 1, py - 3)
          if it.dmg and it.dmg > 1 then labels[#labels + 1] = { text = "x" .. it.dmg, x = bx + 11, y = py - 3, colour = "e67a84" } end
        end
        if it and it.climb and u.ladder then -- the rounds until its ladders are up
          plate(px - 18, py - 4, 17, 10, "warn")
          self:uiIcon("ladder", px - 17, py - 3)
          labels[#labels + 1] = { text = tostring(u.ladder), x = px - 7, y = py - 2 }
        end
      elseif u.wounded then
        labels[#labels + 1] = { text = "Wounded", x = px + pw + 9, y = py, colour = "e67a84" }
      end
    end
  end
  -- The caption of the beat playing, across the top of the scene.
  self.captionBox = nil
  if bt and bt.caption then
    local hint = "Space  >"
    local hw = math.ceil(self:textW(self.smallFont, hint))
    local font = self.headFont
    if self:textW(font, bt.caption) + hw + 24 > PANEL_X - 8 then font = self.font end
    local wrapW = PANEL_X - 8 - hw - 24
    local _, wrapped = font:getWrap(bt.caption, wrapW * self.scale)
    local tw = math.min(wrapW, math.ceil(self:textW(font, bt.caption)))
    local lh = font:getHeight() * font:getLineHeight() / self.scale
    local w = tw + hw + 24
    local cx = math.floor((PANEL_X - w) / 2)
    plate(cx, MAP_H + 6, w, math.ceil(#wrapped * lh) + 6, bt.waiting and "hot" or "night", 1)
    self.captionBox = { x = cx + 7, y = MAP_H + 9, text = bt.caption, font = font, w = tw, hintX = cx + w - hw - 7, hint = bt.waiting and hint }
  end
end

-- The cutaway (bible: Defense mode > The picture): a melee blow is shown as the two crowds it stands for,
-- side on, across the foot of the scene: your men from the left under their captain's standard, the band from
-- the right, a figure for each pip. They charge, they meet, and a man falls for every pip the blow took. It
-- holds with the caption.
local CUT_H = 96
-- What the cutaway shows, fixed when its beat starts: a figure for every pip each side has (counted before the
-- blow lands), the men already down from the blow just before (when it carries on from it), and how many fall now.
function Render:cutState(b, bt, prev)
  local m = bt.melee
  local ally = m.from.side == "ally" and m.from or m.to
  local band = ally == m.from and m.to or m.from
  if not (ally and band and ally.side == "ally" and band.side ~= "ally") then return nil end
  local carryOn = prev and prev.ally == ally and prev.band == band and prev.round == b.round
  local c = { ally = ally, band = band, round = b.round, carryOn = carryOn }
  if carryOn then
    c.nA, c.nB, c.downA, c.downB = prev.nA, prev.nB, prev.downA + prev.fallA, prev.downB + prev.fallB
  else
    c.nA = U.clamp(math.ceil(self:shown(ally) / b:pipSize(ally) - 1e-9), 1, 12)
    c.nB = U.clamp(math.ceil(self:shown(band) / b:pipSize(band) - 1e-9), 1, 10)
    c.downA, c.downB = 0, 0
  end
  c.fallA = (m.to == ally) and math.max(0, math.min(c.nA - c.downA, m.pips)) or 0
  c.fallB = (m.to == band) and math.max(0, math.min(c.nB - c.downB, m.pips)) or 0
  return c
end

function Render:drawCutaway(b)
  local bt = self.beat
  self.cutBox = nil
  if not (bt and bt.type == "cut" and bt.melee) then return end
  local c = bt.cut
  if not c then return end
  local ally, band, m = c.ally, c.band, bt.melee
  local x0, x1 = 16, PANEL_X - 16
  local y0 = VIEW_BOT - CUT_H - 6
  local slide = c.carryOn and 1 or math.min(1, bt.age / 8)
  local yTop = math.floor(y0 + (1 - slide) * 30)
  plate(x0 - 3, yTop - 3, x1 - x0 + 6, CUT_H + 6, "night", 2)
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  local skyH = math.floor(CUT_H * 0.5)
  for i, c in ipairs({ "2a2942", "3e3458", "534664", "7a4f6e" }) do
    hex(c); love.graphics.rectangle("fill", x0, yTop + (i - 1) * skyH / 4, x1 - x0, math.ceil(skyH / 4))
  end
  hex("56642e"); love.graphics.rectangle("fill", x0, yTop + skyH, x1 - x0, CUT_H - skyH)
  hex("7e9432"); love.graphics.rectangle("fill", x0, yTop + skyH, x1 - x0, 2)
  hex("402e2b"); love.graphics.rectangle("fill", x0, yTop + CUT_H - 6, x1 - x0, 6)
  local nA, nB = c.nA, c.nB
  local land = bt.land
  local t = math.min(1, bt.age / land)
  local ease = 1 - (1 - t) * (1 - t)
  local mid = (x0 + x1) / 2
  local gy = yTop + CUT_H - 12
  local kindA, kindB = self:troopKind(ally) or "spear", self:troopKind(band) or "clan_spear"
  local frameNo = math.floor(self.boardFrame / 8)
  local clashed = bt.age >= land
  -- Only the side that strikes charges; the other stands where the fighting is. Men already down stay down.
  local function side(n, kind, ramp, isAlly, down, fall)
    local dir = isAlly and 1 or -1
    local attacking = (m.from == ally) == isAlly
    -- a counter-blow carries on where the first ended: the strikers lunge from where they stand
    local e = (attacking and not c.carryOn) and ease or 1
    local lunge = (attacking and c.carryOn) and dir * 8 * math.sin(math.min(1, bt.age / land) * math.pi) or 0
    local startX = isAlly and (x0 + 60) or (x1 - 28)
    local files = math.ceil(n / 2)
    local reach = (mid - dir * 10) - (startX + dir * 20 * (files - 1)) -- the front files meet in the middle
    for i = n, 1, -1 do -- figures 1 and 2 are the front file; the back rank stands a step behind and higher
      local rank, file = (i - 1) % 2, math.floor((i - 1) / 2)
      local home = startX + dir * 20 * (files - 1 - file) + reach - dir * 10 * rank -- where it stands in the fighting
      local fx = home - reach * (1 - e) + lunge
      local fy = gy - rank * 8
      if i <= down or (clashed and i <= down + fall) then -- the fallen lie where the fighting is, and stay there
        self:troop(kind, 1, ramp, home - dir * 6, gy + 1 - rank * 8, not isAlly, 0.65, false, 1, 2, isAlly and -math.pi / 2 or math.pi / 2)
      else
        local fr = clashed and (bt.age < bt.dur and attacking and ((frameNo + i) % 2 == 0 and 3 or 1) or 1)
          or (attacking and ((frameNo + i) % 2 + 1) or 1)
        self:troop(kind, fr, ramp, fx, fy, not isAlly, rank > 0 and 0.8 or false, clashed and bt.age < land + 6, 1, 2)
      end
    end
  end
  if band.champion then self:standard(x1 - 14, gy, 52, band, 1, true) end
  side(nB, kindB, band.def.ramp, false, c.downB, c.fallB)
  if ally.recruit.solitary then
    -- A solitary champion has no ranks: they stand in the fighting themself, larger than a man
    -- (bible: Solitary champions).
    local attacking = m.from == ally
    local reachX = mid - 34
    local fx = attacking and not c.carryOn and (x0 + 40 + (reachX - x0 - 40) * ease) or reachX
    if attacking and c.carryOn then fx = fx + 8 * math.sin(math.min(1, bt.age / land) * math.pi) end
    local hit = clashed and not attacking and bt.age < land + 6
    self:figure(ally, (clashed and attacking and bt.age < bt.dur) and 5 or (hit and 6 or 0), fx, gy + 2, false, 1, hit, 3)
  else
    -- the captain under the standard, behind the men
    self:standard(x0 + 14, gy, 52, ally, 1)
    self:figure(ally, clashed and 5 or 0, x0 + 30, gy, false, 1, false, 2)
    side(nA, kindA, ally.def.ramp, true, c.downA, c.fallA)
  end
  love.graphics.setShader(shader)
  self.cutBox = { y0 = yTop, y1 = yTop + CUT_H, lx = x0 + 22, rx = x1 - 6, y = yTop + 3, allyStrikes = m.from == ally,
                  left = ally.recruit.solitary and ally.name
                    or ("%s's %s"):format(ally.recruit.short or ally.name:match("^%S+"), ally.def.name),
                  right = b:bandName(band) }
end

function Render:drawBoard(b, ui)
  if self.board ~= b then self:setBoard(b) end
  love.graphics.setCanvas(self.canvas)
  love.graphics.clear(0, 0, 0, 1)
  self:drawPass(b, ui)
  self:drawStrip(b, ui)
  self:drawRoster(b, ui)
  self:drawBoardPanel(b, ui)
  if not self:boardBusy() and b.phase == "event" and b.event then
    for i, ch in ipairs(b.event.choices) do
      local bt = { x = 80, y = 186 + (i - 1) * 18, w = 296, h = 15, label = ("%d  %s"):format(i, ch.label), action = "choice" .. i }
      self.buttons[#self.buttons + 1] = bt
    end
  end
  if not self:boardBusy() and b.phase == "challenge" and b.challenge then self:drawChallenge(b) end
  if b.phase == "duel" and b.duel then self:drawDuel(b) end
  love.graphics.setCanvas()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.canvas, self.ox, self.oy, 0, self.scale, self.scale)
  self:drawBoardText(b, ui)
end

-- Duels (bible: Defense mode > Duels). The challenge: the champion's words, and a button for each captain who
-- could answer it, in two columns, and one to refuse.
local DUEL_BOX = { x = 24, y = 52, w = 400, h = 240 }
function Render:drawChallenge(b)
  local x, y, w = 40, 64, 368
  local l = b:duelists()
  local rows = math.ceil(#l / 2)
  local h = 96 + rows * 18 + 22
  plate(x, y, w, h, "dark", 2)
  self.challengeBox = { x = x, y = y, w = w }
  for i, u in ipairs(l) do
    local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
    local arms = u.recruit.arms or 2
    self.buttons[#self.buttons + 1] = { x = x + 12 + col * 176, y = y + 96 + row * 18, w = 170, h = 15,
      label = ("%d  %s answers (%d wounds)"):format(i, u.name, b.G.duel_wounds[arms] or 4), action = "challenge" .. i }
    plate(x + 8 + col * 176, y + 93 + row * 18, 172, 16, "night")
  end
  self.buttons[#self.buttons + 1] = { x = x + 12, y = y + 96 + rows * 18 + 4, w = 344, h = 15,
    label = ("0  Refuse: %d more bands join the column"):format(b.G.duel_refused_bands), action = "challenge0" }
  plate(x + 8, y + 93 + rows * 18 + 4, 348, 16, "night")
end

-- The duel: the two of them alone on the grass in front of the wall, their wounds as pips over their heads, his
-- words (which give his next move away, most of the time), and the three moves.
function Render:drawDuel(b)
  local d = b.duel
  local X, Y, W, H = DUEL_BOX.x, DUEL_BOX.y, DUEL_BOX.w, DUEL_BOX.h
  plate(X, Y, W, H, "dark", 2)
  -- an exchange plays for 18 frames: the winner lunges, the loser flashes
  if self.duelSeen ~= d.exchange then self.duelSeen, self.duelAge = d.exchange, 0 end
  self.duelAge = (self.duelAge or 0) + 1
  local playing = d.last and self.duelAge < 18
  local sx0, sy0, sw, sh = X + 10, Y + 44, W - 20, 104
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  local skyH = math.floor(sh * 0.5)
  for i, c in ipairs({ "2a2942", "3e3458", "534664", "7a4f6e" }) do
    hex(c); love.graphics.rectangle("fill", sx0, sy0 + (i - 1) * skyH / 4, sw, math.ceil(skyH / 4))
  end
  hex("56642e"); love.graphics.rectangle("fill", sx0, sy0 + skyH, sw, sh - skyH)
  hex("7e9432"); love.graphics.rectangle("fill", sx0, sy0 + skyH, sw, 2)
  hex("402e2b"); love.graphics.rectangle("fill", sx0, sy0 + sh - 6, sw, 6)
  local gy = sy0 + sh - 10
  local mid = sx0 + sw / 2
  local hitA = playing and d.last.hitA > 0 and self.duelAge > 6
  local hitB = playing and d.last.hitB > 0 and self.duelAge > 6
  local lungeA = playing and d.last.hitB > 0 and math.sin(math.min(1, self.duelAge / 12) * math.pi) * 18 or 0
  local lungeB = playing and d.last.hitA > 0 and math.sin(math.min(1, self.duelAge / 12) * math.pi) * 18 or 0
  self:figure(d.ally, lungeA > 0 and 5 or (hitA and 6 or 0), mid - 48 + lungeA, gy, false, 1, hitA, 3)
  self:standard(sx0 + sw - 24, gy, 60, d.foe, 1, true)
  self:troop("champion", lungeB > 0 and 3 or 1, d.foe.def.ramp, mid + 48 - lungeB, gy, true, false, hitB, 1, 3)
  -- wounds left, as pips over each of them
  pipRow(math.floor(mid - 48 - d.maxA * 2), sy0 + 8, d.hpA, d.maxA, true, d.maxA)
  pipRow(math.floor(mid + 48 - d.maxB * 2), sy0 + 8, d.hpB, d.maxB, false, d.maxB)
  love.graphics.setShader(shader)
  local M = b.D.duels.moves
  for i, id in ipairs(b.D.duels.order) do
    self.buttons[#self.buttons + 1] = { x = X + 12, y = Y + H - 62 + (i - 1) * 18, w = W - 24, h = 15,
      label = ("%d  %s"):format(i, M[id].text), action = "duel_" .. id }
    plate(X + 8, Y + H - 65 + (i - 1) * 18, W - 16, 16, "night")
  end
end

function Render:drawBoardText(b, ui)
  local P, s, L = self.P, self.scale, self:passLayout(b)
  -- Write text at canvas (x, y): coloured with {tags}, or all in one colour (hex).
  local function put(font, text, x, y, colour, w, align)
    love.graphics.setFont(font)
    local t = text
    if self.digitFor[font] and not text:find("{") then -- a heading font: its numbers in Atkinson (capsPrint)
      if colour then hex(colour) else love.graphics.setColor(1, 1, 1, 1) end
      return self:capsPrint(font, text, self:wx(x), self:wy(y), w and w * s, align)
    end
    if colour then hex(colour) else love.graphics.setColor(1, 1, 1, 1); t = self:coloured(text) end
    if w then love.graphics.printf(t, self:wx(x), self:wy(y), w * s, align or "left")
    else love.graphics.print(t, self:wx(x), self:wy(y)) end
  end
  local function say(text, x, y, w) put(self.smallFont, text, x, y, nil, w) end
  -- The top bar: the selected wall's name and health.
  local wall = b.walls[ui.bw]
  if wall then
    local big = self:textW(self.midFont, wall.name) <= STRIP_X0 - 54
    put(big and self.midFont or self.headFont, wall.name, 44, big and 7 or 9, "dacea4")
    local hp = math.floor((self.wallShown and self.wallShown[ui.bw] or wall.hp) + 0.5)
    local t = wall.lost and "{warn}Taken by the host" or hp <= 0 and "{warn}Breached" or ("%d / %d"):format(hp, wall.max_hp)
    put(self.headFont, t, 56, 26)
  end
  -- The scene: plates and ribbons, and the keep.
  love.graphics.setScissor(self:wx(0), self:wy(MAP_H), PANEL_X * s, BOARD_VIEW_H * s) -- the scene's words stay in the scene
  local cut = self.cutBox
  for _, l in ipairs(self.labels or {}) do
    if not (cut and l.y > cut.y0 - 8) then put(self.smallFont, l.text, l.x, l.y, l.colour or "fff1a9") end
  end
  if cut then
    put(self.font, cut.left, cut.lx, cut.y, cut.allyStrikes and "fff1a9" or "8c8a86")
    local rw = self:textW(self.font, cut.right)
    put(self.font, cut.right, cut.rx - rw, cut.y, cut.allyStrikes and "8c8a86" or "e67a84")
  end
  love.graphics.setScissor()
  local cb = self.captionBox
  if cb then
    put(cb.font, cb.text, cb.x, cb.y, "fff1a9", cb.w + 1)
    if cb.hint then put(self.smallFont, cb.hint, cb.hintX, cb.y + 1, math.floor(self.boardFrame / 20) % 2 == 0 and "ebb85b" or "c78539") end
  end
  do
    local x, y = self:V(L.keep.x0, L.ground(L.n) - 136)
    if x > -40 and x < PANEL_X - 30 and y > MAP_H then
      local k = math.ceil((self.keepShown or b.keep.health) / b.G.board_keep_pip - 1e-9)
      local lost = 0
      if b.phase == "orders" and not self:boardBusy() then
        for _, e in ipairs(b:enemiesAt(#b.walls + 1)) do if e.intent and e.intent.dmg then lost = lost + e.intent.dmg end end
      end
      say(("{quiet}Keep %d"):format(k) .. (lost > 0 and (" {warn}-%d"):format(lost) or ""), x, y)
    end
  end
  -- Roster cards.
  for _, c in ipairs(self.cards or {}) do
    local u = c.unit
    local short = u.recruit.short or u.name:match("^%S+")
    local room = c.compact and c.w - 6 or c.w - c.face - 20
    local name = self:textW(self.font, u.name) <= room and u.name or short
    if c.compact then put(self.smallFont, name, c.x + 3, c.y + c.face + 2, "dacea4")
    else put(self.font, name, c.x + c.face + 6, c.y + 4, "dacea4") end
    if u.health > 0 then
      local sx = c.x + c.face + (c.compact and 5 or 6)
      local sy = (c.compact and c.y + 6 or c.y + 17) + (b:maxPips(u) > 10 and 10 or 6)
      if u.wounded then put(self.smallFont, "Wounded", sx, sy, "e67a84")
      elseif u.second and not c.compact then put(self.smallFont, "+ " .. (u.second.recruit.short or u.second.name:match("^%S+")), sx, sy, "aea47e") end
    else
      put(self.smallFont, u.dead and "Fallen" or "Carried off", c.x + c.face + 6, c.y + 20, "c23753")
    end
  end
  -- The panel's cards.
  local W = PANEL_W - 16
  for _, c in ipairs(self.panelCards or {}) do
    if c.kind == "head" then put(self.midFont, c.text, c.x, c.y, "fff1a9")
    elseif c.kind == "orders" then
      put(self.midFont, "Orders", c.x, c.y, "dacea4")
      local phase = { deploy = "Deploy", event = "War event", won = "Victory", lost = "Defeat" }
      if phase[b.phase] then put(self.smallFont, phase[b.phase], c.x, c.y + 4, "aea47e", W, "right") end
    elseif c.kind == "captain" then
      local u = c.unit
      if u then
        local title = (u.recruit.title or u.def.name):gsub("^%l", string.upper)
        put(self.headFont, u.name, c.x + 46, c.y + 5, "fff1a9")
        put(self.smallFont, title, c.x + 46, c.y + 17, "aea47e")
        put(self.smallFont, self:captainTraits(b, u), c.x + 46, c.y + (b:maxPips(u) > 10 and 42 or 39), nil, W - 50)
      else
        put(self.headFont, ui.bf and "Killing ground" or (wall and wall.name or ""), c.x + 30, c.y + 12, "fff1a9")
        put(self.smallFont, ui.bf and ("before the " .. (wall and wall.name:lower() or "")) or ("Place %d on the walk"):format(ui.bs or 1),
          c.x + 30, c.y + 25, "aea47e")
      end
    elseif c.kind == "info" or c.kind == "order" then
      put(self.font, c.title, c.x + 26, c.y + 4, c.spent and "8c8a86" or "fff1a9")
      put(self.smallFont, c.text, c.x + 26, c.y + 15, c.spent and "8c8a86" or "dacea4", W - 30)
      if c.chip then put(self.smallFont, c.chip, c.chipX, c.y + 4, c.spent and "8c8a86" or "ebb85b") end
      if c.key then put(self.smallFont, c.key, c.keyX + 3, c.y + 4, NIGHT) end
    elseif c.kind == "band" then
      local e = c.band
      if e and c.compact then
        put(self.font, b:bandName(e):gsub("^%l", string.upper), c.x + 24, c.y + 4, "fff1a9")
        local it = self:intentWords(b, e)
        if it then put(self.smallFont, it, c.x + 24, c.y + 17, "e67a84", W - 28) end
      elseif e then
        put(self.smallFont, c.where, c.x + 42, c.y + 4, "aea47e")
        if not c.hover then put(self.smallFont, c.more > 0 and ("+%d behind"):format(c.more) or "the last", c.x, c.y + 26, "aea47e", W - 5, "right") end
        put(self.font, b:bandName(e):gsub("^%l", string.upper), c.x + 42, c.y + 13, "fff1a9")
        local it = self:intentWords(b, e)
        if it then put(self.smallFont, it, c.x + 42, c.y + 34, "e67a84", W - 46) end
        local traits = {}
        local et = self:edgeText(b, e)
        if et then traits[#traits + 1] = et end
        if b:armoured(e) then traits[#traits + 1] = "Armoured" end
        if e.champion then traits[#traits + 1] = e.champion .. " leads them" end
        if #traits > 0 then put(self.smallFont, table.concat(traits, ". "), c.x + 42, c.y + 46, "aea47e", W - 46) end
      else
        put(self.smallFont, "No band is coming at this wall.", c.x + 8, c.y + 20, "aea47e", W - 16)
      end
    elseif c.kind == "go" then
      put(self.titleFont, c.text, c.x + 42, c.y + 9, GOLD_L)
      put(self.smallFont, c.key, c.x + W - 40, c.y + 14, "ebb85b", 32, "center")
    elseif c.kind == "news" then
      local lh = self.smallFont:getHeight() * self.smallFont:getLineHeight() / s
      local y = c.y1
      for i = #b.log, math.max(1, #b.log - 8), -1 do
        local _, wrapped = self.smallFont:getWrap((b.log[i]:gsub("{%w+}", "")), W * s)
        y = y - #wrapped * lh
        if y < c.y then break end
        put(self.smallFont, "{quiet}" .. b.log[i]:gsub("{white}", "{quiet}"), c.x, y, nil, W)
      end
    end
  end
  put(self.smallFont, self:boardBusy() and "Hold Space: run.  Enter: skip" or
    (b.inRun and "Esc  title (the campaign is lost)" or "R  restart     Esc  title"), PANEL_X + 8, CH - 13,
    "8c8a86", W, "center")
  -- Damage numbers: one per unit per beat, rising and fading.
  love.graphics.setFont(self.font)
  for _, f in ipairs(self.boardFloaters) do
    local x, y2 = self:V(f.x, f.y - f.age * 0.3)
    if x > 0 and x < PANEL_X - 20 and y2 > MAP_H and y2 < VIEW_BOT then
      local t = (f.who and (f.who .. " ") or "") .. "-" .. f.amount
      local tx, ty, a = self:wx(x - self:textW(self.font, t) / 2), self:wy(y2), math.min(1, 2 - f.age / 30)
      hex(NIGHT, a) -- a dark edge, so the number reads over the figures
      for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do love.graphics.print(t, tx + d[1] * s, ty + d[2] * s) end
      rgb(P.ramp[f.ally and "blood" or "gold"][3], a)
      love.graphics.print(t, tx, ty)
    end
  end
  if b.phase == "challenge" and b.challenge and not self:boardBusy() and self.challengeBox then
    local c = self.challengeBox
    self:lines({ "{c1}A challenge", "", b:challengeText(b.D.duels.challenge) }, c.x + 12, c.y + 10, c.w - 24)
    for _, bt in ipairs(self.buttons) do
      if bt.action:match("^challenge") then say("{c1}" .. bt.label:sub(1, 1) .. "{white}" .. bt.label:sub(2), bt.x, bt.y) end
    end
  elseif b.phase == "duel" and b.duel then
    local d, X, Y, W, H = b.duel, DUEL_BOX.x, DUEL_BOX.y, DUEL_BOX.w, DUEL_BOX.h
    self:lines({ ("{c1}%s{white} against {warn}%s{white}"):format(d.ally.name, d.foe.champion), d.tell }, X + 12, Y + 8, W - 24)
    local M = b.D.duels.moves
    if d.last then
      local l = d.last
      local res = (l.hitA > 0 and l.hitB > 0) and "Both are cut."
        or l.hitB > 0 and ("%s is cut."):format(d.foe.champion)
        or l.hitA > 0 and ("%s is cut."):format(d.ally.recruit.short or d.ally.name)
        or "Neither gives ground."
      say(("You: %s. He: %s. %s"):format(M[l.mine].name:lower(), M[l.his].name:lower(), res), X + 12, Y + H - 84, W - 24)
    end
    for _, bt in ipairs(self.buttons) do
      if bt.action:match("^duel_") then say("{c1}" .. bt.label:sub(1, 1) .. "{white}" .. bt.label:sub(2), bt.x, bt.y) end
    end
  elseif b.phase == "event" and b.event and not self:boardBusy() then
    self:box(70, 90, 316, 150)
    self:lines({ "{c1}" .. b.event.title, "", b.event.text }, 82, 100, 292)
    for _, bt in ipairs(self.buttons) do
      if bt.x < PANEL_X then say("{c1}" .. bt.label:sub(1, 1) .. "{white}" .. bt.label:sub(2), bt.x, bt.y) end
    end
  elseif (b.phase == "won" or b.phase == "lost") and not self:boardBusy() then
    self:box(120, 150, 216, 50)
    self:lines({ b.phase == "won" and "{c1}The keep stands" or "{warn}The keep has fallen",
                 b.inRun and "Space  back to the fortress" or "R  play again   Esc  title" },
      132, 158, 200)
  end
end

---------------------------------------------------------------------------
-- Popups (the fortress: recruits, the smith, the bed) and the fade between days. Drawn on the screen over
-- the game; option rows are kept in canvas pixels for the mouse (promptRects).
---------------------------------------------------------------------------
-- A person's painted face (data/tiles.lua portraits) in its frame at canvas (x, y), 48 canvas pixels
-- square. Returns false if they have none.
function Render:portraitAt(id, x, y)
  -- Our 16 px faces (tools/drawportraits16.py), at three times their size in a frame: 48 canvas pixels square.
  local col = id and (PORTRAIT16[id] or PORTRAIT16["portrait_" .. id])
  if not col then return false end
  local s = self.scale
  self.portrait16Img = self.portrait16Img or self:loadSheet("art/board16/portraits.png")
  self.portrait16Quad = self.portrait16Quad or love.graphics.newQuad(0, 0, 16, 16, self.portrait16Img:getDimensions())
  self.portrait16Quad:setViewport(col * 16, 0, 16, 16, self.portrait16Img:getDimensions())
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  self:frame("row", x - 2, y - 2, 52, 52, true) -- the frame first: it paints its own middle
  hex(NIGHT); love.graphics.rectangle("fill", self:wx(x), self:wy(y), 48 * s, 48 * s)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.portrait16Img, self.portrait16Quad, self:wx(x), self:wy(y), 0, 3 * s, 3 * s)
  love.graphics.setShader(shader)
  return true
end

-- The mark for "someone may join you": a small figure and a green plus, 20 canvas pixels wide.
function Render:recruitMark(x, y)
  local TL = self.game.D.tiles
  self:screenTile(TL.sprites.player, x, y, 12, 0, false, true)
  self:screenTile(TL.icons.recruit, x + 10, y + 4, 10)
end

-- A popup laid out as cards (the expedition popup; bible: Art direction > Interface): a header with the
-- person's face, name and strength; a heading; a card for each choice, two to a row, showing its key,
-- name, days and what it brings back as icons; a wide card for the last choice; key hints at the foot.
function Render:drawCardPrompt(ui)
  local p, s, P = ui.prompt.p, self.scale, self.P
  local IC = self.game.D.tiles.icons
  love.graphics.setColor(0, 0, 0, 0.5)
  love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  local x, y, w, h = 8, 6, 432, 348
  self.promptBox = { x = x, y = y, w = w, h = h }
  self:frame("window", x, y, w, h, true)
  local cream = { 0.93, 0.88, 0.76 }
  -- Header.
  local hasFace = p.portrait and (self:portraitAt(p.portrait[1], x + 10, y + 8) or self:portraitAt(p.portrait[3], x + 10, y + 8))
  local tx = hasFace and x + 66 or x + 14
  love.graphics.setFont(self.headFont); rgb(P.uiRGB.c1)
  self:capsPrint(self.headFont, p.name or p.title or "", self:wx(tx), self:wy(y + 12))
  love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
  love.graphics.print(p.subtitle or "", self:wx(tx), self:wy(y + 24))
  love.graphics.setColor(0.6, 0.45, 0.25, 1)
  love.graphics.rectangle("fill", self:wx(tx), self:wy(y + 34), 200 * s, s)
  love.graphics.setFont(self.font); rgb(cream)
  love.graphics.print(p.ask or "", self:wx(tx), self:wy(y + 40))
  if p.bar then
    local bx, bw = x + w - 164, 150
    rgb(cream)
    self:capsPrint(self.headFont, ("%s  %d / %d"):format(p.bar.label, p.bar.cur, p.bar.max), self:wx(bx), self:wy(y + 14), bw * s, "center")
    self:frame("row", bx, y + 28, bw, 10, true)
    love.graphics.setColor(0.36, 0.72, 0.3, 1)
    love.graphics.rectangle("fill", self:wx(bx + 2), self:wy(y + 30), (bw - 4) * U.clamp(p.bar.cur / math.max(1, p.bar.max), 0, 1) * s, 6 * s)
  end
  self:ruleHeading(p.section or "", x + w / 2, y + 62, w - 40)

  -- The cards.
  self.promptRects = {}
  local gx, gy, gap = x + 10, y + 80, 6
  local cw, ch = math.floor((w - 20 - gap) / 2), 52
  local cards = {}
  for i, o in ipairs(p.options) do if not o.wide then cards[#cards + 1] = i end end
  local function badge(n, bx, by, dim)
    self:frame("row", bx, by, 12, 12, true, dim and 0.5 or 1)
    love.graphics.setFont(self.smallFont); rgb(dim and P.uiRGB.quiet or P.uiRGB.c1)
    love.graphics.printf(tostring(n), self:wx(bx), self:wy(by + 3), 12 * s, "center")
  end
  for k, i in ipairs(cards) do
    local o, c = p.options[i], p.options[i].card or {}
    local cx = gx + ((k - 1) % 2) * (cw + gap)
    local cy = gy + math.floor((k - 1) / 2) * (ch + gap)
    local r = { x = cx, y = cy, w = cw, h = ch }
    self.promptRects[i] = r
    local sel, dim = i == ui.prompt.sel, o.disabled
    self:frame(sel and "chosen" or "row", cx, cy, cw, ch, true, dim and 0.55 or 1)
    -- What it brings, large, at the left.
    local main
    for _, res in ipairs(self.game.run and self.game.run:resourceIds() or {}) do
      if c.haul and c.haul[res] and not main then main = res end
    end
    self:frame("row", cx + 6, cy + 8, 36, 36, true, dim and 0.5 or 1)
    if main and IC[main] then self:screenTile(IC[main], cx + 12, cy + 14, 24) end
    badge(i, cx + 48, cy + 6, dim)
    love.graphics.setFont(self.headFont)
    if dim then rgb(P.uiRGB.quiet) elseif sel then rgb(P.uiRGB.c1) else rgb(cream) end
    local nm = c.name or o.label
    if self.headFont:getWidth(nm) / s > cw - 64 - 30 then love.graphics.setFont(self.font) end -- long names step down a size
    love.graphics.print(nm, self:wx(cx + 64), self:wy(cy + 8))
    if c.recruit then self:recruitMark(cx + cw - 26, cy + 6) end
    love.graphics.setFont(self.smallFont)
    if c.why then
      rgb(P.uiRGB.warn)
      love.graphics.printf(c.why, self:wx(cx + 48), self:wy(cy + 24), (cw - 54) * s)
    else
      rgb(P.uiRGB.quiet)
      love.graphics.print(("%d days"):format(c.days or 0), self:wx(cx + 48), self:wy(cy + 23))
      local hx = cx + 46
      for _, res in ipairs(self.game.run and self.game.run:resourceIds() or {}) do
        local n = c.haul and c.haul[res]
        if n and IC[res] then
          self:screenTile(IC[res], hx, cy + 31, 16)
          love.graphics.setFont(self.font); rgb(cream)
          local label = ("~%d %s"):format(n, res)
          love.graphics.print(label, self:wx(hx + 17), self:wy(cy + 35))
          hx = hx + 17 + math.ceil(self.font:getWidth(label) / s) + 8
        end
      end
    end
    if sel then -- the pointer (tools/drawframes16.py)
      local bob = math.floor(self.game.frame / 12) % 2
      if (k - 1) % 2 == 0 then self:diamond(self:wx(cx - 5 + bob), self:wy(cy + ch / 2), 3 * s) end
    end
  end
  -- The wide card (staying home, or the like).
  local wy = gy + math.ceil(#cards / 2) * (ch + gap)
  for i, o in ipairs(p.options) do
    if o.wide then
      local r = { x = gx, y = wy, w = w - 20, h = 30 }
      self.promptRects[i] = r
      local sel = i == ui.prompt.sel
      self:frame(sel and "chosen" or "row", r.x, r.y, r.w, r.h, true)
      badge(i, r.x + 8, r.y + 9)
      love.graphics.setFont(self.headFont)
      if sel then rgb(P.uiRGB.c1) else rgb(cream) end
      love.graphics.print(o.label, self:wx(r.x + 26), self:wy(r.y + 5))
      love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
      love.graphics.print(o.detail or "", self:wx(r.x + 26), self:wy(r.y + 17))
      if sel then self:diamond(self:wx(r.x - 5 + math.floor(self.game.frame / 12) % 2), self:wy(r.y + 15), 3 * s) end
      wy = wy + 36
    end
  end
  -- The foot: what the mark means, and the keys.
  self:recruitMark(x + 12, y + h - 22)
  love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
  love.graphics.print("= may join you", self:wx(x + 34), self:wy(y + h - 17))
  self:keyHints({ { "Arrows", "Choose" }, { "Enter", "Confirm" }, { "Esc", "Back" } }, x + w - 132, y + h - 20)
end

-- The war table lives in src/render/wartable.lua.

-- A conversation (bible: Art direction > Interface): a panel along the foot of the screen with the scene still in
-- view above it (the look: Render:drawDialogue below). The words type out (Enter or a click shows the rest at
-- once); the choices come once they are all there. A popup with a face or a speaker is a conversation; a mode
-- may ask for one (layout = "dialogue") for narration, which has no portrait.
local DIALOGUE_CPS = 180 -- letters a second (Erik: much faster than 60)
local function plainText(t) return (tostring(t or ""):gsub("{%w+}", "")) end
local function letterCount(t) local _, n = plainText(t):gsub("[^\128-\191]", ""); return n end
function Render:isDialogue(p)
  return p.layout == "dialogue" or (not p.layout and (p.portrait ~= nil or p.speaker ~= nil))
end
-- How many letters are showing, and how many there are.
function Render:dialogueShown(ui)
  local pr = ui.prompt
  local total = letterCount(pr.p.text)
  if pr.full or not pr.t0 then return total, total end
  return math.min(total, math.floor((love.timer.getTime() - pr.t0) * DIALOGUE_CPS)), total
end
function Render:promptRevealing(ui)
  if not (ui.prompt and self:isDialogue(ui.prompt.p)) then return false end
  local shown, total = self:dialogueShown(ui)
  return shown < total
end
-- The name plate: the speaker, or the title up to its comma; what follows the comma is said quietly beside it.
local function dialogueName(p)
  local title = plainText(p.title)
  if p.speaker then
    if title:sub(1, #p.speaker + 2) == p.speaker .. ", " then return p.speaker, title:sub(#p.speaker + 3) end
    return p.speaker, nil
  end
  local name, rest = title:match("^(.-), (.+)$")
  return name or title, rest
end
-- Coloured text with only its first n letters showing: the rest is there but clear, so lines never re-wrap.
local function revealSegments(segs, n)
  local out, left = {}, n
  for i = 1, #segs, 2 do
    local c, str = segs[i], segs[i + 1]
    if left <= 0 then
      out[#out + 1] = { c[1], c[2], c[3], 0 }; out[#out + 1] = str
    else
      local count, cut = 0, nil
      for b = 1, #str do
        local byte = str:byte(b)
        if byte < 128 or byte >= 192 then
          count = count + 1
          if count > left then cut = b - 1; break end
        end
      end
      if not cut then
        out[#out + 1] = c; out[#out + 1] = str; left = left - count
      else
        out[#out + 1] = c; out[#out + 1] = str:sub(1, cut)
        out[#out + 1] = { c[1], c[2], c[3], 0 }; out[#out + 1] = str:sub(cut + 1)
        left = 0
      end
    end
  end
  return out
end

-- The conversation box, after the owner's Cuthred kit (2026-12, SCYLD-Cuthred: Dialogue.html, UI/). Laid out in
-- the kit's own pixels, 1428 x 804 over the canvas, and drawn in window pixels: the painted portrait at the left,
-- standing up out of the panel, bottom aligned; the name in gold with how they are beside it in italic and a
-- rule to the right edge; the words in Noto Serif 23 on 33, what is said aloud brighter; the choices as plates
-- two to a row along the foot. The panel grows upward when the words and choices need more room. A speaker with
-- no painted portrait (art/portraits/<Name>.png) gets the purple placeholder in the portrait's place.
local KIT_W, CW = 1428, K.CW
local DIALOGUE_FONTS = { serif = "art/fonts/NotoSerif-Regular.ttf", sans = "art/fonts/LiberationSans-Regular.ttf" }
local function kitColour(h, a)
  love.graphics.setColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1)
end
local function kitRGB(h, a)
  return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end
-- Straight quotes set as curly ones, for the page: an opening mark after a space or at the start.
local function curly(s)
  s = s:gsub("(%s)\"", "%1\226\128\156"):gsub("^\"", "\226\128\156"):gsub("\"", "\226\128\157")
  return (s:gsub("'", "\226\128\153"))
end
local OPEN_Q, CLOSE_Q = "\226\128\156", "\226\128\157"
-- Coloured text with what is said aloud (between quotes, the marks included) picked out.
local function speechSegments(self, text)
  local body, said = kitRGB("d4cdd1"), kitRGB("fff0cb")
  local out, inside = {}, false
  local segs = self:coloured(text)
  local white = self.P.uiRGB.white
  for i = 1, #segs, 2 do
    local c, str = segs[i], curly(segs[i + 1])
    local plain = c[1] == white[1] and c[2] == white[2] and c[3] == white[3]
    local pos = 1
    while pos <= #str do
      local a = str:find(inside and CLOSE_Q or OPEN_Q, pos, true)
      local stop = a and (inside and a + #CLOSE_Q - 1 or a - 1) or #str
      if stop >= pos then
        out[#out + 1] = plain and (inside and said or body) or c
        out[#out + 1] = str:sub(pos, stop)
      end
      pos = stop + 1
      if a then inside = not inside end
    end
  end
  if #out == 0 then return { body, "" } end
  return out
end

function Render:dialogueFont(face, size, u)
  local px = math.max(6, math.floor(size * u + 0.5))
  self.dialogueFonts = self.dialogueFonts or {}
  local key = face .. px
  if not self.dialogueFonts[key] then
    local f = love.graphics.newFont(DIALOGUE_FONTS[face], px, "normal")
    f:setFilter("linear", "linear")
    self.dialogueFonts[key] = f
  end
  return self.dialogueFonts[key]
end
-- A person's painted portrait, by name or recruit id: their own painting (art/portraits/<Name>.png), else the
-- war board's (art/siege/heroes/<Name>.png), else the pool's portrait of the figure they are drawn as (data/roster.lua
-- by data/tiles.lua TL.rosterNamed). Returns the path, or nil.
function Render:portraitPath(name, rid)
  self.portraitPaths = self.portraitPaths or {}
  local key = tostring(name) .. "|" .. tostring(rid)
  local hit = self.portraitPaths[key]
  if hit ~= nil then return hit or nil end
  local R0 = require("data.recruits")
  local rec = rid and R0[rid]
  if not rid then
    for id, r in pairs(R0) do if r.name == name or r.short == name then rid, rec = id, r; break end end
  end
  local found
  for _, n in ipairs({ name, rec and rec.name, rec and rec.short }) do
    for _, dir in ipairs({ "art/portraits/", "art/siege/heroes/" }) do
      if not found and n and love.filesystem.getInfo(dir .. n .. ".png") then found = dir .. n .. ".png" end
    end
  end
  local TL = require("data.tiles")
  if not found and rid then
    local e = TL.rosterNamed and TL.rosterById and TL.rosterById[TL.rosterNamed[rid] or ""]
    found = e and e.portrait
  end
  if not found and name and TL.speakerFigure and TL.rosterById then -- a speaker who is not a recruit
    local e = TL.rosterById[TL.speakerFigure[name] or ""]
    found = e and e.portrait
  end
  self.portraitPaths[key] = found or false
  return found
end

function Render:dialogueImage(path)
  self.dialogueImages = self.dialogueImages or {}
  local img = self.dialogueImages[path]
  if img == nil then
    img = love.filesystem.getInfo(path) and love.graphics.newImage(path, { mipmaps = true }) or false
    if img then img:setFilter("linear", "linear"); img:setMipmapFilter("linear") end
    self.dialogueImages[path] = img
  end
  return img or nil
end

function Render:drawDialogue(ui)
  local p = ui.prompt.p
  local u = self.scale * CW / KIT_W           -- window pixels per kit pixel
  local KH = CH * KIT_W / CW                  -- 804
  local toC = CW / KIT_W                      -- kit pixels to canvas pixels, for the mouse
  local function X(x) return self.ox + x * u end
  local function Y(y) return self.oy + y * u end
  local function img(i, x, y, w, h)
    local iw, ih = i:getDimensions()
    love.graphics.draw(i, X(x), Y(y), 0, w * u / iw, h * u / ih)
  end

  local face = p.layout ~= "dialogue" or p.portrait ~= nil or p.speaker ~= nil
  local tx = face and 426 or 48
  local tw = 1382 - tx
  local name, sub = dialogueName(p)
  local body = self:dialogueFont("serif", 23, u)
  body:setLineHeight(33 * u / body:getHeight())
  local function lines(f, text, width)
    local _, wrapped = f:getWrap(plainText(text), width * u)
    return math.max(1, #wrapped)
  end
  local text = p.text or ""
  local textH = text ~= "" and lines(body, curly(plainText(text)), tw) * 33 or 0
  local shown, total = self:dialogueShown(ui)
  local done = shown >= total
  local single = #p.options == 1

  -- The choices: plates two to a row (a lone choice is a "go on" mark at the foot instead).
  local labelF, detailF = self:dialogueFont("serif", 24, u), self:dialogueFont("serif", 19, u)
  local PW, GAP, RGAP = 468, 20, 12
  local plates, rowH, nRows = {}, {}, 0
  if not single then
    for i, o in ipairs(p.options) do
      local ln = lines(labelF, curly(o.label or ""), PW - 73 - 40)
      local dn = (o.detail and o.detail ~= "") and lines(detailF, curly(o.detail), PW - 73 - 24) or 0
      local h = math.max(62, 18 + ln * 30 + dn * 25 + 14)
      local r = math.floor((i - 1) / 2) + 1
      plates[i] = { row = r, col = (i - 1) % 2, ln = ln, dn = dn }
      rowH[r] = math.max(rowH[r] or 0, h)
      nRows = math.max(nRows, r)
    end
  end
  local choicesH = 0
  for r = 1, nRows do choicesH = choicesH + rowH[r] + (r > 1 and RGAP or 0) end
  local need = 75 + textH + (single and 48 or (16 + choicesH)) + 24
  local PH = math.max(292, need)
  local top = KH - PH
  self.promptBox = { x = 0, y = top * toC, w = CW, h = PH * toC }

  -- The panel.
  love.graphics.setColor(1, 1, 1, 1)
  local panel = self:dialogueImage("art/dialogue/Panel.png")
  if panel then img(panel, 0, top, KIT_W, PH)
  else kitColour("1b1a29"); love.graphics.rectangle("fill", X(0), Y(top), KIT_W * u, PH * u) end
  kitColour("d6a664"); love.graphics.rectangle("fill", X(0), Y(top), KIT_W * u, math.max(1, 2 * u))

  -- The portrait: 390 square, bottom aligned, standing up out of the panel.
  if face then
    local path = p.speaker and self:portraitPath(p.speaker)
    local art = path and self:dialogueImage(path)
    local px, py, ps = 12, KH - 390, 390
    if art then
      love.graphics.setColor(0.035, 0.03, 0.07, 0.5) -- the drop shadow
      img(art, px + 6, py - 3, ps, ps)
      love.graphics.setColor(1, 1, 1, 1)
      img(art, px, py, ps, ps)
    else -- no portrait yet: the placeholder, with whose it is
      love.graphics.setColor(0.78, 0.0, 1.0, 1)
      love.graphics.rectangle("fill", X(px + 40), Y(py + 40), (ps - 80) * u, (ps - 40) * u)
      love.graphics.setColor(0.25, 0.0, 0.35, 1)
      love.graphics.setLineWidth(math.max(1, 6 * u))
      love.graphics.rectangle("line", X(px + 48), Y(py + 48), (ps - 96) * u, (ps - 56) * u)
      love.graphics.line(X(px + 56), Y(py + 56), X(px + ps - 56), Y(KH - 16))
      love.graphics.line(X(px + ps - 56), Y(py + 56), X(px + 56), Y(KH - 16))
      love.graphics.setLineWidth(1)
      local nf = self:dialogueFont("serif", 30, u)
      love.graphics.setFont(nf)
      love.graphics.setColor(1, 1, 1, 0.95)
      love.graphics.printf(name, X(px + 40), Y(KH - 70), (ps - 80) * u, "center")
    end
    local fade = self:dialogueImage("art/dialogue/Fade.png")
    love.graphics.setColor(1, 1, 1, 1)
    if fade then img(fade, 0, KH - 74, 420, 74) end
  end

  -- The header: the name, how they are, and a rule to the edge.
  local hy = top + 17
  local nameF, subF = self:dialogueFont("serif", 36, u), self:dialogueFont("serif", 22, u)
  local cx = tx
  if name ~= "" then
    love.graphics.setFont(nameF); kitColour("ffda8a")
    love.graphics.print(name, X(cx), Y(hy + 24) - nameF:getHeight() / 2)
    cx = cx + nameF:getWidth(name) / u + 20
  end
  if sub then
    love.graphics.setFont(subF); kitColour("c6b6ae")
    love.graphics.push()
    love.graphics.translate(X(cx), Y(hy + 25))
    love.graphics.shear(-0.2, 0) -- the italic the kit asks for, from the upright face
    love.graphics.print(sub, 0, -subF:getHeight() / 2)
    love.graphics.pop()
    cx = cx + subF:getWidth(sub) / u + 20
  end
  if name ~= "" or sub then
    local ry = hy + 24
    if 1382 - cx > 40 then
      self:gradRect(X(cx + 4), Y(ry), (1382 - cx - 4) * u, math.max(1, u), kitRGB("ab8150"), kitRGB("9e7244", 0.12), true)
      kitColour("c69756")
      love.graphics.polygon("fill", X(cx), Y(ry - 4), X(cx + 4), Y(ry), X(cx), Y(ry + 4), X(cx - 4), Y(ry))
    end
  end

  -- The words.
  if textH > 0 then
    love.graphics.setFont(body)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(revealSegments(speechSegments(self, text), shown), X(tx), Y(top + 75), tw * u)
  end

  self.promptRects = {}
  if not done then return end
  if single then
    -- Click anywhere on the panel, or Enter, to go on.
    self.promptRects[1] = { x = 0, y = top * toC, w = CW, h = PH * toC }
    local label = curly(p.options[1].label or "Go on")
    love.graphics.setFont(labelF); kitColour("ffda8a")
    local lw = labelF:getWidth(label) / u
    local by = KH - 24 - 18
    love.graphics.print(label, X(1382 - 26 - lw), Y(by) - labelF:getHeight() / 2)
    local bob = math.floor(self.game.frame / 14) % 2
    kitColour("ffdb8b")
    local dx, dy = 1382 - 8, by + bob * 2
    love.graphics.polygon("fill", X(dx), Y(dy - 6), X(dx + 6), Y(dy), X(dx), Y(dy + 6), X(dx - 6), Y(dy))
    return
  end
  local def, selImg = self:dialogueImage("art/dialogue/Default.png"), self:dialogueImage("art/dialogue/Selected.png")
  local kbdF = self:dialogueFont("sans", 19, u)
  local py = KH - 24 - choicesH
  local rowY = {}
  for r = 1, nRows do rowY[r] = py; py = py + rowH[r] + RGAP end
  for i, o in ipairs(p.options) do
    local pl = plates[i]
    local x, y, w, h = tx + pl.col * (PW + GAP), rowY[pl.row], PW, rowH[pl.row]
    self.promptRects[i] = { x = x * toC, y = y * toC, w = w * toC, h = h * toC }
    local sel = i == ui.prompt.sel
    local a = o.disabled and 0.5 or 1
    -- The plate.
    local pi = sel and selImg or def
    love.graphics.setColor(1, 1, 1, a)
    if pi then img(pi, x, y, w, h)
    else kitColour(sel and "664328" or "2b2839", a); love.graphics.rectangle("fill", X(x), Y(y), w * u, h * u) end
    if sel then kitColour("ffdb85", a); love.graphics.rectangle("fill", X(x), Y(y), 4 * u, h * u) end
    -- The number, in its key.
    local ky = y + (h - 30) / 2
    if pl.dn > 0 then ky = y + 16 end
    if sel then kitColour("ffda8d", a); love.graphics.rectangle("fill", X(x + 24), Y(ky), 30 * u, 30 * u)
    else kitColour("867256", a); love.graphics.setLineWidth(math.max(1, u)); love.graphics.rectangle("line", X(x + 24), Y(ky), 30 * u, 30 * u) end
    love.graphics.setFont(kbdF); kitColour(sel and "362419" or "ddcaa5", a)
    love.graphics.printf(tostring(i), X(x + 24), Y(ky + 15) - kbdF:getHeight() / 2, 30 * u, "center")
    -- The words.
    local ly = pl.dn > 0 and y + 16 or y + (h - pl.ln * 30) / 2
    love.graphics.setFont(labelF)
    labelF:setLineHeight(30 * u / labelF:getHeight())
    kitColour(sel and "ffe6a8" or "e7dde1", a)
    love.graphics.printf(curly(plainText(o.label or "")), X(x + 73), Y(ly) + (30 * u - labelF:getHeight()) / 2, (w - 73 - 40) * u)
    if pl.dn > 0 then
      love.graphics.setFont(detailF)
      detailF:setLineHeight(25 * u / detailF:getHeight())
      kitColour("b9b0c5", a)
      love.graphics.printf(curly(plainText(o.detail)), X(x + 73), Y(ly + pl.ln * 30 + 2), (w - 73 - 24) * u)
    end
    if sel then
      kitColour("ffdb8b", a)
      local dx, dy = x + w - 26, y + h / 2
      love.graphics.polygon("fill", X(dx), Y(dy - 6), X(dx + 6), Y(dy), X(dx), Y(dy + 6), X(dx - 6), Y(dy))
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function Render:drawPrompt(ui)
  local p, s, P = ui.prompt.p, self.scale, self.P
  if self:isDialogue(p) then return self:drawDialogue(ui) end
  if p.layout == "cards" then return self:drawCardPrompt(ui) end
  if p.layout == "wartable" then return self:drawWarTable(ui) end
  if p.layout == "vista" then return self:drawVista(ui) end
  if not p.low then
    love.graphics.setColor(0, 0, 0, 0.45)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  end
  local f = self.smallFont
  love.graphics.setFont(f)
  local lh = f:getHeight() * f:getLineHeight() / s
  local function count(text, width)
    local _, wrapped = f:getWrap((text:gsub("{%w+}", "")), width * s)
    return math.max(1, #wrapped)
  end
  local x, w = 40, 376
  local textX = p.portrait and x + 58 or x + 12
  local textW = x + w - 12 - textX
  -- The title in the heading font, the text under it, then the options; room to breathe between them.
  local hf = self.headFont
  local hlh = hf:getHeight() * hf:getLineHeight() / s
  local _, tw = hf:getWrap((p.title or ""):gsub("{%w+}", ""), textW * s)
  local titleH = math.max(1, #tw) * hlh
  local textN = (p.text and p.text ~= "") and count(p.text, textW) or 0
  local headH = math.max(p.portrait and 46 or 0, 8 + titleH + textN * lh + (textN > 0 and 5 or 0) + 8)
  -- Each option: its label, then its detail, wrapped.
  local rows, rowsH = {}, 0
  for i, o in ipairs(p.options) do
    local label = ("%d  %s"):format(i, o.label)
    local ln = count(label, w - 24)
    local dn = (o.detail and o.detail ~= "") and count(o.detail, w - 34) or 0
    rows[i] = { ln = ln, dn = dn, h = math.ceil(5 + (ln + dn) * lh + 4) }
    rowsH = rowsH + rows[i].h + 3
  end
  local h = 8 + headH + rowsH + 8
  local y = p.low and (CH - h - 8) or math.max(4, math.floor((CH - h) / 2)) -- low: keep the map in view
  self.promptBox = { x = x, y = y, w = w, h = h }
  self:box(x, y, w, h)
  if p.portrait then
    -- Their 16 px face (tools/drawportraits16.py) at twice its size in their company's colours; anyone
    -- without one keeps their tone-keyed figure.
    local pid = PORTRAIT16[p.portrait[1] or ""] or PORTRAIT16["portrait_" .. (p.portrait[3] or "")]
    if pid then
      self.portrait16Img = self.portrait16Img or self:loadSheet("art/board16/portraits.png")
      self.portrait16Quad = self.portrait16Quad or love.graphics.newQuad(0, 0, 16, 16, self.portrait16Img:getDimensions())
      self.portrait16Quad:setViewport(pid * 16, 0, 16, 16, self.portrait16Img:getDimensions())
      local r = self.P.ramp[p.portrait[2]] or self.P.ramp.stone
      hex(NIGHT); love.graphics.rectangle("fill", self:wx(x + 7), self:wy(y + 7), 42 * s, 42 * s)
      rgb(r[2]); love.graphics.rectangle("fill", self:wx(x + 8), self:wy(y + 8), 40 * s, 40 * s)
      rgb(r[1]); love.graphics.rectangle("fill", self:wx(x + 10), self:wy(y + 10), 36 * s, 36 * s)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(self.portrait16Img, self.portrait16Quad, self:wx(x + 12), self:wy(y + 12), 0, 2 * s, 2 * s)
    else
      love.graphics.setShader(self.shader)
      self:sprite(p.portrait[1], self:wx(x + 10), self:wy(y + 10), p.portrait[2], 0, false, false, false, 1, 3 * s)
      love.graphics.setShader()
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setFont(hf)
  if #tw <= 1 and not (p.title or ""):find("{") then -- one line: numbers set in Atkinson (Render:capsPrint)
    rgb(self.P.uiRGB.c1); self:capsPrint(hf, p.title or "", self:wx(textX), self:wy(y + 9))
  else
    love.graphics.printf(self:coloured("{c1}" .. (p.title or "")), self:wx(textX), self:wy(y + 9), textW * s)
  end
  love.graphics.setFont(f)
  if textN > 0 then
    love.graphics.printf(self:coloured(p.text), self:wx(textX), self:wy(y + 9 + titleH + 5), textW * s)
  end
  self.promptRects = {}
  local ry = y + 8 + headH
  for i, o in ipairs(p.options) do
    local row = rows[i]
    local r = { x = x + 8, y = ry, w = w - 16, h = row.h }
    self.promptRects[i] = r
    local sel = i == ui.prompt.sel
    self:frame(sel and "chosen" or "row", r.x, r.y, r.w, r.h, true, o.disabled and 0.5 or 1)
    if sel then -- a gold diamond beside the chosen option, breathing
      self:diamond(self:wx(r.x - 4 + math.sin(self.game.frame / 9) * 0.6), self:wy(r.y + r.h / 2), 2.5 * s)
    end
    love.graphics.setColor(1, 1, 1, o.disabled and 0.5 or 1)
    local label = ("{quiet}%d{white}  %s"):format(i, o.disabled and ("{quiet}" .. o.label) or o.label)
    love.graphics.printf(self:coloured(label), self:wx(r.x + 7), self:wy(r.y + 4), (r.w - 10) * s)
    if row.dn > 0 then
      love.graphics.printf(self:coloured("{quiet}" .. o.detail), self:wx(r.x + 17), self:wy(r.y + 4 + row.ln * lh), (r.w - 20) * s)
    end
    ry = ry + row.h + 3
  end
end

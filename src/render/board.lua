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
local MAP_H, ROSTER_H = 40, 48         -- the overview strip at the top, the roster at the bottom
local VIEW_BOT = CH - ROSTER_H
local BOARD_VIEW_H = VIEW_BOT - MAP_H
local SLOT_W, SLOT_H, WALL_PAD = 56, 44, 8
local KG_W, PLAIN_W, KEEP_W, YARD_W = 230, 260, 80, 80
local FIELD_X = 60                     -- killing-ground slots start this far in front of the wall
local RISE, STEP_UP = 56, 12           -- ground rise from one zone to the next; the inner step of a wall
local BASE_Y = 420                     -- world y of the plain
local CARD_W = 110
local BEAT = { volley = { dur = 46, land = 24 }, clash = { dur = 44, land = 14 }, oil = { dur = 40, land = 14 },
               keep = { dur = 40, land = 14 }, move = { dur = 30, land = 0 } }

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
        if e.stage == "wall" then -- over the parapet (16 px: cresting it at the ladder's top, clear of the walk's companies)
          if Render.HD then t[e] = { x = w.x1 + 24 + nT * 10, y = math.floor((w.top + gy) / 2) + 24 }
          else t[e] = { x = w.x1 + 16 + nT * BAND_DX, y = w.top - nT * 4 } end
          nT = nT + 1
        elseif e.stage == "foot" then t[e] = { x = w.x1 + 24 + nF * BAND_DX, y = gy - nF * 6 }; nF = nF + 1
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
  self.camGoalY = gy - BOARD_VIEW_H + 40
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
  self:focusWall(b, 1)
  self.camX, self.camY = self.camGoalX, self.camGoalY
  for u, p in pairs(self:boardTargets(b)) do self.boardPos[u] = { x = p.x, y = p.y }; self.boardShown[u] = u.health end
end

function Render:boardBusy() return self.beat ~= nil or #(self.beatQueue or {}) > 0 end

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
      self.keepShown = math.max(0, (self.keepShown or self.board.keep.max) - e.amount)
      bt.keepHit = (bt.keepHit or 0) + e.amount
    elseif e.kind == "wall" then
      self.wallShown = self.wallShown or {}
      local w = self.board.walls[e.wall]
      self.wallShown[e.wall] = math.max(0, (self.wallShown[e.wall] or w.max_hp) - e.amount)
      bt.wallHits = bt.wallHits or {}
      bt.wallHits[e.wall] = (bt.wallHits[e.wall] or 0) + e.amount
    end
  end
  for _, u in ipairs(order) do
    self.boardShown[u] = math.max(0, self:shown(u) - sums[u])
    if self.boardShown[u] <= 0.5 then self.boardShown[u] = 0; self.boardFade[u] = 24 end
    self.boardFlash[u] = 10
    local p = self.boardPos[u]
    if p and sums[u] > 0 then
      self.boardFloaters[#self.boardFloaters + 1] = { x = p.x, y = p.y - 44, amount = sums[u], age = 0,
        ally = u.side == "ally" }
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
  for _, e in ipairs(bt.events) do
    if e.kind == "move" then kind = "move" elseif e.kind == "oil" then kind = "oil" elseif e.kind == "keep" then kind = "keep"
    elseif e.kind == "strike" then if e.ranged then ranged = ranged + 1 else melee = melee + 1 end end
  end
  if kind == "clash" and ranged > 0 and melee == 0 then kind = "volley" end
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
    elseif e.kind == "keep" then
      self.boardLunge[e.from] = { keep = true, t = 0, life = T.land * 2 }
      focus = self:passLayout(b).keep.x1 + 60
    elseif e.kind == "oil" then
      self.boardOil = { wall = e.wall, to = e.to, age = 0, life = T.dur }
      focus = self:passLayout(b).walls[e.wall].x1 + 40
    end
  end
  if focus and (focus < self.camX + 70 or focus > self.camX + PANEL_X - 70) then self:focusX(b, focus) end
  self.beat = bt
end

-- Space while a round plays: show the rest at once.
function Render:skipBeats()
  self.beat, self.beatQueue = nil, {}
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
  if not self.beat and #self.beatQueue > 0 then self:startBeat(b, table.remove(self.beatQueue, 1)) end
  local bt = self.beat
  if bt then
    bt.age = bt.age + 1
    if bt.age == math.max(1, bt.land) then self:landBeat(bt) end
    if bt.age >= bt.dur then self.beat = nil end
  end
  local busy = self:boardBusy()
  if not busy then
    -- Between rounds the picture agrees with the rules exactly.
    for u in pairs(self.boardShown) do
      if u.health > 0 then self.boardShown[u] = u.health elseif self.boardShown[u] > 0 then self.boardShown[u] = 0; self.boardFade[u] = 24 end
    end
    self.keepShown = b.keep.health
    self.wallShown = {}
    for wi, w in ipairs(b.walls) do self.wallShown[wi] = w.hp end
    -- A new selection moves the view to it, but not in the middle of a drag.
    if ui and not ui.drag and ui.bw ~= self.lastFocus then self.lastFocus = ui.bw; self:focusWall(b, ui.bw) end
  end
  self.camX = U.lerp(self.camX, self.camGoalX, 0.08)
  self.camY = U.lerp(self.camY, self.camGoalY, 0.08)
  -- Units walk to where they stand only between beats or in the round's last beat (moves, climbs, crossings).
  local walk = not busy or (bt and bt.type == "move")
  for u, p in pairs(self:boardTargets(b)) do
    local d = self.boardPos[u]
    if not d then d = { x = p.x + (u.side == "enemy" and 160 or 0), y = p.y }; self.boardPos[u] = d end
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
function Render:troop(kind, frame, ramp, x, y, flip, dim, hit, alpha)
  local img, qx, qy = self:troopImage(ramp), (frame - 1) * 16, TROOP_ROW[kind] * 16
  self.troopQuad = self.troopQuad or love.graphics.newQuad(0, 0, 16, 16, 1, 1)
  self.troopQuad:setViewport(qx, qy, 16, 16, img:getDimensions())
  local dx, sx = math.floor(x - 16), 2
  if flip then dx, sx = dx + 32, -2 end
  local v = dim and 0.85 or 1
  love.graphics.setColor(v, v, v * 1.05, alpha)
  love.graphics.draw(img, self.troopQuad, dx, math.floor(y - 32), 0, sx, 2)
  if hit then
    love.graphics.setBlendMode("add")
    love.graphics.setColor(1, 1, 1, 0.6 * alpha)
    love.graphics.draw(img, self.troopQuad, dx, math.floor(y - 32), 0, sx, 2)
    love.graphics.setBlendMode("alpha")
  end
end

-- A company: a crowd of its men, one figure per 25 (up to 4), under its recruit's crest. A band: a crowd
-- of its fighters, one figure per fighter (up to 12), facing the defenders, any champion at their head.
-- (x, y) = canvas position of the feet, centred on the slot.
-- The 16 px crowd: a company shows one figure per 34 men (up to 3) in one rank; a band of the column at most 4
-- figures (one per two fighters) in two ranks of 2, the rear rank a step back and up; a champion stands alone in front of
-- his band. Returns the canvas y of the crowd's top, for labels.
function Render:crowd16(b, u, x, y, alpha)
  local shown, hitT, ally = self:shown(u), self.boardFlash[u], u.side == "ally"
  if self.boardFade[u] then alpha = alpha * self.boardFade[u] / 24 end
  local n = 0
  if shown > 0 then
    n = ally and U.clamp(math.ceil(shown / 34), 1, 3) or U.clamp(math.ceil(math.ceil(shown / u.def.health) / 2), 1, 4)
  end
  local perRow, spacing = ally and math.min(math.max(n, 1), 3) or math.min(math.max(n, 1), 2), 16
  local back = ally and -1 or 1 -- the rear rank stands away from the enemy
  local kind = self:troopKind(u)
  local frameNo = math.floor(self.boardFrame / 24)
  local striking = self.boardLunge[u] ~= nil
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  local fx0, fy0, tx, ty = nil, nil, nil, nil
  if not ally and u.stage == "wall" then fx0, fy0, tx, ty = self:ladderEnds(b, u) end
  if fx0 then
    -- Climbing: the leader (the champion, if any) stands on the parapet; the rest are on the rungs below him.
    local dx = self:lungeOffset(u)
    local climbers = math.min(n, 4)
    local champ = u.champion ~= nil
    for j = climbers, 0, -1 do
      local isLead = j == 0
      if isLead or j <= climbers - (champ and 0 or 1) then
        local kind = (isLead and champ) and "champion" or self:troopKind(u)
        local f = j / 4.5
        local px = isLead and (tx - 8) or (tx + (fx0 - tx) * f + 6)
        local py = isLead and (ty + 6) or (ty + (fy0 - ty) * f + 8)
        if isLead or j >= 1 then
          self:troop(kind, striking and 3 or ((frameNo + j) % 2 + 1), (isLead and champ) and "blood" or u.def.ramp,
            px + dx, py, true, false, hitT ~= nil and (j + hitT) % 2 == 0, alpha)
        end
      end
    end
    love.graphics.setShader(shader)
    return ty - 26
  end
  for i = n, 1, -1 do
    local row, col = math.floor((i - 1) / perRow), (i - 1) % perRow
    if not ally then col = perRow - 1 - col end
    local fx = x - (perRow - 1) * spacing / 2 + col * spacing + row * 8 * back
    self:troop(kind, striking and 3 or ((frameNo + i) % 2 + 1), u.def.ramp, fx, y - row * 8, not ally, row > 0,
      hitT ~= nil and (i + hitT) % 3 == 0, alpha)
  end
  if not ally and u.champion and n > 0 then
    local fx = x - (perRow - 1) * spacing / 2 - 22
    self:troop("champion", striking and 3 or (frameNo % 2 + 1), "blood", fx, y, true, false, hitT ~= nil, alpha)
  end
  love.graphics.setShader(shader)
  local top = y - 32 - (n > perRow and 8 or 0)
  if ally and u.recruit.crest then self:crest(u, x, top - 18, alpha) end
  return top
end

function Render:crowd(b, u, x, y, alpha)
  alpha = alpha or 1
  x = x + self:lungeOffset(u)
  if Render.HD and self:troopKind(u) then return self:crowd16(b, u, x, y, alpha) end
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
  if cy < MAP_H then return { kind = "map", wall = self:mapWall(b, cx) } end
  if cy >= VIEW_BOT then
    for _, c in ipairs(self.cards or {}) do
      if cx >= c.x and cx <= c.x + c.w then return { kind = "card", unit = c.unit } end
    end
    return nil
  end
  local wx, wy = cx + self.camX, cy - MAP_H + self.camY
  local L = self:passLayout(b)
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
local function mapX(L, wx) return 4 + wx / L.width * (PANEL_X - 8) end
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

-- The board's scenery (tools/drawboard16.py): 16 px pieces in side view, drawn at twice size.
local BOARD_PIECES = { "stone", "coping", "merlon", "lip", "broken", "grass1", "grass2", "grass3", "earth1", "earth2",
                       "keep", "keep_window", "keep_top", "stake", "banner" }
local BP = 32                          -- one piece on the canvas
function Render:piece(name, x, y, flip)
  if not self.boardArt then
    self.boardArt = { img = self:loadSheet("art/board16/pass.png"), quads = {} }
    local w, h = self.boardArt.img:getDimensions()
    for i, n in ipairs(BOARD_PIECES) do self.boardArt.quads[n] = love.graphics.newQuad((i - 1) * 16, 0, 16, 16, w, h) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  local img, q = self.boardArt.img, self.boardArt.quads[name]
  if flip then love.graphics.draw(img, q, math.floor(x) + BP, math.floor(y), 0, -2, 2)
  else love.graphics.draw(img, q, math.floor(x), math.floor(y), 0, 2, 2) end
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
-- Values step down from the horizon glow to the far ridge to the near one, so each layer stands off the next.
local SKY = { { 0x18, 0x12, 0x29 }, { 0x3a, 0x35, 0x50 }, { 0x53, 0x46, 0x64 }, { 0x57, 0x52, 0x5e } }
local FAR, SNOW, NEAR = { 0x2a, 0x29, 0x42 }, { 0x6f, 0x6e, 0x72 }, { 0x1d, 0x18, 0x30 }
local function c255(c) love.graphics.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1) end
local function tri(x) local f = x - math.floor(x); return 1 - math.abs(f * 2 - 1) end
local function ridge(x, seed) -- jagged peaks: triangle waves of three lengths, summed
  return tri(x / 173 + seed) * 0.55 + tri(x / 71 + seed * 1.7) * 0.3 + tri(x / 29 + seed * 2.3) * 0.15
end
function Render:drawPassSky(bottom)
  local top, horizon = MAP_H, MAP_H + 190
  local band = (horizon - top) / #SKY
  for k, c in ipairs(SKY) do
    c255(c); love.graphics.rectangle("fill", 0, top + (k - 1) * band, PANEL_X, band + 1)
    if k > 1 then -- a dithered seam: every other pixel of the band above, for two pixel rows
      c255(SKY[k - 1])
      local y = math.floor(top + (k - 1) * band)
      for x = 0, PANEL_X, 4 do love.graphics.rectangle("fill", x, y, 2, 2); love.graphics.rectangle("fill", x + 2, y + 2, 2, 2) end
    end
  end
  c255(SKY[#SKY]); love.graphics.rectangle("fill", 0, horizon, PANEL_X, bottom - horizon)
  for layer = 1, 2 do
    local speed, base, height, seed = 0.15, horizon + 10, 120, 0.37
    if layer == 2 then speed, base, height, seed = 0.35, horizon + 70, 110, 0.81 end
    local shift = self.camX * speed
    for x = 0, PANEL_X, 2 do
      local wx = math.floor((x + shift) / 2) * 2
      local h = math.floor(ridge(wx, seed) * height / 2) * 2
      local y = base - h
      c255(layer == 1 and FAR or NEAR); love.graphics.rectangle("fill", x, y, 2, bottom - y)
      if layer == 1 and h > height * 0.72 then -- snow on the high peaks, ragged at its foot
        c255(SNOW); love.graphics.rectangle("fill", x, y, 2, math.max(2, (h - height * 0.72) * 0.8 + (wx % 6 == 0 and 2 or 0)))
      end
    end
  end
end

-- A siege ladder from its foot (fx, fy) to its top (tx, ty), in canvas pixels, on the art's 2 px grid: two
-- outlined wooden rails and a rung every 10 px, so it reads as a ladder and not as two lines.
-- Where a band's ladder stands, in canvas pixels: foot (fx, fy), top (tx, ty); nil when the band has none.
function Render:ladderEnds(b, e)
  local p = self.boardPos[e]
  if not p or e.stage == "ground" or not b.walls[e.wall] then return nil end
  local L = self:passLayout(b)
  local w, k = L.walls[e.wall], 0
  for i, o in ipairs(b:enemiesAt(e.wall)) do if o == e then k = i end end
  local x1, top = self:V(w.x1, w.top)
  local fx, fy = self:V(math.min(p.x + 4, w.x1 + 34) + (k - 1) * 10, L.ground(e.wall - 1))
  return fx, fy, x1 + 2, top - 6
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
    for _, e in ipairs(b:enemiesAt(wi)) do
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
  for _, u in ipairs(order) do
    local p = self.boardPos[u]
    local x, y = self:V(p.x + self:lungeOffset(u), p.y)
    if self:shown(u) > 0 then bar(self, x - 20, y + 2, 40, self:shown(u) / u.max, u.side == "ally" and "sea" or "blood") end
  end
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

-- The overview strip: the whole pass in miniature. Walls, the keep, companies (blue), bands (red),
-- and the part the main view shows.
function Render:drawStrip(b)
  local P, L = self.P, self:passLayout(b)
  rgb(P.ramp.slate[2]); love.graphics.rectangle("fill", 0, 0, PANEL_X, MAP_H)
  local top = L.ground(L.n) - 110
  local function my(wy) return 6 + (wy - top) / (BASE_Y + 10 - top) * (MAP_H - 10) end
  for k = 0, L.n do
    local z = L.zone[k]
    local x0 = k == L.n and 4 or mapX(L, z[1])
    rgb(P.ramp.moss[2]); love.graphics.rectangle("fill", x0, my(L.ground(k)), mapX(L, z[2]) - x0, MAP_H - 4 - my(L.ground(k)))
  end
  rgb(P.ramp.stone[3])
  love.graphics.rectangle("fill", mapX(L, L.keep.x0), my(top), mapX(L, L.keep.x1) - mapX(L, L.keep.x0), MAP_H - 4 - my(top))
  for wi = 1, L.n do
    local w = L.walls[wi]
    rgb(P.ramp.stone[#b:unitsOn(wi) > 0 and 3 or 2])
    love.graphics.rectangle("fill", mapX(L, w.x0), my(w.top), math.max(2, mapX(L, w.x1) - mapX(L, w.x0)), MAP_H - 4 - my(w.top))
  end
  for u, p in pairs(self.boardPos) do
    if self:shown(u) > 0 then
      rgb(u.side == "ally" and P.ramp.sea[3] or P.ramp.blood[3])
      love.graphics.rectangle("fill", mapX(L, p.x) - 1, my(p.y) - 4, 3, 3)
    end
  end
  rgb(P.uiRGB.white, 0.7)
  love.graphics.rectangle("line", mapX(L, self.camX) + 0.5, 1.5, mapX(L, self.camX + PANEL_X) - mapX(L, self.camX) - 1, MAP_H - 3)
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
                     portrait_sella = 5 }
function Render:portrait16(u, x, y, alive)
  local col = PORTRAIT16[u.recruit.portrait or ""]
  if not col then return false end
  self.portrait16Img = self.portrait16Img or self:loadSheet("art/board16/portraits.png")
  self.portrait16Quad = self.portrait16Quad or love.graphics.newQuad(0, 0, 16, 16, self.portrait16Img:getDimensions())
  self.portrait16Quad:setViewport(col * 16, 0, 16, 16, self.portrait16Img:getDimensions())
  local shader = love.graphics.getShader()
  love.graphics.setShader()
  local r = self.P.ramp[u.def.ramp] or self.P.ramp.stone
  local a = alive and 1 or 0.35
  rgb(r[2], a); love.graphics.rectangle("fill", x, y, 36, 36)
  rgb(r[1], a); love.graphics.rectangle("fill", x + 2, y + 2, 32, 32)
  love.graphics.setColor(1, 1, 1, a)
  love.graphics.draw(self.portrait16Img, self.portrait16Quad, x + 2, y + 2, 0, 2, 2)
  if self.boardFlash[u] then
    love.graphics.setBlendMode("add"); love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.draw(self.portrait16Img, self.portrait16Quad, x + 2, y + 2, 0, 2, 2)
    love.graphics.setBlendMode("alpha")
  end
  love.graphics.setShader(shader)
  return true
end

function Render:drawRoster(b, ui)
  local P = self.P
  rgb(P.ramp.slate[1]); love.graphics.rectangle("fill", 0, VIEW_BOT, PANEL_X, ROSTER_H)
  rgb(P.ramp.slate[2]); love.graphics.rectangle("fill", 0, VIEW_BOT, PANEL_X, 1)
  self.cards = {}
  self.cardX = self.cardX or {}
  local sel = b:unitAt(ui.bw, ui.bs, ui.bf)
  local order = self:rosterOrder(b)
  -- Cards narrow to fit every company; narrow cards show less (see drawBoard's card text).
  local cw = math.min(CARD_W, math.floor((PANEL_X - 4) / math.max(1, #order)) - 4)
  for i, u in ipairs(order) do
    local goal = 4 + (i - 1) * (cw + 4)
    self.cardX[u] = self.cardX[u] and U.lerp(self.cardX[u], goal, 0.2) or goal
    if math.abs(self.cardX[u] - goal) < 0.5 then self.cardX[u] = goal end
    local c = { x = math.floor(self.cardX[u] + 0.5), y = VIEW_BOT + 3, w = cw, h = ROSTER_H - 6, unit = u,
                compact = cw < CARD_W }
    self.cards[#self.cards + 1] = c
    rgb(P.ramp.slate[2]); love.graphics.rectangle("fill", c.x, c.y, c.w, c.h)
    local edge = (sel == u or (ui.drag and ui.drag.unit == u)) and P.uiRGB.c1 or P.ramp.slate[3]
    rgb(edge); love.graphics.rectangle("line", c.x + 0.5, c.y + 0.5, c.w - 1, c.h - 1)
    local alive = u.health > 0
    love.graphics.setShader(self.shader)
    if not (Render.HD and self:portrait16(u, c.x + 2, c.y + 3, alive)) then
      self:sprite(u.recruit.portrait or self:frameName(u.def.sprite), c.x + 3, c.y + 3, u.def.ramp, 0, false,
        false, self.boardFlash[u] ~= nil, alive and 1 or 0.3, 3)
    end
    if alive and u.recruit.crest then
      if c.compact then self:crest(u, c.x + 34, c.y + 28, 1) else self:crest(u, c.x + c.w - 9, c.y + 4, 1) end
    end
    love.graphics.setShader()
    if alive then bar(self, c.x + 42, c.y + c.h - 6, c.w - 48, self:shown(u) / u.max, "sea") end
  end
end

function Render:drawBoard(b, ui)
  if self.board ~= b then self:setBoard(b) end
  local P = self.P
  love.graphics.setCanvas(self.canvas)
  love.graphics.clear(0, 0, 0, 1)
  self:drawPass(b, ui)
  self:drawStrip(b)
  self:drawRoster(b, ui)
  -- Side panel and its buttons.
  self:frame("panel", PANEL_X, 0, PANEL_W, CH)
  for i = 1, b.G.board_order_points do
    rgb(P.ramp.gold[i <= b.points and 3 or 1])
    love.graphics.rectangle("fill", PANEL_X + 60 + (i - 1) * 12, 26, 8, 8)
  end
  self.buttons = {}
  local function button(label, action, y)
    local bt = { x = PANEL_X + 8, y = y, w = PANEL_W - 16, h = 16, label = label, action = action }
    self.buttons[#self.buttons + 1] = bt
    self:frame("row", bt.x, bt.y, bt.w, bt.h)
  end
  local busy = self:boardBusy()
  if busy then button("Skip to the end  (Space)", "skip", 150)
  elseif b.phase == "deploy" then button("Start the wave  (Space)", "go", 150)
  elseif b.phase == "orders" then button("End the round  (Space)", "go", 150) end
  local u = b:unitAt(ui.bw, ui.bs, ui.bf)
  local wall = b.walls[ui.bw]
  if not busy and b.phase == "orders" and u and u.recruit.ability then button("Leader ability  (A)", "ability", 168) end
  if not busy and b.phase == "orders" and wall and not ui.bf and wall.fitting and wall.fitting.def.effect then
    button("Use the fitting  (O)", "fitting", 186)
  end
  if not busy and b.phase == "event" and b.event then
    for i, ch in ipairs(b.event.choices) do
      local bt = { x = 80, y = 186 + (i - 1) * 18, w = 296, h = 15, label = ("%d  %s"):format(i, ch.label), action = "choice" .. i }
      self.buttons[#self.buttons + 1] = bt
    end
  end
  love.graphics.setCanvas()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.canvas, self.ox, self.oy, 0, self.scale, self.scale)
  self:drawBoardText(b, ui)
end

function Render:drawBoardText(b, ui)
  local P, s, L = self.P, self.scale, self:passLayout(b)
  local function say(text, x, y, w)
    love.graphics.setFont(self.smallFont)
    love.graphics.setColor(1, 1, 1, 1)
    if w then love.graphics.printf(self:coloured(text), self:wx(x), self:wy(y), w * s)
    else love.graphics.print(self:coloured(text), self:wx(x), self:wy(y)) end
  end
  -- In the scene: only the names of the walls and the keep, and champions over their bands.
  for wi = 1, L.n do
    local x, y = self:V(L.walls[wi].x0, L.walls[wi].top + 30)
    local xr = self:V(L.walls[wi].x1, 0)
    x = math.max(x, math.min(0, xr - 80)) -- keep the name on screen while its wall is
    if xr > 40 and x < PANEL_X - 40 and y < VIEW_BOT - 12 and y > MAP_H then say("{quiet}" .. b.walls[wi].name
      .. (b.walls[wi].lost and " {warn}(lost){quiet}" or ""), x + 4, y) end
  end
  for _, e in ipairs(b.enemies) do
    local p = self.boardPos[e]
    if e.champion and p and self:shown(e) > 0 then
      local x, y = self:V(p.x - 30, p.y - (Render.HD and 58 or 44)) -- above the band, clear of the figures
      if x > 0 and x < PANEL_X - 60 and y > MAP_H then say("{warn}" .. e.champion, x, y) end
    end
  end
  do
    local x, y = self:V(L.keep.x0, L.ground(L.n) - 136)
    if x > -40 and x < PANEL_X - 30 and y > MAP_H then
      say(("{quiet}Keep %d"):format(math.floor((self.keepShown or b.keep.health) + 0.5)), x, y)
    end
  end
  -- Roster cards.
  for _, c in ipairs(self.cards or {}) do
    local u = c.unit
    local ab = u.recruit.ability and b.D.abilities[u.recruit.ability]
    local lines = { "{c1}" .. (c.compact and (u.recruit.short or u.name:match("^%S+")) or u.name) }
    if c.compact then
      lines[#lines + 1] = u.health > 0 and ("%d men"):format(math.ceil(self:shown(u) / b.G.health_per_man)) or "{warn}Fallen"
    elseif u.health > 0 then
      lines[#lines + 1] = ("%d men"):format(math.ceil(self:shown(u) / b.G.health_per_man))
      lines[#lines + 1] = ab and ("{c2}" .. ab.name) or "{quiet}" .. u.def.name
    else
      lines[#lines + 1] = "{warn}Fallen"
    end
    say(table.concat(lines, "\n"), c.x + 42, c.y + 2, c.w - 44)
  end
  local X = PANEL_X + 8
  local phase = { deploy = "Deploy", orders = "Orders", event = "War event", won = "Victory", lost = "Defeat" }
  local left = b:bandsLeft()
  say(("%s{c1}Wave %d/%d{white}   %s%s"):format(b.label and ("{quiet}" .. b.label .. "  ") or "",
    math.max(1, b.wave + (b.phase == "deploy" and 1 or 0)), b.def.waves, phase[b.phase],
    left > 0 and ("   {warn}%d{white} bands"):format(left) or ""), X, 8, PANEL_W - 16)
  say("Orders", X, 25)
  local info = {}
  local wall = b.walls[ui.bw]
  local u = b:unitAt(ui.bw, ui.bs, ui.bf)
  if wall then
    info[#info + 1] = "{quiet}" .. (ui.bf and ("Killing ground before the " .. wall.name:lower()) or wall.name)
    if not ui.bf and not wall.lost then
      local hp = math.floor((self.wallShown and self.wallShown[ui.bw] or wall.hp) + 0.5)
      info[#info + 1] = hp > 0 and ("{quiet}Wall %d/%d{white}"):format(hp, wall.max_hp) or "{warn}Breached{white}"
    end
  end
  if u then
    info[#info + 1] = ("{c1}%s{white}, %s"):format(u.name, u.recruit.title)
    if not ui.bf and ui.bs == 1 then info[#info + 1] = "{c2}Vanguard{white}: no ladders go up while it holds" end
    info[#info + 1] = ("%s: %d of %d men"):format(u.def.name, b:size(u), math.ceil(u.max / b.G.health_per_man))
    local ab = u.recruit.ability and b.D.abilities[u.recruit.ability]
    if ab then info[#info + 1] = ("{c2}%s{white} (%d order%s)%s"):format(ab.name, ab.cost, ab.cost > 1 and "s" or "", u.used and ", used" or "") end
    if b.phase == "orders" and u.moved then info[#info + 1] = "{quiet}Has moved this round" end
  elseif wall then
    info[#info + 1] = (not ui.bf and ui.bs == 1) and "{warn}The vanguard's place is empty:{white} the host can climb"
      or "{quiet}Empty slot"
  end
  local f = wall and not ui.bf and wall.fitting
  if f then
    info[#info + 1] = f.def.effect and ("{c2}%s{white} %d/%d"):format(f.def.name, f.charges, f.def.charges) or ("{c2}" .. f.def.name)
  end
  if wall then
    -- The head of the column at this wall, and how many bands queue behind it.
    local top, foot, ground = b:column(ui.bw)
    for _, e in ipairs(top) do info[#info + 1] = ("{warn}%s{white} on the wall"):format(b:bandName(e)) end
    for _, e in ipairs(foot) do info[#info + 1] = ("{warn}%s{white} at the foot"):format(b:bandName(e)) end
    if ground[1] then info[#info + 1] = ("{warn}%s{white} next in line"):format(b:bandName(ground[1])) end
    if #ground > 1 then info[#info + 1] = ("{quiet}%d more bands in the column{white}"):format(#ground - 1) end
  end
  say(table.concat(info, "\n"), X, 42, PANEL_W - 16)
  for _, bt in ipairs(self.buttons) do
    if bt.x >= PANEL_X then say(bt.label, bt.x + 6, bt.y + 4) end
  end
  say(table.concat({
    b.phase == "deploy" and "{quiet}Drag companies anywhere, and fittings onto walls." or
      "{quiet}A company may step to a free slot next to it once a round (1 order).",
    b.inRun and "{quiet}Esc title (the campaign is lost)" or "{quiet}R restart   Esc title" }, "\n"), X, 206, PANEL_W - 16)
  -- Log.
  local lh = self.smallFont:getHeight() * self.smallFont:getLineHeight()
  local y = CH - 6
  for i = #b.log, math.max(1, #b.log - 10), -1 do
    local _, wrapped = self.smallFont:getWrap((b.log[i]:gsub("{%w+}", "")), (PANEL_W - 16) * s)
    y = y - #wrapped * lh / s
    if y < 256 then break end
    say(b.log[i], X, y, PANEL_W - 16)
  end
  -- Damage numbers: one per unit per beat, rising and fading.
  love.graphics.setFont(self.font)
  for _, f in ipairs(self.boardFloaters) do
    local x, y2 = self:V(f.x, f.y - f.age * 0.3)
    if x > 0 and x < PANEL_X - 20 and y2 > MAP_H and y2 < VIEW_BOT then
      rgb(P.ramp[f.ally and "blood" or "gold"][3], math.min(1, 2 - f.age / 30))
      love.graphics.print("-" .. f.amount, self:wx(x - 8), self:wy(y2))
    end
  end
  if b.phase == "event" and b.event and not self:boardBusy() then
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
  local face = id and self.game.D.tiles.portraits[id]
  if not face then return false end
  if not self.portraits then self.portraits = self:loadSheet("art/minimed/ui/Portraits.png") end
  local img, s = self.portraits, self.scale
  self.portraitQuads = self.portraitQuads or {}
  local key = face[1] .. ":" .. face[2]
  if not self.portraitQuads[key] then
    self.portraitQuads[key] = love.graphics.newQuad(face[1] * 8, face[2] * 8, 24, 24, img:getDimensions())
    self.portraitQuads.frame = self.portraitQuads.frame or love.graphics.newQuad(0, 0, 24, 24, img:getDimensions())
  end
  love.graphics.setColor(0.1, 0.07, 0.07, 1)
  love.graphics.rectangle("fill", self:wx(x + 6), self:wy(y + 6), 36 * s, 36 * s)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, self.portraitQuads[key], self:wx(x), self:wy(y), 0, 2 * s, 2 * s)
  love.graphics.draw(img, self.portraitQuads.frame, self:wx(x), self:wy(y), 0, 2 * s, 2 * s)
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
  local hasFace = p.portrait and self:portraitAt(p.portrait[3], x + 10, y + 8)
  local tx = hasFace and x + 66 or x + 14
  love.graphics.setFont(self.headFont); rgb(P.uiRGB.c1)
  love.graphics.print(p.name or p.title or "", self:wx(tx), self:wy(y + 12))
  love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
  love.graphics.print(p.subtitle or "", self:wx(tx), self:wy(y + 24))
  love.graphics.setColor(0.6, 0.45, 0.25, 1)
  love.graphics.rectangle("fill", self:wx(tx), self:wy(y + 34), 200 * s, s)
  love.graphics.setFont(self.font); rgb(cream)
  love.graphics.print(p.ask or "", self:wx(tx), self:wy(y + 40))
  if p.bar then
    local bx, bw = x + w - 164, 150
    love.graphics.setFont(self.headFont); rgb(cream)
    love.graphics.printf(("%s  %d / %d"):format(p.bar.label, p.bar.cur, p.bar.max), self:wx(bx), self:wy(y + 14), bw * s, "center")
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
    if sel then -- the pack's pointing hand
      local bob = math.floor(self.game.frame / 12) % 2
      if (k - 1) % 2 == 0 then self:screenTile(IC.pointer, cx - 14 + bob, cy + ch / 2 - 8, 16) end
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
      if sel then self:screenTile(IC.pointer, r.x - 14 + math.floor(self.game.frame / 12) % 2, r.y + 7, 16) end
      wy = wy + 36
    end
  end
  -- The foot: what the mark means, and the keys.
  self:recruitMark(x + 12, y + h - 22)
  love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
  love.graphics.print("= may join you", self:wx(x + 34), self:wy(y + h - 17))
  self:keyHints({ { "Arrows", "Choose" }, { "Enter", "Confirm" }, { "Esc", "Back" } }, x + w - 132, y + h - 20)
end

function Render:drawPrompt(ui)
  local p, s, P = ui.prompt.p, self.scale, self.P
  if p.layout == "cards" then return self:drawCardPrompt(ui) end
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
  local titleN = count(p.title or "", textW)
  local textN = (p.text and p.text ~= "") and count(p.text, textW) or 0
  local headH = math.max(p.portrait and 46 or 0, 8 + (titleN + textN) * lh + (textN > 0 and 4 or 0) + 6)
  -- Each option: its label, then its detail, wrapped.
  local rows, rowsH = {}, 0
  for i, o in ipairs(p.options) do
    local label = ("%d  %s"):format(i, o.label)
    local ln = count(label, w - 24)
    local dn = (o.detail and o.detail ~= "") and count(o.detail, w - 34) or 0
    rows[i] = { ln = ln, dn = dn, h = math.ceil(4 + (ln + dn) * lh + 2) }
    rowsH = rowsH + rows[i].h + 2
  end
  local h = 8 + headH + rowsH + 6
  local y = p.low and (CH - h - 8) or math.max(4, math.floor((CH - h) / 2)) -- low: keep the map in view
  self.promptBox = { x = x, y = y, w = w, h = h }
  self:box(x, y, w, h)
  if p.portrait then
    -- Their painted face from the interface pack (data/tiles.lua portraits), in a portrait frame, at
    -- twice its size; anyone without one keeps their tone-keyed face.
    local face = p.portrait[3] and self.game.D.tiles.portraits[p.portrait[3]]
    if face then
      if not self.portraits then self.portraits = self:loadSheet("art/minimed/ui/Portraits.png") end
      local img = self.portraits
      self.portraitQuads = self.portraitQuads or {}
      local key = face[1] .. ":" .. face[2]
      if not self.portraitQuads[key] then
        self.portraitQuads[key] = love.graphics.newQuad(face[1] * 8, face[2] * 8, 24, 24, img:getDimensions())
        self.portraitQuads.frame = self.portraitQuads.frame or love.graphics.newQuad(0, 0, 24, 24, img:getDimensions())
      end
      love.graphics.setColor(FRAMES.window.fill[1] / 400, FRAMES.window.fill[2] / 400, FRAMES.window.fill[3] / 400, 1)
      love.graphics.rectangle("fill", self:wx(x + 8 + 6), self:wy(y + 8 + 6), 36 * s, 36 * s)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, self.portraitQuads[key], self:wx(x + 8), self:wy(y + 8), 0, 2 * s, 2 * s)
      love.graphics.draw(img, self.portraitQuads.frame, self:wx(x + 8), self:wy(y + 8), 0, 2 * s, 2 * s)
    else
      love.graphics.setShader(self.shader)
      self:sprite(p.portrait[1], self:wx(x + 10), self:wy(y + 10), p.portrait[2], 0, false, false, false, 1, 3 * s)
      love.graphics.setShader()
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.printf(self:coloured("{c1}" .. (p.title or "")), self:wx(textX), self:wy(y + 8), textW * s)
  if textN > 0 then
    love.graphics.printf(self:coloured(p.text), self:wx(textX), self:wy(y + 8 + titleN * lh + 4), textW * s)
  end
  self.promptRects = {}
  local ry = y + 8 + headH
  for i, o in ipairs(p.options) do
    local row = rows[i]
    local r = { x = x + 8, y = ry, w = w - 16, h = row.h }
    self.promptRects[i] = r
    local sel = i == ui.prompt.sel
    self:frame(sel and "chosen" or "row", r.x, r.y, r.w, r.h, true, o.disabled and 0.5 or 1)
    if sel then -- a small gold arrow points at the chosen option
      rgb(P.uiRGB.c1)
      local ax, ay = self:wx(r.x - 5), self:wy(r.y + r.h / 2)
      love.graphics.polygon("fill", ax, ay - 3 * s, ax + 3 * s, ay, ax, ay + 3 * s)
    end
    love.graphics.setColor(1, 1, 1, o.disabled and 0.5 or 1)
    local label = ("%s%d{white}  %s"):format(o.disabled and "{quiet}" or "{c2}", i, o.disabled and ("{quiet}" .. o.label) or o.label)
    love.graphics.printf(self:coloured(label), self:wx(r.x + 6), self:wy(r.y + 3), (r.w - 8) * s)
    if row.dn > 0 then
      love.graphics.printf(self:coloured("{quiet}" .. o.detail), self:wx(r.x + 16), self:wy(r.y + 3 + row.ln * lh), (r.w - 18) * s)
    end
    ry = ry + row.h + 2
  end
end

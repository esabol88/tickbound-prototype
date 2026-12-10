-- Drawing (bible: Art direction). The only module besides main.lua and sound.lua that calls love.*.
-- The picture reads game state and events; it never changes game logic.
local U = require("src.util")
local R = require("src.rules")

local Render = {}
Render.__index = Render

local CW, CH = 640, 360       -- canvas
local TS, SC = 12, 2          -- art tile size, art scale
local T = TS * SC             -- 24 px per tile on the canvas
local VIEW_W, VIEW_H = 19, 15 -- world view in tiles
local PANEL_X = VIEW_W * T    -- 456
local PANEL_W = CW - PANEL_X  -- 184

-- One shader recolours every sprite from its tone keys (bible: Art direction > Tone keys).
-- Texel encoding: ramp pixel = (0, tone/3, 0); black = (0, 0, 0); fixed = (1, 0, index/2).
local SHADER = [[
extern vec3 r1; extern vec3 r2; extern vec3 r3;
extern vec3 f1; extern vec3 f2; extern vec3 f3;
extern vec3 m1; extern vec3 m2;
extern float shift;   // light step: 0 bright, 1 dim
extern float memory;  // 1 = remembered tile: mono stone with a noise mask
extern float flash;   // 1 = draw white (hit flash)
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc);
  if (p.a < 0.5) discard;
  float t = floor(p.g * 3.0 + 0.5);
  vec3 c;
  if (p.r > 0.5) {
    float i = floor(p.b * 2.0 + 0.5);
    c = i < 0.5 ? f1 : (i < 1.5 ? f2 : f3);
    if (memory > 0.5) c = m2;
  } else if (t < 0.5) {
    c = vec3(0.0);
  } else if (memory > 0.5) {
    c = t > 2.5 ? m2 : m1;
    if (hash(floor(sc / 2.0)) < 0.35) c = m1 * 0.6;
  } else {
    float s = t - shift;
    c = s > 2.5 ? r3 : (s > 1.5 ? r2 : (s > 0.5 ? r1 : r1 * 0.5));
  }
  if (flash > 0.5) c = vec3(1.0);
  return vec4(c, color.a);
}
]]

local function encode(rows)
  local id = love.image.newImageData(TS, TS)
  for y = 1, TS do
    local row = rows[y] or ""
    for x = 1, TS do
      local ch = row:sub(x, x)
      if ch == "#" then id:setPixel(x - 1, y - 1, 0, 0, 0, 1)
      elseif ch == "1" or ch == "2" or ch == "3" then id:setPixel(x - 1, y - 1, 0, tonumber(ch) / 3, 0, 1)
      elseif ch == "a" then id:setPixel(x - 1, y - 1, 1, 0, 0, 1)
      elseif ch == "r" then id:setPixel(x - 1, y - 1, 1, 0, 0.5, 1)
      elseif ch == "g" then id:setPixel(x - 1, y - 1, 1, 0, 1, 1)
      else id:setPixel(x - 1, y - 1, 0, 0, 0, 0) end
    end
  end
  return id
end

-- A PNG in art/sprites/ overrides the data sprite. It uses the same keys: black outline,
-- greys of 85 / 170 / 255 for tones 1-3, transparent background, pure red / magenta / white
-- (red channel 255, green 0) for the fixed colours a / r / g by blue 0 / 128 / 255.
local function loadPNG(name)
  local path = "art/sprites/" .. name .. ".png"
  if not love.filesystem.getInfo(path) then return nil end
  local src = love.image.newImageData(path)
  local id = love.image.newImageData(TS, TS)
  for y = 0, TS - 1 do
    for x = 0, TS - 1 do
      local r, g, b, a = src:getPixel(x, y)
      if a < 0.5 then id:setPixel(x, y, 0, 0, 0, 0)
      elseif r > 0.9 and g < 0.1 then id:setPixel(x, y, 1, 0, b, 1)
      else id:setPixel(x, y, 0, math.floor(g * 3 + 0.5) / 3, 0, 1) end
    end
  end
  return id
end

function Render.new(game)
  local self = setmetatable({}, Render)
  love.graphics.setDefaultFilter("nearest", "nearest")
  self.canvas = love.graphics.newCanvas(CW, CH)
  self.shader = love.graphics.newShader(SHADER)
  self.sprites = {}
  for name, rows in pairs(game.D.sprites) do
    self.sprites[name] = love.graphics.newImage(loadPNG(name) or encode(rows))
  end
  self.white = love.graphics.newImage(encode({ "333333333333", "333333333333", "333333333333", "333333333333",
    "333333333333", "333333333333", "333333333333", "333333333333", "333333333333", "333333333333",
    "333333333333", "333333333333" }))
  self.scanlines, self.calm = false, false
  self:setGame(game)
  self:resize(love.graphics.getDimensions())
  return self
end

function Render:setGame(game)
  self.game = game
  self.P = game.D.palette
  self.floaters, self.particles, self.projectiles, self.rings = {}, {}, {}, {}
  self.shake, self.shakeTicks, self.split = 0, 0, 0
  self.camx, self.camy = game.player.x, game.player.y
end

function Render:resize(w, h)
  self.scale = math.max(1, math.min(w / CW, h / CH))
  if self.scale >= 1 then self.scale = math.floor(self.scale * 4) / 4 end
  self.ox = math.floor((w - CW * self.scale) / 2)
  self.oy = math.floor((h - CH * self.scale) / 2)
  local px = math.max(8, math.floor(9 * self.scale))
  self.font = love.graphics.newFont(px)
  self.smallFont = love.graphics.newFont(math.max(7, math.floor(7.5 * self.scale)))
  self.bigFont = love.graphics.newFont(math.floor(20 * self.scale))
end

---------------------------------------------------------------------------
-- Events from the game
---------------------------------------------------------------------------
function Render:consume(sound)
  local g = self.game
  for _, e in ipairs(g.events) do
    if e.kind == "text" then
      if e.actor and (e.actor.is_player or g.world:isVisible(e.actor.x, e.actor.y)) then
        local n = 0
        for _, f in ipairs(self.floaters) do if f.actor == e.actor and f.age < 12 then n = n + 1 end end
        self.floaters[#self.floaters + 1] = { actor = e.actor, x = e.actor.x, y = e.actor.y, text = e.text,
          ramp = e.ramp, age = -n * 10 }
      end
    elseif e.kind == "sound" then
      if sound then sound:play(e.name, e.x and U.dist(e.x, e.y, g.player.x, g.player.y) or 0, e.volume) end
    elseif e.kind == "shake" then
      if not self.calm then self.shake = math.max(self.shake, e.power); self.shakeTicks = e.ticks end
    elseif e.kind == "split" then
      if not self.calm then self.split = e.ticks end
    elseif e.kind == "projectile" then
      if e.path and #e.path > 0 then
        self.projectiles[#self.projectiles + 1] = { from = e.from, path = e.path, ramp = e.ramp, t = 0 }
      end
    elseif e.kind == "ring" then
      self.rings[#self.rings + 1] = { x = e.x, y = e.y, radius = e.radius, age = 0 }
    elseif e.kind == "burst" then
      self:burst(e.x, e.y, self.P.ramp[e.particle] and e.particle or "arcane", 12)
    end
  end
  g.events = {}
end

-- Cosmetic randomness uses love.math.random, never the game generator (law 8).
function Render:burst(x, y, ramp, n)
  for _ = 1, n do
    local a = love.math.random() * math.pi * 2
    local s = 0.03 + love.math.random() * 0.06
    self.particles[#self.particles + 1] = { x = x + 0.5, y = y + 0.5, vx = math.cos(a) * s, vy = math.sin(a) * s,
      life = 20 + love.math.random(15), ramp = ramp }
  end
end

-- One fixed tick of visual effects.
function Render:tick()
  local g = self.game
  local p = g.player
  self.camx = U.lerp(self.camx, p.dx, 0.35)
  self.camy = U.lerp(self.camy, p.dy, 0.35)
  if self.shakeTicks > 0 then self.shakeTicks = self.shakeTicks - 1 else self.shake = self.shake * 0.7 end
  if self.split > 0 then self.split = self.split - 1 end
  for k = #self.floaters, 1, -1 do
    local f = self.floaters[k]
    f.age = f.age + 1
    if f.age > 45 then table.remove(self.floaters, k) end
  end
  for k = #self.particles, 1, -1 do
    local q = self.particles[k]
    q.x, q.y, q.life = q.x + q.vx, q.y + q.vy, q.life - 1
    q.vx, q.vy = q.vx * 0.92, q.vy * 0.92
    if q.life <= 0 then table.remove(self.particles, k) end
  end
  for k = #self.projectiles, 1, -1 do
    local pr = self.projectiles[k]
    pr.t = pr.t + 0.5
    if pr.t >= #pr.path then
      local last = pr.path[#pr.path]
      self:burst(last[1], last[2], pr.ramp, 8)
      table.remove(self.projectiles, k)
    end
  end
  for k = #self.rings, 1, -1 do
    local r = self.rings[k]
    r.age = r.age + 1
    if r.age > 20 then table.remove(self.rings, k) end
  end
  -- Fire flickers: a few embers from burning tiles in view.
  if love.math.random() < 0.3 then
    for i in pairs(g.world.fire) do
      local x, y = (i - 1) % g.world.w, math.floor((i - 1) / g.world.w)
      if g.world:isVisible(x, y) and love.math.random() < 0.1 then
        self.particles[#self.particles + 1] = { x = x + 0.3 + love.math.random() * 0.4, y = y + 0.4,
          vx = 0, vy = -0.03, life = 18, ramp = "ember" }
      end
    end
  end
end

---------------------------------------------------------------------------
-- Drawing helpers
---------------------------------------------------------------------------
local function rgb(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end

function Render:setRamp(ramp, shift, memory, flash)
  local P, sh = self.P, self.shader
  local r = P.ramp[ramp] or P.ramp.stone
  sh:send("r1", r[1]); sh:send("r2", r[2]); sh:send("r3", r[3])
  sh:send("shift", shift or 0)
  sh:send("memory", memory and 1 or 0)
  sh:send("flash", flash and 1 or 0)
end

function Render:sendFixed()
  local P, sh = self.P, self.shader
  sh:send("f1", P.fixedRGB.a); sh:send("f2", P.fixedRGB.r); sh:send("f3", P.fixedRGB.g)
  sh:send("m1", P.ramp.stone[1]); sh:send("m2", P.ramp.stone[2])
end

function Render:sprite(name, sx, sy, ramp, shift, memory, flip, flash, alpha, scale)
  local img = self.sprites[name]
  if not img then return end
  local sc = scale or SC
  self:setRamp(ramp, shift, memory, flash)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  if flip then love.graphics.draw(img, sx + TS * sc, sy, 0, -sc, sc)
  else love.graphics.draw(img, sx, sy, 0, sc, sc) end
end

local function lightShift(l) return l >= 0.5 and 0 or 1 end

-- Canvas position of a world tile, given the camera.
function Render:toScreen(x, y)
  local cx = self.camx - (VIEW_W - 1) / 2
  local cy = self.camy - (VIEW_H - 1) / 2
  return math.floor((x - cx) * T + 0.5) + self.sx, math.floor((y - cy) * T + 0.5) + self.sy
end

function Render:actorSprite(a)
  local base = a.def.sprite
  if self.sprites[base .. "_1"] then
    local frame = (math.floor((self.game.frame + a.uid * 7) / 20) % 2) + 1
    if a.move_fraction < 1 then frame = 2 end
    return base .. "_" .. frame
  end
  return base
end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------
function Render:draw(ui)
  local g = self.game
  local W = g.world
  love.graphics.setCanvas(self.canvas)
  love.graphics.clear(0, 0, 0, 1)
  self.sx, self.sy = 0, 0
  if self.shake > 0.2 then
    self.sx = math.floor((love.math.random() * 2 - 1) * self.shake + 0.5)
    self.sy = math.floor((love.math.random() * 2 - 1) * self.shake + 0.5)
  end

  love.graphics.setScissor(0, 0, PANEL_X, CH)
  love.graphics.setShader(self.shader)
  self:sendFixed()
  local x0 = math.floor(self.camx - VIEW_W / 2) - 1
  local y0 = math.floor(self.camy - VIEW_H / 2) - 1
  for y = y0, y0 + VIEW_H + 2 do
    for x = x0, x0 + VIEW_W + 2 do
      if W:inBounds(x, y) then
        local vis, seen = W:isVisible(x, y), W:isSeen(x, y)
        if vis or seen then
          local tr = W:terrain(x, y)
          local px, py = self:toScreen(x, y)
          local shift = vis and lightShift(W:lightAt(x, y)) or 0
          if tr.id ~= "floor" and not tr.blocks_sight then
            self:sprite("floor", px, py, "slate", shift, not vis) -- floor under open tiles
          end
          local spr = tr.sprite
          if tr.id == "fire" and math.floor(g.frame / 8) % 2 == 1 then spr = "fire" end
          self:sprite(spr, px, py, tr.ramp, shift, not vis)
        end
      end
    end
  end
  for _, c in ipairs(W.corpses) do
    if W:isSeen(c.x, c.y) then
      local px, py = self:toScreen(c.x, c.y)
      local vis = W:isVisible(c.x, c.y)
      self:sprite(c.sprite, px, py, c.ramp, vis and lightShift(W:lightAt(c.x, c.y)) or 0, not vis)
    end
  end
  for i, list in pairs(W.items) do
    local x, y = (i - 1) % W.w, math.floor((i - 1) / W.w)
    if W:isSeen(x, y) and list[1] then
      local it = g.D.items[list[1].id]
      local px, py = self:toScreen(x, y)
      local vis = W:isVisible(x, y)
      self:sprite(it.sprite, px, py, it.ramp, vis and lightShift(W:lightAt(x, y)) or 0, not vis)
    end
  end
  -- Actors: drawn at their picture position plus nudge offsets.
  local list = {}
  for _, a in ipairs(W.actors) do
    if not a.dead and (a.is_player or W:isVisible(a.x, a.y)) then list[#list + 1] = a end
  end
  table.sort(list, function(a, b) return a.dy < b.dy end)
  for _, a in ipairs(list) do
    local px, py = self:toScreen(a.dx + a.ox, a.dy + a.oy)
    if a.recoil > 0 then px = px + (a.recoil % 4 < 2 and 1 or -1) end
    local hop = 0
    if a.move_fraction < 1 and not a.warp then hop = -math.floor(math.sin(a.move_fraction * math.pi) * 3) end
    local ramp = a.def.ramp
    if R.faction(a) == "chaos" and not a.is_player then ramp = "arcane" end
    local alpha = (a.buffs.invisible or 0) > 0 and 0.4 or 1
    if a.awareness == "asleep" then hop = 1 end
    self:sprite(self:actorSprite(a), px, py + hop, ramp, lightShift(W:lightAt(a.x, a.y)), false, a.face_left,
      a.flash > 0 and not self.calm, alpha)
  end
  love.graphics.setShader()

  -- Particles and projectiles: plain squares in palette colours.
  for _, q in ipairs(self.particles) do
    local px, py = self:toScreen(q.x - 0.5, q.y - 0.5)
    rgb(self.P.ramp[q.ramp][q.life > 10 and 3 or 2])
    love.graphics.rectangle("fill", px + T / 2 - 1, py + T / 2 - 1, 2, 2)
  end
  for _, pr in ipairs(self.projectiles) do
    local k = math.min(#pr.path, math.floor(pr.t) + 1)
    local a = k == 1 and pr.from or pr.path[k - 1]
    local b = pr.path[k]
    local f = pr.t - math.floor(pr.t)
    local px, py = self:toScreen(U.lerp(a[1], b[1], f), U.lerp(a[2], b[2], f))
    rgb(self.P.ramp[pr.ramp][3])
    love.graphics.rectangle("fill", px + T / 2 - 3, py + T / 2 - 3, 6, 6)
    rgb(self.P.ramp[pr.ramp][2])
    love.graphics.rectangle("line", px + T / 2 - 4, py + T / 2 - 4, 8, 8)
  end
  for _, r in ipairs(self.rings) do
    local px, py = self:toScreen(r.x, r.y)
    rgb(self.P.ramp.bone[3], (1 - r.age / 20) * 0.35)
    love.graphics.circle("line", px + T / 2, py + T / 2, (r.age / 20) * r.radius * T, 32)
  end
  -- Target marker.
  if g.locked_target and not g.locked_target.dead and W:isVisible(g.locked_target.x, g.locked_target.y) then
    local t = g.locked_target
    local px, py = self:toScreen(t.dx, t.dy)
    rgb(self.P.ui.c1 and self.P.uiRGB.c1, 0.8)
    love.graphics.rectangle("line", px + 0.5, py + 0.5, T - 1, T - 1)
  end
  if ui.aim then
    local p = g.player
    local px, py = self:toScreen(p.dx, p.dy)
    rgb(self.P.ramp.arcane[3], 0.5 + 0.3 * math.sin(g.frame / 4))
    love.graphics.rectangle("line", px - T + 0.5, py - T + 0.5, T * 3 - 1, T * 3 - 1)
  end
  love.graphics.setScissor()

  self:drawPanel()
  love.graphics.setCanvas()

  -- Canvas to window, with the poise-break colour split.
  love.graphics.setColor(1, 1, 1, 1)
  if self.split > 0 then
    love.graphics.setBlendMode("add")
    love.graphics.setColor(1, 0, 0, 1)
    love.graphics.draw(self.canvas, self.ox - self.scale * 1.5, self.oy, 0, self.scale, self.scale)
    love.graphics.setColor(0, 1, 1, 1)
    love.graphics.draw(self.canvas, self.ox + self.scale * 1.5, self.oy, 0, self.scale, self.scale)
    love.graphics.setBlendMode("alpha")
  else
    love.graphics.draw(self.canvas, self.ox, self.oy, 0, self.scale, self.scale)
  end
  if self.scanlines then
    love.graphics.setColor(0, 0, 0, 0.1) -- every third canvas row x0.9 (bible: Art direction)
    for y = 2, CH - 1, 3 do
      love.graphics.rectangle("fill", self.ox, self.oy + y * self.scale, CW * self.scale, self.scale)
    end
  end
  self:drawText(ui)
end

---------------------------------------------------------------------------
-- Panel (canvas shapes) and text (window space)
---------------------------------------------------------------------------
local BARS = {
  { "health", "Health", "blood" }, { "poise", "Poise", "sea" }, { "energy", "Energy", "arcane" }, { "food", "Food", "gold" },
}

function Render:barValues()
  local g, p = self.game, self.game.player
  return {
    health = { p.health, R.maxHealth(g, p) }, poise = { p.poise, R.maxPoise(g, p) },
    energy = { p.energy, R.maxEnergy(g, p) }, food = { p.food, g.G.food_max },
  }
end

function Render:drawPanel()
  local P = self.P
  rgb(P.ramp.slate[1])
  love.graphics.rectangle("fill", PANEL_X, 0, PANEL_W, CH)
  rgb(P.ramp.slate[2])
  love.graphics.rectangle("fill", PANEL_X, 0, 1, CH)
  local v = self:barValues()
  for i, b in ipairs(BARS) do
    local y = 8 + (i - 1) * 20
    local cur, max = v[b[1]][1], v[b[1]][2]
    rgb(P.ramp[b[3]][1])
    love.graphics.rectangle("fill", PANEL_X + 8, y + 10, PANEL_W - 16, 6)
    rgb(P.ramp[b[3]][2])
    love.graphics.rectangle("fill", PANEL_X + 8, y + 10, (PANEL_W - 16) * U.clamp(cur / math.max(1, max), 0, 1), 6)
    rgb(P.ramp[b[3]][3])
    love.graphics.rectangle("fill", PANEL_X + 8, y + 10, (PANEL_W - 16) * U.clamp(cur / math.max(1, max), 0, 1), 1)
  end
  -- Power icons with cooldown shading.
  local g = self.game
  love.graphics.setShader(self.shader)
  self:sendFixed()
  for i, id in ipairs(g.player.powers) do
    local def = g.D.actions[id]
    local x = PANEL_X + 8 + (i - 1) * 30
    local ready = (g.player.cooldowns[id] or 0) == 0 and g.player.energy >= def.energy
    if def.icon and self.sprites[def.icon] then
      self:sprite(def.icon, x, 100, "arcane", ready and 0 or 1, not ready)
    else
      love.graphics.setShader()
      rgb(P.ramp.arcane[ready and 2 or 1])
      love.graphics.rectangle("fill", x + 2, 102, T - 4, T - 4)
      love.graphics.setShader(self.shader)
    end
  end
  love.graphics.setShader()
  rgb(P.ramp.slate[2])
  love.graphics.rectangle("fill", PANEL_X + 8, 176, PANEL_W - 16, 1)
end

-- "{c1}Name{white} text" -> a LOVE coloured-text table.
function Render:coloured(s)
  local out, colour = {}, self.P.uiRGB.white
  for tag, chunk in ("{white}" .. s):gmatch("{(%w+)}([^{]*)") do
    colour = self.P.uiRGB[tag] or colour
    if #chunk > 0 then out[#out + 1] = { colour[1], colour[2], colour[3], 1 }; out[#out + 1] = chunk end
  end
  if #out == 0 then return { { 1, 1, 1, 1 }, "" } end
  return out
end

function Render:wx(x) return self.ox + x * self.scale end
function Render:wy(y) return self.oy + y * self.scale end

function Render:drawText(ui)
  local g, p, P = self.game, self.game.player, self.P
  local s = self.scale
  love.graphics.setFont(self.smallFont)
  local v = self:barValues()
  for i, b in ipairs(BARS) do
    local y = 8 + (i - 1) * 20
    rgb(P.uiRGB.white)
    love.graphics.print(b[2], self:wx(PANEL_X + 8), self:wy(y))
    local label = ("%d/%d"):format(math.floor(v[b[1]][1] + 0.5), math.floor(v[b[1]][2] + 0.5))
    if b[1] == "poise" and p.engaged then label = "engaged  " .. label end
    rgb(b[1] == "poise" and p.engaged and P.uiRGB.warn or P.uiRGB.quiet)
    love.graphics.printf(label, self:wx(PANEL_X + 8), self:wy(y), (PANEL_W - 16) * s, "right")
  end
  -- Power keys.
  local keys = { fire_bolt = "F", mend = "M", shove = "V" }
  for i, id in ipairs(p.powers) do
    local x = PANEL_X + 8 + (i - 1) * 30
    rgb(P.uiRGB.quiet)
    love.graphics.print(keys[id] or "?", self:wx(x + 1), self:wy(125))
    local cd = p.cooldowns[id] or 0
    if cd > 0 then rgb(P.uiRGB.warn); love.graphics.print(tostring(math.ceil(cd / 40)) .. "s", self:wx(x + 10), self:wy(125)) end
  end
  -- Level, gold, statuses.
  rgb(P.uiRGB.white)
  local panel = g.mode.panel and g.mode.panel(g) -- a mode may fill this part of the panel with its own lines
  if panel then
    love.graphics.setFont(self.smallFont)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(self:coloured(table.concat(panel, "\n")), self:wx(PANEL_X + 8), self:wy(136), (PANEL_W - 16) * s)
    love.graphics.setFont(self.font)
  end
  local hud = g.mode.hud and g.mode.hud(g) -- a mode may replace this line with its own status
  if not panel then love.graphics.print(hud or ("Lv %d  XP %d/%d  Gold %d"):format(p.level, p.xp, R.xpToNext(g, p.level), p.gold),
    self:wx(PANEL_X + 8), self:wy(140)) end
  local st = {}
  for _, name in ipairs(g.statusOrder) do
    if (p.status[name] or 0) > 0 then
      local d = g.D.statuses[name]
      local c = P.ramp[d.ramp][3]
      st[#st + 1] = { c[1], c[2], c[3], 1 }
      st[#st + 1] = d.icon .. " "
    end
  end
  if p.sneaking then st[#st + 1] = { 1, 1, 1, 0.7 }; st[#st + 1] = "Sneak " end
  if p.points > 0 then st[#st + 1] = P.uiRGB.c1; st[#st + 1] = ("+%d pts (C)"):format(p.points) end
  if #st > 0 then love.graphics.print(st, self:wx(PANEL_X + 8), self:wy(156)) end

  -- Log: newest at the bottom.
  love.graphics.setFont(self.smallFont)
  local lh = self.smallFont:getHeight() * 1.05
  local y = self:wy(CH - 6)
  local width = (PANEL_W - 14) * s
  for k = #g.log, math.max(1, #g.log - 14), -1 do
    local text = self:coloured(g.log[k])
    local _, wrapped = self.smallFont:getWrap(g.log[k]:gsub("{%w+}", ""), width)
    y = y - #wrapped * lh
    if y < self:wy(180) then break end
    local fade = k == #g.log and 1 or 0.75
    love.graphics.setColor(1, 1, 1, fade)
    love.graphics.printf(text, self:wx(PANEL_X + 7), y, width)
  end

  -- Floating text over actors.
  love.graphics.setFont(self.smallFont)
  for _, f in ipairs(self.floaters) do
    if f.age >= 0 then
      local a = f.actor
      local tx, ty = a.dead and f.x or a.dx, a.dead and f.y or a.dy
      local px, py = self:toScreen(tx, ty)
      if px > -T and px < PANEL_X then
        local c = P.ramp[f.ramp] and P.ramp[f.ramp][3] or P.uiRGB.white
        local alpha = f.age > 30 and (45 - f.age) / 15 or 1
        local w = self.smallFont:getWidth(f.text)
        local wx, wy = self:wx(px + T / 2) - w / 2, self:wy(py - 4 - f.age * 0.4)
        love.graphics.setColor(0, 0, 0, alpha)
        love.graphics.print(f.text, wx + s * 0.5, wy + s * 0.5)
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.print(f.text, wx, wy)
      end
    end
  end
  if ui.overlay then self:drawOverlay(ui) end
end

function Render:box(x, y, w, h)
  local P = self.P
  love.graphics.setColor(P.ramp.slate[1][1], P.ramp.slate[1][2], P.ramp.slate[1][3], 0.95)
  love.graphics.rectangle("fill", self:wx(x), self:wy(y), w * self.scale, h * self.scale)
  rgb(P.ramp.slate[3])
  love.graphics.setLineWidth(math.max(1, self.scale * 0.5))
  love.graphics.rectangle("line", self:wx(x), self:wy(y), w * self.scale, h * self.scale)
end

function Render:lines(list, x, y, w)
  love.graphics.setFont(self.font)
  local lh = self.font:getHeight() * 1.15
  for i, l in ipairs(list) do
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(self:coloured(l), self:wx(x), self:wy(y) + (i - 1) * lh, w * self.scale)
  end
end

function Render:drawOverlay(ui)
  local g, p = self.game, self.game.player
  local o = ui.overlay
  if o == "title" then
    love.graphics.setColor(0, 0, 0, 0.75)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
    love.graphics.setFont(self.bigFont)
    local c = self.P.uiRGB.c1
    love.graphics.setColor(c[1], c[2], c[3], 1)
    love.graphics.printf("SCYLD", self:wx(0), self:wy(90), CW * self.scale, "center")
    self:lines({ "A prototype of the tick-budget loop and poise combat.", "",
      "{c1}1{white}  The Crypt: explore, find the key, clear the crypt",
      "{c1}2{white}  Arena: survive waves of rising threat",
      "{c1}3{white}  Siege: hold two walls and a keep against three waves",
      "{c1}4{white}  War board: command your companies along six walls",
      "{c1}5{white}  Campaign: hold the fortress through three sieges",
      "{c1}6{white}  The chronicle of fortresses held and lost", "",
      "{quiet}F1 help in game. Esc quits." }, 170, 150, 300)
  elseif o == "prompt" then
    self:drawPrompt(ui)
  elseif o == "chronicle" then
    -- Every fortress held or lost, newest first (main.lua keeps them in chronicle.lua in the save folder).
    self:box(30, 16, 396, 328)
    local lines = { "{c1}The chronicle of fortresses", "" }
    local list = ui.chronicle or {}
    if #list == 0 then lines[#lines + 1] = "{quiet}No fortress has been held or lost yet." end
    for k = #list, math.max(1, #list - 4), -1 do
      local e = list[k]
      lines[#lines + 1] = (e.held and "{c2}Held{white}" or "{warn}Fell{white}")
        .. (" in siege %d of %d, on day %d"):format(e.siege or 0, e.sieges or 0, e.days or 0)
        .. (e.when and ("{quiet}  (" .. e.when .. "){white}") or "")
      local built = {}
      for _, b in ipairs(e.built or {}) do built[#built + 1] = ("%s (%s, day %d)"):format(b.room:gsub("^The ", ""), b.by, b.day) end
      lines[#lines + 1] = "{quiet}Built:{white} " .. (#built > 0 and table.concat(built, "; ") or "nothing")
      local fallen = {}
      for _, f in ipairs(e.fallen or {}) do fallen[#fallen + 1] = f.name end
      lines[#lines + 1] = "{quiet}Fallen:{white} " .. (#fallen > 0 and table.concat(fallen, ", ") or "no one")
      lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "{quiet}Esc back"
    love.graphics.setFont(self.smallFont)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(self:coloured(table.concat(lines, "\n")), self:wx(42), self:wy(26), 372 * self.scale)
  elseif o == "help" then
    self:box(40, 30, 376, 300)
    self:lines({ "{c1}Controls", "Arrows / WASD  step, or bump to attack, open, talk",
      "Space / .  wait   X  sneak   Tab  cycle target",
      "F + direction  {c2}Fire bolt{white} (Tab target with F then F)", "M  {c2}Mend{white}   V + direction  {c2}Shove{white}",
      "Q  drink a draught   E  eat a ration",
      "I  inventory   C  character   R  restart   T  fall back (siege)", "F2 scanlines   F3 calm mode (no shake or flashes)", "",
      "{c1}The rules", "Time moves only when you act. Each action costs ticks;",
      "every creature gets the same ticks to spend.",
      "{c2}Poise{white} soaks whole hits. It regrows only when no enemy",
      "is next to you, so step away to recover.",
      "Hitting things gives energy. Energy pays for powers." }, 52, 40, 360)
  elseif o == "inventory" then
    self:box(40, 30, 376, 300)
    local list = { "{c1}Inventory{white}  (letter: equip or use, Esc: close)", "" }
    for i, slot in ipairs(p.inventory) do
      local it = g.D.items[slot.id]
      local eq = ""
      for sl, id in pairs(p.equip) do if id == slot.id then eq = "  {c2}[" .. sl .. "]{white}" end end
      list[#list + 1] = ("{c1}%s{white}  %s%s%s"):format(string.char(96 + i), it.name, slot.n > 1 and (" x" .. slot.n) or "", eq)
    end
    list[#list + 1] = ""
    list[#list + 1] = ("{quiet}Weight %d / %d   Burden x%.2f"):format(R.weight(g, p), R.capacity(g, p), R.burdenMult(g, p))
    self:lines(list, 52, 40, 360)
  elseif o == "character" then
    self:box(40, 30, 376, 300)
    local pd, md = R.defence(g, p)
    local w = R.weapon(g, p)
    local list = { ("{c1}Character{white}   Level %d   Points {c2}%d"):format(p.level, p.points), "" }
    for i, a in ipairs({ "might", "finesse", "endurance", "wits", "presence", "luck" }) do
      list[#list + 1] = ("{c1}%d{white}  %-10s {c2}%d"):format(i, U.capitalise(a), p.attr[a])
    end
    list[#list + 1] = ""
    list[#list + 1] = ("Weapon %s: %d damage, %d ticks"):format(w.name, w.phys + w.mag, w.time)
    list[#list + 1] = ("Defence %d phys / %d magic   Dodge %d%%"):format(pd, md, math.floor(R.dodge(g, p) * 100))
    list[#list + 1] = ("Step %d ticks   Wait %d ticks"):format(R.stepCost(g, p, p.x, p.y), math.ceil(8 * R.timeMult(g, p)))
    list[#list + 1] = ""
    list[#list + 1] = "{quiet}Press 1-6 to spend a point. Esc to close."
    self:lines(list, 52, 40, 360)
  elseif o == "dead" or o == "won" then
    self:box(120, 130, 216, 70)
    self:lines({ o == "won" and "{c1}Victory" or "{warn}You have fallen", "",
      ("Score %d   Press R"):format(g.score) }, 132, 140, 200)
  end
end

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
  for _, u in ipairs(b.units) do
    local x, y = self:slotXY(b, u.wall, u.slot, u.field)
    t[u] = { x = x, y = y }
  end
  for wi = 1, #b.walls + 1 do
    local nG, nF, nT = 0, 0, 0
    for _, e in ipairs(b:enemiesAt(wi)) do
      if wi > #b.walls then
        t[e] = { x = L.keep.x1 + 30 + nG * 12, y = L.ground(#b.walls) - nG * 6 }; nG = nG + 1
      else
        local w, gy = L.walls[wi], L.ground(wi - 1)
        -- Several bands at one place stand in depth: each further back is higher up and a little aside.
        if e.stage == "wall" then t[e] = { x = w.x1 + 16 + nT * 10, y = w.top - nT * 4 }; nT = nT + 1 -- over the parapet
        elseif e.stage == "foot" then t[e] = { x = w.x1 + 24 + nF * 12, y = gy - nF * 6 }; nF = nF + 1
        else
          local f = b.walls[wi].field
          local x = (f and #b:unitsIn(wi) > 0) and (w.x1 + FIELD_X + f.size * SLOT_W + 26) or (w.x1 + 170)
          t[e] = { x = x + nG * 14, y = gy - nG * 6 }; nG = nG + 1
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

-- A company: a crowd of its men, one figure per 25 (up to 4), under its recruit's crest. A band: a crowd
-- of its fighters, one figure per fighter (up to 12), facing the defenders, any champion at their head.
-- (x, y) = canvas position of the feet, centred on the slot.
function Render:crowd(b, u, x, y, alpha)
  alpha = alpha or 1
  x = x + self:lungeOffset(u)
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
    local fx = x - (perRow - 1) * spacing / 2 + col * spacing + row * 4
    local fy = y - 24 - row * 5
    local champ = lead == 1 and i == 1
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
function Render:toCanvas(x, y) return (x - self.ox) / self.scale, (y - self.oy) / self.scale end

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

function Render:drawPass(b, ui)
  local P, L = self.P, self:passLayout(b)
  local bottom = VIEW_BOT
  love.graphics.setScissor(0, MAP_H * 1, PANEL_X, BOARD_VIEW_H) -- scissor in canvas pixels
  -- Sky, and the mountains either side of the pass (they drift slower than the pass).
  rgb(P.ramp.slate[1]); love.graphics.rectangle("fill", 0, MAP_H, PANEL_X, BOARD_VIEW_H)
  rgb(P.ramp.slate[2], 0.6)
  local PEAKS = { 60, 110, 40, 90, 130, 70, 100, 50, 120, 80 }
  local base = MAP_H + 150
  for i = 0, 12 do
    local h = PEAKS[(i + math.floor(self.camX * 0.3 / 48)) % #PEAKS + 1]
    local x = i * 48 - (self.camX * 0.3) % 48
    love.graphics.rectangle("fill", x, base - h, 48, bottom - base + h)
  end
  -- Ground, one zone at a time, rising toward the keep; range stakes on the killing grounds.
  for k = 0, L.n do
    local z = L.zone[k]
    local x0 = self:V(z[1], 0)
    local x1, gy = self:V(z[2], L.ground(k))
    if k == L.n then x0 = self:V(0, 0) end
    rgb(P.ramp.moss[1]); love.graphics.rectangle("fill", x0, gy, x1 - x0, bottom - gy)
    rgb(P.ramp.moss[2]); love.graphics.rectangle("fill", x0, gy, x1 - x0, 2)
    if k > 0 and k < L.n then
      rgb(P.ramp.bone[1])
      for sx = z[2] - 20, z[1] + 30, -40 do
        local px, py = self:V(sx, L.ground(k))
        love.graphics.rectangle("fill", px, py - 6, 2, 6)
      end
    end
  end
  -- The keep.
  do
    local x0, top = self:V(L.keep.x0, L.ground(L.n) - 110)
    local x1 = self:V(L.keep.x1, 0)
    rgb(P.ramp.stone[1]); love.graphics.rectangle("fill", x0, top, x1 - x0, bottom - top)
    rgb(P.ramp.stone[2])
    for x = x0, x1 - 8, 14 do love.graphics.rectangle("fill", x, top - 8, 8, 8) end
    love.graphics.rectangle("fill", x0 + 34, top + 30, 10, 16)
    bar(self, x0, top - 14, x1 - x0, (self.keepShown or b.keep.health) / b.keep.max, "gold")
  end
  -- Walls: a solid block from the walkway down, a parapet on the outer edge, courses of stone.
  for wi = 1, L.n do
    local w = L.walls[wi]
    local x0, top = self:V(w.x0, w.top)
    local x1 = self:V(w.x1, 0)
    rgb(P.ramp.stone[1]); love.graphics.rectangle("fill", x0, top, x1 - x0, bottom - top)
    rgb(P.ramp.stone[2])
    for y = top + 8, bottom, 10 do
      for x = x0 + ((y / 10) % 2) * 9, x1 - 10, 18 do love.graphics.rectangle("fill", x + 2, y, 10, 3) end
    end
    rgb(P.ramp.stone[3]); love.graphics.rectangle("fill", x0, top, x1 - x0, 2)
    rgb(P.ramp.stone[2]); love.graphics.rectangle("fill", x1 - 6, top - 10, 6, 10)
    love.graphics.rectangle("fill", x0, top - 4, 4, 4)
    if b.walls[wi].lost then
      -- A wall lost in an earlier siege: breached, and flying the host's banner.
      rgb(P.ramp.slate[1])
      for k = 0, 2 do
        local bx = x0 + (x1 - x0) * (0.2 + 0.3 * k)
        love.graphics.rectangle("fill", bx, top - 10, 10 + 4 * k, 14 + 6 * ((k + wi) % 2))
      end
      local px = x0 + (x1 - x0) * 0.5
      rgb(P.ramp.bone[1]); love.graphics.rectangle("fill", px, top - 30, 2, 30)
      rgb(P.ramp.blood[2]); love.graphics.rectangle("fill", px + 2, top - 30, 12, 8)
    end
    -- Ladders under bands at the foot or on the wall.
    rgb(P.ramp.bone[2])
    for _, e in ipairs(b:enemiesAt(wi)) do
      local p = self.boardPos[e]
      if p and e.stage ~= "ground" then
        local gx, gy = self:V(math.min(p.x + 4, w.x1 + 34), L.ground(wi - 1))
        love.graphics.line(gx, gy, x1 + 1, top - 4)
        love.graphics.line(gx + 5, gy, x1 + 5, top - 4)
      end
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
          rgb(P.ramp.stone[2], field and 0.35 or 0.5); love.graphics.rectangle("line", x + 4.5, y + 12.5, SLOT_W - 13, SLOT_H - 15)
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
    self:sprite(u.recruit.portrait or self:frameName(u.def.sprite), c.x + 3, c.y + 3, u.def.ramp, 0, false,
      false, self.boardFlash[u] ~= nil, alive and 1 or 0.3, 3)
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
  rgb(P.ramp.slate[1]); love.graphics.rectangle("fill", PANEL_X, 0, PANEL_W, CH)
  rgb(P.ramp.slate[2]); love.graphics.rectangle("fill", PANEL_X, 0, 1, CH)
  for i = 1, b.G.board_order_points do
    rgb(P.ramp.gold[i <= b.points and 3 or 1])
    love.graphics.rectangle("fill", PANEL_X + 60 + (i - 1) * 12, 26, 8, 8)
  end
  self.buttons = {}
  local function button(label, action, y)
    local bt = { x = PANEL_X + 8, y = y, w = PANEL_W - 16, h = 14, label = label, action = action }
    self.buttons[#self.buttons + 1] = bt
    rgb(P.ramp.slate[2]); love.graphics.rectangle("fill", bt.x, bt.y, bt.w, bt.h)
    rgb(P.ramp.slate[3]); love.graphics.rectangle("line", bt.x + 0.5, bt.y + 0.5, bt.w - 1, bt.h - 1)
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
    if x > -40 and x < PANEL_X - 40 and y < VIEW_BOT - 12 and y > MAP_H then say("{quiet}" .. b.walls[wi].name
      .. (b.walls[wi].lost and " {warn}(lost){quiet}" or ""), x + 4, y) end
  end
  for _, e in ipairs(b.enemies) do
    local p = self.boardPos[e]
    if e.champion and p and self:shown(e) > 0 then
      local x, y = self:V(p.x - 30, p.y - 44)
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
  say(("%s{c1}Wave %d/%d{white}   %s"):format(b.label and ("{quiet}" .. b.label .. "  ") or "",
    math.max(1, b.wave + (b.phase == "deploy" and 1 or 0)), b.def.waves, phase[b.phase]), X, 8, PANEL_W - 16)
  say("Orders", X, 25)
  local info = {}
  local wall = b.walls[ui.bw]
  local u = b:unitAt(ui.bw, ui.bs, ui.bf)
  if wall then
    info[#info + 1] = "{quiet}" .. (ui.bf and ("Killing ground before the " .. wall.name:lower()) or wall.name)
  end
  if u then
    info[#info + 1] = ("{c1}%s{white}, %s"):format(u.name, u.recruit.title)
    info[#info + 1] = ("%s: %d of %d men"):format(u.def.name, b:size(u), math.ceil(u.max / b.G.health_per_man))
    local ab = u.recruit.ability and b.D.abilities[u.recruit.ability]
    if ab then info[#info + 1] = ("{c2}%s{white} (%d order%s)%s"):format(ab.name, ab.cost, ab.cost > 1 and "s" or "", u.used and ", used" or "") end
    if b.phase == "orders" and u.moved then info[#info + 1] = "{quiet}Has moved this round" end
  elseif wall then
    info[#info + 1] = "{quiet}Empty slot"
  end
  local f = wall and not ui.bf and wall.fitting
  if f then
    info[#info + 1] = f.def.effect and ("{c2}%s{white} %d/%d"):format(f.def.name, f.charges, f.def.charges) or ("{c2}" .. f.def.name)
  end
  if wall then
    for _, e in ipairs(b:enemiesAt(ui.bw)) do
      local where = e.stage == "wall" and "on the wall" or (e.stage == "foot" and "at the foot" or "crossing")
      info[#info + 1] = ("{warn}%s{white} %s"):format(b:bandName(e), where)
    end
  end
  say(table.concat(info, "\n"), X, 42, PANEL_W - 16)
  for _, bt in ipairs(self.buttons) do
    if bt.x >= PANEL_X then say(bt.label, bt.x + 4, bt.y + 2) end
  end
  say(table.concat({
    b.phase == "deploy" and "{quiet}Drag companies anywhere, and fittings onto walls." or
      "{quiet}A company may step to a free slot next to it once a round (1 order).",
    b.inRun and "{quiet}Esc title (the campaign is lost)" or "{quiet}R restart   Esc title" }, "\n"), X, 206, PANEL_W - 16)
  -- Log.
  local lh = self.smallFont:getHeight()
  local y = CH - 6
  for i = #b.log, math.max(1, #b.log - 10), -1 do
    local _, wrapped = self.smallFont:getWrap((b.log[i]:gsub("{%w+}", "")), (PANEL_W - 16) * s)
    y = y - #wrapped * lh / s
    if y < 246 then break end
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
function Render:drawPrompt(ui)
  local p, s, P = ui.prompt.p, self.scale, self.P
  if not p.low then
    love.graphics.setColor(0, 0, 0, 0.45)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  end
  love.graphics.setFont(self.smallFont)
  local lh = self.smallFont:getHeight() / s
  local x, w = 40, 376
  local textX = p.portrait and x + 54 or x + 12
  local textW = x + w - 12 - textX
  local _, wrapped = self.smallFont:getWrap(p.text or "", textW * s)
  local headH = math.max(p.portrait and 46 or 0, 14 + #wrapped * lh + 6)
  local rowH = math.ceil(lh * 2 + 4)
  local h = 10 + headH + #p.options * rowH + 6
  local y = p.low and (CH - h - 8) or math.max(4, math.floor((CH - h) / 2)) -- low: keep the map in view
  self:box(x, y, w, h)
  if p.portrait then
    love.graphics.setShader(self.shader)
    self:sprite(p.portrait[1], self:wx(x + 10), self:wy(y + 10), p.portrait[2], 0, false, false, false, 1, 3 * s)
    love.graphics.setShader()
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.printf(self:coloured("{c1}" .. p.title), self:wx(textX), self:wy(y + 8), textW * s)
  love.graphics.printf(self:coloured(p.text or ""), self:wx(textX), self:wy(y + 8 + lh + 4), textW * s)
  self.promptRects = {}
  for i, o in ipairs(p.options) do
    local r = { x = x + 8, y = y + 10 + headH + (i - 1) * rowH, w = w - 16, h = rowH - 2 }
    self.promptRects[i] = r
    local c = i == ui.prompt.sel and P.ramp.slate[3] or P.ramp.slate[2]
    love.graphics.setColor(c[1], c[2], c[3], o.disabled and 0.5 or 1)
    love.graphics.rectangle("fill", self:wx(r.x), self:wy(r.y), r.w * s, r.h * s)
    love.graphics.setColor(1, 1, 1, o.disabled and 0.5 or 1)
    local label = ("%s%d{white}  %s"):format(o.disabled and "{quiet}" or "{c2}", i, o.disabled and ("{quiet}" .. o.label) or o.label)
    love.graphics.printf(self:coloured(label), self:wx(r.x + 4), self:wy(r.y + 1), (r.w - 8) * s)
    if o.detail and o.detail ~= "" then
      love.graphics.printf(self:coloured("{quiet}" .. o.detail), self:wx(r.x + 14), self:wy(r.y + 1 + lh), (r.w - 18) * s)
    end
  end
end

function Render:drawFade(alpha)
  love.graphics.setColor(0, 0, 0, U.clamp(alpha, 0, 1))
  love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  love.graphics.setColor(1, 1, 1, 1)
end

Render.VIEW_W, Render.VIEW_H, Render.T = VIEW_W, VIEW_H, T
return Render

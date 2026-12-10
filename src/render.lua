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

function Render:sprite(name, sx, sy, ramp, shift, memory, flip, flash, alpha)
  local img = self.sprites[name]
  if not img then return end
  self:setRamp(ramp, shift, memory, flash)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  if flip then love.graphics.draw(img, sx + T, sy, 0, -SC, SC)
  else love.graphics.draw(img, sx, sy, 0, SC, SC) end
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
  local hud = g.mode.hud and g.mode.hud(g) -- a mode may replace this line with its own status
  love.graphics.print(hud or ("Lv %d  XP %d/%d  Gold %d"):format(p.level, p.xp, R.xpToNext(g, p.level), p.gold),
    self:wx(PANEL_X + 8), self:wy(140))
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
      "{c1}3{white}  Siege: hold two walls and a keep against three waves", "",
      "{quiet}F1 help in game. Esc quits." }, 170, 150, 300)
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

Render.VIEW_W, Render.VIEW_H, Render.T = VIEW_W, VIEW_H, T
return Render

-- Drawing (bible: Art direction). The only module besides main.lua and sound.lua that calls love.*.
-- The picture reads game state and events; it never changes game logic.
local U = require("src.util")
local R = require("src.rules")

local Render = {}
Render.__index = Render

local CW, CH = 640, 360       -- canvas
local TS, SC = 12, 2          -- tone-keyed sprites (war board, portraits, icons): size and scale
local PANEL_X = 448           -- the side panel's left edge
local PANEL_W = CW - PANEL_X  -- 192
-- A world tile on the canvas: Mini Medieval's 8 px tiles (data/tiles.lua) at ZOOM times their size. The
-- view is as many tiles as fit left of the panel (Render.setZoom).
local ZOOM = 4
local HD = true -- the 16 px art (data/tiles.lua hd, the 16 px hero) where there is some; F4 switches to the 8 px look
local T, VIEW_W, VIEW_H, VIEW_Y
local function setZoom(z)
  ZOOM = z
  T = 8 * z
  VIEW_W, VIEW_H = PANEL_X / T, CH / T
  VIEW_Y = 0
end
setZoom(ZOOM)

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

-- World tiles keep their own colours. Out of the light they dim. Remembered tiles fade into the dark the
-- way Mini Medieval's own maps do: every other pixel (a pixel of the 8 px art is 2 canvas pixels) drops
-- out in a checker, and the rest darken toward the night blue. A hit flashes white.
--
-- quiet (0-1) squeezes a tile's light and dark toward one middle value, keeping its colour: busy floors
-- become quiet. outline > 0 draws a dark edge around a figure, one art pixel wide, inside its cell (cell:
-- the cell's corners in texture coordinates; texel: one art pixel in texture coordinates).
local LIT = [[
extern float shift; extern float memory; extern float flash; extern float quiet; extern float px;
extern float outline; extern vec4 cell; extern vec2 texel;
float solid(Image tex, vec2 tc) {
  if (tc.x < cell.x || tc.y < cell.y || tc.x > cell.z || tc.y > cell.w) return 0.0;
  return step(0.5, Texel(tex, tc).a);
}
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 p = Texel(tex, tc) * color;
  if (p.a < 0.5) {
    if (outline > 0.5 && memory < 0.5) {
      float n = solid(tex, tc + vec2(texel.x, 0.0)) + solid(tex, tc - vec2(texel.x, 0.0))
              + solid(tex, tc + vec2(0.0, texel.y)) + solid(tex, tc - vec2(0.0, texel.y));
      if (n > 0.5) return vec4(0.05, 0.035, 0.09, 1.0);
    }
    discard;
  }
  vec3 c = p.rgb;
  if (quiet > 0.0) {
    float l = max(dot(p.rgb, vec3(0.3, 0.59, 0.11)), 0.001);
    float m = 0.42 * color.r;
    c = p.rgb * mix(1.0, m / l, quiet);
  }
  if (memory > 0.5) {
    if (mod(floor(sc.x / px) + floor(sc.y / px), 2.0) < 0.5) discard;
    c = mix(vec3(0.07, 0.055, 0.137), c, 0.55);
  } else if (shift > 0.5) {
    c *= 0.6;
  }
  if (flash > 0.5) c = vec3(1.0);
  return vec4(c, p.a);
}
]]

-- How the world reads (bible: Art direction). The ground sits darker than what stands on it, and every
-- figure and item stands on a dark square, as in Mini Medieval's own maps, so they never blend into it.
local LOOK = { ground = 0.68, face = 0.8, backing = false, flat = 0.6, outline = true }
Render.LOOK = LOOK

local NIGHT = { 18 / 255, 14 / 255, 35 / 255 }   -- Mini Medieval's dark: the void around every map
local BORDER = { 174 / 255, 164 / 255, 126 / 255 } -- the light line on a wall's top
local BORDER_SHADE = { 83 / 255, 70 / 255, 100 / 255 }
local FACE = { room = { "interior", 28, 11, hd = { "keep16", 4, 0, size = 16, vary = 2 } },
               castle_top = { "walls", 2, 4 }, castle = { "walls", 2, 5 } }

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
  self.lit = love.graphics.newShader(LIT)
  self.sheets, self.quads = {}, {}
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
  -- Pixel fonts from DawnLike (art/fonts; credits in the README), sized to a whole multiple of their pixel
  -- grid where the scale allows, so their pixels stay square.
  local function pixelFont(file, px, mult)
    local f = love.graphics.newFont("art/fonts/" .. file, math.max(px, math.floor(px * mult * self.scale + 0.5)), "mono")
    f:setFilter("nearest", "nearest")
    return f
  end
  self.font = pixelFont("SDS_8x8.ttf", 8, 0.75)
  self.font:setLineHeight(1.25)
  self.smallFont = pixelFont("SDS_8x8.ttf", 8, 0.75)
  self.smallFont:setLineHeight(1.25)
  self.headFont = pixelFont("SDS_8x8.ttf", 8, 1)
  self.bigFont = pixelFont("SDS_8x8.ttf", 8, 3)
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
      -- Noise still carries in the rules (who hears what), but the world no longer draws it.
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
  return math.floor((x - cx) * T + 0.5) + self.sx, math.floor((y - cy) * T + 0.5) + self.sy + VIEW_Y
end

---------------------------------------------------------------------------
-- World tiles (data/tiles.lua)
---------------------------------------------------------------------------
-- A Mini Medieval sheet, with its night-blue background made clear (the sheets paint it in; the world's
-- own dark shows through instead).
function Render:loadSheet(path)
  local id = love.image.newImageData(path)
  id:mapPixel(function(_, _, r, g, b, a)
    if a > 0 and math.abs(r - NIGHT[1]) < 0.01 and math.abs(g - NIGHT[2]) < 0.01 and math.abs(b - NIGHT[3]) < 0.01 then
      return r, g, b, 0
    end
    return r, g, b, a
  end)
  return love.graphics.newImage(id)
end

-- The image and quad for one 8 px cell of a tile: animation frame `frame`, offset by (dc, dr) cells.
function Render:tileQuad(t, frame, dc, dr)
  local TL = self.game.D.tiles
  local c = t[2] + ((frame or 0) % (t.frames or 1)) * (t.step or 1) + (dc or 0)
  local r = t[3] + (dr or 0)
  local key = t[1] .. ":" .. c .. ":" .. r
  local q = self.quads[key]
  if not q then
    local img = self.sheets[t[1]]
    if not img then img = self:loadSheet(TL.sheets[t[1]]:match("^art/") and TL.sheets[t[1]] or "art/minimed/" .. TL.sheets[t[1]]); self.sheets[t[1]] = img end
    local n = t.size or 8 -- most art is 8 px cells; a trial figure may be 16
    q = { img = img, quad = love.graphics.newQuad(c * n, r * n, n, n, img:getDimensions()) }
    self.quads[key] = q
  end
  return q.img, q.quad
end

local function setLit(sh, shift, memory, flash, flat, outline)
  sh:send("shift", shift or 0); sh:send("memory", memory and 1 or 0); sh:send("flash", flash and 1 or 0)
  sh:send("quiet", flat or 0); sh:send("outline", outline and 1 or 0); sh:send("px", ZOOM)
end

-- A placeholder for art we have yet to make: a dark square with a dotted magenta edge.
function Render:blankTile(px, py)
  love.graphics.setColor(0.16, 0.08, 0.2, 1)
  love.graphics.rectangle("fill", px + 2, py + 2, T - 4, T - 4)
  love.graphics.setColor(0.85, 0.3, 0.75, 1)
  for i = 2, T - 3, 2 do
    love.graphics.rectangle("fill", px + i, py + 2, 1, 1); love.graphics.rectangle("fill", px + i, py + T - 3, 1, 1)
    love.graphics.rectangle("fill", px + 2, py + i, 1, 1); love.graphics.rectangle("fill", px + T - 3, py + i, 1, 1)
  end
  love.graphics.rectangle("fill", px + 7, py + 5, 2, 4); love.graphics.rectangle("fill", px + 7, py + 10, 2, 1)
end

-- Draw a tile at canvas (px, py), at twice the art's size. The lit shader must be set.
function Render:drawTile(t, px, py, shift, memory, flip, flash, alpha, frame, dc, dr, outline)
  if HD and t.hd then t = t.hd end -- the 16 px art, where there is some
  setLit(self.lit, shift, memory, flash, self.flat, outline)
  if t.blank then self:blankTile(px, py); return end
  local img, quad = self:tileQuad(t, frame, dc, dr)
  if outline then
    local qx, qy, qw, qh = quad:getViewport()
    local iw, ih = img:getDimensions()
    self.lit:send("cell", { qx / iw, qy / ih, (qx + qw) / iw, (qy + qh) / ih })
    self.lit:send("texel", { 1 / iw, 1 / ih })
  end
  local tone = self.tone or 1
  love.graphics.setColor(tone, tone, tone, alpha or 1)
  local k = T / (t.size or 8)
  if flip then love.graphics.draw(img, quad, px + T, py, 0, -k, k)
  else love.graphics.draw(img, quad, px, py, 0, k, k) end
  if t.above then -- the cell above it, one tile up (a brazier's flame)
    img, quad = self:tileQuad(t, frame, dc, (dr or 0) - 1)
    love.graphics.draw(img, quad, px, py - T, 0, k, k)
  end
end

-- The wall style of the tile at (x, y), or nil. The map's own walls (def.walls: the outer rows of the
-- fortress's six walls, two tiles deep) are castle walls.
function Render:wallStyle(x, y)
  local W = self.game.world
  if not W:inBounds(x, y) then return "rock" end
  local tr = W:terrain(x, y)
  local t = self.game.D.tiles.terrain[tr.id]
  local style = t and t.wall
  if style == "room" and W.def.walls then
    for _, wy in ipairs(W.def.walls) do -- the fortress lists rows; other maps list wall records
      if type(wy) == "number" and (y == wy or y == wy + 1) then return "castle" end
    end
  end
  return style
end

-- Does the tile at (x, y) close off the ground? Walls, rock, doors and gates do; so does the map's edge.
function Render:joinsWall(x, y)
  local W = self.game.world
  if not W:inBounds(x, y) then return true end
  local tr = W:terrain(x, y)
  return self:wallStyle(x, y) ~= nil or tr.door ~= "none" or tr.id == "gate"
end

-- The ground under an object: the first open neighbour's ground, else stone floor.
function Render:groundAt(x, y)
  local W, TL = self.game.world, self.game.D.tiles.terrain
  for _, d in ipairs({ { 0, 1 }, { -1, 0 }, { 1, 0 }, { 0, -1 } }) do
    if W:inBounds(x + d[1], y + d[2]) then
      local id = W:terrain(x + d[1], y + d[2]).id
      if TL[id] and TL[id].ground then return TL[id].on or id end
    end
  end
  return "floor"
end

local function cellHash(x, y) return (x * 73856093 + y * 19349663) % 1009 end

-- How far a rock tile is from open ground, up to 3 (8 neighbours).
function Render:rockDepth(x, y)
  for d = 1, 2 do
    for dy = -d, d do
      for dx = -d, d do
        if math.max(math.abs(dx), math.abs(dy)) == d and not self:joinsWall(x + dx, y + dy) then return d end
      end
    end
  end
  return 3
end

-- A wall drawn by its neighbours: its face where open ground lies to the south, else its top, outlined
-- where it meets the ground.
function Render:drawWall(x, y, t, style, px, py, shift, memory)
  local open = function(dx, dy) return not self:joinsWall(x + dx, y + dy) end
  local h = cellHash(x, y)
  local F16 = HD and self.game.D.tiles.faces16 -- the 16 px walls (tools/drawtiles16.py)
  if style == "rock" then
    local d = self:rockDepth(x, y)
    self.tone = LOOK.face
    if F16 and d <= 2 then self:drawTile(d == 1 and F16.rock1 or F16.rock2, px, py, shift, memory, false, false, 1, 0, h % 2)
    elseif d == 1 then self:drawTile({ "cave", 34 + h % 2, h % 4 }, px, py, shift, memory)
    elseif d == 2 then self:drawTile({ "cave", 37 + h % 2, h % 4 }, px, py, shift, memory) end
    self.tone = nil
    return
  end
  if style == "castle" then
    local face = open(0, 1)
    local piece = face and FACE.castle or FACE.castle_top
    local dc = (open(-1, 0) and -1) or (open(1, 0) and 1) or 0
    if not face and not open(0, 2) and self:wallStyle(x, y + 1) ~= "castle" then piece = nil end
    if piece and F16 then piece = face and F16.castle or F16.castle_top end -- its ends sit beside it: dc picks them
    if piece then
      self.tone = LOOK.face
      self:drawTile(piece, px, py, shift, memory, false, false, 1, 0, dc, 0)
      self.tone = nil
      return
    end
  end
  if open(0, 1) then
    self.tone = LOOK.face
    local f = t.face or FACE.room
    if HD and f.hd then f = f.hd end
    self:drawTile(f, px, py, shift, memory, false, false, 1, 0, f.vary and h % f.vary or 0)
    self.tone = nil
  else
    setLit(self.lit, shift, memory, false)
    love.graphics.setColor(NIGHT[1], NIGHT[2], NIGHT[3], 1)
    love.graphics.rectangle("fill", px, py, T, T)
  end
  -- The border: a light line with a shadow toward the ground, on each side that meets it.
  local function line(c, x0, y0, w, hgt) love.graphics.setColor(c[1], c[2], c[3], 1); love.graphics.rectangle("fill", x0, y0, w, hgt) end
  local B = HD and ZOOM / 2 or ZOOM -- one art pixel of light (16 px art has pixels half as big)
  local Sh = math.max(1, math.floor(B / 2))  -- and half of shade
  if open(0, -1) then line(BORDER, px, py, T, B) end
  if open(-1, 0) then line(BORDER, px, py, B, T); line(BORDER_SHADE, px, py, Sh, T) end
  if open(1, 0) then line(BORDER, px + T - B, py, B, T); line(BORDER_SHADE, px + T - Sh, py, Sh, T) end
  if not open(0, 1) then
    if open(-1, 1) and not open(-1, 0) then line(BORDER, px, py + T - B, B, B) end
    if open(1, 1) and not open(1, 0) then line(BORDER, px + T - B, py + T - B, B, B) end
  end
  if not open(0, -1) then
    if open(-1, -1) and not open(-1, 0) then line(BORDER, px, py, B, B) end
    if open(1, -1) and not open(1, 0) then line(BORDER, px + T - B, py, B, B) end
  end
end

function Render:worldTerrain(x, y, tr, px, py, shift, memory)
  local TL = self.game.D.tiles.terrain
  local t = TL[tr.id]
  if not t then return self:sprite(tr.sprite, px, py, tr.ramp, shift, memory) end
  local style = self:wallStyle(x, y)
  if style then return self:drawWall(x, y, t, style, px, py, shift, memory) end
  local frame = math.floor(self.game.frame / 12)
  local function ground(g)
    local base = g
    if HD and g.hd then g = g.hd end
    self.tone, self.flat = LOOK.ground, LOOK.flat
    self:drawTile(g, px, py, shift, memory, false, false, 1, 0, g.vary and cellHash(x, y) % g.vary or 0)
    -- Grass spills a ragged edge onto ground beside it (16 px only), so it meets stone without a square edge.
    local F16 = HD and self.game.D.tiles.faces16
    if F16 and not base.on and base ~= TL.grass and base ~= TL.weeds and TL.grass and base.ground then
      local W = self.game.world
      for _, d in ipairs({ { 0, -1, "n" }, { 1, 0, "e" }, { 0, 1, "s" }, { -1, 0, "w" } }) do
        if W:inBounds(x + d[1], y + d[2]) then
          local nid = W:terrain(x + d[1], y + d[2]).id
          if nid == "grass" or nid == "weeds" then self:drawTile(F16["fringe_" .. d[3]], px, py, shift, memory) end
        end
      end
    end
    self.tone, self.flat = nil, nil
  end
  if t.doorway then -- the gap a door leaves open, framed by the wall on either side
    ground(TL[self:groundAt(x, y)])
    setLit(self.lit, shift, memory, false)
    local B = HD and ZOOM / 2 or ZOOM
    love.graphics.setColor(BORDER[1], BORDER[2], BORDER[3], 1)
    if self:joinsWall(x - 1, y) then love.graphics.rectangle("fill", px, py, B, T) end
    if self:joinsWall(x + 1, y) then love.graphics.rectangle("fill", px + T - B, py, B, T) end
    if self:joinsWall(x, y - 1) and not self:joinsWall(x - 1, y) then love.graphics.rectangle("fill", px, py, T, B) end
    if self:joinsWall(x, y + 1) and not self:joinsWall(x - 1, y) then love.graphics.rectangle("fill", px, py + T - B, T, B) end
    return
  end
  if t.on then ground(TL[t.on])
  elseif not t.ground then ground(TL[self:groundAt(x, y)]) end
  if t.ground then ground(t) -- scatter on the ground (rubble, weeds) is ground too: as quiet as it
  else self:drawTile(t, px, py, shift, memory, false, false, 1, frame) end
end

-- A creature, item or corpse in the world: its tile if it has one, else its tone-keyed sprite.
-- Mini Medieval figures face right, as the tone-keyed sprites do.
function Render:worldThing(tile, spriteName, px, py, ramp, shift, memory, flip, flash, alpha, frame, outline)
  if tile then
    love.graphics.setShader(self.lit)
    if LOOK.backing and not tile.blank then
      setLit(self.lit, shift, memory, false)
      love.graphics.setColor(NIGHT[1], NIGHT[2], NIGHT[3], 0.9 * (alpha or 1))
      love.graphics.rectangle("fill", px + 1, py + 1, T - 2, T - 2)
    end
    if outline == nil then outline = LOOK.outline end
    self:drawTile(tile, px, py, shift, memory, flip, flash, alpha, frame, nil, nil, outline)
  else
    love.graphics.setShader(self.shader)
    self:sprite(spriteName, px, py, ramp, shift, memory, flip, flash, alpha, T / TS)
    love.graphics.setShader(self.lit)
  end
end

-- The frame of a four-way figure (art/hero, tools/drawhero.py): row 0 facing down, 1 up, 2 right (left
-- mirrored); columns 0-1 idle, 2-5 walk, 6 lunge, 7 hurt. Returns the tile and whether to mirror it.
function Render:heroTile(t, a)
  local row, flip = 0, false
  if a.facing == 1 then row = 1 elseif a.facing == 2 then row = 2 elseif a.facing == 4 then row, flip = 2, true end
  local col
  -- Hurt: for a moment after a new hit. Timed by animation frames, since the crypt's clock stops when you do.
  if a.since_hurt < (a.lastHurt or math.huge) then a.hurtUntil = self.game.frame + 12 end
  a.lastHurt = a.since_hurt
  local walk0, lunge, hurt = 2, 6, 7 -- the 8 px sheet's columns
  if t.size == 16 then walk0, lunge, hurt = 1, 5, 6 end -- the 16 px trial: one idle frame
  if (a.hurtUntil or 0) > self.game.frame then col = hurt
  elseif math.abs(a.ox) + math.abs(a.oy) > 0.1 then col = lunge
  elseif a.move_fraction < 1 or (a.walkPose or 0) > self.game.frame then
    col = walk0 + math.floor(self.game.frame / 5) % 4
    if a.move_fraction < 1 then a.walkPose = self.game.frame + 6 end -- carry the stride across steps
  else col = t.size == 16 and 0 or math.floor((self.game.frame + a.uid * 7) / 30) % 2 end
  self.heroTiles = self.heroTiles or {}
  local key = t[1] .. row .. ":" .. col
  if not self.heroTiles[key] then self.heroTiles[key] = { t[1], t[2] + col, t[3] + row, size = t.size } end
  return self.heroTiles[key], flip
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
  love.graphics.clear(NIGHT[1], NIGHT[2], NIGHT[3], 1)
  self.sx, self.sy = 0, 0
  if self.shake > 0.2 then
    self.sx = math.floor((love.math.random() * 2 - 1) * self.shake + 0.5)
    self.sy = math.floor((love.math.random() * 2 - 1) * self.shake + 0.5)
  end

  love.graphics.setScissor(0, 0, PANEL_X, CH)
  love.graphics.setShader(self.shader)
  self:sendFixed()
  love.graphics.setShader(self.lit)
  local TL = g.D.tiles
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
          self:worldTerrain(x, y, tr, px, py, shift, not vis)
        end
      end
    end
  end
  for _, c in ipairs(W.corpses) do
    if W:isSeen(c.x, c.y) then
      local px, py = self:toScreen(c.x, c.y)
      local vis = W:isVisible(c.x, c.y)
      self:worldThing(TL.sprites[c.sprite], c.sprite, px, py, c.ramp, vis and lightShift(W:lightAt(c.x, c.y)) or 0, not vis)
    end
  end
  for i, list in pairs(W.items) do
    local x, y = (i - 1) % W.w, math.floor((i - 1) / W.w)
    if W:isSeen(x, y) and list[1] then
      local it = g.D.items[list[1].id]
      local px, py = self:toScreen(x, y)
      local vis = W:isVisible(x, y)
      self:worldThing(TL.sprites[it.sprite], it.sprite, px, py, it.ramp, vis and lightShift(W:lightAt(x, y)) or 0, not vis)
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
    local tile = (a.def.tile and TL.people[a.def.tile]) or TL.sprites[a.def.sprite]
    local frame = math.floor((g.frame + a.uid * 7) / 10)
    local flip = a.face_left
    local outline
    if tile and HD and tile.hd and tile.hd.hero then tile = tile.hd end -- the 16 px figure, where there is one
    if tile and tile.hero then
      tile, flip = self:heroTile(tile, a); frame = 0
      if tile.size == 16 then outline = false end -- drawn with its own outline
    end
    self:worldThing(tile, self:actorSprite(a), px, py + hop, ramp, lightShift(W:lightAt(a.x, a.y)), false, flip,
      a.flash > 0 and not self.calm, alpha, frame, outline)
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
  -- Where a click is walking you: corner marks on the tile.
  if ui and ui.walk then
    local t = ui.walk.path[#ui.walk.path]
    local px, py = self:toScreen(t[1], t[2])
    local k, b = math.floor(T / 4), math.max(1, math.floor(ZOOM / 2))
    rgb(self.P.uiRGB.c1)
    for _, c in ipairs({ { 0, 0, 1, 1 }, { T, 0, -1, 1 }, { 0, T, 1, -1 }, { T, T, -1, -1 } }) do
      local x, y = px + c[1] - (c[3] < 0 and b or 0), py + c[2] - (c[4] < 0 and b or 0)
      love.graphics.rectangle("fill", c[3] > 0 and x or x - k + b, y, k, b)
      love.graphics.rectangle("fill", x, c[4] > 0 and y or y - k + b, b, k)
    end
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
  self:frame("panel", PANEL_X, 0, PANEL_W, CH)
  if self.game.mode.panel then return end -- the mode fills the panel itself (drawText: modePanel)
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

-- A heading in the side panel: gold, with a thin rule running to the right edge and an optional quiet
-- note at the right. Returns the y below it.
function Render:sideHeading(text, y, right)
  local s, x, w = self.scale, PANEL_X + 8, PANEL_W - 16
  love.graphics.setFont(self.headFont); rgb(self.P.uiRGB.c1)
  love.graphics.print(text, self:wx(x), self:wy(y))
  local tw = self.headFont:getWidth(text) / s
  local rw = 0
  if right then
    love.graphics.setFont(self.smallFont); rgb(self.P.uiRGB.quiet)
    rw = self.smallFont:getWidth(right) / s
    love.graphics.print(right, self:wx(x + w - rw), self:wy(y + 2))
  end
  love.graphics.setColor(0.6, 0.45, 0.25, 1)
  local a, b = x + tw + 5, x + w - (rw > 0 and rw + 5 or 0)
  if b > a then love.graphics.rectangle("fill", self:wx(a), self:wy(y + 4), (b - a) * s, s) end
  return y + 13
end

-- The fortress side panel, after the parts Fortress.sidebar gives: the day and siege, a track of days
-- with the host's window in red, where you are, the stores as tiles, a slot for each room, who is away.
-- Returns the canvas y where it ends.
function Render:drawSidebar(sb)
  local P, s = self.P, self.scale
  local x, w = PANEL_X + 8, PANEL_W - 16
  local IC = self.game.D.tiles.icons
  local cream = { 0.93, 0.88, 0.76 }
  local y = 7
  -- Day and siege.
  love.graphics.setFont(self.headFont); rgb(P.uiRGB.c1)
  love.graphics.print(("Day %d"):format(sb.day), self:wx(x), self:wy(y))
  love.graphics.setFont(self.smallFont); rgb(cream)
  love.graphics.printf(("Siege %d of %d"):format(sb.siege, sb.sieges), self:wx(x), self:wy(y + 2), w * s, "right")
  y = y + 14
  -- The track: one cell a day from when the wait began, to the last day the host may come.
  local first, last = sb.from, sb.window[2]
  local n = last - first + 1
  local cell = math.min(12, math.floor((w + 2) / n))
  local tx = x + math.floor((w - (cell * n - 2)) / 2)
  for d = first, last do
    local cx = tx + (d - first) * cell
    local inWindow = d >= sb.window[1] and d <= sb.window[2]
    local arrival = sb.arrival == d
    if arrival then love.graphics.setColor(0.85, 0.2, 0.15, 1)
    elseif inWindow then love.graphics.setColor(sb.arrival and 0.35 or 0.62, 0.16, 0.14, 1)
    elseif d < sb.day then love.graphics.setColor(0.22, 0.17, 0.17, 1)
    else love.graphics.setColor(0.36, 0.3, 0.27, 1) end
    love.graphics.rectangle("fill", self:wx(cx), self:wy(y), (cell - 2) * s, 8 * s)
    if d == sb.day then
      rgb(P.uiRGB.c1)
      love.graphics.rectangle("line", self:wx(cx - 1) + s / 2, self:wy(y - 1) + s / 2, cell * s - s, 10 * s - s)
    end
    -- Numbers under today, the first and last day, and the ends of the host's window.
    if d == first or d == last or d == sb.day or d == sb.window[1] or d == sb.arrival then
      love.graphics.setFont(self.smallFont)
      rgb(d == sb.day and P.uiRGB.c1 or P.uiRGB.quiet)
      love.graphics.printf(tostring(d), self:wx(cx - 8), self:wy(y + 10), (cell + 14) * s, "center")
    end
  end
  y = y + 20
  -- The banner under it.
  local banner = sb.arrival and ("The host arrives on day %d"):format(sb.arrival)
    or ("The host comes on days %d-%d"):format(sb.window[1], sb.window[2])
  self:frame("row", x, y, w, 13, true)
  love.graphics.setColor(sb.arrival and 0.55 or 0.36, 0.12, 0.1, 1)
  love.graphics.rectangle("fill", self:wx(x + 2), self:wy(y + 2), (w - 4) * s, 9 * s)
  love.graphics.setFont(self.smallFont); rgb(cream)
  love.graphics.printf(banner, self:wx(x), self:wy(y + 3), w * s, "center")
  y = y + 18
  -- Where you are.
  y = self:sideHeading("Here", y)
  love.graphics.setFont(self.smallFont); rgb(cream)
  love.graphics.print(sb.where, self:wx(x), self:wy(y))
  y = y + 9
  if sb.room then rgb(P.uiRGB.quiet); love.graphics.printf(sb.room, self:wx(x), self:wy(y), w * s); y = y + 9 end
  y = y + 3
  -- Stores, two tiles to a row.
  y = self:sideHeading("Stores", y)
  local tw = math.floor((w - 4) / 2)
  for i, st in ipairs(sb.stores) do
    local cx = x + ((i - 1) % 2) * (tw + 4)
    local cy = y + math.floor((i - 1) / 2) * 20
    self:frame("row", cx, cy, tw, 18, true)
    if IC[st.id] then self:screenTile(IC[st.id], cx + 2, cy + 1, 16) end
    love.graphics.setFont(self.smallFont); rgb(cream)
    love.graphics.print(st.name, self:wx(cx + 20), self:wy(cy + 6))
    love.graphics.setFont(self.font)
    if st.n > 0 then rgb(P.uiRGB.c2) else rgb(P.uiRGB.quiet) end
    love.graphics.printf(tostring(st.n), self:wx(cx), self:wy(cy + 5), (tw - 5) * s, "right")
  end
  y = y + math.ceil(#sb.stores / 2) * 20 + 3
  -- The fortress: a slot for each room, its piece drawn when restored, faint while a ruin.
  y = self:sideHeading("Fortress", y, ("%d / %d rooms"):format(sb.working, #sb.rooms))
  local TL = self.game.D.tiles.terrain
  local n = #sb.rooms
  local sw = math.min(22, math.floor((w + 2) / n))
  local sx = x + math.floor((w - (sw * n - 2)) / 2)
  for i, rm in ipairs(sb.rooms) do
    local cx = sx + (i - 1) * sw
    self:frame(rm.state == "built" and "chosen" or "row", cx, y, sw - 2, sw - 2, true)
    local t = TL[rm.tile]
    if t and not t.blank then
      self:screenTile(t, cx + 2, y + 2, sw - 6, math.floor(self.game.frame / 10), false, rm.state == "built", nil, true)
      if rm.state ~= "built" then -- a ruin: its piece washed out to a shadow
        love.graphics.setColor(0.19, 0.14, 0.15, 0.8)
        love.graphics.rectangle("fill", self:wx(cx + 2), self:wy(y + 2), (sw - 6) * s, (sw - 6) * s)
      end
    end
    if rm.state == "lost" then
      love.graphics.setColor(0.7, 0.15, 0.12, 1)
      love.graphics.setLineWidth(s)
      love.graphics.line(self:wx(cx + 4), self:wy(y + 4), self:wx(cx + sw - 6), self:wy(y + sw - 6))
      love.graphics.setLineWidth(1)
    end
  end
  y = y + sw + 2
  love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
  local _, wrapped = self.smallFont:getWrap(sb.away, w * s)
  love.graphics.printf(sb.away, self:wx(x), self:wy(y), w * s)
  y = y + #wrapped * 9 + 3
  love.graphics.setColor(0.6, 0.45, 0.25, 1)
  love.graphics.rectangle("fill", self:wx(x), self:wy(y), w * s, s)
  return y + 3
end

-- A mode's own panel (mode.panel returns lines): a line starting with "#" is a heading, in the larger
-- font with a rule under it; "" is a gap. Returns the canvas y where it ends.
function Render:modePanel(lines)
  local P, s = self.P, self.scale
  local x, w = PANEL_X + 8, PANEL_W - 16
  local y = 8
  for _, line in ipairs(lines) do
    if line == "" then
      y = y + 5
    elseif line:sub(1, 1) == "#" then
      local head, right = line:sub(2):match("^([^|]*)|?(.*)$")
      love.graphics.setFont(self.headFont)
      rgb(P.uiRGB.c1)
      love.graphics.print(head, self:wx(x), self:wy(y))
      if right ~= "" then
        love.graphics.setFont(self.smallFont)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(self:coloured(right), self:wx(x), self:wy(y + 1), w * s, "right")
      end
      rgb(P.ramp.slate[2])
      love.graphics.rectangle("fill", self:wx(x), self:wy(y + 10), w * s, math.max(1, s * 0.5))
      y = y + 14
    else
      love.graphics.setFont(self.smallFont)
      love.graphics.setColor(1, 1, 1, 1)
      local _, wrapped = self.smallFont:getWrap(line:gsub("{%w+}", ""), w * s)
      love.graphics.printf(self:coloured(line), self:wx(x), self:wy(y), w * s)
      y = y + #wrapped * self.smallFont:getHeight() * self.smallFont:getLineHeight() / s
    end
  end
  return y
end

function Render:drawText(ui)
  local g, p, P = self.game, self.game.player, self.P
  local s = self.scale
  local side = g.mode.sidebar and g.mode.sidebar(g)
  if side then
    self.logTop = self:drawSidebar(side) + 2
    return self:drawLogAndFloaters(ui)
  end
  local panel = g.mode.panel and g.mode.panel(g)
  if panel then
    self.logTop = self:modePanel(panel) + 6
    rgb(P.ramp.slate[2])
    love.graphics.rectangle("fill", self:wx(PANEL_X + 8), self:wy(self.logTop), (PANEL_W - 16) * s, math.max(1, s * 0.5))
    self.logTop = self.logTop + 4
    return self:drawLogAndFloaters(ui)
  end
  self.logTop = 180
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
  love.graphics.setFont(self.smallFont)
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
  return self:drawLogAndFloaters(ui)
end

function Render:drawLogAndFloaters(ui)
  local g, P = self.game, self.P
  local s = self.scale
  -- Log: newest at the bottom.
  love.graphics.setFont(self.smallFont)
  local lh = self.smallFont:getHeight() * self.smallFont:getLineHeight()
  local y = self:wy(CH - 6)
  local width = (PANEL_W - 14) * s
  for k = #g.log, math.max(1, #g.log - 14), -1 do
    local text = self:coloured(g.log[k])
    local _, wrapped = self.smallFont:getWrap(g.log[k]:gsub("{%w+}", ""), width)
    y = y - #wrapped * lh
    if y < self:wy(self.logTop or 180) then break end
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

-- Frames from Mini Medieval's interface pack (art/minimed/ui/Frames.png): a box in the sheet (x, y, w, h in
-- pixels) with corners k pixels square, drawn stretched to any size over a fill. The corners keep their
-- pixels; the edges and the middle stretch. One pixel of the art is one canvas pixel.
local FRAMES = {
  window = { 45, 5, 30, 32, k = 6, fill = { 64, 46, 43 } },   -- popups and windows: wood with brass corners
  panel = { 5, 5, 30, 32, k = 5, fill = { 40, 30, 36 } },     -- the side panel
  row = { 6, 294, 12, 12, k = 4, fill = { 48, 35, 34 } },     -- an option, a button
  chosen = { 54, 294, 12, 12, k = 4, fill = { 92, 64, 50 } }, -- the chosen option
}

function Render:guiQuad(sx, sy, sw, sh)
  if not self.gui then self.gui = love.graphics.newImage("art/minimed/ui/Frames.png") end
  local key = sx .. ":" .. sy .. ":" .. sw .. ":" .. sh
  self.guiQuads = self.guiQuads or {}
  local q = self.guiQuads[key]
  if not q then q = love.graphics.newQuad(sx, sy, sw, sh, self.gui:getDimensions()); self.guiQuads[key] = q end
  return q
end

-- A frame at canvas (x, y), w x h canvas pixels. screen: draw in window space (over the canvas, with text);
-- otherwise into the canvas.
function Render:frame(style, x, y, w, h, screen, alpha)
  local f = FRAMES[style]
  local u = screen and self.scale or 1
  local X, Y = screen and self:wx(x) or x, screen and self:wy(y) or y
  local Wd, Ht = w * u, h * u
  local sx, sy, sw, sh, k = f[1], f[2], f[3], f[4], f.k
  local ku = k * u
  love.graphics.setColor(f.fill[1] / 255, f.fill[2] / 255, f.fill[3] / 255, alpha or 1)
  love.graphics.rectangle("fill", X + u, Y + u, Wd - 2 * u, Ht - 2 * u)
  self:guiQuad(0, 0, 1, 1)
  local img = self.gui
  love.graphics.setColor(1, 1, 1, alpha or 1)
  local function part(qx, qy, qw, qh, dx, dy, dw, dh)
    love.graphics.draw(img, self:guiQuad(qx, qy, qw, qh), dx, dy, 0, dw / qw, dh / qh)
  end
  local mx, my = sx + math.floor(sw / 2), sy + math.floor(sh / 2)
  part(mx, sy, 1, k, X + ku, Y, Wd - 2 * ku, ku)                              -- top
  part(mx, sy + sh - k, 1, k, X + ku, Y + Ht - ku, Wd - 2 * ku, ku)           -- bottom
  part(sx, my, k, 1, X, Y + ku, ku, Ht - 2 * ku)                              -- left
  part(sx + sw - k, my, k, 1, X + Wd - ku, Y + ku, ku, Ht - 2 * ku)           -- right
  part(sx, sy, k, k, X, Y, ku, ku)                                            -- corners
  part(sx + sw - k, sy, k, k, X + Wd - ku, Y, ku, ku)
  part(sx, sy + sh - k, k, k, X, Y + Ht - ku, ku, ku)
  part(sx + sw - k, sy + sh - k, k, k, X + Wd - ku, Y + Ht - ku, ku, ku)
end

-- A window over the picture (popups, help, the chronicle), in canvas coordinates.
function Render:box(x, y, w, h) self:frame("window", x, y, w, h, true) end

-- Lines of coloured text from canvas (x, y), wrapped to w; an empty line is a half-line gap.
function Render:lines(list, x, y, w)
  love.graphics.setFont(self.font)
  local lh = self.font:getHeight() * self.font:getLineHeight()
  local sy = self:wy(y)
  for _, l in ipairs(list) do
    if l == "" then
      sy = sy + lh * 0.6
    else
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.printf(self:coloured(l), self:wx(x), sy, w * self.scale)
      local _, wrapped = self.font:getWrap((l:gsub("{%w+}", "")), w * self.scale)
      sy = sy + #wrapped * lh
    end
  end
end

---------------------------------------------------------------------------
-- Interface pieces shared by the start menu and popups
---------------------------------------------------------------------------
-- A tile drawn in window space at canvas (cx, cy), `size` canvas pixels square. outline: a figure's edge.
function Render:screenTile(t, cx, cy, size, frame, flip, outline, alpha, noAbove)
  if HD and t.hd then t = t.hd; if t.size == 16 then outline = false end end
  if t.blank then return end
  local img, quad = self:tileQuad(t, frame)
  setLit(self.lit, 0, false, false, nil, outline)
  if outline then
    local qx, qy, qw, qh = quad:getViewport()
    local iw, ih = img:getDimensions()
    self.lit:send("cell", { qx / iw, qy / ih, (qx + qw) / iw, (qy + qh) / ih })
    self.lit:send("texel", { 1 / iw, 1 / ih })
  end
  love.graphics.setShader(self.lit)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  local k = size / (t.size or 8) * self.scale
  if flip then love.graphics.draw(img, quad, self:wx(cx + size), self:wy(cy), 0, -k, k)
  else love.graphics.draw(img, quad, self:wx(cx), self:wy(cy), 0, k, k) end
  if t.above and not noAbove then
    local img2, quad2 = self:tileQuad(t, frame, 0, -1)
    love.graphics.draw(img2, quad2, self:wx(cx), self:wy(cy - size), 0, k, k)
  end
  love.graphics.setShader()
end

-- A key drawn as a keycap at canvas (x, y), 12 canvas pixels high. Returns its width.
function Render:keycap(label, x, y)
  love.graphics.setFont(self.smallFont)
  local w = math.max(12, math.ceil(self.smallFont:getWidth(label) / self.scale) + 8)
  self:frame("row", x, y, w, 12, true)
  rgb(self.P.uiRGB.c1)
  love.graphics.printf(label, self:wx(x), self:wy(y + 3), w * self.scale, "center")
  return w
end

-- A row of key hints, [key] what, centred on canvas x cx at y.
function Render:keyHints(hints, cx, y)
  love.graphics.setFont(self.smallFont)
  local total = 0
  for _, h in ipairs(hints) do
    total = total + math.max(12, math.ceil(self.smallFont:getWidth(h[1]) / self.scale) + 8) + 4
      + math.ceil(self.smallFont:getWidth(h[2]) / self.scale) + 14
  end
  local x = math.floor(cx - total / 2)
  for _, h in ipairs(hints) do
    x = x + self:keycap(h[1], x, y) + 4
    love.graphics.setFont(self.smallFont)
    rgb(self.P.uiRGB.text or { 1, 1, 1 })
    love.graphics.print(h[2], self:wx(x), self:wy(y + 3))
    x = x + math.ceil(self.smallFont:getWidth(h[2]) / self.scale) + 14
  end
end

-- A heading centred on canvas x cx, between two thin rules that end in small diamonds.
function Render:ruleHeading(text, cx, y, w, font)
  font = font or self.headFont
  love.graphics.setFont(font)
  local tw = font:getWidth(text) / self.scale
  local th = font:getHeight() / self.scale
  local s = self.scale
  rgb(self.P.uiRGB.c1)
  love.graphics.print(text, self:wx(cx - tw / 2), self:wy(y))
  local ry = y + th / 2
  for _, side in ipairs({ { cx - w / 2, cx - tw / 2 - 8 }, { cx + tw / 2 + 8, cx + w / 2 } }) do
    love.graphics.setColor(0.6, 0.45, 0.25, 1)
    love.graphics.rectangle("fill", self:wx(side[1]), self:wy(ry), (side[2] - side[1]) * s, s)
    rgb(self.P.uiRGB.c1)
    for _, dx in ipairs({ side[1], side[2] }) do
      love.graphics.polygon("fill", self:wx(dx), self:wy(ry - 2), self:wx(dx + 2), self:wy(ry + 0.5),
        self:wx(dx), self:wy(ry + 3), self:wx(dx - 2), self:wy(ry + 0.5))
    end
  end
end

---------------------------------------------------------------------------
-- The start menu
---------------------------------------------------------------------------
-- A little scene of the fortress for the start menu: night sky, a wall with braziers, the captains in front.
function Render:titleScene(x, y, w, h)
  local TL, s = self.game.D.tiles, self.scale
  love.graphics.setScissor(self:wx(x), self:wy(y), w * s, h * s)
  love.graphics.setColor(NIGHT[1], NIGHT[2], NIGHT[3], 1)
  love.graphics.rectangle("fill", self:wx(x), self:wy(y), w * s, h * s)
  for i = 0, 40 do -- stars
    local sx, sy = (i * 53) % w, (i * 29) % 34
    local tw = ((self.game.frame + i * 17) % 90) < 45 and 0.8 or 0.4
    love.graphics.setColor(0.9, 0.85, 0.7, tw)
    love.graphics.rectangle("fill", self:wx(x + sx), self:wy(y + 2 + sy), s, s)
  end
  local S = 16
  local cols = math.ceil(w / S)
  local frame = math.floor(self.game.frame / 10)
  for c = 0, cols do
    local px = x + c * S
    self:screenTile({ "walls", 2 + (c % 3 == 1 and 1 or 0) - (c % 3 == 2 and 1 or 0), 4 }, px, y + h - 56, S)
    self:screenTile({ "walls", 2, 5 }, px, y + h - 40, S)
    self:screenTile({ "over", c % 4, c % 3 == 0 and 1 or 0 }, px, y + h - 24, S)
    self:screenTile({ "over", (c + 2) % 4, 0 }, px, y + h - 8, S)
  end
  for c = 2, cols, 5 do self:screenTile(TL.terrain.brazier, x + c * S, y + h - 72, S, frame) end -- on the wall walk
  local people = { "aldo", "mirel", "player", "tam", "hesk" }
  for i, id in ipairs(people) do
    local t = TL.people[id] or TL.sprites[id]
    self:screenTile(t, x + w / 2 - #people * 12 + (i - 1) * 24, y + h - 26, S, frame + i * 2, i > 3, true)
  end
  love.graphics.setScissor()
end

function Render:drawTitle(ui)
  local s, P = self.scale, self.P
  local menu = ui.titleMenu or {}
  local sel = ui.titleSel or 1
  love.graphics.setColor(NIGHT[1], NIGHT[2], NIGHT[3], 1)
  love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  -- The name, and a line under it.
  love.graphics.setFont(self.bigFont)
  rgb(P.uiRGB.c1)
  love.graphics.printf("SCYLD", self:wx(0), self:wy(12), CW * s, "center")
  self:ruleHeading("A fortress in the pass", CW / 2, 52, 300, self.smallFont)

  -- The menu.
  local mx, my, mw, mh = 34, 72, 270, 0
  for _, e in ipairs(menu) do mh = mh + 27 + (e.group and 13 or 0) + (e.act == "quit" and 4 or 0) end
  mh = mh + 17
  self:frame("window", mx, my, mw, mh, true)
  self.titleRects = {}
  local y = my + 10
  for i, e in ipairs(menu) do
    if e.group then
      love.graphics.setFont(self.smallFont)
      rgb(P.uiRGB.quiet)
      love.graphics.print(e.group, self:wx(mx + 14), self:wy(y + 2))
      y = y + 13
    end
    if e.act == "quit" then y = y + 4 end
    local r = { x = mx + 12, y = y, w = mw - 24, h = 24 }
    self.titleRects[i] = r
    local chosen = i == sel
    self:frame(chosen and "chosen" or "row", r.x, r.y, r.w, r.h, true)
    -- The key, in its own box.
    self:frame("row", r.x + 5, r.y + 6, 12, 12, true)
    love.graphics.setFont(self.smallFont)
    rgb(P.uiRGB.c1)
    love.graphics.printf(e.key:upper(), self:wx(r.x + 5), self:wy(r.y + 9), 12 * s, "center")
    love.graphics.setFont(self.headFont)
    if chosen then rgb(P.uiRGB.c1) else love.graphics.setColor(0.93, 0.88, 0.76, 1) end
    love.graphics.print(e.name, self:wx(r.x + 24), self:wy(r.y + 3))
    love.graphics.setFont(self.smallFont)
    rgb(P.uiRGB.quiet)
    love.graphics.print(e.sub, self:wx(r.x + 24), self:wy(r.y + 14))
    if chosen then -- the pack's pointing hand, nudging toward the choice
      local bob = math.floor(self.game.frame / 12) % 2
      self:screenTile({ "icons", 0, 0 }, r.x - 16 + bob, r.y + 4, 16)
    end
    y = y + r.h + 3
  end

  -- What the chosen entry is.
  local px, py, pw, ph = 318, 72, 288, mh
  self:frame("window", px, py, pw, ph, true)
  self:titleScene(px + 8, py + 8, pw - 16, 96)
  local e = menu[sel]
  if e then
    self:ruleHeading(e.heading, px + pw / 2, py + 112, pw - 24)
    local lines = {}
    for k, t in ipairs(e.text) do
      if k > 1 then lines[#lines + 1] = "" end
      lines[#lines + 1] = t
    end
    self:lines(lines, px + 14, py + 132, pw - 28)
  end

  -- How to choose, and the credits.
  self:keyHints({ { "Up/Down", "Choose" }, { "Enter", "Start" }, { "1-6", "Shortcut" }, { "Esc", "Quit" } }, CW / 2, 330)
  love.graphics.setFont(self.smallFont)
  rgb(P.uiRGB.quiet)
  love.graphics.printf("Art: Mini Medieval by VEXED.  Fonts: DawnLike by DragonDePlatino (CC-BY 4.0)",
    self:wx(0), self:wy(CH - 12), CW * s, "center")
end

function Render:drawOverlay(ui)
  local g, p = self.game, self.game.player
  local o = ui.overlay
  if o == "title" then
    self:drawTitle(ui)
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
  elseif o == "help" and g.mode.help then -- a mode may give its own help (lines)
    self:box(40, 30, 376, 150)
    self:lines(g.mode.help, 52, 40, 352)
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
  local BAND_DX = HD and 44 or 12 -- bands at one place stand this far apart (16 px figures need the room)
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
          if HD then t[e] = { x = w.x1 + 24 + nT * 10, y = math.floor((w.top + gy) / 2) + 24 }
          else t[e] = { x = w.x1 + 16 + nT * BAND_DX, y = w.top - nT * 4 } end
          nT = nT + 1
        elseif e.stage == "foot" then t[e] = { x = w.x1 + 24 + nF * BAND_DX, y = gy - nF * 6 }; nF = nF + 1
        else
          local f = b.walls[wi].field
          local x = (f and #b:unitsIn(wi) > 0) and (w.x1 + FIELD_X + f.size * SLOT_W + 26) or (w.x1 + 170)
          t[e] = { x = x + nG * BAND_DX, y = gy - nG * 6 }; nG = nG + 1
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
-- The 16 px crowd: a company shows one figure per 34 men (up to 3) in one rank; a band at most 6 figures (one per
-- two fighters) in two clean ranks of 3, the rear rank a step back and up; a champion stands alone in front of
-- his band. Returns the canvas y of the crowd's top, for labels.
function Render:crowd16(b, u, x, y, alpha)
  local shown, hitT, ally = self:shown(u), self.boardFlash[u], u.side == "ally"
  if self.boardFade[u] then alpha = alpha * self.boardFade[u] / 24 end
  local n = 0
  if shown > 0 then
    n = ally and U.clamp(math.ceil(shown / 34), 1, 3) or U.clamp(math.ceil(math.ceil(shown / u.def.health) / 2), 1, 6)
  end
  local perRow, spacing = math.min(math.max(n, 1), 3), 16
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
  if HD and self:troopKind(u) then return self:crowd16(b, u, x, y, alpha) end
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
function Render:toCanvas(x, y) return (x - self.ox) / self.scale, (y - self.oy) / self.scale end

-- The world tile under canvas point (cx, cy), or nil over the panel.
function Render:toTile(cx, cy)
  if cx < 0 or cx >= PANEL_X or cy < 0 or cy >= CH then return nil end
  local x0 = self.camx - (VIEW_W - 1) / 2
  local y0 = self.camy - (VIEW_H - 1) / 2
  return math.floor((cx - self.sx + 0.5) / T + x0), math.floor((cy - self.sy - VIEW_Y + 0.5) / T + y0)
end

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
    self:pieces(lost and "broken" or "coping", x0, top, x1, top + BP, x0, top)
    self:pieces("stone", x0, top + BP, x1, bottom, x0, top)
    rgb(P.rgb.black)
    love.graphics.rectangle("fill", x0, top, 2, bottom - top)
    love.graphics.rectangle("fill", x1 - 2, top, 2, bottom - top)
    if lost then self:piece("banner", x0 + (x1 - x0) / 2 - 8, top - BP + 6)
    else
      self:piece("merlon", x1 - BP, top - 26)
      self:piece("lip", x0, top - 28)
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
    if not (HD and self:portrait16(u, c.x + 2, c.y + 3, alive)) then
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
      local x, y = self:V(p.x - 30, p.y - (HD and 58 or 44)) -- above the band, clear of the figures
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

function Render:drawFade(alpha)
  love.graphics.setColor(0, 0, 0, U.clamp(alpha, 0, 1))
  love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  love.graphics.setColor(1, 1, 1, 1)
end

Render.VIEW_W, Render.VIEW_H, Render.T = VIEW_W, VIEW_H, T
function Render.setZoom(z) setZoom(z); Render.VIEW_W, Render.VIEW_H, Render.T = VIEW_W, VIEW_H, T end
-- The 16 px art at 4x (whole pixels, 2 canvas px each), or the 8 px look at 3x.
function Render.setHD(on) HD = on; Render.HD = on; Render.setZoom(on and 4 or 3) end
Render.HD = HD
return Render

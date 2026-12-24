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
local WORLD_W = CW             -- the tile view: the whole canvas; the HUD floats over it (src/render/panel.lua).
                              -- The war board keeps its side panel (PANEL_X, src/render/board.lua).
-- A world tile on the canvas: Mini Medieval's 8 px tiles (data/tiles.lua) at ZOOM times their size. The
-- view is as many tiles as fit left of the panel (Render.setZoom).
local ZOOM = 4
local HD = true -- the 16 px art (data/tiles.lua hd, the 16 px hero): the game's only look now (the 8 px one is gone)
local HD32 = true -- the 32 px art (data/tiles.lua hd32), wherever a tile has it: same ZOOM=4 viewport, k=1 instead of k=2
local T, VIEW_W, VIEW_H, VIEW_Y
local function setZoom(z)
  ZOOM = z
  T = 8 * z
  VIEW_W, VIEW_H = WORLD_W / T, CH / T
  VIEW_Y = 0
  Render.T, Render.VIEW_W, Render.VIEW_H = T, VIEW_W, VIEW_H -- for src/render/atmos.lua
end
setZoom(ZOOM)

-- For the 32px tile prototype: switch zoom and HD32 mode from outside the render module.
-- NOTE: a second definition of Render.setZoom near the bottom of this file must keep hd32 too.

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
local FACE = { room = { "interior", 28, 11, hd = { "keep16", 4, 0, size = 16, vary = 2 }, hd32 = { "keep32", 4, 0, size = 32, vary = 2 } },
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

-- A canvas with 8 bits a channel. In a browser (WebGL 1) LÖVE's default canvas has only 4 bits, which
-- bands the light into coloured patches; there the next best is half floats, then sRGB.
local canvasFormat
function Render.newCanvas(w, h)
  if not canvasFormat then
    local ok = love.graphics.getCanvasFormats()
    canvasFormat = (ok.rgba8 and "rgba8") or (ok.rgba16f and "rgba16f") or (ok.srgba8 and "srgba8") or "normal"
  end
  return love.graphics.newCanvas(w, h, { format = canvasFormat })
end

function Render.new(game)
  local self = setmetatable({}, Render)
  love.graphics.setDefaultFilter("nearest", "nearest")
  self.canvas = Render.newCanvas(CW, CH)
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
  self.floaters, self.particles, self.projectiles, self.rings, self.slashes = {}, {}, {}, {}, {}
  self.shake, self.shakeTicks, self.split = 0, 0, 0
  self.camx, self.camy = self:camGoal()
  self.world = game.world
end

-- Where the camera looks: at the player, or, on a map that fits the view (a screen beyond the gates), at the
-- map's middle, so it never moves.
function Render:camGoal()
  local g = self.game
  local W = g.world
  if W.def.fixed then return (W.w - 1) / 2, (W.h - 1) / 2 end
  local x, y = g.player.dx or g.player.x, g.player.dy or g.player.y
  if W.def.baked then -- a room drawn as one picture: the view stays on the picture, no night past its walls
    local function keep(v, n, view)
      if n <= view then return (n - 1) / 2 end
      return math.max((view - 1) / 2, math.min(n - 1 - (view - 1) / 2, v))
    end
    x, y = keep(x, W.w, VIEW_W), keep(y, W.h, VIEW_H)
  end
  return x, y
end

-- Plain text in a heading font at window (X, Y), digits in its Atkinson partner (digitFor), sitting on the same
-- baseline. W and align ("left", "center", "right") place it in a width, as printf would, on one line.
function Render:capsPrint(font, text, X, Y, W, align)
  local df = self.digitFor and self.digitFor[font]
  if not df or not text:find("%d") then
    love.graphics.setFont(font)
    if W then love.graphics.printf(text, X, Y, W, align or "left") else love.graphics.print(text, X, Y) end
    return
  end
  local parts, total = {}, 0
  for run, digits in text:gmatch("([^%d]*)([%d]*)") do
    if run ~= "" then parts[#parts + 1] = { run, font }; total = total + font:getWidth(run) end
    if digits ~= "" then parts[#parts + 1] = { digits, df }; total = total + df:getWidth(digits) end
  end
  local x = X
  if W and align == "center" then x = X + (W - total) / 2 elseif W and align == "right" then x = X + W - total end
  for _, p in ipairs(parts) do
    love.graphics.setFont(p[2])
    love.graphics.print(p[1], math.floor(x + 0.5), math.floor(Y + font:getBaseline() - p[2]:getBaseline() + 0.5))
    x = x + p[2]:getWidth(p[1])
  end
  love.graphics.setFont(font)
end

function Render:resize(w, h)
  self.portrait = h > w
  if self.portrait then
    -- Portrait: the game viewport scaled to fill the phone's width.
    -- Stats and log are drawn in window space above and below the game view.
    local PH = math.max(36, math.floor(h * 0.06))
    self.portraitHeaderH = PH
    self.scale = w / WORLD_W
    self.ox = 0
    self.oy = PH
    self.worldQuad = love.graphics.newQuad(0, 0, WORLD_W, CH, CW, CH)
  else
    local rawScale = math.min(w / CW, h / CH)
    -- Snap to quarter-pixel steps above 1; allow fractional below 1 for small screens.
    self.scale = rawScale >= 1 and math.floor(rawScale * 4) / 4 or rawScale
    self.ox = math.floor((w - CW * self.scale) / 2)
    self.oy = math.floor((h - CH * self.scale) / 2)
    self.worldQuad = nil
  end
  -- The fonts (OFL, art/fonts; credits in the README), drawn smooth at full resolution over the pixel art:
  -- Atkinson Hyperlegible for everything you read, Cinzel's roman capitals for headings, titles and the start
  -- menu (the "gilded night" look, tools/drawframes16.py).
  -- Font scale fs: proportional to canvas scale so text fits its layout boxes.
  local s = self.scale
  local fs = s
  local function font(file, size)
    local f = love.graphics.newFont("art/fonts/" .. file, math.max(6, math.floor(size * fs + 0.5)), "normal")
    f:setFilter("linear", "linear")
    return f
  end
  self.font = font("AtkinsonHyperlegible-Regular.ttf", 6.75)
  self.smallFont = self.font
  self.font:setLineHeight(1.15)
  self.headFont = font("Cinzel-Bold.ttf", 8)
  self.midFont = font("Cinzel-Bold.ttf", 12)                 -- titles: the war board's headings
  self.titleFont = self.midFont                              -- and its main button
  self.bigFont = font("Cinzel-Bold.ttf", 24)                 -- the start menu
  self.boldFont = font("AtkinsonHyperlegible-Bold.ttf", 8)   -- bold body text where a heading font won't do
  -- Cinzel's figures are old style, and its 1 reads as a capital I: numbers in headings are set in Atkinson
  -- Bold at the same size (Render:capsPrint).
  self.digitFor = { [self.headFont] = self.boldFont, [self.midFont] = font("AtkinsonHyperlegible-Bold.ttf", 11),
                    [self.bigFont] = font("AtkinsonHyperlegible-Bold.ttf", 22) }
  if self.portrait then
    -- Separate window-space fonts for portrait header and footer; not tied to canvas scale.
    local PH = self.portraitHeaderH
    local function pfont(file, size)
      local f = love.graphics.newFont("art/fonts/" .. file, size, "normal")
      f:setFilter("linear", "linear")
      return f
    end
    self.portLabelFont = pfont("AtkinsonHyperlegible-Regular.ttf", math.max(8, math.floor(PH * 0.22)))
    self.portFont      = pfont("AtkinsonHyperlegible-Regular.ttf", math.max(10, math.floor(h / 60)))
    self.portHeadFont  = pfont("Cinzel-Bold.ttf",                  math.max(11, math.floor(h / 55)))
  elseif self.worldQuad then
    -- Landscape phone: window-space fonts for the right-side panel.
    local lfs = math.max(9, math.floor(h / 32))
    local function lfont(file, size)
      local f = love.graphics.newFont("art/fonts/" .. file, size, "normal")
      f:setFilter("linear", "linear")
      return f
    end
    self.landLabelFont = lfont("AtkinsonHyperlegible-Regular.ttf", lfs - 2)
    self.landFont      = lfont("AtkinsonHyperlegible-Regular.ttf", lfs)
    self.landHeadFont  = lfont("Cinzel-Bold.ttf",                  lfs + 1)
  end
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
    elseif e.kind == "swing" then
      -- The hero's melee blow: a blade's arc sweeps across the tile struck. Each swing goes the other way from the
      -- last. Only the hero's: with several fighting, more arcs only muddle who hit whom.
      local a = e.actor
      if a and a.is_player then
        a.swingSide = -(a.swingSide or 1)
        self.slashes[#self.slashes + 1] = { x = a.x, y = a.y, dx = e.dx, dy = e.dy, side = a.swingSide,
          player = a.is_player or a.faction == "ally", age = 0 }
      end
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

-- The sword swipe (a "swing" event, src/actions.lua weapon_attack): a crescent centred a little in front of the
-- striker, its bright head sweeping 130 degrees across the struck tile in SLASH_SWEEP ticks, a tapering trail
-- behind it, then the whole arc fading. Steel for the hero and allies, red for enemies (so their blows read as a
-- threat; only the hero swings one for now). Drawn on the canvas with rough lines, so it stays pixel-crisp like the art.
local SLASH_LIFE, SLASH_SWEEP = 10, 4
function Render:drawSlashes()
  if #self.slashes == 0 then return end
  love.graphics.push("all")
  love.graphics.setLineStyle("rough")
  for _, sl in ipairs(self.slashes) do
    local px, py = self:toScreen(sl.x, sl.y)
    local cx, cy = px + T / 2 + sl.dx * T * 0.42, py + T / 2 + sl.dy * T * 0.42
    local base = math.atan2(sl.dy, sl.dx)
    local half = math.rad(65)
    local a0, a1 = base - half * sl.side, base + half * sl.side
    local p = math.min(1, sl.age / SLASH_SWEEP)
    local head = a0 + (a1 - a0) * p
    local fade = sl.age <= SLASH_SWEEP and 1 or 1 - (sl.age - SLASH_SWEEP) / (SLASH_LIFE - SLASH_SWEEP)
    local r = T * 0.78
    local edge = sl.player and { 1, 1, 1 } or { 1, 0.78, 0.7 }
    local glow = sl.player and { 0.62, 0.78, 1 } or { 0.92, 0.22, 0.2 }
    local n = 12
    for i = n - 1, 0, -1 do -- the trail, from its tail to the head: thinner and fainter toward the tail
      local u0, u1 = i / n, (i + 1) / n
      local b0, b1 = a0 + (head - a0) * u0, a0 + (head - a0) * u1
      local w = 1 + math.floor(3 * u1 + 0.5)
      local alpha = fade * (0.25 + 0.75 * u1)
      love.graphics.setLineWidth(w + 2)
      love.graphics.setColor(glow[1], glow[2], glow[3], alpha * 0.45)
      love.graphics.line(cx + math.cos(b0) * r, cy + math.sin(b0) * r, cx + math.cos(b1) * r, cy + math.sin(b1) * r)
      love.graphics.setLineWidth(w)
      love.graphics.setColor(edge[1], edge[2], edge[3], alpha)
      love.graphics.line(cx + math.cos(b0) * r, cy + math.sin(b0) * r, cx + math.cos(b1) * r, cy + math.sin(b1) * r)
    end
    if sl.age <= SLASH_SWEEP then -- a glint at the head
      local hx, hy = cx + math.cos(head) * r, cy + math.sin(head) * r
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", math.floor(hx) - 2, math.floor(hy) - 2, 4, 4)
    end
  end
  love.graphics.pop()
end

-- One fixed tick of visual effects.
function Render:tick()
  local g = self.game
  local p = g.player
  if self.world ~= g.world then -- a new place (through a gate, down a stair): no gliding across from the last
    self.world = g.world
    self.camx, self.camy = self:camGoal()
    self.floaters, self.particles, self.projectiles, self.slashes = {}, {}, {}, {}
  end
  local gx, gy = self:camGoal()
  self.camx = U.lerp(self.camx, gx, 0.35)
  self.camy = U.lerp(self.camy, gy, 0.35)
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
  for k = #self.slashes, 1, -1 do
    local sl = self.slashes[k]
    sl.age = sl.age + 1
    if sl.age > SLASH_LIFE then table.remove(self.slashes, k) end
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
  self:atmosTick() -- embers, smoke, dust and snow (src/render/atmos.lua)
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
  if not love.filesystem.getInfo(path) then return self:missingSheet() end
  local id = love.image.newImageData(path)
  id:mapPixel(function(_, _, r, g, b, a)
    if a > 0 and math.abs(r - NIGHT[1]) < 0.01 and math.abs(g - NIGHT[2]) < 0.01 and math.abs(b - NIGHT[3]) < 0.01 then
      return r, g, b, 0
    end
    return r, g, b, a
  end)
  return love.graphics.newImage(id)
end

-- A stand-in for a sheet that is not there. The web build leaves out the paid Mini Medieval pack, so each
-- of its cells shows as a plain grey square with a dark edge. The 8 px image repeats, so every quad fits.
function Render:missingSheet()
  if self.missing then return self.missing end
  local id = love.image.newImageData(8, 8)
  for y = 0, 7 do
    for x = 0, 7 do
      local edge = x == 0 or y == 0 or x == 7 or y == 7
      if edge then id:setPixel(x, y, 0.16, 0.14, 0.2, 1) else id:setPixel(x, y, 0.36, 0.34, 0.4, 1) end
    end
  end
  self.missing = love.graphics.newImage(id)
  self.missing:setWrap("repeat", "repeat")
  return self.missing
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
    if not img then
      local path = TL.sheets[t[1]]
      -- Only our own art ships (art/...). A tile still pointing at the old 8 px pack draws as nothing rather than
      -- crash; the test "every tile the game draws is our own 16 px art" keeps that from happening.
      if path:match("^art/") then img = self:loadSheet(path)
      else
        if not self.warnedSheet then print("render: no art for sheet " .. t[1] .. " (the old 8 px pack)"); self.warnedSheet = true end
        img = love.graphics.newImage(love.image.newImageData(512, 512))
      end
      self.sheets[t[1]] = img
    end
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
-- Art we don't have yet (data/tiles.lua blank = "label"): a loud purple square with a dark cross, so it can't be
-- mistaken for finished art. Erik draws these by hand later.
function Render:blankTile(px, py)
  love.graphics.push("all")
  love.graphics.setShader()
  love.graphics.setColor(0.78, 0.0, 1.0, 1)
  love.graphics.rectangle("fill", px + 1, py + 1, T - 2, T - 2)
  love.graphics.setColor(0.25, 0.0, 0.35, 1)
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", px + 2, py + 2, T - 4, T - 4)
  love.graphics.line(px + 5, py + 5, px + T - 5, py + T - 5)
  love.graphics.line(px + T - 5, py + 5, px + 5, py + T - 5)
  love.graphics.pop()
end

-- Draw a tile at canvas (px, py), at twice the art's size. The lit shader must be set.
function Render:drawTile(t, px, py, shift, memory, flip, flash, alpha, frame, dc, dr, outline)
  if HD32 and t.hd32 then t = t.hd32 elseif HD and t.hd then t = t.hd end
  if HD32 and t.hd32 then t = t.hd32 end -- a 16 px piece's 32 px twin (data/tiles.lua, Erik's environment collection)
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
  return W.def.ground or "floor" -- in a thicket, the map's own ground (beyond the gates)
end

-- A cell's own number, for picking among a tile's variants: mixed twice so neighbours never fall into a pattern.
local function cellHash(x, y)
  local h = (x * 92837111 + y * 689287499 + 1013) % 2147483647
  h = (h * 48271) % 2147483647
  return math.floor(h / 7) % 1009
end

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
  if (style == "forest" or style == "forest_snow") and F16 then
    -- Trees: a face of trunks where open ground lies to the south, else pine tops, darker deeper in. Where the
    -- trees meet open ground the dark between them clears, so the ground is drawn under them first.
    local sfx = style == "forest_snow" and "_snow" or ""
    local side = (open(-1, 0) and 2 or 0) + (open(1, 0) and 4 or 0)
    local piece
    if open(0, 1) then piece = F16["forest_face" .. side .. sfx]
    elseif self:rockDepth(x, y) >= 2 then piece = F16["forest_deep" .. sfx]
    else piece = F16["forest" .. ((open(0, -1) and 1 or 0) + side) .. sfx] end
    if piece ~= F16["forest_deep" .. sfx] and piece ~= F16["forest0" .. sfx] then
      local g = self.game.D.tiles.terrain[self:groundAt(x, y)]
      if g.hd then g = g.hd end
      self.tone, self.flat = g.tone or LOOK.ground, g.flat or LOOK.flat
      self:drawTile(g, px, py, shift, memory, false, false, 1, 0, g.vary and h % g.vary or 0)
      self.flat = nil
    end
    self.tone = LOOK.face
    self:drawTile(piece, px, py, shift, memory, false, false, 1, 0, h % 3)
    self.tone = nil
    return
  end
  if style == "forest" or style == "forest_snow" then style = "rock" end -- the 8 px look has no trees for it
  if style == "rock" then
    local d = self:rockDepth(x, y)
    self.tone = LOOK.face
    if F16 and d <= 2 then self:drawTile(d == 1 and F16.rock1 or F16.rock2, px, py, shift, memory, false, false, 1, 0, h % 2)
    elseif d == 1 then self:drawTile({ "cave", 34 + h % 2, h % 4 }, px, py, shift, memory)
    elseif d == 2 then self:drawTile({ "cave", 37 + h % 2, h % 4 }, px, py, shift, memory) end
    self.tone = nil
    return
  end
  if HD32 and style == "room" and not t.face then -- (a wall with its own face is a hiding place's tell: drawn as before)
    -- 32 px: the collection's walls (art/env32/README.txt), seen from above and joined to their neighbours.
    -- Column: 1 for a wall north + 2 east + 4 south + 8 west; one of eight rows, picked per tile.
    local mask = (open(0, -1) and 0 or 1) + (open(1, 0) and 0 or 2) + (open(0, 1) and 0 or 4) + (open(-1, 0) and 0 or 8)
    self.wall32 = self.wall32 or {}
    local key = mask * 8 + h % 8
    local piece = self.wall32[key]
    if not piece then piece = { "env_walls", mask, h % 8, size = 32 }; self.wall32[key] = piece end
    self:drawTile(piece, px, py, shift, memory)
    -- Old walls: here and there moss, ivy, a crack or loose stones (art/env32 Weathering, ids 0-12: 8 to a row).
    if math.floor(h / 7) % 6 == 0 then
      local id = math.floor(h / 43) % 13
      self.weather32 = self.weather32 or {}
      local w = self.weather32[id]
      if not w then w = { "env_weather", id % 8, math.floor(id / 8), size = 32 }; self.weather32[id] = w end
      self:drawTile(w, px, py, shift, memory)
    end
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
      if face and not memory then self:faceShade(px, py) end
      return
    end
  end
  if open(0, 1) then
    self.tone = LOOK.face
    local f = t.face or FACE.room
    if HD32 and f.hd32 then f = f.hd32 elseif HD and f.hd then f = f.hd end
    self:drawTile(f, px, py, shift, memory, false, false, 1, 0, f.vary and h % f.vary or 0)
    -- Old walls: here and there a crack, chipped stones, a stone fallen out (tools/drawkeep16.py).
    local DC = HD and not HD32 and self.game.D.tiles.decor -- the cracks are 16 px art: not on the 32 px walls
    if DC and not t.face and h % 5 == 0 then self:drawTile(DC["damage" .. (1 + math.floor(h / 5) % 6)], px, py, shift, memory) end
    self.tone = nil
    if not memory then self:faceShade(px, py); love.graphics.setShader(self.lit) end
  elseif HD32 then -- 32 px: the wall's top in the same dark brick as its face, as in the Atlas Keep layout
    self.tone = LOOK.face
    local f = FACE.room.hd32
    self:drawTile(f, px, py, shift, memory, false, false, 1, 0, h % f.vary)
    self.tone = nil
  elseif HD and self.game.D.tiles.decor then -- the wall's top, seen from above: capstones
    local DC = self.game.D.tiles.decor
    self.tone = LOOK.face
    self:drawTile(DC[({ "walltop", "walltop2", "walltop3" })[h % 3 + 1]], px, py, shift, memory)
    self.tone = nil
  else
    setLit(self.lit, shift, memory, false)
    love.graphics.setColor(NIGHT[1], NIGHT[2], NIGHT[3], 1)
    love.graphics.rectangle("fill", px, py, T, T)
  end
  -- The border: a light line with a shadow toward the ground, on each side that meets it.
  local function line(c, x0, y0, w, hgt) love.graphics.setColor(c[1], c[2], c[3], 1); love.graphics.rectangle("fill", x0, y0, w, hgt) end
  local B = HD32 and ZOOM / 4 or HD and ZOOM / 2 or ZOOM -- 1 art pixel wide (32 px→÷4, 16 px→÷2, 8 px→÷1)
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

-- Furniture and fixtures that stand on the floor and cast a shadow, by the shadow's width in canvas pixels.
local SHADOWED = { brazier = 18, signal_fire = 18, cold_brazier = 18, forge_fire = 26, oven = 26, cold_hearth = 26,
  shrine = 22, memorial = 20, bed = 28, bunk = 28, cot = 26, workbench = 28, practice_post = 14, bookcase = 28,
  false_bookcase = 28, barrels = 26, heap = 26, choked = 26, well = 26, war_table = 30, war_table_w = 30, war_table_e = 30,
  great_hearth = 30, great_hearth_w = 30, great_hearth_e = 30, cache = 22, boulder = 26,
  tent = 30, campfire = 22, stash_wood = 26, stash_stone = 24, stash_iron = 22, stash_pitch = 18, pine = 20,
  pillar = 24, pillar_broken = 24, high_seat = 26, statue = 22, statue_broken = 22, long_table = 26,
  table_broken = 26, weapon_rack = 28, rack_fallen = 28, armour_stand = 18, lectern = 16, crate = 24,
  chest_open = 24, bookcase_toppled = 28, bed_foot = 28 }

-- The map's set dressing (def.decor: { name, x, y [, ruin = room id] }, data/tiles.lua decor), by tile. A piece
-- w x h cells wide lays its cells over the tiles from (x, y). Dressing tied to a ruin goes once it is restored.
function Render:decorAt(x, y)
  local W = self.game.world
  if self.decorWorld ~= W then
    self.decorWorld, self.decorIdx = W, {}
    local DC = self.game.D.tiles.decor or {}
    for _, d in ipairs(W.def.decor or {}) do
      local t = DC[d[1]]
      if t then
        for j = 0, (t.h or 1) - 1 do
          for i = 0, (t.w or 1) - 1 do
            local k = W:idx(d[2] + i, d[3] + j)
            self.decorIdx[k] = self.decorIdx[k] or {}
            table.insert(self.decorIdx[k], { t = t, dc = i, dr = j, ruin = d.ruin, name = d[1] })
          end
        end
      end
    end
  end
  return self.decorIdx[W:idx(x, y)]
end

-- Set dressing on the floor (rugs, straw, bones) lies under furniture; on walls (banners, cracks) it hangs over them.
local WALL_DECOR = { walltop = true, walltop2 = true, walltop3 = true, stair_up = true, stair_down = true,
  alcove_up = true, alcove_down = true,
  cobweb_w = true, cobweb_e = true, banner = true, banner_torn = true, sconce = true, shield_mount = true,
  maps = true, pans = true, window = true, chimney = true }
-- A map drawn from one picture (def.baked: the owner's Golden Hart study, 32 px cells with the light and the
-- shadows painted in): each cell is its own square of the picture, at one canvas pixel to the picture's pixel.
-- The map's rows only say what stands where. A piece with no art in the picture yet (def.placeholders) gets the
-- purple square over it.
function Render:bakedTerrain(x, y, tr, px, py, shift, memory)
  local def = self.game.world.def
  self.bakedImages = self.bakedImages or {}
  local img = self.bakedImages[def.baked]
  if not img then
    img = love.graphics.newImage(def.baked)
    img:setFilter("nearest", "nearest")
    self.bakedImages[def.baked] = img
  end
  self.bakedQuad = self.bakedQuad or love.graphics.newQuad(0, 0, 32, 32, img:getDimensions())
  self.bakedQuad:setViewport(x * 32, y * 32, 32, 32, img:getDimensions())
  setLit(self.lit, 0, memory, false)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, self.bakedQuad, px, py, 0, T / 32, T / 32)
  if def.placeholders and def.placeholders[tr.id] then
    self:blankTile(px, py)
    love.graphics.setShader(self.lit)
  end
end

-- The keep's painted rooms (art round 5, art/keep5/rooms/<view>/base.png: floors, walls and fixed furniture
-- painted, 32 px cells, top-left at the view's origin tile). src/keepgame.lua lists the views to use in
-- self.paintedRooms; a cell drawn from one shows the painting, then what changes over it: a door standing open
-- and the damage of a room not yet repaired. Doors, people, restorations and effects are drawn as ever.
function Render:paintedCell(x, y)
  local list = self.paintedRooms
  if not list then return nil end
  local W = self.game.world
  if self.paintedFor ~= W then
    self.paintedFor, self.paintedAt = W, {}
    for _, v in ipairs(list) do
      if not v.img then v.img = love.graphics.newImage(v.path); v.img:setFilter("nearest", "nearest") end
      for j = 0, v.h - 1 do for i = 0, v.w - 1 do
        local k = W:idx(v.x + i, v.y + j)
        if W:inBounds(v.x + i, v.y + j) and not self.paintedAt[k] then self.paintedAt[k] = { v, i, j } end
      end end
    end
  end
  local c = self.paintedAt[W:idx(x, y)]
  if not c then return nil end
  -- a room not yet repaired keeps its ruined look (the tiles, rubble and all) until it is: then it is painted
  local run = self.game.run
  for k, rm in pairs(W.def.rooms or {}) do
    local r = rm.rect
    if x >= r[1] and x <= r[3] and y >= r[2] and y <= r[4] and run and run.working and not run:working(k) then return nil end
  end
  return c
end
function Render:paintedTerrain(c, x, y, tr, px, py, shift, memory)
  local v, i, j = c[1], c[2], c[3]
  -- a cell the keep has changed since the map was made (a stair, a workbench, a cold brazier): the painting,
  -- then the piece standing on it; a changed wall or ground is drawn as ever
  local W = self.game.world
  local was = W.original and W.original[W:idx(x, y)]
  local thing
  if was ~= nil and was ~= tr.id then
    thing = self.game.D.tiles.terrain[tr.id]
    if tr.id == "grass" or tr.id == "weeds" then thing = "bed" -- a planted bed on painted stone (the roof garden)
    elseif not thing or thing.ground or thing.doorway or self:wallStyle(x, y) or tr.door ~= "none" then
      return self:worldTerrain0(x, y, tr, px, py, shift, memory)
    end
  end
  self.paintedQuad = self.paintedQuad or love.graphics.newQuad(0, 0, 32, 32, 32, 32)
  self.paintedQuad:setViewport(i * 32, j * 32, 32, 32, v.img:getDimensions())
  setLit(self.lit, shift, memory, false)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(v.img, self.paintedQuad, px, py, 0, T / 32, T / 32)
  if thing == "bed" then
    local u = T / 32 -- one painted pixel
    love.graphics.setColor(0.13, 0.09, 0.07, 1); love.graphics.rectangle("fill", px + u, py + 3 * u, T - 2 * u, T - 5 * u)
    love.graphics.setColor(0.27, 0.18, 0.12, 1); love.graphics.rectangle("fill", px + 2 * u, py + 4 * u, T - 4 * u, T - 8 * u)
    for k = 0, 4 do
      local sx = px + (4 + k * 6 + cellHash(x, y + k) % 3) * u
      local h = (6 + (cellHash(x + k, y) % 6)) * u
      love.graphics.setColor(0.2, 0.42, 0.2, 1); love.graphics.rectangle("fill", sx, py + 22 * u - h, 2 * u, h)
      love.graphics.setColor(0.45, 0.66, 0.3, 1); love.graphics.rectangle("fill", sx - u, py + 22 * u - h, 4 * u, 2 * u)
    end
    love.graphics.setColor(1, 1, 1, 1)
  elseif thing then
    local h = (HD32 and thing.hd32) or (HD and thing.hd)
    local dc = h and h.vary and cellHash(x, y) % h.vary or nil
    self:drawTile(thing, px, py, shift, memory, false, false, 1, math.floor(self.game.frame / 12), dc)
  end
  -- what the painting cannot know: a door standing open, and a room's damage until it is repaired
  if tr.door == "open" then self:worldTerrain0(x, y, tr, px, py, shift, memory) end
  local list = HD and self:decorAt(x, y)
  local run = self.game.run
  for _, d in ipairs(list or {}) do
    if d.ruin and not (run and run.working and run:working(d.ruin)) then
      self:drawTile(d.t, px, py, shift, memory, false, false, 1, 0, d.dc, d.dr)
    end
  end
end

-- Under a tall piece (src/tall.lua) only the floor is drawn: the piece itself goes in among the figures.
function Render:floorOnly(x, y, px, py, shift, memory)
  local W = self.game.world
  local ny = y + 1
  if W:terrain(x, ny).id ~= "floor" then ny = y - 1 end
  local c = self.paintedRooms and self:paintedCell(x, y) and self:paintedCell(x, ny)
  if c then return self:paintedTerrain(c, x, ny, W:terrain(x, ny), px, py, shift, memory) end
  self:worldTerrain0(x, y, { id = "floor", door = "none" }, px, py, shift, memory)
end

function Render:drawTall(p)
  local px, py = self:toScreen(p.x, p.y)
  local k = T / 32
  setLit(self.lit, p.shift, p.memory, false)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(p.img, px + math.floor((T - p.img:getWidth() * k) / 2), py + T - p.img:getHeight() * k, 0, k, k)
end

function Render:worldTerrain(x, y, tr, px, py, shift, memory)
  if self.game.world.def.baked then return self:bakedTerrain(x, y, tr, px, py, shift, memory) end
  local painted = self.paintedRooms and self:paintedCell(x, y)
  if painted then return self:paintedTerrain(painted, x, y, tr, px, py, shift, memory) end
  local list = HD and self.game.world:inBounds(x, y) and self:decorAt(x, y)
  local run = self.game.run
  local function dressing(onWalls)
    for _, d in ipairs(list) do
      local wall = d.wall
      if wall == nil then
        wall = WALL_DECOR[d.name] or (d.name or ""):match("^damage") or (d.name or ""):match("^tapestry") or false
        d.wall = wall
      end
      if (wall and true or false) == onWalls and not (d.ruin and run and run.working and run:working(d.ruin)) then
        self:drawTile(d.t, px, py, shift, memory, false, false, 1, 0, d.dc, d.dr)
      end
    end
  end
  self.underDecor = list and function() dressing(false) end or nil
  self:worldTerrain0(x, y, tr, px, py, shift, memory)
  if self.underDecor then self.underDecor() end -- no furniture here: the floor's dressing goes on top of the floor
  self.underDecor = nil
  if list then dressing(true) end
end

function Render:worldTerrain0(x, y, tr, px, py, shift, memory)
  local TL = self.game.D.tiles.terrain
  local t = TL[tr.id]
  if not t then return self:sprite(tr.sprite, px, py, tr.ramp, shift, memory) end
  local style = self:wallStyle(x, y)
  if style then return self:drawWall(x, y, t, style, px, py, shift, memory) end
  local frame = math.floor(self.game.frame / 12)
  local function ground(g)
    local base = g
    if HD32 and g.hd32 then g = g.hd32 elseif HD and g.hd then g = g.hd end
    self.tone, self.flat = g.tone or LOOK.ground, g.flat or LOOK.flat -- a tile may be less subdued (snow stays pale)
    self.tone = self.tone * (1 + 0.08 * self:floorTone(x, y)) -- broad, faint patches (src/render/atmos.lua)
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
    local B = HD32 and ZOOM / 4 or HD and ZOOM / 2 or ZOOM
    love.graphics.setColor(BORDER[1], BORDER[2], BORDER[3], 1)
    if self:joinsWall(x - 1, y) then love.graphics.rectangle("fill", px, py, B, T) end
    if self:joinsWall(x + 1, y) then love.graphics.rectangle("fill", px + T - B, py, B, T) end
    if self:joinsWall(x, y - 1) and not self:joinsWall(x - 1, y) then love.graphics.rectangle("fill", px, py, T, B) end
    if self:joinsWall(x, y + 1) and not self:joinsWall(x - 1, y) then love.graphics.rectangle("fill", px, py + T - B, T, B) end
    return
  end
  if t.on then ground(TL[t.on])
  elseif not t.ground then ground(TL[self:groundAt(x, y)]) end
  if t.ground then ground(t) end -- scatter on the ground (rubble, weeds) is ground too: as quiet as it
  if not memory then -- the floor's marks, the shade along walls, the shadow under furniture (src/render/atmos.lua)
    self:floorDecal(t.ground and tr.id or (t.on or self:groundAt(x, y)), x, y, px, py)
    self:occlusion(x, y, px, py)
    if not t.ground and SHADOWED[tr.id] then self:dropShadow(px, py, SHADOWED[tr.id]) end
  end
  if not t.ground then
    local h = (HD32 and t.hd32) or (HD and t.hd)
    local dc
    if h and h.vary then dc = cellHash(x, y) % h.vary end -- furniture in variants (bookcases)
    if h and h.run then -- a run of the same piece north and south (a long table): its ends and middle
      local W = self.game.world
      local n = W:inBounds(x, y - 1) and W:terrain(x, y - 1).id == tr.id
      local s2 = W:inBounds(x, y + 1) and W:terrain(x, y + 1).id == tr.id
      dc = (n and s2) and 2 or n and 3 or s2 and 1 or 0
    end
    if self.underDecor then self.underDecor(); self.underDecor = nil end -- a rug under the table
    self:drawTile(t, px, py, shift, memory, false, false, 1, frame, dc)
  end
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

-- One of the ten (src/chars48.lua): a 48 px figure at one canvas pixel per art pixel (32 to a tile), its feet on
-- the tile's floor line, taller than the tile. Walks in step with the move, so speed is untouched. Attack and fall
-- have side views only: a blow up or down keeps the standing figure.
local Tall = require("src.tall")
local C48 = require("src.chars48")
function Render:draw48(name, a, px, py, shift, alpha, flash)
  local g, now = self.game, self.game.frame
  -- (kept by the renderer, never on the actor: nothing here may reach a save)
  self.st48 = self.st48 or setmetatable({}, { __mode = "k" })
  local s = self.st48[a]
  if not s or s.world ~= g.world then s = { world = g.world, hurt = a.since_hurt }; self.st48[a] = s end
  local side = C48.facing[a.facing] or "down"
  local moving = a.move_fraction < 1
  if moving then
    if a.move_fraction < (s.lastMF or 1) then s.step = (s.step or 0) + 1 end
    s.walkPose = now + 6
    s.phase = ((s.step or 0) % 2) * 0.5 + math.min(0.999, a.move_fraction) * 0.5
    s.attack, s.hit, s.rise = nil, nil, nil
  end
  s.lastMF = a.move_fraction
  local lunge = math.abs(a.ox) + math.abs(a.oy) > 0.1
  if lunge and not s.lunging and (side == "left" or side == "right") then s.attack, s.hit = now, nil end
  s.lunging = lunge
  if a.since_hurt < (s.hurt or a.since_hurt) then s.hit = now end
  s.hurt = a.since_hurt
  if a.dead then s.fall = s.fall or now
  elseif s.fall then s.fall, s.rise, s.hit = nil, now, nil end
  local z = T / 32 * (self.figScale or 1)
  local x, y = px + T / 2, py + T - z
  love.graphics.setShader(self.lit)
  setLit(self.lit, shift, false, flash, self.flat, false)
  local tone = self.tone or 1
  love.graphics.setColor(tone, tone, tone, alpha or 1)
  local across = (side == "left" or side == "right") and side or (s.across or "right")
  if side == "left" or side == "right" then s.across = side end
  if s.fall then C48.play(name, "collapse", (now - s.fall) / 60, across, x, y, z); return end
  if s.rise and C48.play(name, "rise", (now - s.rise) / 60, across, x, y, z) then return end
  s.rise = nil
  if s.hit and C48.play(name, "hit", (now - s.hit) / 60, side, x, y, z) then return end
  s.hit = nil
  if s.attack and C48.play(name, "attack", (now - s.attack) / 60, side, x, y, z) then return end
  s.attack = nil
  C48.walk(name, side, (moving or (s.walkPose or 0) > now) and s.phase or nil, x, y, z)
end

-- The frame of a four-way figure (art/hero, tools/drawhero.py): row 0 facing down, 1 up, 2 right (left
-- mirrored); columns 0-1 idle, 2-5 walk, 6 lunge, 7 hurt. Returns the tile and whether to mirror it.
function Render:heroTile(t, a)
  if t.still then return t, false end -- one frame, whatever the facing (data/tiles.lua captain_slumped)
  local row, flip = 0, false
  if a.facing == 1 then row = 1 elseif a.facing == 2 then row = 2 elseif a.facing == 4 then row, flip = 2, true end
  local col
  -- Hurt: for a moment after a new hit. Timed by animation frames, since the crypt's clock stops when you do.
  -- (Not the first time a figure is drawn: a new place's hero has no last hit to compare with.)
  if a.lastHurt and a.since_hurt < a.lastHurt then a.hurtUntil = self.game.frame + 12 end
  a.lastHurt = a.since_hurt
  local walk0, lunge, hurt = 2, 6, 7 -- the 8 px sheet's columns
  if (t.size or 8) >= 16 then walk0, lunge, hurt = 1, 5, 6 end -- the 16 and 32 px sheets: one idle frame
  if (a.hurtUntil or 0) > self.game.frame then col = hurt
  elseif math.abs(a.ox) + math.abs(a.oy) > 0.1 then col = lunge
  elseif (t.size or 8) >= 32 and not t.classic and (a.move_fraction < 1 or (a.walkPose or 0) > self.game.frame) then
    -- The 32 px figures walk in time with their steps (Erik, 2026-12-15: on its own clock the stride drifted
    -- against the step and he seemed to skip). Each step is half a cycle: a stride for its first half, the
    -- frame after it for the second; the next step takes the other stride. Between held steps he keeps the
    -- last frame rather than walking on the spot.
    if a.move_fraction < (a.lastMF or 1) then a.stepN = (a.stepN or 0) + 1 end
    a.lastMF = a.move_fraction
    local half = (a.move_fraction < 1 and a.move_fraction < 0.5) and 0 or 1
    col = walk0 + ((a.stepN or 0) % 2) * 2 + half
    if a.move_fraction < 1 then a.walkPose = self.game.frame + 6 end
  elseif a.move_fraction < 1 or (a.walkPose or 0) > self.game.frame then
    col = walk0 + math.floor(self.game.frame / 5) % 4
    if a.move_fraction < 1 then a.walkPose = self.game.frame + 6 end -- carry the stride across steps
  else col = (t.size or 8) >= 16 and 0 or math.floor((self.game.frame + a.uid * 7) / 30) % 2 end
  if t.layout == "crowd" then
    -- Erik's crowd (data/crowd.lua): rows walk front, right, back, left (drawn, not mirrored), then run the same;
    -- four frames a row, contact, passing, contact, passing; row 8 standing, a frame a facing (tools/importcrowd.py).
    -- A lunge is the run's first frame; a hit shows them standing (the flash says it).
    if flip then row, flip = 3, false elseif row == 1 then row = 2 elseif row == 2 then row = 1 end
    if col == 0 or col == 6 then row, col = 8, row
    elseif col == 5 then row, col = row + 4, 0
    else col = col - 1 end
  elseif t.layout == "roster" then
    -- Erik's roster sheets (data/roster.lua): a row per facing, front, right, back (left is the right row
    -- mirrored: flip stays); columns idle, stride A, stride B, crouch. A walk steps A, idle, B, idle; side on,
    -- A, B, A, B (the side steps lean, and an upright frame between them read as a skip), or with a jog strip
    -- (t.jog, data/tiles.lua) right foot, passing, left foot, passing in columns 1, 2, 4, 5; a classic figure (the
    -- prologue's eight, like the captain) A, idle, B, idle every way. A lunge is column 1; a hit is the crouch.
    row = (row == 1 and 2) or (row == 2 and 1) or 0
    if col == 6 then col = 3
    elseif col == 5 then col = 1
    elseif col >= 1 then col = ((row == 1 and not t.classic) and (t.jog and { 1, 2, 4, 5 } or { 1, 2, 1, 2 }) or { 1, 0, 2, 0 })[col] end
  end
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
-- One figure, its shadow under it (also src/barracks_e01h.lua, which draws its room over the canvas).
function Render:drawActor(a)
  local g = self.game
  local W, TL = g.world, g.D.tiles
  local px, py = self:toScreen(a.dx + a.ox, a.dy + a.oy)
  if a.recoil > 0 then px = px + (a.recoil % 4 < 2 and 1 or -1) end
  local hop = 0
  if a.move_fraction < 1 and not a.warp then hop = -math.floor(math.sin(a.move_fraction * math.pi) * 3) end
  local ramp = a.def.ramp
  if R.faction(a) == "chaos" and not a.is_player then ramp = "arcane" end
  local alpha = (a.buffs.invisible or 0) > 0 and 0.4 or 1
  -- The mode may dress someone for a scene (the prologue's captain carrying Freawyn): a key of TL.people.
  local dressed = g.mode.figure and g.mode.figure(g, a)
  local tile = (dressed and TL.people[dressed]) or (a.def.tile and TL.people[a.def.tile]) or TL.sprites[a.def.sprite]
  -- The 32 px figure wherever there is one (the hero, the roster): a figure is one tile, 32 canvas px, at ZOOM 4
  -- whether the ground is 16 or 32 px art. Else the 16 px figure.
  if tile and HD and tile.hd32 and tile.hd32.hero then tile = tile.hd32
  elseif tile and HD and tile.hd and tile.hd.hero then tile = tile.hd end
  if tile and tile.size == 32 and not tile.classic and a.awareness ~= "asleep" then hop = 0 end -- the 32 px figures' walk is drawn: a hop on it reads as a skip (Erik, 2026-12-15)
  if a.awareness == "asleep" then hop = 1
  elseif a.move_fraction >= 1 and not (tile and tile.size == 32) and (g.frame + a.uid * 23) % 96 < 48 then hop = -2 end -- breathing: up one art pixel, half the time (not the 32 px figures: Erik found it unneeded)
  -- The shadow stays on the floor while the figure hops or breathes (src/render/atmos.lua).
  self:dropShadow(px, py, 22, 0.4); love.graphics.setShader(self.lit)
  local frame = math.floor((g.frame + a.uid * 7) / 10)
  local flip = a.face_left
  local c48 = C48.on and tile and ((tile.hd32 and tile.hd32.c48) or tile.c48)
  if c48 and g.mode.pose and g.mode.pose(g, a) == "placeholder" then c48 = nil end
  local outline
  if a.workTile and not (C48.on and tile and ((tile.hd32 and tile.hd32.c48) or tile.c48)) and a.move_fraction >= 1 and math.abs(a.ox) + math.abs(a.oy) <= 0.1 and (a.hurtUntil or 0) <= g.frame
    and TL.people[a.workTile] then
    -- a resident at their trade (src/home.lua working): two work poses, 2.5 a second, each on their own beat
    tile, flip, outline = TL.people[a.workTile], false, false
    frame = math.floor((g.frame + a.uid * 11) / 24)
  elseif tile and tile.hero then
    tile, flip = self:heroTile(tile, a); frame = 0
    if (tile.size or 8) >= 16 then outline = false end -- drawn with its own outline
  end
  -- A pose with no art yet (the prologue's slumped captain): the loud placeholder square in its place.
  if g.mode.pose and g.mode.pose(g, a) == "placeholder" then
    love.graphics.setShader(); self:blankTile(px, py); love.graphics.setShader(self.lit)
  else
    if c48 then
      self:draw48(c48, a, px, py + (a.awareness == "asleep" and hop or 0), lightShift(W:lightAt(a.x, a.y)), alpha, false) -- (the hit sheet carries its own tint)
    else
      self:worldThing(tile, self:actorSprite(a), px, py + hop, ramp, lightShift(W:lightAt(a.x, a.y)), false, flip,
        a.flash > 0 and not self.calm, alpha, frame, outline)
    end
  end
end

-- Where a click is walking you: corner marks on the tile.
function Render:drawWalk(walk)
  local t = walk.path[#walk.path]
  local px, py = self:toScreen(t[1], t[2])
  local k, b = math.floor(T / 4), math.max(1, math.floor(ZOOM / 2))
  rgb(self.P.uiRGB.c1)
  for _, c in ipairs({ { 0, 0, 1, 1 }, { T, 0, -1, 1 }, { 0, T, 1, -1 }, { T, T, -1, -1 } }) do
    local x, y = px + c[1] - (c[3] < 0 and b or 0), py + c[2] - (c[4] < 0 and b or 0)
    love.graphics.rectangle("fill", c[3] > 0 and x or x - k + b, y, k, b)
    love.graphics.rectangle("fill", x, c[4] > 0 and y or y - k + b, b, k)
  end
end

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

  love.graphics.setScissor(0, 0, WORLD_W, CH)
  love.graphics.setShader(self.shader)
  self:sendFixed()
  love.graphics.setShader(self.lit)
  local TL = g.D.tiles
  local x0 = math.floor(self.camx - VIEW_W / 2) - 1
  local y0 = math.floor(self.camy - VIEW_H / 2) - 1
  local tall = {} -- in map order, so north to south
  for y = y0, y0 + VIEW_H + 2 do
    for x = x0, x0 + VIEW_W + 2 do
      if W:inBounds(x, y) then
        local vis, seen = W:isVisible(x, y), W:isSeen(x, y)
        if vis or seen then
          local tr = W:terrain(x, y)
          local px, py = self:toScreen(x, y)
          local shift = vis and lightShift(W:lightAt(x, y)) or 0
          local img = Tall.at(W, x, y)
          if img then
            self:floorOnly(x, y, px, py, shift, not vis)
            tall[#tall + 1] = { x = x, y = y, img = img, shift = shift, memory = not vis }
          else
            self:worldTerrain(x, y, tr, px, py, shift, not vis)
          end
        end
      end
    end
  end
  for _, c in ipairs(W.corpses) do
    if W:isSeen(c.x, c.y) then
      local px, py = self:toScreen(c.x, c.y)
      local vis = W:isVisible(c.x, c.y)
      if vis then self:dropShadow(px, py, 22, 0.25); love.graphics.setShader(self.lit) end
      self:worldThing(TL.sprites[c.sprite], c.sprite, px, py, c.ramp, vis and lightShift(W:lightAt(c.x, c.y)) or 0, not vis)
    end
  end
  for i, list in pairs(W.items) do
    local x, y = (i - 1) % W.w, math.floor((i - 1) / W.w)
    if W:isSeen(x, y) and list[1] then
      local it = g.D.items[list[1].id]
      local px, py = self:toScreen(x, y)
      local vis = W:isVisible(x, y)
      if vis then self:dropShadow(px, py, 16, 0.3); love.graphics.setShader(self.lit) end
      self:worldThing(TL.sprites[it.sprite], it.sprite, px, py, it.ramp, vis and lightShift(W:lightAt(x, y)) or 0, not vis)
    end
  end
  if self.houseArt then self.houseArt(self) end
  -- Actors: drawn at their picture position plus nudge offsets.
  local list = {}
  for _, a in ipairs(W.actors) do
    if (not a.dead or (a.is_player and C48.on)) and (a.is_player or W:isVisible(a.x, a.y)) then list[#list + 1] = a end
  end
  table.sort(list, function(a, b) return a.dy < b.dy end)
  local nextTall = 1
  local function tallUpTo(limit) -- the pieces standing north of this figure go down before it
    while tall[nextTall] and tall[nextTall].y - 0.5 < limit do
      self:drawTall(tall[nextTall]); nextTall = nextTall + 1
    end
  end
  for _, a in ipairs(list) do
    tallUpTo(a.dy)
    self:drawActor(a)
  end
  tallUpTo(math.huge)
  -- Tall pieces (a brazier's flame, a pillar's capital) rise into the tile north of them: whoever stands there
  -- is behind them, so draw those tops again over the figures.
  love.graphics.setShader(self.lit)
  for _, a in ipairs(list) do
    local x, y = a.x, a.y + 1
    if W:inBounds(x, y) and W:isVisible(x, y) and not W.def.baked and not self:wallStyle(x, y) then
      local t = g.D.tiles.terrain[W:terrain(x, y).id]
      local h = t and ((HD32 and t.hd32) or (HD and t.hd) or t)
      if h and HD32 and h.hd32 then h = h.hd32 end -- the 32 px twin
      if h and h.above then
        local px, py = self:toScreen(x, y)
        self.tone, self.flat = nil, nil
        setLit(self.lit, lightShift(W:lightAt(x, y)), false, false, nil)
        local img, quad = self:tileQuad(h, math.floor(g.frame / 12), h.vary and cellHash(x, y) % h.vary or nil, -1)
        love.graphics.setColor(1, 1, 1, 0.55) -- see-through, so no one vanishes behind a pillar
        local k = T / (h.size or 8)
        love.graphics.draw(img, quad, px, py - T, 0, k, k)
      end
    end
  end
  love.graphics.setShader()
  self:drawMotes(false) -- smoke, lit like the room
  if not W.def.baked then -- a baked picture has its light painted in
    self:lightPass(x0, y0, VIEW_W + 3, VIEW_H + 3) -- the light, the grade and the vignette (src/render/atmos.lua)
  end
  self:drawMotes(true) -- embers, dust and snow shine through it

  -- Particles and projectiles: plain squares in palette colours.
  for _, q in ipairs(self.particles) do
    local px, py = self:toScreen(q.x - 0.5, q.y - 0.5)
    rgb(self.P.ramp[q.ramp][q.life > 10 and 3 or 2])
    love.graphics.rectangle("fill", px + T / 2 - 1, py + T / 2 - 1, 2, 2)
  end
  self:drawSlashes()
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
  if ui and ui.walk then self:drawWalk(ui.walk) end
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
  local wq = self.worldQuad
  if self.split > 0 and not wq then
    love.graphics.setBlendMode("add")
    love.graphics.setColor(1, 0, 0, 1)
    love.graphics.draw(self.canvas, self.ox - self.scale * 1.5, self.oy, 0, self.scale, self.scale)
    love.graphics.setColor(0, 1, 1, 1)
    love.graphics.draw(self.canvas, self.ox + self.scale * 1.5, self.oy, 0, self.scale, self.scale)
    love.graphics.setBlendMode("alpha")
  elseif wq then
    love.graphics.draw(self.canvas, wq, self.ox, self.oy, 0, self.scale, self.scale)
  else
    love.graphics.draw(self.canvas, self.ox, self.oy, 0, self.scale, self.scale)
  end
  if self.hiDraw then
    self.VIEW_PX_W, self.VIEW_PX_H, self.NIGHT = WORLD_W, CH, NIGHT
    self.hiDraw(self, ui)
    love.graphics.setColor(1, 1, 1, 1)
  end
  if self.scanlines then
    love.graphics.setColor(0, 0, 0, 0.1) -- every third canvas row x0.9 (bible: Art direction)
    for y = 2, CH - 1, 3 do
      love.graphics.rectangle("fill", self.ox, self.oy + y * self.scale, CW * self.scale, self.scale)
    end
  end
  self:drawText(ui)
end

function Render:toCanvas(x, y) return (x - self.ox) / self.scale, (y - self.oy) / self.scale end

-- The world tile under canvas point (cx, cy), or nil outside the view.
function Render:toTile(cx, cy)
  if cx < 0 or cx >= WORLD_W or cy < 0 or cy >= CH then return nil end
  local x0 = self.camx - (VIEW_W - 1) / 2
  local y0 = self.camy - (VIEW_H - 1) / 2
  return math.floor((cx - self.sx + 0.5) / T + x0), math.floor((cy - self.sy - VIEW_Y + 0.5) / T + y0)
end

function Render:drawFade(alpha)
  love.graphics.setColor(0, 0, 0, U.clamp(alpha, 0, 1))
  love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  love.graphics.setColor(1, 1, 1, 1)
end

Render.VIEW_W, Render.VIEW_H, Render.T = VIEW_W, VIEW_H, T
function Render.setZoom(z, hd32) setZoom(z); HD32 = hd32 or false; Render.HD32 = HD32; Render.VIEW_W, Render.VIEW_H, Render.T = VIEW_W, VIEW_H, T end
-- The 16 px art at 4x (whole pixels, 2 canvas px each), or the 8 px look at 3x.
function Render.setHD(on) HD = on; Render.HD = on; Render.setZoom(on and 4 or 3) end
Render.HD = HD
-- The rest of the picture lives in src/render/: the side panel and log (panel.lua), interface pieces, popups
-- and the start menu (menus.lua), and the war board (board.lua). Each adds methods to Render and reads these
-- locals from src.render.kit.
package.loaded["src.render.kit"] = { Render = Render, CW = CW, CH = CH, PANEL_X = PANEL_X, PANEL_W = PANEL_W, WORLD_W = WORLD_W,
  NIGHT = NIGHT, rgb = rgb, setLit = setLit, U = U, R = R }
require("src.render.panel")
require("src.render.menus")
require("src.render.board")
require("src.render.wartable")
require("src.render.titlehd")
require("src.render.siege")
require("src.render.atmos")
require("src.render.vista")
return Render

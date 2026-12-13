-- Atmosphere (bible: Art direction > Light and atmosphere): the picture's light, shadows and air. Cosmetic only:
-- it reads the world and never changes it, and its randomness is love.math.random (law 8).
--
--   * Light. Each fire, the shrine and a carried lamp throws a warm pool that walls stop (the same shadowcasting
--     as sight) and that flickers. Tile by tile it is blended smoothly, then stepped back onto the art's pixel grid
--     in a few hard bands with an ordered dither, so it stays pixel art. Where it runs hotter than daylight it
--     glows. Each setting has its own ambient colour (the grade): dusk in the keep, cold day on the roads,
--     near dark in the cellar and the delve. The view's edges fall away (a vignette, stepped the same way).
--   * Shadows: a soft oval under every figure, item and piece of furniture; dark bands where floor meets wall,
--     deepest in corners; a lit top edge and a shadowed foot on every wall face.
--   * The floor: broad, faint patches of tone so tiles never read as stamped, and here and there a crack, a stain
--     or loose stones.
--   * Air: embers and smoke rising from fires, dust drifting in the light, and figures that breathe when idle.
local K = require("src.render.kit")
local Render = K.Render
local FOV = require("src.fov")
local U, PANEL_X, CH = K.U, K.WORLD_W, K.CH -- the tile view's width (the HUD floats over it)

local LIGHT = [[
extern float glow;     // 0: the multiply pass (light up to daylight), 1: the glow pass (light beyond it)
extern float steps;    // bands of light
extern vec2 centre;    // the view's middle, canvas px
extern vec2 halfv;     // half the view, canvas px
extern float vig;      // how far the edges fall away
float band(float v, vec2 sc) { // fine steps, their edges broken by a 2 x 2 ordered dither on the art's pixel grid
  vec2 p = mod(floor(sc / 2.0), 2.0);
  float t = p.x < 0.5 ? (p.y < 0.5 ? 0.125 : 0.625) : (p.y < 0.5 ? 0.875 : 0.375);
  return floor(v * steps + t) / steps;
}
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec3 L = Texel(tex, tc).rgb * 2.0;
  vec2 d = (sc - centre) / halfv;
  float v = 1.0 - vig * smoothstep(0.45, 1.25, length(d * vec2(1.0, 0.85)));
  vec3 c = glow > 0.5 ? min(max(L - 1.0, 0.0), vec3(0.5)) * 0.32 : min(L, vec3(1.0));
  float m = max(max(c.r, c.g), c.b); // step the brightness, not each channel, so colours stay true
  if (m <= 0.0) return vec4(0.0, 0.0, 0.0, 1.0);
  return vec4(c * (band(m, sc) / m) * v, 1.0); // the vignette itself is smooth: stepped, it draws rings
}
]]

-- The grade: each setting's ambient light (a multiplier, 1 = daylight) and how far the edges darken.
local GRADE = {
  keep = { amb = { 0.4, 0.37, 0.46 }, vig = 0.55 },
  road = { amb = { 0.85, 0.9, 1.0 }, vig = 0.4 },
  depths = { amb = { 0.2, 0.25, 0.24 }, vig = 0.6 },
  pass = { amb = { 1.0, 0.95, 0.88 }, vig = 0.4 },
  plain = { amb = { 0.78, 0.75, 0.78 }, vig = 0.45 },
}
local FIRE = { fire = true, brazier = true, signal_fire = true, campfire = true, forge_fire = true, oven = true }
local WARM, ARCANE, LAMP = { 1.0, 0.7, 0.4 }, { 0.55, 0.45, 1.0 }, { 1.0, 0.78, 0.5 }

function Render:grade()
  local g = self.game
  local W = g.world
  if (W.def.ambient_light or 0) == 0 then return GRADE.depths end
  local mode = g.mode
  if mode == package.loaded["modes.fortress"] then
    local p = g.player
    if p and mode.where and mode.where(g, p.x, p.y) == "The cellar" then return GRADE.depths end
    return GRADE.keep
  end
  if mode == package.loaded["modes.expedition"] then return GRADE.road end
  if mode == package.loaded["modes.siege"] then return GRADE.pass end
  if mode == package.loaded["modes.room32"] then return GRADE.keep end
  return GRADE.plain
end

-- The light sources and the tiles each reaches, made again whenever the world's own light is (W.light is a new
-- table each time it is computed: a door opened, a lamp carried a step).
function Render:lightSources()
  local W = self.game.world
  if self.vlight and self.vlight.key == W.light and self.vlight.world == W then return self.vlight.list end
  local list = {}
  -- Only walls (and shut doors) stop light: barrels and bookcases throwing hard-edged shadows looked like holes.
  local blocks = function(x, y)
    return not W:inBounds(x, y) or self:wallStyle(x, y) ~= nil or (W:terrain(x, y).door ~= "none" and W:blocksSight(x, y))
  end
  for _, s in ipairs(W:lightSources()) do
    local sx, sy, r = s[1], s[2], s[3]
    local id = W:inBounds(sx, sy) and W:terrain(sx, sy).id
    local col, peak, flick = LAMP, 0.55, false -- a lamp lights, it does not glow
    if FIRE[id] then col, peak, flick = WARM, 1.3, true
    elseif id == "shrine" then col, peak = ARCANE, 0.7 end
    local R = math.max(3, r * 1.5 + 2)
    local cells = {}
    FOV.compute(sx, sy, math.ceil(R), blocks, function(x, y)
      if W:inBounds(x, y) then
        local d = U.dist(x, y, sx, sy)
        if d < R then cells[#cells + 1] = { x, y, (1 - d / R) ^ 1.6 } end
      end
    end)
    if FIRE[id] and W:inBounds(sx, sy - 1) then cells[#cells + 1] = { sx, sy - 1, 1 } end -- where the flames stand
    list[#list + 1] = { x = sx, y = sy, R = R, col = col, peak = peak, flick = flick, seed = (sx * 7 + sy * 13) % 97,
      cells = cells, fire = FIRE[id] or false }
  end
  self.vlight = { key = W.light, world = W, list = list }
  return list
end

-- The light over the world view, drawn after the world and before markers and text.
function Render:lightPass(x0, y0, vw, vh)
  local W = self.game.world
  local gr = self:grade()
  local T = Render.T
  local cw, ch = vw + 1, vh + 1
  local K = 8 -- light texels per tile: fine enough for round pools, coarse enough to stay cheap
  if not self.lightCanvas or self.lightCanvas:getWidth() ~= cw * K or self.lightCanvas:getHeight() ~= ch * K then
    self.lightCanvas = Render.newCanvas(cw * K, ch * K)
    self.lightCanvas:setFilter("linear", "linear")
    self.lightShader = self.lightShader or love.graphics.newShader(LIGHT)
    local n = 128 -- one soft pool, white, its alpha falling from the middle
    local d = love.image.newImageData(n, n)
    d:mapPixel(function(x, y)
      local r = math.sqrt((x + 0.5 - n / 2) ^ 2 + (y + 0.5 - n / 2) ^ 2) / (n / 2)
      return 1, 1, 1, r < 1 and (1 - r) ^ 2.2 or 0
    end)
    self.pool = love.graphics.newImage(d)
    self.pool:setFilter("linear", "linear")
  end
  local f = self.game.frame
  local amb = gr.amb
  local dark = (amb[1] + amb[2] + amb[3]) / 3 < 0.6 -- a carried lamp only shows where it is dark
  local prevCanvas = love.graphics.getCanvas()
  local sx, sy, sw, sh = love.graphics.getScissor()
  love.graphics.setScissor()
  love.graphics.setCanvas({ self.lightCanvas, stencil = true })
  love.graphics.setShader()
  love.graphics.clear(amb[1] / 2, amb[2] / 2, amb[3] / 2, 1)
  love.graphics.setBlendMode("add", "alphamultiply")
  for _, s in ipairs(self:lightSources()) do
    local near = s.x >= x0 - s.R and s.x <= x0 + vw + s.R and s.y >= y0 - s.R and s.y <= y0 + vh + s.R
    if near and (s.col ~= LAMP or dark) then
      local k = s.peak
      if s.flick then k = k * (1 + 0.07 * math.sin(f * 0.13 + s.seed) + 0.05 * math.sin(f * 0.37 + s.seed * 2.1)
                                 + 0.03 * math.sin(f * 0.71 + s.seed * 3.3)) end
      -- The pool reaches only the tiles this light can see (and you have seen): walls stop it.
      love.graphics.stencil(function()
        for _, c in ipairs(s.cells) do
          if W:isSeen(c[1], c[2]) then love.graphics.rectangle("fill", (c[1] - x0) * K, (c[2] - y0) * K, K, K) end
        end
      end, "replace", 1)
      love.graphics.setStencilTest("greater", 0)
      love.graphics.setColor(s.col[1] * k / 2, s.col[2] * k / 2, s.col[3] * k / 2, 1)
      local size = s.R * 2 * K / 128
      love.graphics.draw(self.pool, (s.x + 0.5 - x0) * K, (s.y + 0.5 - y0) * K, 0, size, size, 64, 64)
      love.graphics.setStencilTest()
    end
  end
  love.graphics.setBlendMode("alpha")
  love.graphics.setCanvas(prevCanvas)
  if sx then love.graphics.setScissor(sx, sy, sw, sh) end
  local px, py = self:toScreen(x0, y0)
  local sh2 = self.lightShader
  sh2:send("steps", 22); sh2:send("centre", { PANEL_X / 2, CH / 2 }); sh2:send("halfv", { PANEL_X / 2, CH / 2 })
  sh2:send("vig", gr.vig)
  love.graphics.setShader(sh2)
  love.graphics.setColor(1, 1, 1, 1)
  sh2:send("glow", 0)
  love.graphics.setBlendMode("multiply", "premultiplied")
  love.graphics.draw(self.lightCanvas, px, py, 0, T / K, T / K)
  sh2:send("glow", 1)
  love.graphics.setBlendMode("add", "alphamultiply")
  love.graphics.draw(self.lightCanvas, px, py, 0, T / K, T / K)
  love.graphics.setBlendMode("alpha")
  love.graphics.setShader()
end

---------------------------------------------------------------------------
-- Shadows
---------------------------------------------------------------------------
local function shade(a, x, y, w, h) love.graphics.setColor(0, 0, 0, a); love.graphics.rectangle("fill", x, y, w, h) end

-- A soft oval at the foot of the tile at canvas (px, py): three rows on the art's 2 px grid.
function Render:dropShadow(px, py, w, a)
  local T = Render.T
  w = math.floor((w or 22) / 2) * 2
  a = a or 0.38
  local cx, y = px + T / 2, py + T - 5
  local sh = love.graphics.getShader()
  love.graphics.setShader()
  local w2 = math.floor(w * 0.36) * 2
  shade(a * 0.7, cx - w2 / 2, y - 2, w2, 2)
  shade(a, cx - w / 2, y, w, 2)
  shade(a * 0.7, cx - w2 / 2, y + 2, w2, 2)
  love.graphics.setShader(sh)
end

-- Dark bands where floor meets wall: deepest under a wall to the north, lighter beside one, a hairline above one
-- to the south; a corner darkens where only the diagonal is wall.
function Render:occlusion(x, y, px, py)
  local T = Render.T
  local function j(dx, dy) return self:joinsWall(x + dx, y + dy) end
  local n, w, e, s = j(0, -1), j(-1, 0), j(1, 0), j(0, 1)
  if not (n or w or e or s or j(-1, -1) or j(1, -1)) then return end
  local sh = love.graphics.getShader()
  love.graphics.setShader()
  if n then shade(0.42, px, py, T, 4); shade(0.22, px, py + 4, T, 4); shade(0.1, px, py + 8, T, 2) end
  if w then shade(0.3, px, py, 4, T); shade(0.13, px + 4, py, 2, T) end
  if e then shade(0.3, px + T - 4, py, 4, T); shade(0.13, px + T - 6, py, 2, T) end
  if s then shade(0.16, px, py + T - 2, T, 2) end
  if not n and not w and j(-1, -1) then shade(0.3, px, py, 4, 4); shade(0.14, px, py + 4, 2, 2) end
  if not n and not e and j(1, -1) then shade(0.3, px + T - 4, py, 4, 4); shade(0.14, px + T - 2, py + 4, 2, 2) end
  love.graphics.setShader(sh)
end

-- A wall face: its top edge catches the light, its foot falls into shadow.
function Render:faceShade(px, py)
  local T = Render.T
  local sh = love.graphics.getShader()
  love.graphics.setShader()
  love.graphics.setColor(1, 0.95, 0.85, 0.12); love.graphics.rectangle("fill", px, py, T, 2)
  shade(0.12, px, py + T - 10, T, 4); shade(0.26, px, py + T - 6, T, 4); shade(0.4, px, py + T - 2, T, 2)
  love.graphics.setShader(sh)
end

---------------------------------------------------------------------------
-- The floor
---------------------------------------------------------------------------
local function hash(x, y)
  local h = (x * 374761393 + y * 668265263) % 2147483647
  h = (h * 48271) % 2147483647
  return (h % 10007) / 10007
end
-- Broad patches of tone: smooth noise on a 5-tile lattice, -1 to 1.
function Render:floorTone(x, y)
  local gx, gy = x / 5, y / 5
  local ix, iy = math.floor(gx), math.floor(gy)
  local fx, fy = gx - ix, gy - iy
  fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
  local a, b = hash(ix, iy), hash(ix + 1, iy)
  local c, d = hash(ix, iy + 1), hash(ix + 1, iy + 1)
  return (U.lerp(U.lerp(a, b, fx), U.lerp(c, d, fx), fy)) * 2 - 1
end

local DECAL_GROUND = { floor = true, gravel = true, road = true, trail = true }
-- Now and then a crack, a stain or loose stones, on the art's 2 px grid.
function Render:floorDecal(id, x, y, px, py)
  if not DECAL_GROUND[id] then return end
  local h = math.floor(hash(x * 3 + 11, y * 5 + 7) * 1000)
  local kind = h % 19
  if kind > 2 then return end
  local T = Render.T
  local sh = love.graphics.getShader()
  love.graphics.setShader()
  local ox, oy = px + 4 + (h % 5) * 4, py + 4 + (math.floor(h / 5) % 5) * 4
  if kind == 0 then -- a crack: a zigzag of dark pixels
    local cx, cy = ox, oy
    for k = 1, 6 do
      shade(0.32, cx, cy, 2, 2)
      cx = cx + 2
      cy = cy + ((h + k * 3) % 3 == 0 and -2 or ((h + k) % 2 == 0 and 2 or 0))
    end
  elseif kind == 1 then -- a stain: a soft blot
    shade(0.1, ox - 2, oy, 12, 2); shade(0.14, ox - 4, oy + 2, 16, 4); shade(0.1, ox - 2, oy + 6, 12, 2)
  else -- loose stones: a few pebbles, lit on top
    for k = 0, 2 do
      local sx2, sy2 = ox + k * 6 - (k == 1 and 2 or 0), oy + (k % 2) * 4
      love.graphics.setColor(1, 1, 1, 0.08); love.graphics.rectangle("fill", sx2, sy2, 4, 2)
      shade(0.3, sx2, sy2 + 2, 4, 2)
    end
  end
  love.graphics.setShader(sh)
end

---------------------------------------------------------------------------
-- Air: embers, smoke and dust
---------------------------------------------------------------------------
function Render:atmosTick()
  local g = self.game
  local W = g.world
  self.motes = self.motes or {}
  local fresh = self.motesWorld ~= W
  if fresh then self.motes, self.motesWorld = {}, W end
  local motes = self.motes
  for k = #motes, 1, -1 do
    local m = motes[k]
    m.age = m.age + 1
    m.x = m.x + m.vx + math.sin((m.age + m.seed) * m.wob) * m.sway
    m.y = m.y + m.vy
    if m.age >= m.life then table.remove(motes, k) end
  end
  if #motes > 160 then return end
  local VW, VH = Render.VIEW_W, Render.VIEW_H
  local cx, cy = self.camx, self.camy
  local gr = self:grade()
  for _, s in ipairs(self:lightSources()) do
    if math.abs(s.x - cx) <= VW / 2 + 1 and math.abs(s.y - cy) <= VH / 2 + 2 and W:isSeen(s.x, s.y) then
      if s.fire then
        if love.math.random() < 0.16 then
          motes[#motes + 1] = { kind = "ember", x = s.x + 0.5 + (love.math.random() - 0.5) * 0.4, y = s.y + 0.15,
            vx = (love.math.random() - 0.5) * 0.004, vy = -0.018 - love.math.random() * 0.02, age = 0,
            life = 40 + love.math.random(50), seed = love.math.random(100), wob = 0.08 + love.math.random() * 0.06,
            sway = 0.006 }
        end
        if love.math.random() < 0.05 then
          motes[#motes + 1] = { kind = "smoke", x = s.x + 0.5 + (love.math.random() - 0.5) * 0.2, y = s.y - 0.1,
            vx = 0.002, vy = -0.008 - love.math.random() * 0.006, age = 0, life = 110 + love.math.random(60),
            seed = love.math.random(100), wob = 0.03, sway = 0.004 }
        end
      end
      if gr ~= GRADE.road and love.math.random() < 0.025 then -- dust turning in the light
        local a, r = love.math.random() * math.pi * 2, love.math.random() * s.R * 0.6
        motes[#motes + 1] = { kind = "dust", x = s.x + 0.5 + math.cos(a) * r, y = s.y + 0.5 + math.sin(a) * r,
          vx = (love.math.random() - 0.5) * 0.006, vy = (love.math.random() - 0.5) * 0.004, age = 0,
          life = 120 + love.math.random(120), seed = love.math.random(100), wob = 0.02, sway = 0.003 }
      end
    end
  end
  -- On the snowy roads: falling snow.
  if gr == GRADE.road and W.def.ground == "snow" then
    for _ = 1, fresh and 70 or (love.math.random() < 0.35 and 1 or 0) do -- arriving, it is already snowing
      motes[#motes + 1] = { kind = "snow", x = cx - VW / 2 + love.math.random() * (VW + 2),
        y = fresh and cy - VH / 2 + love.math.random() * VH or cy - VH / 2 - 1,
        vx = -0.01 - love.math.random() * 0.01, vy = 0.03 + love.math.random() * 0.025, age = 0,
        life = 400, seed = love.math.random(100), wob = 0.05, sway = 0.01 }
    end
  end
end

-- Smoke under the light (it is lit like the room); embers, dust and snow over it (they shine).
function Render:drawMotes(over)
  local motes = self.motes
  if not motes then return end
  local W = self.game.world
  love.graphics.setShader()
  if over then love.graphics.setBlendMode("add", "alphamultiply") end
  if over and self.pool then -- a flickering halo around every flame in sight
    local f = self.game.frame
    for _, s in ipairs(self:lightSources()) do
      if s.fire and W:isVisible(s.x, s.y) then
        local k = 0.2 * (1 + 0.15 * math.sin(f * 0.21 + s.seed) + 0.1 * math.sin(f * 0.53 + s.seed * 1.7))
        local px, py = self:toScreen(s.x + 0.5, s.y + 0.15)
        local size = 1.7 * 2 * Render.T / 128
        love.graphics.setColor(1, 0.62, 0.28, k)
        love.graphics.draw(self.pool, px, py, 0, size, size, 64, 64)
      end
    end
  end
  for _, m in ipairs(motes) do
    local tx, ty = math.floor(m.x), math.floor(m.y)
    if W:isSeen(tx, ty) or m.kind == "snow" then
      local px, py = self:toScreen(m.x, m.y)
      px, py = math.floor(px / 2) * 2, math.floor(py / 2) * 2
      local t = m.age / m.life
      if m.kind == "smoke" and not over then
        local a = 0.16 * (1 - t) * math.min(1, m.age / 15)
        local sz = 4 + math.floor(t * 4) * 2
        love.graphics.setColor(0.55, 0.52, 0.55, a)
        love.graphics.rectangle("fill", px - sz / 2, py - sz / 2, sz, sz)
      elseif over and m.kind == "ember" then
        local r, g, b = 1, 0.85 - t * 0.55, 0.45 - t * 0.4
        love.graphics.setColor(r, g, b, (1 - t) * 0.95)
        love.graphics.rectangle("fill", px, py, 2, 2)
      elseif over and m.kind == "dust" then
        local a = 0.22 * math.sin(t * math.pi)
        love.graphics.setColor(1, 0.92, 0.75, a)
        love.graphics.rectangle("fill", px, py, 2, 2)
      elseif over and m.kind == "snow" then
        love.graphics.setColor(0.85, 0.9, 1, 0.5)
        love.graphics.rectangle("fill", px, py, 2, 2)
      end
    end
  end
  love.graphics.setBlendMode("alpha")
end

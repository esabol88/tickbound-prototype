-- The lookout (modes/fortress.lua Fortress.lookout): the pass from the keep's roof, painted as pixel art at
-- 320 x 180 and shown at twice that, the scale of the world's 16 px art. Nothing here touches the game.
--
-- Far to near: the sky of the watch (dawn, midday, sunset, night), three ridges of mountains paling with
-- distance, the pass's own slopes, the wilderness beyond the first wall and the road north through it, then the
-- six walls coming toward you down the valley, and the keep's parapet you lean on. The run shows in it: a wall
-- the host has taken is broken and smoking with the host's tents behind it; a wall fought over is scorched; when
-- the host is two days off or less its column fills the road north. Clouds drift, birds cross, fires flicker,
-- the banner on the parapet moves in the wind.
local K = require("src.render.kit")
local Render = K.Render

local VW, VH, HZ = 320, 180, 64  -- the scene's size, and the horizon: where the valley floor meets the sky

local function hex(h)
  return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end
local function col(c, a) love.graphics.setColor(c[1], c[2], c[3], a or 1) end
local function rect(x, y, w, h) love.graphics.rectangle("fill", x, y, w, h) end

-- Each watch's sky, top to horizon, and its sun or moon: { x, y, radius, colour, halo }.
local SKY = {
  [0] = { stops = { "1d1b3a", "3a2f5c", "7a4a6e", "e67a84", "ebb85b" }, sun = { 250, 40, 7, "fff1a9", "ebb85b" },
          haze = "c88a7a", light = 0.85 }, -- dawn, the sun coming up over the eastern ridges
  [1] = { stops = { "24406a", "2f5a8a", "5d8fc0", "8fb8d8", "c8dce6" }, sun = { 120, 18, 6, "fff1a9", "fff1a9" },
          haze = "9ab4c8", light = 1.0 },
  [2] = { stops = { "2a1e44", "5a2450", "a23a52", "e67146", "ebb85b" }, sun = { 70, 42, 9, "fff1a9", "e67146" },
          haze = "b86a5a", light = 0.75 }, -- sunset over the western ridges
  [3] = { stops = { "07060f", "0c0a1c", "141130", "1d1b3a", "2a2942" }, sun = { 238, 26, 6, "e9e2cf", "59607e" },
          haze = "2a2942", light = 0.35 }, -- night: the moon and the stars
}

local function skyAt(sky, y)
  local n = #sky.stops
  local t = math.max(0, math.min(1, y / HZ)) * (n - 1)
  local i = math.min(n - 2, math.floor(t))
  return mix(hex(sky.stops[i + 1]), hex(sky.stops[i + 2]), t - i)
end

-- Half the width of the valley floor at row y (it widens toward you), and where each wall stands.
local function half(y) return 12 + (y - HZ) * 1.18 end
local WALL_Y = {}
for k = 1, 6 do WALL_Y[k] = math.floor(HZ + ((k / 6.5) ^ 1.6) * 100) end
local function wallH(k) return math.max(3, math.floor(2 + (WALL_Y[k] - HZ) * 0.13)) end

local function ridge(x, seed, amp, base)
  return base - amp * (0.5 + 0.28 * math.sin(x * 0.031 + seed) + 0.17 * math.sin(x * 0.083 + seed * 2.3)
    + 0.08 * math.sin(x * 0.21 + seed * 4.1) + 0.04 * math.sin(x * 0.53 + seed * 7.7))
end

-- The still part of the scene, painted once for each state of the run and watch.
function Render:vistaStatic(v)
  local sky = SKY[v.watch] or SKY[0]
  local horizon = skyAt(sky, HZ)
  local haze = hex(sky.haze)
  local L = sky.light
  love.graphics.clear(0, 0, 0, 1)
  for y = 0, VH - 1 do col(skyAt(sky, y)); rect(0, y, VW, 1) end
  if v.watch == 3 then -- stars, steady ones (the twinkling is drawn live)
    local r = love.math.newRandomGenerator(7)
    for _ = 1, 90 do
      local x, y = r:random(0, VW - 1), r:random(0, HZ - 8)
      col(hex("e9e2cf"), 0.3 + r:random() * 0.6); rect(x, y, 1, 1)
    end
  end
  local s = sky.sun -- the sun's glow, then the disc, stepped in rings
  for k = 4, 1, -1 do
    col(hex(s[5]), 0.08 * (5 - k)); love.graphics.circle("fill", s[1], s[2], s[3] + k * 4, 24)
  end
  col(hex(s[4])); love.graphics.circle("fill", s[1], s[2], s[3], 24)
  if v.watch == 3 then col(hex("141130")); love.graphics.circle("fill", s[1] + 3, s[2] - 1, s[3] - 1, 24) end
  -- Three ridges, far to near: each paler with distance, the farthest capped with snow.
  local ridges = {
    { seed = 1.3, amp = 30, base = HZ - 2, c = mix(hex("5a5478"), haze, 0.55), snow = 0.62 },
    { seed = 4.1, amp = 24, base = HZ + 2, c = mix(hex("3e3a5a"), haze, 0.35), snow = 0.8 },
    { seed = 8.7, amp = 14, base = HZ + 4, c = mix(hex("2e2a48"), haze, 0.18) },
  }
  for _, rg in ipairs(ridges) do
    for x = 0, VW - 1 do
      local top = math.floor(ridge(x, rg.seed, rg.amp, rg.base))
      local lit = (ridge(x + 1, rg.seed, rg.amp, rg.base) < ridge(x - 1, rg.seed, rg.amp, rg.base)) == (s[1] > 160)
      col(lit and mix(rg.c, hex(s[5]), 0.18 * L) or mix(rg.c, hex("1d1b2c"), 0.12))
      rect(x, top, 1, VH - top)
      if rg.snow and top < rg.base - rg.amp * rg.snow then
        local depth = math.floor((rg.base - rg.amp * rg.snow) - top)
        col(mix(hex("e9e2cf"), haze, 0.35), 0.9); rect(x, top, 1, math.min(depth, 4 + (x % 3)))
      end
    end
  end
  -- The pass's own slopes: rock rising either side of the valley, pines on them.
  -- Dark rock, so the valley and the sky between them hold the eye; crags and strata catch the light.
  local dark = (1 - L) * 0.7
  local rock = mix(mix(hex("2e2a40"), haze, 0.08), hex("07060f"), dark)
  local rockFar = mix(mix(hex("4a4155"), haze, 0.35), hex("07060f"), dark)
  local lit = mix(mix(hex("6f6e72"), hex(s[5]), 0.25), hex("07060f"), dark)
  local function slopeTop(x)
    local off = math.abs(x - 159.5) - 12
    return math.floor(HZ - math.max(0, off) * 0.24 - 3 * math.abs(math.sin(x * 0.07)) - 2 * math.sin(x * 0.23))
  end
  for x = 0, VW - 1 do
    local top = slopeTop(x)
    for y = top, VH - 1 do
      local t = math.max(0, math.min(1, (y - top) / 50))
      local c = mix(rockFar, rock, t)
      local band = math.sin(y * 0.55 + x * 0.06 * (x < 160 and 1 or -1)) + 0.6 * math.sin(x * 0.31 + y * 0.12)
      if band > 1.15 then c = mix(c, lit, 0.35 * (1 - t * 0.6)) elseif band < -1.2 then c = mix(c, hex("07060f"), 0.3) end
      col(c); rect(x, y, 1, 1)
    end
    col(lit); rect(x, top, 1, 1)
  end
  local r = love.math.newRandomGenerator(3)
  for _ = 1, 260 do -- pines on the slopes, smaller with distance
    local x, y = r:random(0, VW - 1), r:random(HZ - 30, VH - 1)
    local top = slopeTop(x)
    if y > top + 2 and math.abs(x - 159.5) > half(math.max(y, HZ)) + 2 then
      local sz = math.max(1, math.floor((y - HZ + 30) / 30))
      local c = mix(mix(hex("1e3a26"), haze, math.max(0, 0.5 - (y - HZ) / 120)), hex("07060f"), dark)
      col(c); rect(x - sz + 1, y - sz * 2, sz * 2 - 1, sz * 2)
      col(mix(c, hex("4f8a4a"), 0.4)); rect(x - sz + 1, y - sz * 2, 1, sz)
    end
  end
  -- The valley floor, the wilderness beyond the first wall, the road down the middle.
  for y = HZ, VH - 1 do
    local hw = half(y)
    local t = (y - HZ) / (VH - HZ)
    local ground = y < WALL_Y[1] and mix(hex("1e3a26"), haze, 0.5) or mix(mix(hex("6f7a4a"), haze, 0.45), hex("56642e"), t)
    col(mix(ground, hex("07060f"), dark)); rect(160 - hw, y, hw * 2, 1)
    local rw = 1 + (y - HZ) * 0.09
    col(mix(mix(mix(hex("8c8a86"), haze, 0.4), hex("6f6e72"), t), hex("07060f"), dark)); rect(160 - rw, y, rw * 2, 1)
  end
  for _ = 1, 120 do -- tufts and stones on the floor between the walls
    local y = r:random(WALL_Y[1] + 1, VH - 1)
    local hw = half(y)
    local x = 160 + (r:random() * 2 - 1) * hw
    col(mix(hex("4c5a29"), haze, 0.3)); rect(x, y, 1 + math.floor((y - HZ) / 50), 1)
  end
  for _ = 1, 50 do -- the wilderness: pines crowding the road north
    local y = r:random(HZ, WALL_Y[1] - 1)
    local x = 160 + (r:random() * 2 - 1) * half(y)
    if math.abs(x - 160) > 2 then col(mix(hex("12301e"), haze, 0.35)); rect(x, y - 1, 1, 2) end
  end
  -- The walls, far to near.
  local stone = hex("8c8a86")
  for k = 1, 6 do
    local y, h = WALL_Y[k], wallH(k)
    local hw = half(y) + 3
    local far = 1 - (y - HZ) / 100
    local c = mix(mix(stone, haze, far * 0.55), hex("1d1b2c"), (1 - L) * 0.5)
    local lost, scarred = k <= v.lost, k <= v.scarred
    if lost or scarred then c = mix(c, hex("2a2a36"), lost and 0.45 or 0.2) end
    col(mix(c, hex("181229"), 0.4)); rect(160 - hw, y - h + 1, hw * 2, h)            -- the face, in shadow
    col(c); rect(160 - hw, y - h, hw * 2, math.max(1, math.floor(h * 0.6)))           -- its lit upper courses
    col(mix(c, hex("fff1a9"), 0.25 * L)); rect(160 - hw, y - h, hw * 2, 1)            -- the wall walk's lip
    local m = math.max(1, math.floor(h * 0.5)) -- merlons standing up from the wall walk
    for x = 160 - hw, 160 + hw - m, m * 2 do
      col(c); rect(x, y - h - math.max(1, math.floor(h / 3)), m, math.max(1, math.floor(h / 3)))
      col(mix(c, hex("fff1a9"), 0.25 * L)); rect(x, y - h - math.max(1, math.floor(h / 3)), m, 1)
    end
    local gw, gh = 4 + h, math.floor(h * 1.7) -- the gatehouse
    col(c); rect(160 - gw / 2, y - gh, gw, gh)
    col(mix(c, hex("fff1a9"), 0.25 * L)); rect(160 - gw / 2, y - gh, gw, 1)
    col(hex("181229")); rect(160 - math.max(1, h / 3), y - math.floor(h * 0.7), math.max(2, h * 2 / 3), math.floor(h * 0.7))
    if lost then -- breached: gaps down to the ground, rubble spilled before them
      local rr = love.math.newRandomGenerator(k * 31)
      for _ = 1, 3 do
        local gx = 160 + (rr:random() * 2 - 1) * (hw - gw)
        local gwid = 2 + rr:random(0, h)
        col(mix(hex("6f7a4a"), haze, 0.4)); rect(gx, y - h, gwid, h)
        col(mix(c, hex("181229"), 0.2)); rect(gx - 1, y - 1, gwid + 2, 2)
      end
      for _ = 1, 4 + k do -- the host's tents on the ground behind it
        local ty = rr:random(k > 1 and WALL_Y[k - 1] + 2 or HZ + 1, y - h - 1)
        local tx = 160 + (rr:random() * 2 - 1) * half(ty) * 0.85
        local ts = math.max(1, math.floor((ty - HZ) / 22))
        col(mix(hex("7a2849"), haze, 0.3)); love.graphics.polygon("fill", tx - ts - 1, ty, tx + ts + 1, ty, tx, ty - ts - 1)
      end
    elseif scarred then
      local rr = love.math.newRandomGenerator(k * 17)
      for _ = 1, 3 do col(hex("2a2a36"), 0.6); rect(160 + (rr:random() * 2 - 1) * hw, y - h, 2 + h, h) end
    end
  end
  -- The keep's own parapet, the stones you lean on.
  local pc = mix(hex("6f6e72"), hex("1d1b2c"), (1 - L) * 0.6)
  col(hex("181229")); rect(0, 158, VW, VH - 158)
  for x = -6, VW, 40 do
    col(hex("181229")); rect(x - 1, 145, 28, 14)
    col(pc); rect(x, 146, 26, 13)
    col(mix(pc, hex("fff1a9"), 0.3 * L)); rect(x, 146, 26, 1)
    col(mix(pc, hex("181229"), 0.35)); rect(x + 20, 147, 6, 12)
  end
  col(pc); rect(0, 159, VW, VH - 159)
  col(mix(pc, hex("fff1a9"), 0.3 * L)); rect(0, 159, VW, 1)
  col(mix(pc, hex("181229"), 0.3))
  for y = 165, VH, 6 do rect(0, y, VW, 1) end
  for x = 0, VW, 18 do rect(x + (math.floor(x / 18) % 2) * 9, 160, 1, 20) end
end

-- What moves: clouds, birds, stars twinkling, smoke from taken walls, fires, the host on the road, the banner.
function Render:vistaLive(v, f)
  local sky = SKY[v.watch] or SKY[0]
  local haze = hex(sky.haze)
  local cloud = mix(hex("e9e2cf"), haze, 0.5)
  if v.watch == 3 then cloud = hex("2a2942") end
  for i = 1, 5 do
    local x = ((i * 83 + f * 0.04 * (0.6 + i * 0.15)) % (VW + 80)) - 60
    local y = 10 + (i * 37) % 36
    local w = 26 + (i * 13) % 20
    col(cloud, 0.55); rect(math.floor(x), y, w, 3); rect(math.floor(x) + 5, y - 2, w - 12, 2)
    col(mix(cloud, hex(sky.sun[5]), 0.4), 0.5); rect(math.floor(x) + 3, y + 3, w - 6, 1)
  end
  if v.watch == 3 then
    for i = 1, 12 do
      if (f + i * 37) % 90 < 12 then
        col(hex("fff1a9")); rect((i * 97) % VW, (i * 23) % (HZ - 10), 1, 1)
      end
    end
  else
    for i = 1, 3 do -- birds, wings up and down
      local x = ((f * 0.35 + i * 140) % (VW + 40)) - 20
      local y = 28 + i * 9 + math.sin(f * 0.02 + i) * 3
      col(hex("181229"), 0.8)
      if math.floor(f / 8 + i) % 2 == 0 then rect(x - 2, y - 1, 2, 1); rect(x + 1, y - 1, 2, 1); rect(x, y, 1, 1)
      else rect(x - 2, y, 2, 1); rect(x + 1, y, 2, 1); rect(x, y - 1, 1, 1) end
    end
  end
  local night = v.watch >= 2
  for k = 1, 6 do -- watch fires on the walls still held; smoke and the host's fires on those taken
    local y, h = WALL_Y[k], wallH(k)
    local hw = half(y)
    if k <= v.lost then
      for j = 1, 2 do
        local sx = 160 + (j == 1 and -0.5 or 0.4) * hw
        for p = 0, 7 do
          local age = (f * 0.25 + p * 6 + j * 13) % 48
          local px = sx + math.sin((age + j * 5) * 0.12) * 2 + age * 0.25
          col(mix(hex("6f6e72"), haze, 0.3), 0.5 * (1 - age / 48))
          local sz = 1 + math.floor(age / 14)
          rect(math.floor(px), math.floor(y - h - age * 0.8), sz, sz)
        end
      end
      local rr = love.math.newRandomGenerator(k * 31 + 5)
      for _ = 1, 3 + k do
        local ty = rr:random(k > 1 and WALL_Y[k - 1] + 2 or HZ + 1, y - h - 1)
        local tx = 160 + (rr:random() * 2 - 1) * half(ty) * 0.8
        col(hex(((f + tx) % 20 < 10) and "e67146" or "ebb85b"), night and 1 or 0.7); rect(tx, ty, 1, 1)
      end
    elseif night then
      for x = 160 - hw + 4, 160 + hw - 4, math.max(6, hw / 3) do
        col(hex(((f + x) % 24 < 12) and "ebb85b" or "e67146")); rect(math.floor(x), y - h - 1, 1, 1)
      end
    end
  end
  if v.near then -- the host on the road north: a dark column coming on, banners in it, its fires
    -- It comes on as far as the first wall still held: the walls it took are its own already.
    local held = math.min(v.lost + 1, 6)
    local front = WALL_Y[held] - wallH(held) - 3
    local back = held > 1 and WALL_Y[held - 1] + 1 or HZ + 1
    for i = 0, 80 do -- figures thick on the road and spilling either side of it, the column creeping on
      local d = ((i * 37 % 100) + f * 0.02) % 100 / 100
      local y = math.floor(back + d * math.max(1, front - back))
      local spread = half(y) * 0.75
      local x = math.floor(160 + math.sin(i * 2.3) * spread)
      col(hex("07060f")); rect(x, y - 1, 1, 2)
      if i % 13 == 0 then col(hex("402e2b")); rect(x, y - 4, 1, 3); col(hex("b74132")); rect(x + 1, y - 4, 1, 1) end
    end
    for i = 1, 14 do -- campfires across the wilderness
      local y = HZ + (i * 5) % math.max(2, WALL_Y[1] - HZ)
      local x = 160 + ((i * 53) % 100 / 50 - 1) * half(y) * 0.9
      col(hex(((f + i * 7) % 18 < 9) and "e67146" or "ebb85b"), night and 1 or 0.6); rect(math.floor(x), y, 1, 1)
    end
  end
  -- The house's banner on the parapet, moving in the wind.
  local bx = 286
  col(hex("402e2b")); rect(bx, 104, 2, 44)
  col(hex("ebb85b")); rect(bx, 102, 2, 2)
  for x = 0, 20 do
    local wave = math.floor(math.sin(f * 0.09 - x * 0.45) * 1.6 * (x / 20))
    local len = 22 - (x > 14 and (x - 14) or 0)
    col(hex("24505f")); rect(bx - 1 - x, 106 + wave, 1, len)
    col(hex("ebb85b")); rect(bx - 1 - x, 106 + wave, 1, 1); rect(bx - 1 - x, 106 + wave + len - 1, 1, 1)
    if x >= 6 and x <= 12 then col(hex("e9e2cf")); rect(bx - 1 - x, 112 + wave, 1, 9) end -- the pale tower
  end
end

function Render:drawVista(ui)
  local p = ui.prompt.p
  local v = p.vista or { lost = 0, scarred = 0, watch = 0 }
  local key = ("%d:%d:%d:%s"):format(v.lost, v.scarred, v.watch, tostring(v.near))
  if not self.vistaCanvas then
    self.vistaCanvas = love.graphics.newCanvas(VW, VH); self.vistaCanvas:setFilter("nearest", "nearest")
    self.vistaStill = love.graphics.newCanvas(VW, VH); self.vistaStill:setFilter("nearest", "nearest")
  end
  local prev = love.graphics.getCanvas()
  local sx, sy, sw, sh = love.graphics.getScissor()
  love.graphics.setScissor()
  love.graphics.setShader()
  if self.vistaKey ~= key then
    self.vistaKey = key
    love.graphics.setCanvas(self.vistaStill)
    self:vistaStatic(v)
  end
  love.graphics.setCanvas(self.vistaCanvas)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.vistaStill, 0, 0)
  self:vistaLive(v, (self.game and self.game.frame or 0) + (love.timer.getTime() * 60 % 100000))
  love.graphics.setCanvas(prev)
  if sx then love.graphics.setScissor(sx, sy, sw, sh) end
  local s = self.scale
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.vistaCanvas, self.ox, self.oy, 0, s * 2, s * 2)
  -- The caption on the parapet's stones, and the way back.
  local f = self.smallFont
  love.graphics.setFont(f)
  love.graphics.setColor(0.07, 0.05, 0.14, 0.72)
  love.graphics.rectangle("fill", self:wx(0), self:wy(324), K.CW * s, 36 * s)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.printf(self:coloured("{c1}" .. p.title .. "{white}   " .. p.text), self:wx(14), self:wy(329), (K.CW - 150) * s)
  local label = p.options[1] and p.options[1].label or "Go back"
  local r = { x = K.CW - 120, y = 330, w = 108, h = 18 }
  self.promptRects = { r }
  self:frame("chosen", r.x, r.y, r.w, r.h, true, 1)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.printf(self:coloured(label .. "  {quiet}Enter"), self:wx(r.x + 6), self:wy(r.y + 4), (r.w - 8) * s)
end

-- The siege's battlefield, from Erik's Outworks pack (art/outworks; its INTEGRATION.md and manifest.json): the
-- ground, a rampart per wall in view with its banners stirring, its braziers burning (flame, a pulsing glow, embers
-- rising), the wall's collapse when it falls, the host's three ranks of strips swaying below the front wall with
-- their torches lit, drifting fog, three depths of snow with a gust now and then, and the first grey light coming
-- up round by round toward dawn. Drawn in the board's space (1184 wide); the pack's 1536-wide art at one uniform
-- scale K. Display only.
local L = love.graphics

local Sc = {}
local K = 1184 / 1536
Sc.K = K
local ROOT = "art/outworks/"

local imgs = {}
local function image(path, nearest)
  if imgs[path] == nil then
    local ok, im = pcall(L.newImage, ROOT .. path)
    if ok then
      if nearest then im:setFilter("nearest", "nearest") else im:setFilter("linear", "linear") end
      imgs[path] = im
    else imgs[path] = false end
  end
  return imgs[path] or nil
end
Sc.image = image
local quads = {}
local function cell(path, i, w, h, im)
  local key = path .. "#" .. i
  if not quads[key] then quads[key] = L.newQuad(i * w, 0, w, h, im:getDimensions()) end
  return quads[key]
end

-- Where a wall's picture goes for a row of cards: its top, 88 board pixels above the cards' row (the pack's cards
-- stand 43 px below the rampart's top at its scale).
function Sc.wallTop(rowY) return rowY - 88 end

function Sc.ground(CW, CH)
  local im = image("environment/ground.png")
  if not im then return end
  L.setColor(1, 1, 1, 1)
  local h = im:getHeight() * K
  for y = 0, CH, h do L.draw(im, 0, y, 0, K, K) end
end

-- The braziers and banner rods, local to a wall's picture (manifest.scene.walls).
local BRAZIERS = { { 176, 86 }, { 176, 159 }, { 1361, 86 }, { 1361, 159 } }
local BANNERS = { { 66, 109 }, { 1424, 109 } }

local function fire(top, t, id, dawn)
  local flame, glow, ember = image("fx/flame.png"), image("fx/glow.png"), image("fx/ember.png")
  for i, b in ipairs(BRAZIERS) do
    local x, y = b[1] * K, top + b[2] * K
    local ph = id * 1.7 + i * 2.3
    if glow then -- behind the flame, a little above the bowl, breathing
      local d = 163 * K * (1 + 0.1 * math.sin(t * 3.1 + ph) + 0.04 * math.sin(t * 11 + ph))
      L.setBlendMode("add")
      local WA = require("art.siege3.watch") -- the watch's own warmth and reach for this round (art/siege3 brazier)
      local n = Sc.round or 1
      L.setColor(1, 1, 1, 0.42 + 0.12 * math.sin(t * 10 + ph) + 0.09 * math.sin(t * 17 + ph))
      if not WA.draw("watch_brazier_0" .. n, 0, x, y - 10 * K, K * 0.92 * d / (163 * K)) then
        L.setColor(1, 0.72, 0.4, 0.5 * (1 - 0.65 * dawn)); L.draw(glow, x, y - 10 * K, 0, d / 192, d / 192, 96, 96)
      end
      L.setBlendMode("alpha")
    end
    if flame then
      local f = math.floor(t * 14 + ph * 3) % 12
      L.setColor(1, 1, 1, 1)
      L.draw(flame, cell("fx/flame.png", f, 48, 64, flame), x, y, 0, 0.92 * K, 0.92 * K, 24, 60)
    end
    if ember then -- up to six sparks a bowl, each 1.4 s, drifting and fading
      for e = 1, 6 do
        local p = ((t + e * 0.233 + ph * 0.37) % 1.4) / 1.4
        local side = (e % 2 == 0) and 1 or -1
        local ex = x + side * (4 + e) * p * 2 + math.sin(t * 2 + e) * 3
        local ey = y - 22 * K - p * 70 * K
        L.setColor(1, 0.75, 0.4, math.sin(p * math.pi) * 0.9)
        L.draw(ember, ex, ey, 0, 0.8, 0.8, 2.5, 2.5)
      end
    end
  end
end

local function banners(top, t, id)
  local im = image("fx/banner.png")
  if not im then return end
  L.setColor(1, 1, 1, 1)
  for j, b in ipairs(BANNERS) do
    local f = math.floor(t * 5 + id * 5 + j * 7) % 16
    L.draw(im, cell("fx/banner.png", f, 56, 128, im), (b[1] - 5) * K, top + b[2] * K, 0, K, K)
  end
end

-- A wall in view. which: "front" or "rear" (two drawings of rampart, for variety); state: nil (standing),
-- { collapse = 0..1 } as it falls (the pack's 20 frames once), or "ruin" (the broken wall).
function Sc.wall(top, which, t, id, dawn, state)
  L.setColor(1, 1, 1, 1)
  if state == "ruin" then
    local im = image("environment/rampart_collapsed.png")
    if im then L.draw(im, 0, top, 0, K, K) end
    return
  end
  if type(state) == "table" and state.collapse then
    local f = math.min(19, math.floor(state.collapse * 20))
    local im = image(("collapse/fall_%02d.png"):format(f))
    if im then L.draw(im, 0, top, 0, K, K) end
    return
  end
  local im = image(which == "rear" and "environment/rampart_rear.png" or "environment/rampart_front.png")
  if im then L.draw(im, 0, top, 0, K, K) end
  banners(top, t, id)
  fire(top, t, id, dawn)
end

-- The host: the pack's three formations (far, middle, near) of three ranks each below the front wall, from the split
-- rows (manifest.horde; preview/effects.js rank and army): each rank's weapons, then its bodies, then flames on its
-- torches. Every rank breathes on its own (a slow drift and a ripple through the points); on the rally beat a wave
-- of raised weapons runs through them left to right and the ranks lift. lift: extra rise in board pixels (a wave
-- coming on, a wall falling); rallyAge: seconds since the rally began, or nil.
local AT = { far = 695, middle = 770, near = 845 }
local ORDER = { "far", "middle", "near" }
local TORCHES -- per formation, per rank: torch points (local to the strip)
local function torches()
  if TORCHES then return TORCHES end
  TORCHES = {}
  local ok, text = pcall(love.filesystem.read, ROOT .. "manifest.json")
  for _, name in ipairs(ORDER) do
    TORCHES[name] = {}
    local block = ok and text and text:match('"' .. name .. '"%s*:%s*{%s*"at".-"rows"%s*:%s*(%b[])')
    if block then
      for list in block:gmatch('"torches"%s*:%s*(%b[])') do
        local row = {}
        for x, y in list:gmatch("%[%s*(%d+)%s*,%s*(%d+)%s*%]") do row[#row + 1] = { tonumber(x), tonumber(y) } end
        TORCHES[name][#TORCHES[name] + 1] = row
      end
    end
  end
  return TORCHES
end
local SLICES = {}
local function slice(x)
  if not SLICES[x] then SLICES[x] = L.newQuad(x, 0, 16, 192, 2048, 192) end
  return SLICES[x]
end
local function clamp(v) return v < 0 and 0 or v > 1 and 1 or v end
local function rank(name, index, y, t, rallyAge, W)
  local flame = image("fx/flame.png")
  for j = 0, 2 do
    local arms, bodies = image(("horde/rows/%s_%d_arms.png"):format(name, j)), image(("horde/rows/%s_%d_bodies.png"):format(name, j))
    if not (arms and bodies) then return false end
    local n = index * 3 + j
    local phase = 0.83 * t + 0.67 * n
    local drift = math.floor(math.sin(phase) * 2 + math.cos(0.39 * t + n) * 1.8 + 0.5)
    local leader = rallyAge and (rallyAge * 1370 - 165 - 28 * n) or -1e9
    local function up(x)
      local a = math.cos(2 * math.pi * x / 2048 * 4 - phase) * 1.6
      local d = 1 - math.abs(x - leader) / 258
      return math.floor(a + (d > 0 and 13 * d ^ 1.45 or 0) + 0.5)
    end
    local origin = drift % 2048 - 2048
    L.setColor(1, 1, 1, 1)
    while origin < W do
      if origin + 2048 > 0 then
        for x = 0, 2047, 16 do
          if x + origin >= -16 and x + origin <= W then L.draw(arms, slice(x), origin + x, y - up(x + 8)) end
        end
        L.draw(bodies, origin, y)
        if flame then
          for k, p in ipairs(torches()[name][j + 1] or {}) do
            if origin + p[1] >= -42 and origin + p[1] <= W + 42 then
              local f = math.floor(t * 14 + p[1] + n * 3) % 12
              L.draw(flame, cell("fx/flame.png", f, 48, 64, flame), origin + p[1], y + p[2] - up(p[1]), 0, 0.34, 0.34, 24, 60)
            end
          end
        end
      end
      origin = origin + 2048
    end
  end
  return true
end
function Sc.horde(frontTop, t, lift, CW, rallyAge)
  local W = CW / K
  local wave = rallyAge and math.sin(math.pi * clamp(rallyAge / 2.5)) ^ 2 or 0
  L.push(); L.translate(0, frontTop); L.scale(K) -- the pack's own coordinates, the front wall's top at 360
  for i, name in ipairs(ORDER) do
    local y = AT[name] - 360 - (lift or 0) / K * (1 - 0.25 * (i - 1)) - wave * (22 - 3 * (i - 1))
    if not rank(name, i - 1, math.floor(y + 0.5), t, rallyAge, W) then
      local im = image("horde/" .. name .. ".png") -- (the whole strips, if the split rows are missing)
      if im then for x = 0, W, 2048 do L.draw(im, x, y) end end
    end
  end
  L.pop()
end

-- The mountains and the keep's gate behind the innermost wall (VI), anchored to that wall's top: they come into
-- view as the fight is pushed back to it (manifest.scene: mountains at (0,-820), the gate at (410,-622) 716 x 808,
-- wall VI at 64).
function Sc.keep(topVI)
  local m, g = image("environment/mountains.png"), image("environment/mountain_gate.png")
  L.setColor(1, 1, 1, 1)
  if m then L.draw(m, 0, topVI + (-820 - 64) * K, 0, K, K) end
  if g then L.draw(g, 410 * K, topVI + (-622 - 64) * K, 0, 716 * K / g:getWidth(), 808 * K / g:getHeight()) end
end

function Sc.dustCell(i) local im = image("fx/dust.png"); return im and cell("fx/dust.png", i, 128, 96, im) end

-- Dust off a breach (fx/dust.png, eight 128 x 96 cells at 10 a second, once), staggered along the broken wall,
-- then a haze of it hanging over the field and thinning: age, seconds since the wall began to fall.
function Sc.breachDust(top, age, CW)
  local dust, fog = image("fx/dust.png"), image("fx/fog.png")
  local base = top + 210 * K
  if dust then
    for k = 0, 9 do
      local t0 = 0.35 + (k % 5) * 0.11 + math.floor(k / 5) * 0.5
      local f = math.floor((age - t0) * 10)
      if f >= 0 and f < 8 then
        local x = (230 + ((k * 397) % 1080)) * K
        L.setColor(1, 1, 1, 0.9)
        L.draw(dust, cell("fx/dust.png", f, 128, 96, dust), x, base - (age - t0) * 12, 0, 1.5 * K, 1.5 * K, 64, 89)
      end
    end
  end
  if fog and age > 0.5 then
    local a = math.sin(math.pi * clamp((age - 0.5) / 2.9)) * 0.55
    L.setColor(0.78, 0.74, 0.7, a)
    local w = 1024 * K
    for band = 0, 1 do
      local y = base - 120 * K - (age - 0.5) * 22 - band * 60
      local x0 = ((age * (band == 0 and 14 or -10)) % w) - w
      for x = x0, CW, w do L.draw(fog, x, y, 0, K, K * 1.4) end
    end
  end
end

-- Fog bands (manifest.fx.fog), local to the front wall: the first behind the lower wall, the others low in front.
local FOG = { { 284, 7, 0.17 }, { 579, -11, 0.22 }, { 754, 16, 0.10 } }
function Sc.fog(frontTop, t, band, CW)
  local im = image("fx/fog.png")
  if not im then return end
  local f = FOG[band]
  local w = 1024 * K
  local y = frontTop + (f[1] - 360) * K
  local x0 = (t * f[2]) % w - w
  L.setColor(1, 1, 1, f[3])
  for x = x0, CW, w do L.draw(im, x, y, 0, K, K) end
end

-- The first grey light: the pack's gradient over the field with Screen blending, its strength by round (eased).
Sc.DAWN = { 0, 0.035, 0.10, 0.21, 0.40, 0.68, 1 }
function Sc.dawn(a, x, y, w, h)
  if a <= 0.001 then return end
  local im = image("fx/dawn.png")
  if not im then return end
  L.setBlendMode("screen", "premultiplied")
  L.setColor(a, a, a, a)
  L.draw(im, x, y, 0, w / im:getWidth(), h / im:getHeight())
  L.setBlendMode("alpha")
end

-- Snow in three depths (manifest.fx.snow), wrapping at the edges, with a smooth gust every 19 s for 3.2 s; the
-- wind is integrated into the drift, so a gust never snaps back.
local SNOW = { { 195, 1.6, 23, 0.57 }, { 109, 2.5, 46, 0.71 }, { 42, 3.8, 84, 0.79 } }
local function hash(n) local x = math.sin(n * 12.9898) * 43758.5453; return x - math.floor(x) end
local function wind(t)
  local P, D, A = 19, 3.2, 70 -- period, gust length, extra drift at the gust's height (px/s)
  local full = math.floor(t / P)
  local tt = t - full * P
  local g = A * D / 2
  local part = tt < D and A * (tt / 2 - D / (4 * math.pi) * math.sin(2 * math.pi * tt / D)) or g
  return 9 * t + full * g + part
end
function Sc.snow(t, x0, y0, w, h)
  local wd = wind(t)
  for li, l in ipairs(SNOW) do
    L.setColor(0.93, 0.95, 1, l[4])
    local depth = 0.5 + 0.35 * li
    for i = 1, l[1] do
      local sx, sy = hash(i * 3.1 + li * 101), hash(i * 7.7 + li * 57)
      local x = (sx * w + wd * depth + math.sin(t * 0.8 + i) * 6) % w
      local y = (sy * h + t * l[3]) % h
      local s = l[2] * K
      L.rectangle("fill", x0 + x, y0 + y, s, s)
    end
  end
end

return Sc

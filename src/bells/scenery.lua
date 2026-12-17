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
      L.setColor(1, 0.72, 0.4, 0.5 * (1 - 0.65 * dawn))
      L.draw(glow, x, y - 10 * K, 0, d / 192, d / 192, 96, 96)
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

-- The host's three ranks below the front wall (manifest.horde), wrapped across the width, each swaying slowly on
-- its own; small flames on the torches the strips carry. lift: the ranks surge up when a wave comes on.
local HORDE = { { "far", 695, 0.0 }, { "middle", 770, 0.37 }, { "near", 845, 0.71 } }
local TORCHES -- from the manifest: per strip, torch points (local)
local function torches()
  if TORCHES then return TORCHES end
  TORCHES = { far = {}, middle = {}, near = {} }
  local ok, text = pcall(love.filesystem.read, ROOT .. "manifest.json")
  if ok and text then
    for name in pairs(TORCHES) do
      local block = text:match('"' .. name .. '"%s*:%s*{%s*"at".-"rows"%s*:%s*(%b[])')
      if block then for x, y in block:gmatch("%[%s*(%d+)%s*,%s*(%d+)%s*%]") do TORCHES[name][#TORCHES[name] + 1] = { tonumber(x), tonumber(y) } end end
    end
  end
  return TORCHES
end
function Sc.horde(frontTop, t, lift, CW)
  local flame = image("fx/flame.png")
  local tw = 2048 * K
  for i, h in ipairs(HORDE) do
    local im = image("horde/" .. h[1] .. ".png")
    if im then
      local y = frontTop + (h[2] - 360) * K - (lift or 0) * (1 - 0.25 * (i - 1)) + math.sin(t * 0.9 + i) * 0.8
      local x0 = -((h[3] * tw + t * (1.5 + i * 0.6) + math.sin(t * 0.35 + i * 1.3) * 4) % tw)
      L.setColor(1, 1, 1, 1)
      for x = x0, CW, tw do
        L.draw(im, x, y, 0, K, K)
        if flame then
          for j, p in ipairs(torches()[h[1]]) do
            local f = math.floor(t * 14 + j * 5 + i * 3) % 12
            L.draw(flame, cell("fx/flame.png", f, 48, 64, flame), x + p[1] * K, y + p[2] * K, 0, 0.34 * K, 0.34 * K, 24, 60)
          end
        end
      end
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

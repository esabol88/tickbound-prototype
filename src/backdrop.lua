-- A full-window picture (the cutscene, the start menu's backdrop) that never crops: the picture is drawn whole,
-- fitted inside the window (on a 16:9 window it exactly covers the game's canvas, so the menu lines up with
-- it), and any spare room at the sides (an ultrawide window) or above and below (a tall one) is filled with
-- the same picture blurred and darkened, covering the window. The fitted picture's edges fade into the fill,
-- so there is no seam.
local Backdrop = {}

local SMALL_W, SMALL_H = 48, 27 -- the blur: drawn this small, softened once more, then scaled up smoothly
local SOFT_W, SOFT_H = 192, 108
local FADE = 0.06               -- the fitted picture's fade at an edge that meets the fill, as part of its size

local small, soft, mesh

-- The fitted rectangle for a picture iw x ih in a window W x H.
function Backdrop.fit(iw, ih, W, H)
  local k = math.min(W / iw, H / ih)
  local w, h = iw * k, ih * k
  return (W - w) / 2, (H - h) / 2, w, h, k
end

-- A mesh for the picture with its sides (or top and bottom) fading to clear.
local function fadedMesh(across)
  local v = {}
  local stops = { { 0, 0 }, { FADE, 1 }, { 1 - FADE, 1 }, { 1, 0 } }
  for _, st in ipairs(stops) do
    local t, a = st[1], st[2]
    if across then
      v[#v + 1] = { t, 0, t, 0, 1, 1, 1, a }; v[#v + 1] = { t, 1, t, 1, 1, 1, 1, a }
    else
      v[#v + 1] = { 0, t, 0, t, 1, 1, 1, a }; v[#v + 1] = { 1, t, 1, t, 1, 1, 1, a }
    end
  end
  return love.graphics.newMesh(v, "strip", "static")
end

-- Draw `img` (an Image, Canvas or Video) as the window's backdrop, at alpha a. rect: where the whole picture
-- goes ({ x, y, w, h }, window pixels); default, fitted inside the window.
function Backdrop.draw(img, a, rect)
  a = a or 1
  local W, H = love.graphics.getDimensions()
  local iw, ih = img:getDimensions()
  local x, y, w, h
  if rect then x, y, w, h = rect[1], rect[2], rect[3], rect[4]
  else x, y, w, h = Backdrop.fit(iw, ih, W, H) end
  local spare = x > 1 or y > 1
  if not spare then
    love.graphics.setColor(1, 1, 1, a)
    love.graphics.draw(img, x, y, 0, w / iw, h / ih)
    return
  end
  -- The fill: the picture tiny, then scaled up to cover the window, which blurs it; darkened.
  small = small or love.graphics.newCanvas(SMALL_W, SMALL_H)
  small:setFilter("linear", "linear")
  love.graphics.push("all")
  love.graphics.setCanvas(small)
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, 0, 0, 0, SMALL_W / iw, SMALL_H / ih)
  love.graphics.pop()
  -- Soften: the tiny picture drawn 3 x 3 times, a little apart, into a larger canvas (a box blur), so the
  -- final scale-up shows no blocks.
  soft = soft or love.graphics.newCanvas(SOFT_W, SOFT_H)
  soft:setFilter("linear", "linear")
  love.graphics.push("all")
  love.graphics.setCanvas(soft)
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setBlendMode("add")
  local sk = SOFT_W / SMALL_W
  love.graphics.setColor(1 / 9, 1 / 9, 1 / 9, 1)
  for dy = -1, 1 do for dx = -1, 1 do love.graphics.draw(small, dx * sk * 0.8, dy * sk * 0.8, 0, sk, sk) end end
  love.graphics.pop()
  local k = math.max(W / SOFT_W, H / SOFT_H) * 1.1
  love.graphics.setColor(0.42, 0.40, 0.48, a)
  love.graphics.draw(soft, W / 2, H / 2, 0, k, k, SOFT_W / 2, SOFT_H / 2)
  -- The picture itself, its meeting edges fading into the fill.
  local across = x > 1
  mesh = mesh or {}
  local m = mesh[across] or fadedMesh(across)
  mesh[across] = m
  m:setTexture(img)
  love.graphics.setColor(1, 1, 1, a)
  love.graphics.draw(m, x, y, 0, w, h)
end

return Backdrop

-- Art round 8 for the keep's screens (art/keep8ui, art/keepmap, art/siege8): drawn on a 1920 x 1080 canvas at
-- two thirds, inside the keep's 1280 x 720 overlay (src/houseview.lua H.paint). Text stays in overlay space, set
-- by the caller's own text function so it keeps the game's fonts sharp.
local U = {}
local L = love.graphics
U.S = 2 / 3
U.ui = require("art.keep8ui.keep8ui")
U.map = require("art.keepmap.keepmap")
U.icon = U.ui.configure().layout.icons
U.map.configure()
-- draw art in canvas space
function U.art(fn) L.push(); L.scale(U.S); L.setColor(1, 1, 1); fn(); L.pop() end
-- additive frames (the packs' notes name them)
function U.add(fn) local a, b = L.getBlendMode(); L.setBlendMode("add", "alphamultiply"); fn(); L.setBlendMode(a, b) end
-- a portrait cropped to a circle, in canvas space
local portraits = {}
function U.portrait(path, x, y, size)
  local img = portraits[path]
  if img == nil then
    img = love.filesystem.getInfo(path) and L.newImage(path) or false
    if img then img:setFilter("linear", "linear") end
    portraits[path] = img
  end
  if not img then return false end
  L.stencil(function() L.circle("fill", x + size / 2, y + size / 2, size / 2) end, "replace", 1)
  L.setStencilTest("greater", 0)
  local w, h = img:getDimensions(); local k = size / math.min(w, h)
  L.draw(img, x + (size - w * k) / 2, y + (size - h * k) / 2, 0, k, k)
  L.setStencilTest()
  return true
end
-- the pointer in canvas space
function U.mouse(view)
  local mx, my = love.mouse.getPosition()
  local s = view.scale / 2
  return (mx - view.ox) / s / U.S, (my - view.oy) / s / U.S
end
function U.inside(x, y, b, ox, oy) ox, oy = ox or 0, oy or 0; return x >= ox + b[1] and x < ox + b[1] + b[3] and y >= oy + b[2] and y < oy + b[2] + b[4] end
-- text in a canvas box: text(t, x, y, size, colour, width, align) is the caller's (overlay space)
function U.boxText(text, t, b, ox, oy, size, colour, align, top)
  local S = U.S
  local x, y, w, h = (ox + b[1]) * S, (oy + b[2]) * S, b[3] * S, b[4] * S
  local f = love.graphics.getFont()
  local yy = top and y or y + (h - size * 1.25) / 2
  text(t, x, yy, size, colour, w, align or "center")
end
return U

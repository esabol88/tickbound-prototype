-- Interface pieces, popups and the start menu. src/render.lua requires this file, which adds its
-- methods to Render and shares the core's locals through src.render.kit.
local K = require("src.render.kit")
local Render = K.Render
local U, R, CW, CH, NIGHT, rgb, setLit = K.U, K.R, K.CW, K.CH, K.NIGHT, K.rgb, K.setLit
local Backdrop = require("src.backdrop")

-- Frames from art/ui16/frames.png (tools/drawframes16.py), in the "gilded night" look: a box in the sheet (x, y, w,
-- h in pixels) with corners k pixels square, drawn stretched to any size over a fill that darkens from top to
-- bottom. The corners keep their pixels; the edges and the middle stretch. One pixel of the art is one canvas pixel.
-- chosen is drawn in code (Render:sheen): a band of gold light that fades to the right.
local FRAMES = {
  window = { 0, 0, 32, 32, k = 8, top = { 36, 30, 56 }, bottom = { 14, 12, 26 }, a = 0.95 },  -- popups, windows
  panel = { 32, 0, 32, 32, k = 6, top = { 28, 23, 44 }, bottom = { 13, 11, 23 }, a = 1 },     -- the side panel
  row = { 64, 0, 12, 12, k = 4, top = { 30, 25, 46 }, bottom = { 19, 16, 32 }, a = 0.9 },     -- an option, a button
  gilt = { 64, 0, 12, 12, k = 4, top = { 60, 44, 40 }, bottom = { 32, 24, 34 }, a = 1, rule = true }, -- a lit slot
}
local GOLD_RGB = { 0.92, 0.72, 0.36 }

-- A rectangle in window space filled with a gradient: c1 to c2 (r, g, b, a in 0-1), top to bottom, or left to
-- right when across.
function Render:gradRect(X, Y, W, H, c1, c2, across)
  self.gradMesh = self.gradMesh or love.graphics.newMesh(4, "fan", "stream")
  local a, b = c1, c2
  local v = across and {
    { X, Y, 0, 0, a[1], a[2], a[3], a[4] }, { X + W, Y, 1, 0, b[1], b[2], b[3], b[4] },
    { X + W, Y + H, 1, 1, b[1], b[2], b[3], b[4] }, { X, Y + H, 0, 1, a[1], a[2], a[3], a[4] } } or {
    { X, Y, 0, 0, a[1], a[2], a[3], a[4] }, { X + W, Y, 1, 0, a[1], a[2], a[3], a[4] },
    { X + W, Y + H, 1, 1, b[1], b[2], b[3], b[4] }, { X, Y + H, 0, 1, b[1], b[2], b[3], b[4] } }
  self.gradMesh:setVertices(v)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.gradMesh)
end

-- The chosen option, in window space: a band of gold light strongest at the left and fading to nothing at the
-- right, hairlines of gold above and below that fade the same way, and a bright bar at the left end.
function Render:sheen(X, Y, W, H, alpha, u)
  alpha, u = alpha or 1, u or self.scale
  local g = GOLD_RGB
  self:gradRect(X, Y, W, H, { 0.10, 0.07, 0.10, 0.55 * alpha }, { 0.10, 0.07, 0.10, 0 }, true)
  self:gradRect(X, Y, W, H, { g[1], g[2], g[3], 0.34 * alpha }, { g[1], g[2], g[3], 0 }, true)
  self:gradRect(X, Y, W, u, { 1, 0.95, 0.66, 0.95 * alpha }, { g[1], g[2], g[3], 0 }, true)
  self:gradRect(X, Y + H - u, W, u, { g[1], g[2], g[3], 0.8 * alpha }, { g[1], g[2], g[3], 0 }, true)
  love.graphics.setColor(1, 0.95, 0.66, alpha)
  love.graphics.rectangle("fill", X, Y, u, H)
end

-- A small gold diamond centred at window (X, Y), r window pixels from centre to point.
function Render:diamond(X, Y, r, alpha)
  love.graphics.setColor(0.09, 0.07, 0.16, alpha or 1)
  love.graphics.polygon("fill", X, Y - r - 1, X + r + 1, Y, X, Y + r + 1, X - r - 1, Y)
  love.graphics.setColor(GOLD_RGB[1], GOLD_RGB[2], GOLD_RGB[3], alpha or 1)
  love.graphics.polygon("fill", X, Y - r, X + r, Y, X, Y + r, X - r, Y)
  love.graphics.setColor(1, 0.95, 0.66, alpha or 1)
  love.graphics.polygon("fill", X, Y - r, X + r * 0.5, Y - r * 0.5, X, Y, X - r * 0.5, Y - r * 0.5)
end

function Render:guiQuad(sx, sy, sw, sh)
  if not self.gui then self.gui = love.graphics.newImage("art/ui16/frames.png") end
  local key = sx .. ":" .. sy .. ":" .. sw .. ":" .. sh
  self.guiQuads = self.guiQuads or {}
  local q = self.guiQuads[key]
  if not q then q = love.graphics.newQuad(sx, sy, sw, sh, self.gui:getDimensions()); self.guiQuads[key] = q end
  return q
end

-- A frame at canvas (x, y), w x h canvas pixels. screen: draw in window space (over the canvas, with text);
-- otherwise into the canvas.
function Render:frame(style, x, y, w, h, screen, alpha)
  local u = screen and self.scale or 1
  local X, Y = screen and self:wx(x) or x, screen and self:wy(y) or y
  local Wd, Ht = w * u, h * u
  if style == "chosen" then return self:sheen(X, Y, Wd, Ht, alpha, u) end
  local f = FRAMES[style]
  local sx, sy, sw, sh, k = f[1], f[2], f[3], f[4], f.k
  local ku = k * u
  local A = (alpha or 1) * f.a
  self:gradRect(X + u, Y + u, Wd - 2 * u, Ht - 2 * u, { f.top[1] / 255, f.top[2] / 255, f.top[3] / 255, A },
    { f.bottom[1] / 255, f.bottom[2] / 255, f.bottom[3] / 255, A })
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
  if f.rule then -- a gilt slot: a gold rule inside the hairline
    love.graphics.setColor(GOLD_RGB[1], GOLD_RGB[2], GOLD_RGB[3], alpha or 1)
    love.graphics.setLineWidth(u)
    love.graphics.rectangle("line", X + 1.5 * u, Y + 1.5 * u, Wd - 3 * u, Ht - 3 * u)
    love.graphics.setLineWidth(1)
  end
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
  return (sy - self:wy(y)) / self.scale -- the height the lines took, in canvas pixels
end

-- The height Render:lines would take, without drawing.
function Render:linesHeight(list, w)
  local lh = self.font:getHeight() * self.font:getLineHeight()
  local h = 0
  for _, l in ipairs(list) do
    if l == "" then h = h + lh * 0.6
    else
      local _, wrapped = self.font:getWrap((l:gsub("{%w+}", "")), w * self.scale)
      h = h + #wrapped * lh
    end
  end
  return h / self.scale
end

---------------------------------------------------------------------------
-- Interface pieces shared by the start menu and popups
---------------------------------------------------------------------------
-- A tile drawn in window space at canvas (cx, cy), `size` canvas pixels square. outline: a figure's edge.
function Render:screenTile(t, cx, cy, size, frame, flip, outline, alpha, noAbove)
  if Render.HD and t.hd then t = t.hd; if t.size == 16 then outline = false end end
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
  self:capsPrint(font, text, self:wx(cx - tw / 2), self:wy(y))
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
-- The start menu: the last scene of the opening cutscene (art/intro/menu.jpg, src/intro.lua), the host's camp under
-- the painted SCYLD title, with the menu centred beneath it on a band of night; the chosen entry in a framed card;
-- key hints and gold corners. Without that art it falls back to the older painting (tools/drawtitle.py) with its
-- flickering braziers and the wordmark on the left.
local BRAZIERS = { { 303, 262 }, { 381, 250 }, { 455, 252 }, { 536, 248 }, { 545, 160 }, { 617, 176 } }
local GOLD, GOLD_DARK, CREAM = { 0.92, 0.72, 0.36 }, { 0.46, 0.25, 0.20 }, { 0.93, 0.88, 0.76 }

function Render:titleArt()
  if not self.title then
    local function img(path) local i = love.graphics.newImage(path); i:setFilter("nearest", "nearest"); return i end
    self.title = { backdrop = img("art/title/backdrop.png"), wordmark = img("art/title/wordmark.png"),
                   icons = img("art/title/icons.png") }
    self.title.quad = love.graphics.newQuad(0, 0, 12, 12, self.title.icons:getDimensions())
    if love.filesystem.getInfo("art/intro/menu.jpg") then -- the opening cutscene's last scene (src/intro.lua)
      self.title.film = love.graphics.newImage("art/intro/menu.jpg")
      self.title.film:setFilter("linear", "linear")
    end
  end
  return self.title
end

-- The menu's icons, drawn as smooth gold line art at the window's resolution (no pixels): a 12 x 12 box at
-- canvas (x, y). continue: a banner on its pole; campaign: a tower; chronicle: an open book; tests: crossed
-- swords; quit: an arched door; back: an arrow; test: a diamond.
function Render:titleIcon(name, x, y, bright)
  local s = self.scale
  local function P(px, py) return self:wx(x + px), self:wy(y + py) end
  local function line(...)
    local pts, out = { ... }, {}
    for i = 1, #pts, 2 do local a, b = P(pts[i], pts[i + 1]); out[#out + 1] = a; out[#out + 1] = b end
    love.graphics.line(out)
  end
  love.graphics.push("all")
  love.graphics.setLineStyle("smooth"); love.graphics.setLineJoin("miter")
  love.graphics.setLineWidth(math.max(1, s * 0.85))
  local g = bright and { 1, 0.88, 0.58 } or GOLD
  -- a soft dark halo first, so the line reads over any picture
  for pass = 1, 2 do
    if pass == 1 then love.graphics.setColor(0.05, 0.03, 0.08, 0.55); love.graphics.setLineWidth(math.max(2, s * 2.2))
    else love.graphics.setColor(g[1], g[2], g[3], 1); love.graphics.setLineWidth(math.max(1, s * 0.85)) end
    if name == "continue" then
      line(2, 12, 2, 0.5)                                   -- the pole
      line(2, 1.5, 10.5, 1.5, 8.5, 4.5, 10.5, 7.5, 2, 7.5)  -- the banner, swallowtailed
    elseif name == "campaign" then
      line(2, 11.5, 2, 2, 4, 2, 4, 4, 5.25, 4, 5.25, 2, 6.75, 2, 6.75, 4, 8, 4, 8, 2, 10, 2, 10, 11.5, 2, 11.5)
      line(4.6, 11.5, 4.6, 8.5)
      local cx, cy = P(6, 8.5); love.graphics.arc("line", "open", cx, cy, 1.4 * s, math.pi, 2 * math.pi)
      line(7.4, 8.5, 7.4, 11.5)
    elseif name == "chronicle" then
      line(6, 3, 6, 11)
      line(6, 3, 4, 2, 0.8, 2.4, 0.8, 10.4, 4, 10, 6, 11)
      line(6, 3, 8, 2, 11.2, 2.4, 11.2, 10.4, 8, 10, 6, 11)
      line(2.4, 4.6, 4.6, 4.4); line(2.4, 6.6, 4.6, 6.4); line(7.4, 4.4, 9.6, 4.6); line(7.4, 6.4, 9.6, 6.6)
    elseif name == "tests" then
      line(1.5, 1.5, 9, 9); line(10.5, 1.5, 3, 9)            -- the blades
      line(6.8, 10.4, 10.4, 6.8); line(1.6, 6.8, 5.2, 10.4)  -- the guards
      line(9, 9, 11, 11); line(3, 9, 1, 11)                  -- the grips
    elseif name == "quit" then
      line(2.5, 11.5, 2.5, 5)
      local cx, cy = P(6, 5); love.graphics.arc("line", "open", cx, cy, 3.5 * s, math.pi, 2 * math.pi)
      line(9.5, 5, 9.5, 11.5); line(1, 11.5, 11, 11.5)
      local kx, ky = P(7.8, 8.2); love.graphics.circle("fill", kx, ky, 0.7 * s)
    elseif name == "back" then
      line(10.5, 6, 2, 6); line(5.5, 2.5, 2, 6, 5.5, 9.5)
    else
      line(6, 1.5, 10.5, 6, 6, 10.5, 1.5, 6, 6, 1.5)
      local cx, cy = P(6, 6); love.graphics.circle("fill", cx, cy, 1.1 * s)
    end
  end
  love.graphics.pop()
end

-- A gold corner ornament: two arms, a diamond at the corner and a short inner tick. (sx, sy) = which way the arms run.
function Render:titleCorner(x, y, sx, sy)
  local s = self.scale
  local function px(ax, ay, w, h)
    love.graphics.rectangle("fill", self:wx(math.min(ax, ax + w)), self:wy(math.min(ay, ay + h)), math.abs(w) * s, math.abs(h) * s)
  end
  love.graphics.setColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
  px(x, y, 28 * sx, sy); px(x, y, sx, 28 * sy)
  px(x + 3 * sx, y + 3 * sy, 10 * sx, sy); px(x + 3 * sx, y + 3 * sy, sx, 10 * sy)
  px(x - sx, y - sy, 3 * sx, 3 * sy)
  px(x + 28 * sx, y - sy, 2 * sx, 3 * sy); px(x - sx, y + 28 * sy, 3 * sx, 2 * sy)
end

function Render:drawTitle(ui)
  local s, P = self.scale, self.P
  local A = self:titleArt()
  local menu = ui.titleMenu or {}
  local sel = ui.titleSel or 1
  local f = self.game.frame
  local W, H = love.graphics.getDimensions()
  -- Fading in after the opening cutscene (main.lua sets titleIn to 0 when it ends).
  local fadeIn = 1
  if self.titleIn then
    self.titleIn = self.titleIn + love.timer.getDelta()
    fadeIn = math.min(1, self.titleIn / 0.6)
    if fadeIn >= 1 then self.titleIn = nil end
  end
  love.graphics.setColor(NIGHT[1], NIGHT[2], NIGHT[3], 1)
  love.graphics.rectangle("fill", 0, 0, W, H)
  local x0, y = 46, 124
  if A.film then
    -- The last scene of the opening cutscene (src/intro.lua): the host's camp under the SCYLD title, covering the
    -- window. The menu stands centred under the title, on a soft band of night.
    -- The picture is pinned to the canvas, so the menu always sits under the title; a wider or taller window
    -- shows a blurred fill beyond it (src/backdrop.lua), never a crop.
    Backdrop.draw(A.film, 1, { self:wx(0), self:wy(0), CW * s, CH * s })
    -- The band of night behind the menu: strongest in the middle, fading out to the sides and in at the top.
    local band, top, ramp = 330, 112, 24
    local v = {}
    for i = 0, 32 do
      local u = i / 32
      local a = 0.78 * math.sin(math.pi * u) ^ 1.3 * fadeIn
      local bx = self:wx(CW / 2 - band / 2 + u * band)
      v[#v + 1] = { bx, self:wy(top), 0, 0, 0x10 / 255, 0x0c / 255, 0x1c / 255, 0 }
      v[#v + 1] = { bx, self:wy(top + ramp), 0, 0, 0x10 / 255, 0x0c / 255, 0x1c / 255, a }
      v[#v + 1] = { bx, self:wy(CH), 0, 0, 0x10 / 255, 0x0c / 255, 0x1c / 255, a }
    end
    local map = {}
    for i = 0, 31 do
      local a, b = i * 3 + 1, i * 3 + 4
      for _, q in ipairs({ { a, b, a + 1 }, { b, b + 1, a + 1 }, { a + 1, b + 1, a + 2 }, { b + 1, b + 2, a + 2 } }) do
        map[#map + 1] = q[1]; map[#map + 1] = q[2]; map[#map + 1] = q[3]
      end
    end
    self.bandMesh = self.bandMesh or love.graphics.newMesh(#v, "triangles", "stream")
    self.bandMesh:setVertices(v)
    self.bandMesh:setVertexMap(map)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.bandMesh)
    x0, y = CW / 2 - 134, 130
  else
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(A.backdrop, self:wx(0), self:wy(0), 0, s, s)
    -- The braziers flicker: a warm glow over each, breathing at its own pace.
    love.graphics.setBlendMode("add")
    for i, b in ipairs(BRAZIERS) do
      local k = 0.10 + 0.07 * math.sin(f / (5 + i) + i * 1.7) + 0.04 * math.sin(f / 2.3 + i)
      for r = 3, 1, -1 do
        love.graphics.setColor(1, 0.55, 0.2, k / r)
        love.graphics.circle("fill", self:wx(b[1]), self:wy(b[2]), r * 5 * s)
      end
    end
    love.graphics.setBlendMode("alpha")
    -- Night on the left, so the menu reads over the painting.
    for x = 0, 340, 2 do
      local a = 0.82 * (1 - x / 340) ^ 1.4
      love.graphics.setColor(0x18 / 255, 0x12 / 255, 0x29 / 255, a)
      love.graphics.rectangle("fill", self:wx(x), 0, 2 * s, H)
    end
    -- The name, a rule with a diamond under it, and the line beneath.
    local cx = 170
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(A.wordmark, self:wx(cx - A.wordmark:getWidth()), self:wy(6), 0, 2 * s, 2 * s)
    local ry = 92
    love.graphics.setColor(GOLD[1], GOLD[2], GOLD[3], 1)
    love.graphics.rectangle("fill", self:wx(cx - 112), self:wy(ry), 224 * s, s)
    love.graphics.polygon("fill", self:wx(cx), self:wy(ry - 3), self:wx(cx + 3.5), self:wy(ry + 0.5),
      self:wx(cx), self:wy(ry + 4), self:wx(cx - 3.5), self:wy(ry + 0.5))
    for _, dx in ipairs({ -114, 113 }) do love.graphics.rectangle("fill", self:wx(cx + dx), self:wy(ry - 1), 2 * s, 3 * s) end
    love.graphics.setFont(self.smallFont)
    -- Letter-spaced by hand: 2 px between letters, a little more between words.
    local tag, track = "A FORTRESS IN THE PASS", 2
    local tw = 0
    for ch in tag:gmatch(".") do tw = tw + self.smallFont:getWidth(ch) / s + track end
    local tx = cx - (tw - track) / 2
    love.graphics.setColor(CREAM[1], CREAM[2], CREAM[3], 1)
    for ch in tag:gmatch(".") do
      love.graphics.print(ch, self:wx(tx), self:wy(ry + 7))
      tx = tx + self.smallFont:getWidth(ch) / s + track
    end
  end
  if fadeIn < 1 then -- the menu fades in over the backdrop: drawn into a layer, then laid on at fadeIn
    self.titleLayer = (self.titleLayer and self.titleLayer:getWidth() == W and self.titleLayer:getHeight() == H)
      and self.titleLayer or love.graphics.newCanvas(W, H)
    love.graphics.push("all")
    love.graphics.setCanvas(self.titleLayer)
    love.graphics.clear(0, 0, 0, 0)
    self:drawTitleMenu(ui, menu, sel, f, x0, y, A)
    love.graphics.pop()
    love.graphics.setColor(fadeIn, fadeIn, fadeIn, fadeIn)
    love.graphics.setBlendMode("alpha", "premultiplied")
    love.graphics.draw(self.titleLayer)
    love.graphics.setBlendMode("alpha")
    return
  end
  self:drawTitleMenu(ui, menu, sel, f, x0, y, A)
end

-- Naming the captain, before a campaign (main.lua nameKey): a framed line to type in, with a blinking caret.
function Render:drawNameEntry(ui)
  local s, e = self.scale, ui.nameEntry
  local w, h = 300, 78
  local x, y = math.floor(CW / 2 - w / 2), 150
  self:box(x, y, w, h)
  love.graphics.setFont(self.headFont)
  love.graphics.setColor(1, 0.86, 0.55, 1)
  love.graphics.printf("What is your name, captain?", self:wx(x), self:wy(y + 12), w * s, "center")
  self:frame("gilt", x + 30, y + 30, w - 60, 20, true)
  love.graphics.setFont(self.headFont)
  love.graphics.setColor(CREAM[1], CREAM[2], CREAM[3], 1)
  local caret = math.floor(love.timer.getTime() * 2) % 2 == 0 and "_" or " "
  local shown = e.text ~= "" and e.text or ""
  love.graphics.printf(shown .. caret, self:wx(x + 30), self:wy(y + 35), (w - 60) * s, "center")
  self:keyHints({ { "Enter", e.text == "" and "Begin (Ecgwulf)" or "Begin" }, { "Esc", "Back" } }, CW / 2, y + h - 18)
end

function Render:drawTitleMenu(ui, menu, sel, f, x0, y, A)
  local s = self.scale
  if ui.nameEntry then
    self:drawNameEntry(ui)
    self:titleCorner(6, 6, 1, 1); self:titleCorner(CW - 7, 6, -1, 1)
    self:titleCorner(6, CH - 7, 1, -1); self:titleCorner(CW - 7, CH - 7, -1, -1)
    return
  end  -- The menu. The chosen entry is a framed card with its line beneath it and its shortcut key; the others are an
  -- icon in a gold square and a name.
  self.titleRects = {}
  for i, e in ipairs(menu) do
    local chosen = i == sel
    local h = chosen and 34 or 26
    local r = { x = x0, y = y, w = 268, h = h }
    self.titleRects[i] = r
    if chosen then
      -- Gold light along the chosen entry, fading to the right; a diamond cursor that breathes beside it.
      self:sheen(self:wx(r.x), self:wy(r.y), r.w * s, r.h * s, 1)
      local bob = math.sin(f / 9) * 0.8
      self:diamond(self:wx(r.x - 8 + bob), self:wy(r.y + h / 2), 3.5 * s)
      self:titleIcon(e.icon, r.x + 8, r.y + 11, true)
      love.graphics.setFont(self.headFont)
      love.graphics.setColor(1, 0.86, 0.55, 1)
      love.graphics.print(e.name, self:wx(r.x + 28), self:wy(r.y + 4))
      love.graphics.setFont(self.smallFont)
      love.graphics.setColor(CREAM[1], CREAM[2], CREAM[3], 0.8)
      love.graphics.print(e.sub, self:wx(r.x + 28), self:wy(r.y + 20))
      self:keycap(e.key:upper(), r.x + r.w - 20, r.y + 11)
    else
      self:gradRect(self:wx(r.x + 6), self:wy(r.y + r.h - 1), 150 * s, s * 0.5,
        { GOLD[1], GOLD[2], GOLD[3], 0.35 }, { GOLD[1], GOLD[2], GOLD[3], 0 }, true)
      self:titleIcon(e.icon, r.x + 10, r.y + 7)
      love.graphics.setFont(self.headFont)
      love.graphics.setColor(CREAM[1], CREAM[2], CREAM[3], 1)
      love.graphics.print(e.name, self:wx(r.x + 32), self:wy(r.y + 7))
    end
    y = y + h + 2
  end

  -- How to choose, on a gold rule; gold corners.
  local hints = { { "Up/Down", "Select" }, { "Enter", "Confirm" }, { "Esc", ui.titlePage and "Back" or "Quit" } }
  if A.film then -- centred, under the menu
    self:gradRect(self:wx(CW / 2 - 150), self:wy(328), 150 * s, s, { GOLD[1], GOLD[2], GOLD[3], 0 }, { GOLD[1], GOLD[2], GOLD[3], 0.9 }, true)
    self:gradRect(self:wx(CW / 2), self:wy(328), 150 * s, s, { GOLD[1], GOLD[2], GOLD[3], 0.9 }, { GOLD[1], GOLD[2], GOLD[3], 0 }, true)
    self:keyHints(hints, CW / 2, 332)
    self:titleCorner(6, 6, 1, 1); self:titleCorner(CW - 7, 6, -1, 1)
    self:titleCorner(6, CH - 7, 1, -1); self:titleCorner(CW - 7, CH - 7, -1, -1)
    return
  end
  self:gradRect(self:wx(16), self:wy(334), 300 * s, s, { GOLD[1], GOLD[2], GOLD[3], 0.9 }, { GOLD[1], GOLD[2], GOLD[3], 0 }, true)
  self:keyHints(hints, 146, 340)
  self:titleCorner(6, 6, 1, 1); self:titleCorner(CW - 7, 6, -1, 1)
  self:titleCorner(6, CH - 7, 1, -1); self:titleCorner(CW - 7, CH - 7, -1, -1)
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
      if e.epitaph then lines[#lines + 1] = e.epitaph end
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
    local list = type(g.mode.help) == "function" and g.mode.help(g) or g.mode.help
    self:box(40, 30, 376, math.min(320, math.ceil(self:linesHeight(list, 352)) + 20))
    self:lines(list, 52, 40, 352)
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


K.FRAMES = FRAMES -- the war board's panels use the same frames

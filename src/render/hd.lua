-- The 1600 x 900 layer: the screens built from the owner's Siege and Duel art kit (2026-12; SCYLD-Siege-Duel,
-- Screens/01-07 and Preview.html). Everything here is laid out in the kit's own pixels, 1600 x 900, and drawn
-- in window pixels: the whole layout scales to fit the window and is centred (bars of night either side),
-- text is set at full resolution, and the 32 px art is scaled with nearest filtering.
--
-- The kit's type: Georgia and Arial in the browser; here their open stand-ins, Noto Serif (OFL) and Liberation
-- Sans (OFL), with their licences in art/fonts.
local HD = {}

HD.W, HD.H = 1600, 900
HD.k, HD.x0, HD.y0 = 1, 0, 0

-- The kit's colours.
HD.C = {
  gold = "ffda8e", cream = "ffefd1", green = "91d9b8", host = "93d8b3", red = "ff9990", body = "dad3dc",
  mute = "b9b0c5", ink = "110f1c", line = "67503c", rule = "605067", card = "171422", cardRim = "705841",
  sel = "f9cc74",
}

local HEXC = {}
function HD.rgb(h, a)
  local c = HEXC[h]
  if not c then
    c = { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
    HEXC[h] = c
  end
  return c[1], c[2], c[3], a or 1
end
function HD.col(h, a) love.graphics.setColor(HD.rgb(h, a)) end

-- Fit 1600 x 900 into the window. Call before drawing; then draw in kit pixels inside HD.push() / HD.pop().
function HD.fit()
  local W, H = love.graphics.getDimensions()
  local k = math.min(W / HD.W, H / HD.H)
  HD.k, HD.x0, HD.y0 = k, math.floor((W - HD.W * k) / 2), math.floor((H - HD.H * k) / 2)
  return k
end
function HD.push()
  love.graphics.push("all")
  love.graphics.translate(HD.x0, HD.y0)
  love.graphics.scale(HD.k, HD.k)
end
function HD.pop() love.graphics.pop() end
-- Window pixels to kit pixels, and back.
function HD.toKit(wx, wy) return (wx - HD.x0) / HD.k, (wy - HD.y0) / HD.k end
function HD.toWin(x, y) return HD.x0 + x * HD.k, HD.y0 + y * HD.k end

---------------------------------------------------------------------------
-- Type. Fonts are made at the window's size (size x k), and drawn at 1 / k inside the layout's scale.
---------------------------------------------------------------------------
local FACES = { serif = "art/fonts/NotoSerif-Regular.ttf", sans = "art/fonts/LiberationSans-Regular.ttf",
                bold = "art/fonts/LiberationSans-Bold.ttf" }
local fonts = {}
function HD.font(face, size)
  local px = math.max(6, math.floor(size * HD.k + 0.5))
  local key = face .. px
  local f = fonts[key]
  if not f then
    f = love.graphics.newFont(FACES[face], px, "normal")
    f:setFilter("linear", "linear")
    fonts[key] = f
  end
  return f
end
-- A line's width in kit pixels (track: letter spacing).
function HD.width(face, size, text, track)
  local f = HD.font(face, size)
  local w = f:getWidth(text) / HD.k
  if track and track ~= 0 then w = w + track * math.max(0, #text - 1) end
  return w
end
-- Text with its top-left at (x, y) in kit pixels. align "right" or "center" place it against x instead.
-- track: extra space between letters (the kit's small capitals use 2).
function HD.text(text, x, y, face, size, colour, align, track, alpha)
  text = tostring(text)
  local f = HD.font(face, size)
  love.graphics.setFont(f)
  HD.col(colour or HD.C.cream, alpha)
  local w = HD.width(face, size, text, track)
  if align == "right" then x = x - w elseif align == "center" then x = x - w / 2 end
  local s = 1 / HD.k
  if track and track ~= 0 then
    for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
      love.graphics.print(ch, x, y, 0, s, s)
      x = x + f:getWidth(ch) * s + track
    end
  else
    love.graphics.print(text, x, y, 0, s, s)
  end
  return w
end
-- Wrapped text in a column w wide; returns its height.
function HD.para(text, x, y, w, face, size, colour, lineH, align, alpha)
  local f = HD.font(face, size)
  love.graphics.setFont(f)
  HD.col(colour or HD.C.body, alpha)
  local _, lines = f:getWrap(tostring(text), w * HD.k)
  local lh = (lineH or 1.38) * size
  for i, l in ipairs(lines) do
    local lx = x
    if align == "center" then lx = x + (w - f:getWidth(l) / HD.k) / 2 end
    love.graphics.print(l, lx, y + (i - 1) * lh + (lh - f:getHeight() / HD.k) / 2, 0, 1 / HD.k, 1 / HD.k)
  end
  return #lines * lh
end
function HD.paraHeight(text, w, face, size, lineH)
  local f = HD.font(face, size)
  local _, lines = f:getWrap(tostring(text), w * HD.k)
  return #lines * (lineH or 1.38) * size
end
-- The kit's small capitals: bold sans, 17 px, letter-spaced, gold.
function HD.tag(text, x, y, colour, align, size)
  return HD.text(tostring(text):upper(), x, y, "bold", size or 17, colour or HD.C.gold, align, 2)
end

---------------------------------------------------------------------------
-- Shapes.
---------------------------------------------------------------------------
function HD.rect(x, y, w, h, colour, alpha)
  HD.col(colour, alpha); love.graphics.rectangle("fill", x, y, w, h)
end
function HD.frame(x, y, w, h, colour, thick, alpha)
  HD.col(colour, alpha)
  local t = thick or 1
  love.graphics.rectangle("fill", x, y, w, t); love.graphics.rectangle("fill", x, y + h - t, w, t)
  love.graphics.rectangle("fill", x, y + t, t, h - 2 * t); love.graphics.rectangle("fill", x + w - t, y + t, t, h - 2 * t)
end
local mesh
-- A gradient: top to bottom, or left to right (across).
function HD.grad(x, y, w, h, c1, c2, across, a1, a2)
  mesh = mesh or love.graphics.newMesh(4, "fan", "stream")
  local r1, g1, b1 = HD.rgb(c1)
  local r2, g2, b2 = HD.rgb(c2)
  a1, a2 = a1 or 1, a2 or 1
  if across then
    mesh:setVertices({ { x, y, 0, 0, r1, g1, b1, a1 }, { x + w, y, 1, 0, r2, g2, b2, a2 },
      { x + w, y + h, 1, 1, r2, g2, b2, a2 }, { x, y + h, 0, 1, r1, g1, b1, a1 } })
  else
    mesh:setVertices({ { x, y, 0, 0, r1, g1, b1, a1 }, { x + w, y, 1, 0, r1, g1, b1, a1 },
      { x + w, y + h, 1, 1, r2, g2, b2, a2 }, { x, y + h, 0, 1, r2, g2, b2, a2 } })
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(mesh)
end
-- A soft shadow under a box (the kit's box-shadow), in a few widening steps.
function HD.shadow(x, y, w, h, spread, alpha, dy)
  for i = spread, 1, -2 do
    love.graphics.setColor(0.03, 0.02, 0.07, alpha / spread * 2)
    love.graphics.rectangle("fill", x - i, y - i + (dy or 0), w + 2 * i, h + 2 * i, i, i)
  end
end
-- A diamond, centred at (x, y), r from the centre to a point.
function HD.diamond(x, y, r, colour, filled, alpha)
  HD.col(colour or HD.C.gold, alpha)
  if filled == false then
    love.graphics.setLineWidth(2)
    love.graphics.polygon("line", x, y - r, x + r, y, x, y + r, x - r, y)
    love.graphics.setLineWidth(1)
  else
    love.graphics.polygon("fill", x, y - r, x + r, y, x, y + r, x - r, y)
  end
end
-- A keycap: bold 17 px, a 1 px rim in the text's colour, round corners. Returns its width.
function HD.kbd(label, x, y, colour, align, alpha)
  local w = HD.width("bold", 17, label, 1) + 22
  if align == "right" then x = x - w elseif align == "center" then x = x - w / 2 end
  HD.col(colour or HD.C.cream, alpha)
  love.graphics.setLineWidth(1)
  love.graphics.rectangle("line", x + 0.5, y + 0.5, w - 1, 33, 3, 3)
  HD.text(label, x + 11, y + 7, "bold", 17, colour or HD.C.cream, nil, 1, alpha)
  return w
end
-- A row of pips: on ones in the company's red (or the host's green), off ones dark. w, h each; gap between.
function HD.pips(x, y, have, max, w, h, gap, host, alpha)
  for i = 1, max do
    local px = x + (i - 1) * (w + gap)
    HD.rect(px, y + 2, w, h, "100d19", alpha)
    if i <= have then
      if host then HD.grad(px, y, w, h, "60be95", "124033", false, alpha, alpha)
      else HD.grad(px, y, w, h, "ff7772", "b42137", false, alpha, alpha) end
    else
      HD.rect(px, y, w, h, "464050", alpha)
    end
  end
  return max * (w + gap) - gap
end
function HD.pipsWidth(max, w, gap) return max * (w + gap) - gap end

---------------------------------------------------------------------------
-- Pictures.
---------------------------------------------------------------------------
local images = {}
function HD.image(path, smooth)
  local key = path .. (smooth and "~" or "")
  if images[key] == nil then
    local ok, img = pcall(love.graphics.newImage, path)
    if ok then
      if smooth then img:setFilter("linear", "linear") else img:setFilter("nearest", "nearest") end
      images[key] = img
    else
      images[key] = false
    end
  end
  return images[key] or nil
end
-- A picture covering the box (x, y, w, h), cropped; posY 0..1 picks which part shows when it is cut top and
-- bottom (the kit's object-position).
function HD.cover(img, x, y, w, h, posX, posY, alpha)
  local iw, ih = img:getDimensions()
  local s = math.max(w / iw, h / ih)
  local dw, dh = iw * s, ih * s
  local dx = x + (w - dw) * (posX or 0.5)
  local dy = y + (h - dh) * (posY or 0.5)
  local sx, sy, sw, sh = HD.toWin(x, y)
  love.graphics.push("all")
  love.graphics.intersectScissor(math.floor(sx), math.floor(sy), math.ceil(w * HD.k), math.ceil(h * HD.k))
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(img, dx, dy, 0, s, s)
  love.graphics.pop()
end
-- Clip what is drawn inside f to a box in kit pixels.
function HD.clip(x, y, w, h, f)
  local sx, sy = HD.toWin(x, y)
  love.graphics.push("all")
  love.graphics.intersectScissor(math.floor(sx), math.floor(sy), math.ceil(w * HD.k), math.ceil(h * HD.k))
  f()
  love.graphics.pop()
end

return HD

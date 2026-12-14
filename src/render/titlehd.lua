-- The start menu, after the owner's art kit (SCYLD-Siege-Duel, Screens/01-Title.png): the last scene of the
-- opening cutscene with the SCYLD title, darkening toward the foot; a framed panel of entries in the middle,
-- each with its 32 px icon (art/siege/icons), the chosen one on the kit's focus plate with its line beneath
-- and its key; the keys along the foot; gold corners at the top. Laid out in the kit's 1600 x 900 (src/render/hd.lua).
local K = require("src.render.kit")
local HD = require("src.render.hd")
local Render = K.Render
local C = HD.C

local ICON = { continue = "scroll", campaign = "crest", chronicle = "book", tests = "blade", quit = "door",
               back = "door", prologue = "scroll", fortress = "crest", test = "blade" }

-- Kit pixels to the canvas pixels main.lua tests the mouse against (render.titleRects).
function Render:kitToCanvas(x, y, w, h)
  local wx, wy = HD.toWin(x, y)
  return { x = (wx - self.ox) / self.scale, y = (wy - self.oy) / self.scale, w = w * HD.k / self.scale, h = h * HD.k / self.scale }
end

-- The night that gathers toward the foot of the picture (the kit's gradient: clear to 27%, then deepening).
local STOPS = { { 0, 0 }, { 0.27, 0 }, { 0.40, 0.22 }, { 0.75, 0.48 }, { 0.91, 1 }, { 1, 1 } }
function Render:titleNight(alpha)
  HD.fit()
  HD.push()
  for i = 1, #STOPS - 1 do
    local a, b = STOPS[i], STOPS[i + 1]
    if a[2] > 0 or b[2] > 0 then
      HD.grad(-400, a[1] * HD.H, HD.W + 800, (b[1] - a[1]) * HD.H + 1, "0a0815", "0a0815", false, a[2] * alpha, b[2] * alpha)
    end
  end
  -- and a little at the sides, as in the plate
  HD.grad(-400, 0, 520, HD.H, "0a0815", "0a0815", true, 0.55 * alpha, 0)
  HD.grad(HD.W - 120, 0, 520, HD.H, "0a0815", "0a0815", true, 0, 0.55 * alpha)
  HD.pop()
end

local function corner(x, y, dx)
  HD.col("d9b46f", 1)
  local function r(ax, ay, w, h) love.graphics.rectangle("fill", math.min(ax, ax + w), ay, math.abs(w), h) end
  r(x, y, dx * 76, 3); r(x, y, dx * 3, 76)            -- the outer bracket
  r(x + dx * 8, y + 8, dx * 26, 1.5); r(x + dx * 8, y + 8, dx * 1.5, 26) -- and the inner
  love.graphics.circle("fill", x + dx * 76, y + 1, 3.5)
  love.graphics.circle("fill", x + 1, y + 76, 3.5)
end

function Render:drawTitleMenuHD(ui, menu, sel)
  HD.fit()
  HD.push()
  self.titleRects = {}
  if ui.nameEntry then
    self:drawNameEntryHD(ui)
  else
    local X, Y, W = 438, 312, 724
    -- a long page (the tests) packs its rows closer, to keep clear of the keys at the foot
    local rowH = #menu > 1 and math.min(72, math.floor((470 - 95) / (#menu - 1))) or 72
    local rows = 0
    for i = 1, #menu do rows = rows + (i == sel and 95 or rowH) end
    local H = rows + 24
    HD.shadow(X, Y, W, H, 40, 0.5, 15)
    HD.frame(X - 8, Y - 8, W + 16, H + 16, "614733", 1)
    HD.rect(X, Y, W, H, "13111f", 0.98)
    HD.frame(X, Y, W, H, "a88252", 2)
    local focus = HD.image("art/siege/menu-focus.png", true)
    local y = Y + 14
    for i, e in ipairs(menu) do
      local chosen = i == sel
      local h = chosen and 95 or rowH
      local rx, rw = X + 20, 684
      self.titleRects[i] = self:kitToCanvas(rx, y, rw, h)
      if chosen then
        if focus then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(focus, rx, y, 0, rw / focus:getWidth(), h / focus:getHeight())
        else HD.rect(rx, y, rw, h, "3a2c33"); HD.frame(rx, y, rw, h, C.sel, 2) end
      else
        HD.rect(rx, y + h - 1, rw, 1, "554050")
      end
      local icon = HD.image("art/siege/icons/" .. (ICON[e.icon] or ICON[e.act] or "knife") .. ".png")
      if icon then love.graphics.setColor(1, 1, 1, 1); love.graphics.draw(icon, rx + 37, math.floor(y + (h - 46) / 2 + (chosen and 6 or 0)), 0, 46 / 32, 46 / 32) end
      if chosen then
        HD.text(e.name, rx + 103, y + 14, "serif", 31, "f3cf8e")
        if e.sub then HD.text(e.sub, rx + 103, y + 56, "sans", 20, "e4d6c5") end
        if e.key then HD.kbd(e.key:upper(), rx + rw - 37, y + 31, "f3d79a", "right") end
      else
        HD.text(e.name, rx + 101, y + (h - 44) / 2, "serif", 31, "fff0d6")
      end
      y = y + h
    end
    -- How to choose.
    local hints = { { "↑ ↓", "Select" }, { "Enter", "Confirm" }, { "Esc", ui.titlePage and "Back" or "Quit" } }
    local parts, total = {}, 0
    for _, h in ipairs(hints) do
      local kw = HD.width("bold", 17, h[1], 1) + 22
      local tw = HD.width("sans", 20, h[2])
      parts[#parts + 1] = { kw, tw }
      total = total + kw + 20 + tw
    end
    total = total + 40 * (#hints - 1)
    local hx = HD.W / 2 - total / 2
    for i, h in ipairs(hints) do
      HD.kbd(h[1], hx, 828, C.cream)
      HD.text(h[2], hx + parts[i][1] + 20, 834, "sans", 20, C.cream)
      hx = hx + parts[i][1] + 20 + parts[i][2] + 40
    end
  end
  corner(14, 14, 1); corner(HD.W - 14, 14, -1)
  HD.pop()
end

-- Naming the captain: the menu's panel, a line to type in, and the keys.
function Render:drawNameEntryHD(ui)
  local e = ui.nameEntry
  local X, Y, W, H = 488, 330, 624, 230
  HD.shadow(X, Y, W, H, 40, 0.5, 15)
  HD.frame(X - 8, Y - 8, W + 16, H + 16, "614733", 1)
  HD.rect(X, Y, W, H, "13111f", 0.98)
  HD.frame(X, Y, W, H, "a88252", 2)
  HD.tag("A new campaign", HD.W / 2, Y + 30, C.gold, "center")
  HD.text("What is your name, captain?", HD.W / 2, Y + 62, "serif", 31, "f3cf8e", "center")
  local bx, by, bw, bh = X + 60, Y + 124, W - 120, 56
  HD.rect(bx, by, bw, bh, "0d0b17")
  HD.frame(bx, by, bw, bh, C.sel, 2)
  local caret = math.floor(love.timer.getTime() * 2) % 2 == 0 and "_" or " "
  HD.text(e.text .. caret, HD.W / 2, by + 9, "serif", 29, "fff0d6", "center")
  local hints = { { "Enter", e.text == "" and "Begin (Ecgwulf)" or "Begin" }, { "Esc", "Back" } }
  local hx = HD.W / 2 - 190
  for _, h in ipairs(hints) do
    local kw = HD.kbd(h[1], hx, 828, C.cream)
    hx = hx + kw + 20 + HD.text(h[2], hx + kw + 20, 834, "sans", 20, C.cream) + 40
  end
end

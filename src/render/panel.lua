-- The HUD and the messages. src/render.lua requires this file, which adds its methods to Render and shares
-- the core's locals through src.render.kit. The world fills the window; the HUD floats over it, small:
-- what the player needs at a glance in the top-left corner, the latest messages in a box at the bottom that
-- fades once read. (The war board keeps its own side panel: src/render/board.lua.)
local K = require("src.render.kit")
local Render = K.Render
local U, R, CH, CW, WORLD_W, rgb = K.U, K.R, K.CH, K.CW, K.WORLD_W, K.rgb

local BARS = {
  { "health", "Health", "blood" }, { "poise", "Poise", "sea" }, { "energy", "Energy", "arcane" }, { "food", "Food", "gold" },
}

function Render:barValues()
  local g, p = self.game, self.game.player
  return {
    health = { p.health, R.maxHealth(g, p) }, poise = { p.poise, R.maxPoise(g, p) },
    energy = { p.energy, R.maxEnergy(g, p) }, food = { p.food, g.G.food_max },
  }
end

-- Nothing on the canvas: the HUD is drawn in window pixels over the world (drawText).
function Render:drawPanel() end

-- "{c1}Name{white} text" -> a LOVE coloured-text table.
function Render:coloured(s)
  local out, colour = {}, self.P.uiRGB.white
  for tag, chunk in ("{white}" .. s):gmatch("{(%w+)}([^{]*)") do
    colour = self.P.uiRGB[tag] or colour
    if #chunk > 0 then out[#out + 1] = { colour[1], colour[2], colour[3], 1 }; out[#out + 1] = chunk end
  end
  if #out == 0 then return { { 1, 1, 1, 1 }, "" } end
  return out
end

function Render:wx(x) return self.ox + x * self.scale end
function Render:wy(y) return self.oy + y * self.scale end

---------------------------------------------------------------------------
-- The HUD
---------------------------------------------------------------------------
local CREAM = { 0.93, 0.88, 0.76 }
-- 7 x 7 pixel icons for the four bars, one canvas pixel per dot.
local ICONS = {
  health = { ".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X...", "......." },
  poise = { "XXXXXXX", "XXXXXXX", "XXXXXXX", ".XXXXX.", ".XXXXX.", "..XXX..", "...X..." },
  energy = { "...XXX.", "..XXX..", ".XXX...", "XXXXXX.", "..XXX..", ".XXX...", "XX....." },
  food = { "X.X.X..", "X.X.X..", "XXXXX..", ".XXX...", "..X....", "..X....", "..X...." },
}

function Render:hudIcon(name, x, y, c)
  local s, rows = self.scale, ICONS[name]
  love.graphics.setColor(0, 0, 0, 0.6)
  for j, row in ipairs(rows) do
    for i = 1, #row do
      if row:sub(i, i) == "X" then love.graphics.rectangle("fill", self:wx(x + i - 1) + s * 0.5, self:wy(y + j - 1) + s * 0.5, s, s) end
    end
  end
  love.graphics.setColor(c[1], c[2], c[3], 1)
  for j, row in ipairs(rows) do
    for i = 1, #row do
      if row:sub(i, i) == "X" then love.graphics.rectangle("fill", self:wx(x + i - 1), self:wy(y + j - 1), s, s) end
    end
  end
end

-- Text with a soft shadow, so it reads over any floor.
function Render:hudText(text, x, y, colour, font, w, align)
  local s = self.scale
  love.graphics.setFont(font or self.smallFont)
  local plain = type(text) == "string" and text or nil
  love.graphics.setColor(0, 0, 0, 0.75)
  if w then love.graphics.printf(plain or text, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5, w * s, align or "left")
  else love.graphics.print(plain or text, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5) end
  if colour then love.graphics.setColor(colour[1], colour[2], colour[3], colour[4] or 1) else love.graphics.setColor(1, 1, 1, 1) end
  if w then love.graphics.printf(text, self:wx(x), self:wy(y), w * s, align or "left")
  else love.graphics.print(text, self:wx(x), self:wy(y)) end
end

-- A dark wash behind the corner block, fading out to the right and down, so the HUD needs no frame.
function Render:hudWash(w, h)
  local s = self.scale
  self:gradRect(self.ox, self.oy, (w + 30) * s, (h + 8) * s, { 0.04, 0.03, 0.07, 0.5 }, { 0.04, 0.03, 0.07, 0 }, true)
  self:gradRect(self.ox, self:wy(h + 8), (w + 30) * s, 14 * s, { 0.04, 0.03, 0.07, 0.3 }, { 0.04, 0.03, 0.07, 0 }, false)
end

-- The fortress: the day and siege, a small track of days with the host's window in red (the clock that drives
-- every choice), the stores, the rooms restored, where you are, and while you learn, the one thing to do next.
function Render:hudFortress(sb)
  local P, s = self.P, self.scale
  local x, y = 8, 7
  local IC = self.game.D.tiles.icons
  rgb(P.uiRGB.c1)
  local day = ("Day %d"):format(sb.day)
  love.graphics.setColor(0, 0, 0, 0.75); self:capsPrint(self.headFont, day, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5)
  rgb(P.uiRGB.c1); self:capsPrint(self.headFont, day, self:wx(x), self:wy(y))
  local dw = self.headFont:getWidth(day) / s
  self:hudText(("SIEGE %d/%d"):format(sb.siege, sb.sieges), x + dw + 7, y + 2, CREAM)
  y = y + 14
  -- The track: a cell a day, today outlined.
  local first, last = sb.from, sb.window[2]
  local cell = 6
  for d = first, last do
    local cx = x + (d - first) * cell
    local inWindow = d >= sb.window[1] and d <= sb.window[2]
    if sb.arrival == d then love.graphics.setColor(0.9, 0.22, 0.16, 1)
    elseif inWindow then love.graphics.setColor(sb.arrival and 0.35 or 0.66, 0.17, 0.14, 1)
    elseif d < sb.day then love.graphics.setColor(0.24, 0.19, 0.19, 1)
    else love.graphics.setColor(0.42, 0.36, 0.32, 1) end
    love.graphics.rectangle("fill", self:wx(cx), self:wy(y), (cell - 1) * s, 4 * s)
    if d == sb.day then
      rgb(P.uiRGB.c1)
      love.graphics.setLineWidth(math.max(1, s * 0.5))
      love.graphics.rectangle("line", self:wx(cx - 1), self:wy(y - 1), (cell + 1) * s, 6 * s)
      love.graphics.setLineWidth(1)
    end
  end
  local host = sb.arrival and ("Host arrives day %d"):format(sb.arrival)
    or ("Host comes days %d-%d"):format(sb.window[1], sb.window[2])
  local tx = x + (last - first + 1) * cell + 5
  self:hudText(host, tx, y - 2, sb.arrival and { 1, 0.45, 0.38 } or { 0.92, 0.55, 0.45 })
  local width = math.max(tx - x + self.smallFont:getWidth(host) / s, dw + 60)
  y = y + 9
  -- Stores: icon and count, in a row.
  local sx = x
  for _, st in ipairs(sb.stores) do
    if IC[st.id] then self:screenTile(IC[st.id], sx, y, 9) end
    self:hudText(tostring(st.n), sx + 11, y + 1, st.n > 0 and P.uiRGB.c2 or P.uiRGB.quiet)
    sx = sx + 13 + self.smallFont:getWidth(tostring(st.n)) / s + 7
  end
  width = math.max(width, sx - x)
  y = y + 12
  -- Rooms and where you are.
  local line = ("%d/%d rooms  ·  %s"):format(sb.working, #sb.rooms, sb.where)
  self:hudText(line, x, y, P.uiRGB.quiet)
  width = math.max(width, self.smallFont:getWidth(line) / s)
  y = y + 9
  if sb.away and not sb.away:find("^Everyone") then
    self:hudText(sb.away, x, y, P.uiRGB.quiet, nil, 200); y = y + 9
  end
  -- While you learn: the one thing to do next (modes/fortress.lua firstSteps).
  if sb.goal then
    y = y + 2
    local w = math.max(width, 190)
    local _, wrapped = self.smallFont:getWrap("Next: " .. sb.goal, w * s)
    self:hudText({ P.uiRGB.c1, "Next: ", CREAM, sb.goal }, x, y, nil, nil, w)
    y = y + #wrapped * 9
    width = math.max(width, w)
  end
  return width, y
end

-- Out in the world (the crypt, the arena, the delve): the four bars, the powers and their waits, what ails you,
-- and one quiet line (level, xp and gold, or the mode's own status).
function Render:hudVitals()
  local g, p, P, s = self.game, self.game.player, self.P, self.scale
  local x, y = 8, 7
  local v = self:barValues()
  local BW = 46
  for _, b in ipairs(BARS) do
    local cur, max = v[b[1]][1], v[b[1]][2]
    local fill = U.clamp(cur / math.max(1, max), 0, 1)
    local ramp = P.ramp[b[3]]
    self:hudIcon(b[1], x, y, ramp[3])
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", self:wx(x + 10), self:wy(y + 2), BW * s, 3 * s)
    rgb(ramp[2]); love.graphics.rectangle("fill", self:wx(x + 10), self:wy(y + 2), BW * fill * s, 3 * s)
    rgb(ramp[3]); love.graphics.rectangle("fill", self:wx(x + 10), self:wy(y + 2), BW * fill * s, math.max(1, s * 0.6))
    local label = ("%d/%d"):format(math.floor(cur + 0.5), math.floor(max + 0.5))
    local warn = b[1] == "poise" and p.engaged
    if warn then label = label .. "  engaged" end
    self:hudText(label, x + BW + 14, y - 1, warn and P.uiRGB.warn or CREAM)
    y = y + 10
  end
  local width = BW + 14 + 60
  -- Powers: key and wait.
  local keys = { fire_bolt = "F", mend = "M", shove = "V" }
  if #p.powers > 0 then
    local px = x
    for _, id in ipairs(p.powers) do
      local def = g.D.actions[id]
      local cd = p.cooldowns[id] or 0
      local ready = cd == 0 and p.energy >= def.energy
      local t = (keys[id] or "?") .. (cd > 0 and (" " .. math.ceil(cd / 40) .. "s") or "")
      self:hudText(t, px, y, ready and P.uiRGB.c1 or P.uiRGB.quiet)
      px = px + self.smallFont:getWidth(t) / s + 9
    end
    y = y + 10
  end
  -- What ails you, sneaking, points to spend.
  local st = {}
  for _, name in ipairs(g.statusOrder) do
    if (p.status[name] or 0) > 0 then
      local d = g.D.statuses[name]
      local c = P.ramp[d.ramp][3]
      st[#st + 1] = { c[1], c[2], c[3], 1 }; st[#st + 1] = d.icon .. " "
    end
  end
  if p.sneaking then st[#st + 1] = { 1, 1, 1, 0.7 }; st[#st + 1] = "Sneak " end
  if p.points > 0 then st[#st + 1] = P.uiRGB.c1; st[#st + 1] = ("+%d pts (C)"):format(p.points) end
  if #st > 0 then self:hudText(st, x, y); y = y + 10 end
  local hud = g.mode.hud and g.mode.hud(g)
  local line = hud or ("Lv %d  ·  XP %d/%d  ·  Gold %d"):format(p.level, p.xp, R.xpToNext(g, p.level), p.gold)
  self:hudText(line, x, y, P.uiRGB.quiet)
  width = math.max(width, self.smallFont:getWidth(line) / s)
  y = y + 10
  -- A mode's own lines (beyond the gates: where you are, the host, what you carry).
  local trip = g.mode.trip and g.mode.trip(g)
  if trip and #trip > 0 then
    for _, l in ipairs(trip) do
      local _, wrapped = self.smallFont:getWrap(l:gsub("{%w+}", ""), 180 * s)
      self:hudText(self:coloured(l), x, y, nil, nil, 180)
      y = y + 9 * math.max(1, #wrapped)
    end
    width = math.max(width, 180)
  end
  return width, y
end

---------------------------------------------------------------------------
-- Messages: the latest one in a box at the bottom of the view; a new one replaces it, and it fades once it has had
-- time to be read.
---------------------------------------------------------------------------
-- Two at once, so a spoken line isn't wiped by the next; a long line stays up long enough to read (MSG_WORD a word).
local MSG_HOLD, MSG_FADE, MSG_MAX, MSG_WORD = 6, 1.2, 2, 0.35 -- seconds shown, seconds fading, how many at once

function Render:noteMessages()
  local g, now = self.game, love.timer.getTime()
  local log = g.log
  if self.msgLog ~= log then -- a new game: nothing shown from the last one, except its newest line
    self.msgLog, self.msgCount, self.msgLast, self.recent = log, #log, log[#log], {}
    if log[#log] then self.recent[1] = { text = log[#log], t = now } end
    return
  end
  local n = #log
  local fresh = 0
  if n > self.msgCount then fresh = n - self.msgCount
  elseif log[n] ~= self.msgLast then fresh = 1 end -- the log is full: it dropped its oldest line for this one
  for k = n - math.min(fresh, MSG_MAX) + 1, n do
    if log[k] then
      local _, words = tostring(log[k]):gsub("%S+", "")
      self.recent[#self.recent + 1] = { text = log[k], t = now, hold = math.max(MSG_HOLD, words * MSG_WORD) }
    end
  end
  while #self.recent > MSG_MAX do table.remove(self.recent, 1) end
  self.msgCount, self.msgLast = n, log[n]
end

function Render:drawMessages()
  self:noteMessages()
  local now, s = love.timer.getTime(), self.scale
  local shown = {}
  for _, m in ipairs(self.recent) do
    local age = now - m.t
    local hold = m.hold or MSG_HOLD
    if age < hold + MSG_FADE then shown[#shown + 1] = { m = m, a = age < hold and 1 or 1 - (age - hold) / MSG_FADE } end
  end
  if #shown == 0 then return end
  local font = self.font
  love.graphics.setFont(font)
  local maxW = 300
  local lh = font:getHeight() * font:getLineHeight() / s
  local w, lines = 0, 0
  for _, e in ipairs(shown) do
    local plain = e.m.text:gsub("{%w+}", "")
    local tw, wrapped = font:getWrap(plain, maxW * s)
    e.n = #wrapped
    w = math.max(w, tw / s)
    lines = lines + #wrapped
  end
  local bw, bh = math.min(maxW, w) + 20, lines * lh + 10 + (#shown - 1) * 2
  local bx, by = math.floor((WORLD_W - bw) / 2), CH - bh - 10
  local alpha = shown[#shown].a
  love.graphics.setColor(0.05, 0.04, 0.09, 0.82 * alpha)
  love.graphics.rectangle("fill", self:wx(bx), self:wy(by), bw * s, bh * s)
  love.graphics.setColor(0.78, 0.6, 0.3, 0.9 * alpha)
  love.graphics.setLineWidth(math.max(1, s * 0.5))
  love.graphics.rectangle("line", self:wx(bx), self:wy(by), bw * s, bh * s)
  love.graphics.setLineWidth(1)
  for _, c in ipairs({ { bx, by }, { bx + bw, by }, { bx, by + bh }, { bx + bw, by + bh } }) do
    self:diamond(self:wx(c[1]), self:wy(c[2]), 2 * s, alpha)
  end
  local y = by + 5
  for k, e in ipairs(shown) do
    local older = k < #shown
    local a = e.a * (older and 0.6 or 1)
    local text = self:coloured(e.m.text)
    for i = 2, #text, 2 do local c = text[i - 1]; text[i - 1] = { c[1], c[2], c[3], a } end
    love.graphics.printf(text, self:wx(bx + 10), self:wy(y), (bw - 20) * s, "center")
    y = y + e.n * lh + 2
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function Render:drawText(ui)
  if self.portrait then return self:drawTextPortrait(ui) end
  local g = self.game
  local side = g.mode.sidebar and g.mode.sidebar(g)
  local panel = not side and g.mode.panel and g.mode.panel(g)
  -- Measure first (draw invisibly), then wash, then draw, so the wash fits what it sits behind.
  local w, h
  local hidden = g.mode.hudHidden and g.mode.hudHidden(g) -- a scene with no interface yet (the prologue's opening)
  if hidden then
  elseif side then
    love.graphics.setColorMask(false, false, false, false); w, h = self:hudFortress(side); love.graphics.setColorMask(true, true, true, true)
    self:hudWash(w, h); self:hudFortress(side)
  elseif panel then
    love.graphics.setColorMask(false, false, false, false); w, h = self:hudLines(panel); love.graphics.setColorMask(true, true, true, true)
    self:hudWash(w, h); self:hudLines(panel)
  else
    love.graphics.setColorMask(false, false, false, false); w, h = self:hudVitals(); love.graphics.setColorMask(true, true, true, true)
    self:hudWash(w, h); self:hudVitals()
  end
  if not hidden then self:drawMessages() end
  self:drawFloaters()
  if g.mode.curtain then self:drawCurtain(g.mode.curtain(g)) end
  if ui.overlay then self:drawOverlay(ui) end
end

-- A mode's curtain over the whole window (the prologue's opening): black at `dark`, a line spoken in the dark,
-- and a quiet hint at the foot. Laid out in the art kit's 1600 x 900 (src/render/hd.lua).
function Render:drawCurtain(c)
  if not c then return end
  local HD = require("src.render.hd")
  if (c.dark or 0) > 0 then
    love.graphics.setColor(0, 0, 0, math.min(1, c.dark))
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
  end
  HD.fit(); HD.push()
  if c.line and (c.lineAlpha or 0) > 0 then
    HD.text(c.line, HD.W / 2, 418, "serif", 40, "efe3c8", "center", nil, c.lineAlpha)
  end
  if c.hint and (c.hintAlpha or 0) > 0 then
    HD.text(c.hint, HD.W / 2, 840, "sans", 20, "b9b0c5", "center", 1, c.hintAlpha)
  end
  HD.pop()
  love.graphics.setColor(1, 1, 1, 1)
end

-- A mode's own lines (mode.panel): "#" a heading, "" a gap, the rest text, compact in the corner.
function Render:hudLines(lines)
  local P, s = self.P, self.scale
  local x, y, w = 8, 7, 190
  for _, line in ipairs(lines) do
    if line == "" then y = y + 4
    elseif line:sub(1, 1) == "#" then
      local head, right = line:sub(2):match("^([^|]*)|?(.*)$")
      love.graphics.setColor(0, 0, 0, 0.75); self:capsPrint(self.headFont, head, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5)
      rgb(P.uiRGB.c1); self:capsPrint(self.headFont, head, self:wx(x), self:wy(y))
      if right ~= "" then self:hudText(self:coloured(right), x, y + 1, nil, nil, w, "right") end
      y = y + 12
    else
      local _, wrapped = self.smallFont:getWrap(line:gsub("{%w+}", ""), w * s)
      self:hudText(self:coloured(line), x, y, nil, nil, w)
      y = y + #wrapped * 9
    end
  end
  return w, y
end

-- Floating text over actors (damage, pickups).
function Render:drawFloaters()
  local P, s = self.P, self.scale
  love.graphics.setFont(self.smallFont)
  for _, f in ipairs(self.floaters) do
    if f.age >= 0 then
      local a = f.actor
      local tx, ty = a.dead and f.x or a.dx, a.dead and f.y or a.dy
      local px, py = self:toScreen(tx, ty)
      if px > -Render.T and px < WORLD_W then
        local c = P.ramp[f.ramp] and P.ramp[f.ramp][3] or P.uiRGB.white
        local alpha = f.age > 30 and (45 - f.age) / 15 or 1
        local w = self.smallFont:getWidth(f.text)
        local wx, wy = self:wx(px + Render.T / 2) - w / 2, self:wy(py - 4 - f.age * 0.4)
        love.graphics.setColor(0, 0, 0, alpha)
        love.graphics.print(f.text, wx + s * 0.5, wy + s * 0.5)
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.print(f.text, wx, wy)
      end
    end
  end
end

-- Portrait layout: compact 2×2 stat bar grid in the header strip above the game view, then mode text
-- and the log in the footer strip below it. Floaters and overlays draw in window space as usual.
function Render:drawTextPortrait(ui)
  local g, p, P = self.game, self.game.player, self.P
  local w, h = love.graphics.getDimensions()
  local PH = self.portraitHeaderH or 50
  local fFont     = self.portFont      or self.smallFont
  local fHeadFont = self.portHeadFont  or self.headFont
  local fLblFont  = self.portLabelFont or self.smallFont
  local fx, fw = 8, w - 16
  local footerY = self:wy(CH)   -- bottom edge of game view in window coords

  -- Header: 2 columns × 2 rows of stat bars.
  local v = self:barValues()
  local ROW_H = math.floor(PH / 2)
  local lh_px = fLblFont:getHeight()
  local barH   = math.max(3, math.floor(ROW_H * 0.35))
  local lbl_y_off = math.floor((ROW_H - lh_px - barH - 2) / 2)
  local col_w  = math.floor(w / 2)
  for i, b in ipairs(BARS) do
    local col = (i - 1) % 2
    local row = math.floor((i - 1) / 2)
    local bx  = col * col_w + 4
    local by  = 2 + row * ROW_H
    local bw  = col_w - 8
    local cur, max = v[b[1]][1], v[b[1]][2]
    local fill = U.clamp(cur / math.max(1, max), 0, 1)
    -- label
    rgb(P.uiRGB.white)
    love.graphics.setFont(fLblFont)
    love.graphics.print(b[2], bx, by + lbl_y_off)
    -- bar track + fill
    local bar_y = by + lbl_y_off + lh_px + 2
    rgb(P.ramp[b[3]][1])
    love.graphics.rectangle("fill", bx, bar_y, bw, barH)
    rgb(P.ramp[b[3]][2])
    love.graphics.rectangle("fill", bx, bar_y, bw * fill, barH)
    rgb(P.ramp[b[3]][3])
    love.graphics.rectangle("fill", bx, bar_y, bw * fill, 1)
  end
  -- Separator between header and game view.
  rgb(P.ramp.slate[2])
  love.graphics.rectangle("fill", 0, PH - 1, w, 1)

  -- Footer: mode text, then log newest-at-bottom.
  local fy = footerY + 6
  local side  = g.mode.sidebar and g.mode.sidebar(g)
  local panel = g.mode.panel   and g.mode.panel(g)
  local logTop = fy

  if side then
    -- Abbreviated sidebar: day, siege, location.
    love.graphics.setFont(fHeadFont)
    rgb(P.uiRGB.c1)
    love.graphics.print(("Day %d — Siege %d of %d"):format(side.day, side.siege, side.sieges), fx, fy)
    fy = fy + fHeadFont:getHeight() + 2
    love.graphics.setFont(fFont)
    rgb(P.uiRGB.white)
    love.graphics.print(side.where, fx, fy)
    fy = fy + fFont:getHeight() + 4
    logTop = fy
  elseif panel then
    for _, line in ipairs(panel) do
      if line == "" then
        fy = fy + 4
      elseif line:sub(1, 1) == "#" then
        local head = line:sub(2):match("^([^|]*)")
        love.graphics.setFont(fHeadFont)
        rgb(P.uiRGB.c1)
        love.graphics.print(head, fx, fy)
        fy = fy + fHeadFont:getHeight() + 2
      else
        love.graphics.setFont(fFont)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(self:coloured(line), fx, fy, fw)
        local _, wrapped = fFont:getWrap(line:gsub("{%w+}", ""), fw)
        fy = fy + #wrapped * fFont:getHeight() * fFont:getLineHeight()
      end
    end
    logTop = fy + 4
  else
    -- Basic stats as text rows.
    local v2 = self:barValues()
    love.graphics.setFont(fFont)
    for _, b in ipairs(BARS) do
      rgb(P.uiRGB.white)
      local label = ("%d/%d"):format(math.floor(v2[b[1]][1] + 0.5), math.floor(v2[b[1]][2] + 0.5))
      love.graphics.print(b[2] .. ": " .. label, fx, fy)
      fy = fy + fFont:getHeight() + 1
    end
    local hud = g.mode.hud and g.mode.hud(g)
    if hud then
      rgb(P.uiRGB.white)
      love.graphics.print(hud, fx, fy)
      fy = fy + fFont:getHeight() + 2
    end
    logTop = fy + 4
  end

  -- Log: newest at bottom, walking upward.
  love.graphics.setFont(fFont)
  local lh = fFont:getHeight() * fFont:getLineHeight()
  local ly = h - 6
  for k = #g.log, math.max(1, #g.log - 5), -1 do
    local text = self:coloured(g.log[k])
    local _, wrapped = fFont:getWrap(g.log[k]:gsub("{%w+}", ""), fw)
    ly = ly - #wrapped * lh
    if ly < logTop then break end
    local fade = k == #g.log and 1 or (k >= #g.log - 2 and 0.7 or 0.45)
    love.graphics.setColor(1, 1, 1, fade)
    love.graphics.printf(text, fx, ly, fw)
    ly = ly - 4
  end

  -- Floaters (canvas-space actors projected to window coords).
  love.graphics.setFont(self.smallFont)
  for _, f in ipairs(self.floaters) do
    if f.age >= 0 then
      local a = f.actor
      local tx, ty = a.dead and f.x or a.dx, a.dead and f.y or a.dy
      local px, py = self:toScreen(tx, ty)
      if px > -Render.T and px < WORLD_W then
        local c = P.ramp[f.ramp] and P.ramp[f.ramp][3] or P.uiRGB.white
        local alpha = f.age > 30 and (45 - f.age) / 15 or 1
        local tw = self.smallFont:getWidth(f.text)
        local wxf = self:wx(px + Render.T / 2) - tw / 2
        local wyf = self:wy(py - 4 - f.age * 0.4)
        love.graphics.setColor(0, 0, 0, alpha)
        love.graphics.print(f.text, wxf + self.scale * 0.5, wyf + self.scale * 0.5)
        love.graphics.setColor(c[1], c[2], c[3], alpha)
        love.graphics.print(f.text, wxf, wyf)
      end
    end
  end

  if ui.overlay then self:drawOverlay(ui) end
end


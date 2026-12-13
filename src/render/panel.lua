-- The side panel and the message log. src/render.lua requires this file, which adds its methods to Render
-- and shares the core's locals through src.render.kit.
local K = require("src.render.kit")
local Render = K.Render
local U, R, CH, PANEL_X, PANEL_W, rgb = K.U, K.R, K.CH, K.PANEL_X, K.PANEL_W, K.rgb

---------------------------------------------------------------------------
-- Panel (canvas shapes) and text (window space)
---------------------------------------------------------------------------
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

function Render:drawPanel()
  if self.worldQuad then return end
  local P = self.P
  self:frame("panel", PANEL_X, 0, PANEL_W, CH)
  if self.game.mode.panel then return end -- the mode fills the panel itself (drawText: modePanel)
  local v = self:barValues()
  for i, b in ipairs(BARS) do
    local y = 8 + (i - 1) * 20
    local cur, max = v[b[1]][1], v[b[1]][2]
    rgb(P.ramp[b[3]][1])
    love.graphics.rectangle("fill", PANEL_X + 8, y + 10, PANEL_W - 16, 6)
    rgb(P.ramp[b[3]][2])
    love.graphics.rectangle("fill", PANEL_X + 8, y + 10, (PANEL_W - 16) * U.clamp(cur / math.max(1, max), 0, 1), 6)
    rgb(P.ramp[b[3]][3])
    love.graphics.rectangle("fill", PANEL_X + 8, y + 10, (PANEL_W - 16) * U.clamp(cur / math.max(1, max), 0, 1), 1)
  end
  -- Power icons with cooldown shading.
  local g = self.game
  love.graphics.setShader(self.shader)
  self:sendFixed()
  for i, id in ipairs(g.player.powers) do
    local def = g.D.actions[id]
    local x = PANEL_X + 8 + (i - 1) * 30
    local ready = (g.player.cooldowns[id] or 0) == 0 and g.player.energy >= def.energy
    if def.icon and self.sprites[def.icon] then
      self:sprite(def.icon, x, 100, "arcane", ready and 0 or 1, not ready)
    else
      love.graphics.setShader()
      rgb(P.ramp.arcane[ready and 2 or 1])
      love.graphics.rectangle("fill", x + 2, 102, Render.T - 4, Render.T - 4)
      love.graphics.setShader(self.shader)
    end
  end
  love.graphics.setShader()
  rgb(P.ramp.slate[2])
  love.graphics.rectangle("fill", PANEL_X + 8, 176, PANEL_W - 16, 1)
end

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

-- A heading in the side panel: gold, with a thin rule running to the right edge and an optional quiet
-- note at the right. Returns the y below it.
function Render:sideHeading(text, y, right)
  local s, x, w = self.scale, PANEL_X + 8, PANEL_W - 16
  rgb(self.P.uiRGB.c1)
  self:capsPrint(self.headFont, text, self:wx(x), self:wy(y))
  local tw = self.headFont:getWidth(text) / s
  local rw = 0
  if right then
    love.graphics.setFont(self.smallFont); rgb(self.P.uiRGB.quiet)
    rw = self.smallFont:getWidth(right) / s
    love.graphics.print(right, self:wx(x + w - rw), self:wy(y + 2))
  end
  local a, b = x + tw + 6, x + w - (rw > 0 and rw + 8 or 3)
  if b > a then -- a rule fading out to the right, a diamond at its far end
    self:gradRect(self:wx(a), self:wy(y + 5), (b - a) * s, s, { 0.78, 0.52, 0.22, 1 }, { 0.46, 0.25, 0.20, 0.6 }, true)
    self:diamond(self:wx(b + 1.5), self:wy(y + 5.5), 2 * s)
  end
  return y + 13
end

-- The fortress side panel, after the parts Fortress.sidebar gives: the day and siege, a track of days
-- with the host's window in red, where you are, the stores as tiles, a slot for each room, who is away.
-- Returns the canvas y where it ends.
function Render:drawSidebar(sb)
  local P, s = self.P, self.scale
  local x, w = PANEL_X + 8, PANEL_W - 16
  local IC = self.game.D.tiles.icons
  local cream = { 0.93, 0.88, 0.76 }
  local y = 7
  -- Day and siege.
  rgb(P.uiRGB.c1)
  self:capsPrint(self.headFont, ("Day %d"):format(sb.day), self:wx(x), self:wy(y))
  love.graphics.setFont(self.smallFont); rgb(cream)
  local label = ("Siege %d of %d"):format(sb.siege, sb.sieges)
  love.graphics.printf(label, self:wx(x), self:wy(y + 2), w * s, "right")
  -- The goal at a glance: a mark for each siege to hold, gold for those held, outlined for the one coming.
  local lx = x + w - self.smallFont:getWidth(label) / s - 6 - sb.sieges * 7
  for i = 1, sb.sieges do
    local mx = lx + (i - 1) * 7
    if i < sb.siege then love.graphics.setColor(0.92, 0.72, 0.36, 1); love.graphics.rectangle("fill", self:wx(mx), self:wy(y + 4), 5 * s, 5 * s)
    elseif i == sb.siege then love.graphics.setColor(0.85, 0.25, 0.2, 1); love.graphics.rectangle("line", self:wx(mx) + s / 2, self:wy(y + 4) + s / 2, 4 * s, 4 * s)
    else love.graphics.setColor(0.36, 0.3, 0.27, 1); love.graphics.rectangle("fill", self:wx(mx), self:wy(y + 4), 5 * s, 5 * s) end
  end
  y = y + 14
  -- The track: one cell a day from when the wait began, to the last day the host may come.
  local first, last = sb.from, sb.window[2]
  local n = last - first + 1
  local cell = math.min(12, math.floor((w + 2) / n))
  local tx = x + math.floor((w - (cell * n - 2)) / 2)
  for d = first, last do
    local cx = tx + (d - first) * cell
    local inWindow = d >= sb.window[1] and d <= sb.window[2]
    local arrival = sb.arrival == d
    if arrival then love.graphics.setColor(0.85, 0.2, 0.15, 1)
    elseif inWindow then love.graphics.setColor(sb.arrival and 0.35 or 0.62, 0.16, 0.14, 1)
    elseif d < sb.day then love.graphics.setColor(0.22, 0.17, 0.17, 1)
    else love.graphics.setColor(0.36, 0.3, 0.27, 1) end
    love.graphics.rectangle("fill", self:wx(cx), self:wy(y), (cell - 2) * s, 8 * s)
    if d == sb.day then
      rgb(P.uiRGB.c1)
      love.graphics.rectangle("line", self:wx(cx - 1) + s / 2, self:wy(y - 1) + s / 2, cell * s - s, 10 * s - s)
    end
    -- Numbers under today, the first and last day, and the ends of the host's window.
    if d == first or d == last or d == sb.day or d == sb.window[1] or d == sb.arrival then
      love.graphics.setFont(self.smallFont)
      rgb(d == sb.day and P.uiRGB.c1 or P.uiRGB.quiet)
      love.graphics.printf(tostring(d), self:wx(cx - 8), self:wy(y + 10), (cell + 14) * s, "center")
    end
  end
  y = y + 20
  -- The banner under it.
  local banner = sb.arrival and ("The host arrives on day %d"):format(sb.arrival)
    or ("The host comes on days %d-%d"):format(sb.window[1], sb.window[2])
  self:frame("row", x, y, w, 13, true)
  love.graphics.setColor(sb.arrival and 0.55 or 0.36, 0.12, 0.1, 1)
  love.graphics.rectangle("fill", self:wx(x + 2), self:wy(y + 2), (w - 4) * s, 9 * s)
  love.graphics.setFont(self.smallFont); rgb(cream)
  love.graphics.printf(banner, self:wx(x), self:wy(y + 3), w * s, "center")
  y = y + 18
  -- Where you are.
  y = self:sideHeading("Here", y)
  love.graphics.setFont(self.smallFont); rgb(cream)
  love.graphics.print(sb.where, self:wx(x), self:wy(y))
  y = y + 9
  if sb.room then rgb(P.uiRGB.quiet); love.graphics.printf(sb.room, self:wx(x), self:wy(y), w * s); y = y + 9 end
  y = y + 3
  -- Stores, two tiles to a row.
  y = self:sideHeading("Stores", y)
  local tw = math.floor((w - 4) / 2)
  for i, st in ipairs(sb.stores) do
    local cx = x + ((i - 1) % 2) * (tw + 4)
    local cy = y + math.floor((i - 1) / 2) * 17
    if IC[st.id] then self:screenTile(IC[st.id], cx, cy + 1, 16) end
    love.graphics.setFont(self.smallFont); rgb(cream)
    love.graphics.print(st.name, self:wx(cx + 19), self:wy(cy + 5))
    love.graphics.setFont(self.font)
    if st.n > 0 then rgb(P.uiRGB.c2) else rgb(P.uiRGB.quiet) end
    love.graphics.printf(tostring(st.n), self:wx(cx), self:wy(cy + 5), (tw - 5) * s, "right")
  end
  y = y + math.ceil(#sb.stores / 2) * 17 + 3
  -- The fortress: a slot for each room, its piece drawn when restored, faint while a ruin.
  y = self:sideHeading("Fortress", y, ("%d / %d rooms"):format(sb.working, #sb.rooms))
  local TL = self.game.D.tiles.terrain
  local n = #sb.rooms
  local sw = math.min(22, math.floor((w + 2) / n))
  local sx = x + math.floor((w - (sw * n - 2)) / 2)
  for i, rm in ipairs(sb.rooms) do
    local cx = sx + (i - 1) * sw
    self:frame(rm.state == "built" and "gilt" or "row", cx, y, sw - 2, sw - 2, true)
    local t = TL[rm.tile]
    if t and (not t.blank or (Render.HD and t.hd)) then -- a piece drawn only at 16 px has a blank 8 px entry
      self:screenTile(t, cx + 2, y + 2, sw - 6, math.floor(self.game.frame / 10), false, rm.state == "built", nil, true)
      if rm.state ~= "built" then -- a ruin: its piece washed out to a shadow
        love.graphics.setColor(0.19, 0.14, 0.15, 0.8)
        love.graphics.rectangle("fill", self:wx(cx + 2), self:wy(y + 2), (sw - 6) * s, (sw - 6) * s)
      end
    end
    if rm.state == "lost" then
      love.graphics.setColor(0.7, 0.15, 0.12, 1)
      love.graphics.setLineWidth(s)
      love.graphics.line(self:wx(cx + 4), self:wy(y + 4), self:wx(cx + sw - 6), self:wy(y + sw - 6))
      love.graphics.setLineWidth(1)
    end
  end
  y = y + sw + 2
  love.graphics.setFont(self.smallFont); rgb(P.uiRGB.quiet)
  local _, wrapped = self.smallFont:getWrap(sb.away, w * s)
  love.graphics.printf(sb.away, self:wx(x), self:wy(y), w * s)
  y = y + #wrapped * 9 + 3
  love.graphics.setColor(0.6, 0.45, 0.25, 1)
  love.graphics.rectangle("fill", self:wx(x), self:wy(y), w * s, s)
  y = y + 3
  -- The first days teach by doing: one thing to do next, until it is done (modes/fortress.lua firstSteps).
  if sb.goal then
    y = y + 4
    local _, gw = self.smallFont:getWrap(sb.goal, (w - 12) * s)
    local gh = #gw * 9 + 15
    self:frame("row", x, y, w, gh, true)
    love.graphics.setFont(self.smallFont); rgb(P.uiRGB.c1)
    love.graphics.print("Next", self:wx(x + 6), self:wy(y + 3))
    rgb({ 0.93, 0.88, 0.76 })
    love.graphics.printf(sb.goal, self:wx(x + 6), self:wy(y + 12), (w - 12) * s)
    y = y + gh + 3
  end
  return y
end

-- A mode's own panel (mode.panel returns lines): a line starting with "#" is a heading, in the larger
-- font with a rule under it; "" is a gap. Returns the canvas y where it ends.
function Render:modePanel(lines)
  local P, s = self.P, self.scale
  local x, w = PANEL_X + 8, PANEL_W - 16
  local y = 8
  for _, line in ipairs(lines) do
    if line == "" then
      y = y + 5
    elseif line:sub(1, 1) == "#" then
      local head, right = line:sub(2):match("^([^|]*)|?(.*)$")
      rgb(P.uiRGB.c1)
      self:capsPrint(self.headFont, head, self:wx(x), self:wy(y))
      if right ~= "" then
        love.graphics.setFont(self.smallFont)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(self:coloured(right), self:wx(x), self:wy(y + 1), w * s, "right")
      end
      self:gradRect(self:wx(x), self:wy(y + 11), w * s, s, { 0.78, 0.52, 0.22, 1 }, { 0.46, 0.25, 0.20, 0 }, true)
      y = y + 14
    else
      love.graphics.setFont(self.smallFont)
      love.graphics.setColor(1, 1, 1, 1)
      local _, wrapped = self.smallFont:getWrap(line:gsub("{%w+}", ""), w * s)
      love.graphics.printf(self:coloured(line), self:wx(x), self:wy(y), w * s)
      y = y + #wrapped * self.smallFont:getHeight() * self.smallFont:getLineHeight() / s
    end
  end
  return y
end

function Render:drawText(ui)
  if self.portrait then return self:drawTextPortrait(ui) end
  if self.worldQuad then return self:drawTextLandscapePanel(ui) end
  local g, p, P = self.game, self.game.player, self.P
  local s = self.scale
  local side = g.mode.sidebar and g.mode.sidebar(g)
  if side then
    self.logTop = self:drawSidebar(side) + 2
    return self:drawLogAndFloaters(ui)
  end
  local panel = g.mode.panel and g.mode.panel(g)
  if panel then
    self.logTop = self:modePanel(panel) + 6
    rgb(P.ramp.slate[2])
    love.graphics.rectangle("fill", self:wx(PANEL_X + 8), self:wy(self.logTop), (PANEL_W - 16) * s, math.max(1, s * 0.5))
    self.logTop = self.logTop + 4
    return self:drawLogAndFloaters(ui)
  end
  self.logTop = 180
  love.graphics.setFont(self.smallFont)
  local v = self:barValues()
  for i, b in ipairs(BARS) do
    local y = 8 + (i - 1) * 20
    rgb(P.uiRGB.white)
    love.graphics.print(b[2], self:wx(PANEL_X + 8), self:wy(y))
    local label = ("%d/%d"):format(math.floor(v[b[1]][1] + 0.5), math.floor(v[b[1]][2] + 0.5))
    if b[1] == "poise" and p.engaged then label = "engaged  " .. label end
    rgb(b[1] == "poise" and p.engaged and P.uiRGB.warn or P.uiRGB.quiet)
    love.graphics.printf(label, self:wx(PANEL_X + 8), self:wy(y), (PANEL_W - 16) * s, "right")
  end
  -- Power keys.
  local keys = { fire_bolt = "F", mend = "M", shove = "V" }
  for i, id in ipairs(p.powers) do
    local x = PANEL_X + 8 + (i - 1) * 30
    rgb(P.uiRGB.quiet)
    love.graphics.print(keys[id] or "?", self:wx(x + 1), self:wy(125))
    local cd = p.cooldowns[id] or 0
    if cd > 0 then rgb(P.uiRGB.warn); love.graphics.print(tostring(math.ceil(cd / 40)) .. "s", self:wx(x + 10), self:wy(125)) end
  end
  -- Level, gold, statuses.
  rgb(P.uiRGB.white)
  love.graphics.setFont(self.smallFont)
  local hud = g.mode.hud and g.mode.hud(g) -- a mode may replace this line with its own status
  love.graphics.print(hud or ("Lv %d  XP %d/%d  Gold %d"):format(p.level, p.xp, R.xpToNext(g, p.level), p.gold),
    self:wx(PANEL_X + 8), self:wy(140))
  local st = {}
  for _, name in ipairs(g.statusOrder) do
    if (p.status[name] or 0) > 0 then
      local d = g.D.statuses[name]
      local c = P.ramp[d.ramp][3]
      st[#st + 1] = { c[1], c[2], c[3], 1 }
      st[#st + 1] = d.icon .. " "
    end
  end
  if p.sneaking then st[#st + 1] = { 1, 1, 1, 0.7 }; st[#st + 1] = "Sneak " end
  if p.points > 0 then st[#st + 1] = P.uiRGB.c1; st[#st + 1] = ("+%d pts (C)"):format(p.points) end
  if #st > 0 then love.graphics.print(st, self:wx(PANEL_X + 8), self:wy(156)) end
  -- A mode's own lines under the bars (beyond the gates: where you are, the host, what you carry).
  local trip = g.mode.trip and g.mode.trip(g)
  if trip and #trip > 0 then
    local y = 172
    for _, line in ipairs(trip) do
      love.graphics.printf(self:coloured(line), self:wx(PANEL_X + 8), self:wy(y), (PANEL_W - 16) * s)
      local _, wrapped = self.smallFont:getWrap(line:gsub("{%w+}", ""), (PANEL_W - 16) * s)
      y = y + 10 * math.max(1, #wrapped)
    end
    rgb(P.ramp.slate[2])
    love.graphics.rectangle("fill", self:wx(PANEL_X + 8), self:wy(y + 2), (PANEL_W - 16) * s, math.max(1, s * 0.5))
    self.logTop = y + 8
  end
  return self:drawLogAndFloaters(ui)
end

function Render:drawLogAndFloaters(ui)
  local g, P = self.game, self.P
  local s = self.scale
  -- Log: newest at the bottom.
  love.graphics.setFont(self.smallFont)
  local lh = self.smallFont:getHeight() * self.smallFont:getLineHeight()
  local y = self:wy(CH - 6)
  local width = (PANEL_W - 14) * s
  -- Only the last few messages, a little space between them, the older ones quieter.
  for k = #g.log, math.max(1, #g.log - 5), -1 do
    local text = self:coloured(g.log[k])
    local _, wrapped = self.smallFont:getWrap(g.log[k]:gsub("{%w+}", ""), width)
    y = y - #wrapped * lh
    if y < self:wy(self.logTop or 180) then break end
    local fade = k == #g.log and 1 or (k >= #g.log - 2 and 0.7 or 0.45)
    love.graphics.setColor(1, 1, 1, fade)
    love.graphics.printf(text, self:wx(PANEL_X + 7), y, width)
    y = y - 4 * s
  end

  -- Floating text over actors.
  love.graphics.setFont(self.smallFont)
  for _, f in ipairs(self.floaters) do
    if f.age >= 0 then
      local a = f.actor
      local tx, ty = a.dead and f.x or a.dx, a.dead and f.y or a.dy
      local px, py = self:toScreen(tx, ty)
      if px > -Render.T and px < PANEL_X then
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
  if ui.overlay then self:drawOverlay(ui) end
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
    local cream = { 0.93, 0.88, 0.76 }
    -- Day and siege header with siege marks on the right.
    love.graphics.setFont(fHeadFont); rgb(P.uiRGB.c1)
    love.graphics.print(("Day %d — Siege %d of %d"):format(side.day, side.siege, side.sieges), fx, fy)
    local hh = fHeadFont:getHeight()
    for i = 1, side.sieges do
      local mx = fx + fw - (side.sieges - i + 1) * 7
      if i < side.siege then love.graphics.setColor(0.92, 0.72, 0.36, 1); love.graphics.rectangle("fill", mx, fy + 3, 5, 5)
      elseif i == side.siege then love.graphics.setColor(0.85, 0.25, 0.2, 1); love.graphics.rectangle("line", mx + 0.5, fy + 3.5, 4, 4)
      else love.graphics.setColor(0.36, 0.3, 0.27, 1); love.graphics.rectangle("fill", mx, fy + 3, 5, 5) end
    end
    fy = fy + hh + 2
    -- Day track: one cell per day, host window in red, today outlined.
    local first, last = side.from, side.window[2]
    local dn = last - first + 1
    local cell = math.min(14, math.floor((fw + 2) / dn))
    local tx = fx + math.floor((fw - (cell * dn - 2)) / 2)
    local trackH = 6
    for d = first, last do
      local cx = tx + (d - first) * cell
      local inW = d >= side.window[1] and d <= side.window[2]
      if side.arrival == d then love.graphics.setColor(0.85, 0.2, 0.15, 1)
      elseif inW then love.graphics.setColor(side.arrival and 0.35 or 0.62, 0.16, 0.14, 1)
      elseif d < side.day then love.graphics.setColor(0.22, 0.17, 0.17, 1)
      else love.graphics.setColor(0.36, 0.3, 0.27, 1) end
      love.graphics.rectangle("fill", cx, fy, cell - 2, trackH)
      if d == side.day then
        rgb(P.uiRGB.c1)
        love.graphics.rectangle("line", cx - 0.5, fy - 0.5, cell - 1, trackH + 1)
      end
    end
    fy = fy + trackH + 3
    -- Host window banner.
    local banner = side.arrival and ("Host arrives day %d"):format(side.arrival)
      or ("Host: days %d-%d"):format(side.window[1], side.window[2])
    love.graphics.setFont(fFont); rgb(cream)
    love.graphics.printf(banner, fx, fy, fw, "center")
    fy = fy + fFont:getHeight() + 4
    -- Where you are.
    love.graphics.setFont(fHeadFont); rgb(P.uiRGB.c1)
    love.graphics.print("Here", fx, fy); fy = fy + fHeadFont:getHeight() + 1
    love.graphics.setFont(fFont); rgb(cream)
    love.graphics.print(side.where, fx, fy); fy = fy + fFont:getHeight() + 1
    if side.room then
      rgb(P.uiRGB.quiet)
      local _, rw = fFont:getWrap(side.room, fw)
      love.graphics.printf(side.room, fx, fy, fw)
      fy = fy + #rw * fFont:getHeight() + 2
    end
    -- Stores: compact two-column list.
    if side.stores and #side.stores > 0 then
      fy = fy + 3
      love.graphics.setFont(fHeadFont); rgb(P.uiRGB.c1)
      love.graphics.print("Stores", fx, fy); fy = fy + fHeadFont:getHeight() + 1
      local sw = math.floor((fw - 4) / 2)
      local sh = fFont:getHeight() + 2
      for i, st in ipairs(side.stores) do
        local col = (i - 1) % 2; local row = math.floor((i - 1) / 2)
        local bx, by = fx + col * (sw + 4), fy + row * sh
        love.graphics.setFont(fFont); rgb(cream)
        love.graphics.print(st.name, bx, by)
        if st.n > 0 then rgb(P.uiRGB.c2) else rgb(P.uiRGB.quiet) end
        love.graphics.printf(tostring(st.n), bx, by, sw, "right")
      end
      fy = fy + math.ceil(#side.stores / 2) * sh + 2
    end
    -- Goal.
    if side.goal then
      fy = fy + 3
      love.graphics.setFont(fFont); rgb(P.uiRGB.c1)
      love.graphics.print("Next:", fx, fy); fy = fy + fFont:getHeight() + 1
      rgb(cream)
      local _, gw = fFont:getWrap(side.goal, fw)
      love.graphics.printf(side.goal, fx, fy, fw)
      fy = fy + #gw * fFont:getHeight() + 2
    end
    logTop = fy + 4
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

  -- Log: newest at bottom, walking upward. Leave a bottom margin for the build stamp.
  love.graphics.setFont(fFont)
  local lh = fFont:getHeight() * fFont:getLineHeight()
  local ly = h - 24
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
      if px > -Render.T and px < PANEL_X then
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

-- Landscape phone layout: stat bars + mode text in the right-side panel strip.
function Render:drawTextLandscapePanel(ui)
  local g, p, P = self.game, self.game.player, self.P
  local w, h = love.graphics.getDimensions()
  local fFont     = self.landFont      or self.smallFont
  local fHeadFont = self.landHeadFont  or self.headFont
  local fLblFont  = self.landLabelFont or self.smallFont

  local panelX = self:wx(PANEL_X) + 4
  local panelW = w - panelX - 4

  -- Stat bars: 4 stacked vertically in the top half.
  local v = self:barValues()
  local lh_px  = fLblFont:getHeight()
  local barH   = math.max(3, math.floor(h / 70))
  local statH  = math.floor(h * 0.5 / #BARS)
  local fy = 6
  for i, b in ipairs(BARS) do
    local by = fy + (i - 1) * statH
    local cur, max = v[b[1]][1], v[b[1]][2]
    local fill = U.clamp(cur / math.max(1, max), 0, 1)
    rgb(P.uiRGB.white)
    love.graphics.setFont(fLblFont)
    love.graphics.print(b[2], panelX, by)
    rgb(P.uiRGB.quiet)
    love.graphics.printf(("%d/%d"):format(math.floor(cur + 0.5), math.floor(max + 0.5)), panelX, by, panelW, "right")
    local bar_y = by + lh_px + 2
    rgb(P.ramp[b[3]][1])
    love.graphics.rectangle("fill", panelX, bar_y, panelW, barH)
    rgb(P.ramp[b[3]][2])
    love.graphics.rectangle("fill", panelX, bar_y, panelW * fill, barH)
    rgb(P.ramp[b[3]][3])
    love.graphics.rectangle("fill", panelX, bar_y, panelW * fill, 1)
  end

  local logTop = fy + #BARS * statH + 4
  local side  = g.mode.sidebar and g.mode.sidebar(g)
  local panel = g.mode.panel   and g.mode.panel(g)

  if side then
    love.graphics.setFont(fHeadFont)
    rgb(P.uiRGB.c1)
    love.graphics.printf(("Day %d — Siege %d/%d"):format(side.day, side.siege, side.sieges), panelX, logTop, panelW)
    logTop = logTop + fHeadFont:getHeight() + 2
    love.graphics.setFont(fFont)
    rgb(P.uiRGB.white)
    love.graphics.printf(side.where, panelX, logTop, panelW)
    logTop = logTop + fFont:getHeight() + 4
  elseif panel then
    for _, line in ipairs(panel) do
      if line == "" then
        logTop = logTop + 4
      elseif line:sub(1, 1) == "#" then
        local head = line:sub(2):match("^([^|]*)")
        love.graphics.setFont(fHeadFont)
        rgb(P.uiRGB.c1)
        love.graphics.printf(head, panelX, logTop, panelW)
        logTop = logTop + fHeadFont:getHeight() + 2
      else
        love.graphics.setFont(fFont)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(self:coloured(line), panelX, logTop, panelW)
        local _, wrapped = fFont:getWrap(line:gsub("{%w+}", ""), panelW)
        logTop = logTop + #wrapped * fFont:getHeight() * fFont:getLineHeight()
      end
    end
    logTop = logTop + 4
  else
    local hud = g.mode.hud and g.mode.hud(g)
    if hud then
      love.graphics.setFont(fFont)
      rgb(P.uiRGB.white)
      love.graphics.printf(hud, panelX, logTop, panelW)
      logTop = logTop + fFont:getHeight() + 2
    end
  end

  -- Log: newest at bottom.
  love.graphics.setFont(fFont)
  local lh = fFont:getHeight() * fFont:getLineHeight()
  local ly = h - 6
  for k = #g.log, math.max(1, #g.log - 5), -1 do
    local text = self:coloured(g.log[k])
    local _, wrapped = fFont:getWrap(g.log[k]:gsub("{%w+}", ""), panelW)
    ly = ly - #wrapped * lh
    if ly < logTop then break end
    local fade = k == #g.log and 1 or (k >= #g.log - 2 and 0.7 or 0.45)
    love.graphics.setColor(1, 1, 1, fade)
    love.graphics.printf(text, panelX, ly, panelW)
    ly = ly - 4
  end

  -- Floaters (canvas-space actors projected to window coords).
  love.graphics.setFont(self.smallFont)
  for _, f in ipairs(self.floaters) do
    if f.age >= 0 then
      local a = f.actor
      local tx, ty = a.dead and f.x or a.dx, a.dead and f.y or a.dy
      local px, py = self:toScreen(tx, ty)
      if px > -Render.T and px < PANEL_X then
        local c = P.ramp[f.ramp] and P.ramp[f.ramp][3] or P.uiRGB.white
        local alpha = f.age > 30 and (45 - f.age) / 15 or 1
        local fw2 = self.smallFont:getWidth(f.text)
        local wxf = self:wx(px + Render.T / 2) - fw2 / 2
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

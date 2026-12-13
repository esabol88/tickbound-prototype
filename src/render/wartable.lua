-- The war table, after the owner's War Table design (2026-12; bible: The war table). A window over the
-- fortress: a head with the stores and a close button; five tabs, each a schematic of chambers (rooms as
-- cards with their piece, name and level; walls as bars across the pass); a panel on the right for the
-- chamber chosen, with the one thing to do there and its button; the six walls along the foot.
-- modes/fortress.lua Fortress.warTable builds the prompt; this only lays it out. Every option gets a rect in
-- self.promptRects, so the mouse and the arrows (main.lua) work as on any popup.
local K = require("src.render.kit")
local Render = K.Render
local CW, CH = K.CW, K.CH

local HEXC = {}
local function hex(h, a)
  local c = HEXC[h]
  if not c then
    c = { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
    HEXC[h] = c
  end
  love.graphics.setColor(c[1], c[2], c[3], a or 1)
end

-- The design's colours.
local GOLD, MINT, RED, CREAM, MUTED = "f3c879", "88dec5", "ff8878", "f6ecd8", "c3b7a9"

-- Where each chamber stands on its tab's schematic, in percent of the map (x, y, w, h), as in the design.
local PLAN = {
  watchtower = { 83, 14, 15, 22 }, drill_yard = { 2, 62, 20, 24 },
  barracks = { 5, 14, 24, 32 }, chapel = { 31, 14, 17, 32 }, bakehouse = { 52, 14, 17, 32 },
  workshop = { 71, 14, 24, 32 }, infirmary = { 5, 55, 24, 32 }, forge = { 71, 55, 24, 32 },
  library = { 5, 13, 23, 35 }, great_hall = { 31, 13, 38, 35 }, stair_tower = { 72, 13, 23, 35 },
  kitchen = { 5, 55, 23, 32 }, entrance_hall = { 31, 55, 38, 32 }, cellar_stair = { 72, 55, 23, 32 },
  battlements = { 7, 8, 86, 26 }, quarters = { 7, 48, 40, 40 }, war_room = { 53, 48, 40, 40 },
  cellar = { 30, 14, 40, 40 }, keep_stair = { 34, 66, 32, 22 },
}
local WALL_W = { 60, 56, 49, 31, 37, 48 } -- the walls across the pass, widest where the pass is
-- Each tab's roads (x, y, w, h in percent) and labels ({ x, y, text, arrow = "up" | "down" }).
local GROUND = {
  { roads = { { 47, 0, 6, 100 } },
    labels = { { 50, 4, "ENEMY APPROACH", "down" }, { 50, 96, "INNER TOWN", "down" } } },
  { roads = { { 48.5, 0, 3, 100 }, { 12, 46, 76, 9 }, { 28, 67, 44, 6 } },
    labels = { { 50, 6, "WALL 6", "up" }, { 50, 81, "WELL" }, { 50, 95, "THE KEEP", "down" } }, well = { 50, 70 } },
  { roads = { { 48, 0, 4, 100 }, { 13, 46, 74, 10 } },
    labels = { { 50, 6, "INNER TOWN", "up" }, { 50, 94, "SOUTH GATE", "down" } } },
  { roads = { { 48, 34, 4, 14 }, { 47, 88, 6, 12 }, { 33, 64, 34, 6 } },
    labels = { { 50, 95, "KEEP STAIR", "down" } } },
  { roads = { { 48, 54, 4, 12 }, { 47, 88, 6, 12 } },
    labels = { { 50, 95, "UP TO THE KEEP", "up" } } },
}

-- Window-space helpers over canvas coordinates.
function Render:wtFill(c, a, x, y, w, h)
  hex(c, a); love.graphics.rectangle("fill", self:wx(x), self:wy(y), w * self.scale, h * self.scale)
end
function Render:wtLine(c, a, x, y, w, h, dashed)
  local s = self.scale
  hex(c, a)
  if not dashed then
    love.graphics.setLineWidth(s)
    love.graphics.rectangle("line", self:wx(x) + s / 2, self:wy(y) + s / 2, (w - 1) * s, (h - 1) * s)
    love.graphics.setLineWidth(1)
    return
  end
  for i = 0, w - 1, 4 do
    local l = math.min(2, w - i)
    love.graphics.rectangle("fill", self:wx(x + i), self:wy(y), l * s, s)
    love.graphics.rectangle("fill", self:wx(x + i), self:wy(y + h - 1), l * s, s)
  end
  for j = 0, h - 1, 4 do
    local l = math.min(2, h - j)
    love.graphics.rectangle("fill", self:wx(x), self:wy(y + j), s, l * s)
    love.graphics.rectangle("fill", self:wx(x + w - 1), self:wy(y + j), s, l * s)
  end
end
function Render:wtText(text, x, y, c, font, w, align, a)
  local s = self.scale
  love.graphics.setFont(font or self.smallFont)
  love.graphics.setColor(0, 0, 0, 0.7 * (a or 1))
  if w then love.graphics.printf(text, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5, w * s, align or "left")
  else love.graphics.print(text, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5) end
  hex(c, a)
  if w then love.graphics.printf(text, self:wx(x), self:wy(y), w * s, align or "left")
  else love.graphics.print(text, self:wx(x), self:wy(y)) end
end
-- Letter-spaced capitals, as the design's small labels; returns the width in canvas pixels.
function Render:wtCaps(text, x, y, c, track, measure)
  local f, s = self.smallFont, self.scale
  track = track or 1
  local w = 0
  for ch in text:gmatch(".") do w = w + f:getWidth(ch) / s + track end
  if measure then return w - track end
  love.graphics.setFont(f)
  for ch in text:gmatch(".") do
    love.graphics.setColor(0, 0, 0, 0.6); love.graphics.print(ch, self:wx(x) + s * 0.5, self:wy(y) + s * 0.5)
    hex(c); love.graphics.print(ch, self:wx(x), self:wy(y))
    x = x + f:getWidth(ch) / s + track
  end
  return w - track
end
function Render:wtArrow(x, y, dir, c)
  hex(c)
  local s = self.scale
  local X, Y = self:wx(x), self:wy(y)
  if dir == "up" then love.graphics.polygon("fill", X, Y - 2 * s, X + 2.5 * s, Y + 1.5 * s, X - 2.5 * s, Y + 1.5 * s)
  else love.graphics.polygon("fill", X, Y + 2 * s, X + 2.5 * s, Y - 1.5 * s, X - 2.5 * s, Y - 1.5 * s) end
end
local function wrapCount(font, text, w, s)
  local _, lines = font:getWrap(text, w * s)
  return math.max(1, #lines)
end

-- One chamber card on the schematic.
local CARD = {
  ready = { fill = "173236", edge = "639e95", tier = MINT },
  ruin = { fill = "182233", edge = "78828e", tier = "ddbbb0", dashed = true },
  idle = { fill = "23232b", edge = "6f6e72", tier = MUTED },
  lost = { fill = "2c1720", edge = "a55251", tier = RED },
  held = { fill = "2c1720", edge = "a55251", tier = RED, dashed = true },
  place = { fill = "1c2333", edge = "6c7684", tier = MUTED },
  focus = { fill = "5a3a1f", edge = GOLD, tier = GOLD },
}
function Render:wtCard(c, x, y, w, h, focused, hover, pulse)
  local TL = self.game.D.tiles.terrain
  local st = c.kind == "place" and "place" or ((c.state == "restored" or c.state == "upgraded") and "ready")
    or c.state
  local look = CARD[st] or CARD.place
  local s = self.scale
  self:wtFill("090c14", 1, x - 1, y - 1, w + 2, h + 2)
  self:wtFill("080910", 1, x, y + h + 1, w, 2) -- a drop shadow
  -- The floor, then the state's wash over it.
  if TL.floor then
    love.graphics.setScissor(self:wx(x), self:wy(y), w * s, h * s)
    for ty = 0, h, 12 do for tx = 0, w, 12 do self:screenTile(TL.floor, x + tx, y + ty, 12, 0, false, false, 1, true) end end
    love.graphics.setScissor()
  end
  self:wtFill(focused and CARD.focus.fill or look.fill, 0.8, x, y, w, h)
  if focused then -- a warm glow around the chosen card
    for r = 3, 1, -1 do self:wtLine(GOLD, 0.12, x - r, y - r, w + 2 * r, h + 2 * r) end
  end
  self:wtLine(focused and GOLD or look.edge, 1, x, y, w, h, look.dashed and not focused)
  if hover and not focused then self:wtLine("fff1a9", 0.35 + 0.35 * pulse, x - 2, y - 2, w + 4, h + 4) end
  -- The level, top right.
  local tier = c.kind == "room" and ((c.level > 0 and ("Lv " .. c.level))
    or (c.state == "ruin" and "RUIN") or (c.state == "lost" and "LOST") or (c.state == "held" and "HELD") or "") or ""
  if c.state == "idle" then tier = "IDLE" end
  if tier ~= "" then
    love.graphics.setFont(self.smallFont)
    local tw = self.smallFont:getWidth(tier) / s
    self:wtText(tier, x + w - tw - 4, y + 3, focused and GOLD or look.tier)
  end
  -- The piece and the name.
  local t = c.tile and TL[c.tile]
  local isz = h >= 40 and 18 or 14
  local ny = y + h / 2 + (t and 3 or -4)
  if t then
    local alpha = (c.state == "ruin" or c.state == "lost" or c.state == "held") and 0.55 or 1
    self:screenTile(t, x + (w - isz) / 2, ny - isz - 2, isz, math.floor(self.game.frame / 10), false, true, alpha, true)
  end
  self:wtText(c.name, x + 2, ny, focused and "ffe0a0" or CREAM, self.boldFont, w - 4, "center")
end

function Render:drawWarTable(ui)
  local p, s = ui.prompt.p, self.scale
  local d = p.detail
  local f, bf = self.smallFont, self.boldFont
  local lh = f:getHeight() * f:getLineHeight() / s
  local pulse = 0.5 + 0.5 * math.sin(self.game.frame / 8)
  local TL, IC = self.game.D.tiles.terrain, self.game.D.tiles.icons
  love.graphics.setColor(0.02, 0.02, 0.06, 0.7)
  love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())

  local X, Y, W, H = 12, 10, CW - 24, CH - 20
  local HEAD, TABS, FOOT = 32, 20, 50
  local LW = math.floor(W * 0.67)
  self.promptBox = { x = X, y = Y, w = W, h = H }
  self.promptRects = {}
  local rects = self.promptRects
  -- The window: a dark slate with a gold rim and a darker outer line, as the design.
  self:wtFill("000000", 0.5, X + 2, Y + 4, W, H)
  self:gradRect(self:wx(X), self:wy(Y), W * s, H * s, { 0x21 / 255, 0x1e / 255, 0x2b / 255, 1 }, { 0x10 / 255, 0x11 / 255, 0x1d / 255, 1 }, true)
  self:wtLine("735333", 1, X - 2, Y - 2, W + 4, H + 4)
  self:wtLine("cfa764", 1, X, Y, W, H)

  -- The head: the table's mark, its name, the stores, the close button.
  self:gradRect(self:wx(X + 1), self:wy(Y + 1), (W - 2) * s, (HEAD - 1) * s, { 0x30 / 255, 0x27 / 255, 0x36 / 255, 1 }, { 0x21 / 255, 0x1e / 255, 0x29 / 255, 1 })
  self:wtFill("72543c", 1, X + 1, Y + HEAD, W - 2, 1)
  if TL.war_table then self:screenTile(TL.war_table, X + 9, Y + 6, 20, 0, false, true, 1, true) end
  self:wtText(p.title, X + 36, Y + 8, "ffe2a6", self.midFont)
  local close
  for i, o in ipairs(p.options) do if o.kind == "close" then close = i end end
  local cx = X + W - 30
  self:wtFill("695044", 1, cx, Y + 6, 1, HEAD - 12)
  rects[close] = { x = cx + 1, y = Y + 1, w = 28, h = HEAD - 1 }
  do
    local hot = ui.prompt.sel == close
    hex(hot and "ffffff" or "dbc4a0", 1)
    love.graphics.setLineWidth(s * 1.2)
    local mx, my = cx + 15, Y + HEAD / 2
    love.graphics.line(self:wx(mx - 4), self:wy(my - 4), self:wx(mx + 4), self:wy(my + 4))
    love.graphics.line(self:wx(mx + 4), self:wy(my - 4), self:wx(mx - 4), self:wy(my + 4))
    love.graphics.setLineWidth(1)
  end
  local sx = cx - 10
  for k = #p.stores, 1, -1 do
    local st = p.stores[k]
    local n, name = tostring(st.n), st.id:gsub("^%l", string.upper)
    local nw, mw = bf:getWidth(n) / s, f:getWidth(name) / s
    sx = sx - nw
    self:wtText(n, sx, Y + 11, st.n > 0 and CREAM or "8a8090", bf)
    sx = sx - mw - 3
    self:wtText(name, sx, Y + 12, "cec2b4")
    sx = sx - 13
    if IC[st.id] then self:screenTile(IC[st.id], sx, Y + 11, 10, 0, false, true, 1, true) end
    sx = sx - 12
  end

  -- The tabs.
  local ty0 = Y + HEAD + 1
  self:wtFill("13121d", 1, X + 1, ty0, LW - 1, TABS)
  self:wtFill("373341", 1, X + 1, ty0 + TABS, LW - 1, 1)
  local tw = (LW - 1) / #p.tabs
  for i, o in ipairs(p.options) do
    if o.kind == "tab" then
      local r = { x = X + 1 + (o.tab - 1) * tw, y = ty0, w = tw, h = TABS }
      rects[i] = r
      if o.on then
        self:gradRect(self:wx(r.x), self:wy(r.y), r.w * s, r.h * s, { 0.5, 0.36, 0.18, 0 }, { 0.5, 0.36, 0.18, 0.3 })
        self:wtFill(GOLD, 1, r.x, r.y + r.h - 1.5, r.w, 1.5)
      elseif ui.prompt.sel == i then
        self:wtFill("ffffff", 0.05, r.x, r.y, r.w, r.h)
      end
      self:wtText(o.label, r.x, r.y + 6, o.on and GOLD or (ui.prompt.sel == i and "ffffff" or "c5bfcb"), bf, r.w, "center")
    end
  end

  -- The map: a drafted plan, faint grid on dark slate.
  local mx, my = X + 1, ty0 + TABS + 1
  local mw, mh = LW - 1, Y + H - FOOT - my
  self:wtFill("10121b", 1, mx, my, mw, mh)
  hex("8883ac", 0.05)
  for gx = mx, mx + mw, 7 do love.graphics.rectangle("fill", self:wx(gx), self:wy(my), s * 0.5, mh * s) end
  for gy = my, my + mh, 7 do love.graphics.rectangle("fill", self:wx(mx), self:wy(gy), mw * s, s * 0.5) end
  local function at(q) return mx + q[1] / 100 * mw, my + q[2] / 100 * mh, q[3] / 100 * mw, q[4] / 100 * mh end
  local ground = GROUND[p.tab] or {}
  love.graphics.setScissor(self:wx(mx), self:wy(my), mw * s, mh * s)
  for _, q in ipairs(ground.roads or {}) do
    local x, y, w, h = at(q)
    if TL.road then
      love.graphics.setScissor(self:wx(math.max(mx, x)), self:wy(math.max(my, y)), math.min(w, mx + mw - x) * s, math.min(h, my + mh - y) * s)
      for yy = 0, h, 10 do for xx = 0, w, 10 do self:screenTile(TL.road, x + xx, y + yy, 10, 0, false, false, 1, true) end end
      love.graphics.setScissor(self:wx(mx), self:wy(my), mw * s, mh * s)
    end
    self:wtFill("181829", 0.62, x, y, w, h)
    self:wtLine("544f55", 0.9, x, y, w, h)
  end
  if ground.well and TL.well then
    local x, y = at({ ground.well[1], ground.well[2], 0, 0 })
    self:screenTile(TL.well, x - 8, y - 8, 16, math.floor(self.game.frame / 10), false, true, 1, true)
  end
  love.graphics.setScissor()
  for _, l in ipairs(ground.labels or {}) do
    local x, y = at({ l[1], l[2], 0, 0 })
    local w = self:wtCaps(l[3], 0, 0, nil, 1.5, true)
    local ax = l[4] and 7 or 0
    self:wtCaps(l[3], x - (w + ax) / 2 + ax, y - 3, "b5abb1", 1.5)
    if l[4] then self:wtArrow(x - (w + ax) / 2 + 2, y + 0.5, l[4], "b5abb1") end
  end
  for i, o in ipairs(p.options) do
    if o.kind == "chamber" then
      local c = o.chamber
      local hover = ui.prompt.sel == i
      if c.kind == "wall" then -- a bar across the pass
        local k = c.wall
        local w = WALL_W[k] or 40
        local x, y, ww, h = at({ 50 - w / 2, 9 + (k - 1) * 13.6, w, 10.2 })
        rects[i] = { x = x, y = y, w = ww, h = h }
        local fallen, nxt = c.state == "fallen", c.state == "next"
        self:wtFill("090c14", 1, x - 1, y - 1, ww + 2, h + 2)
        self:wtFill(fallen and "2b1820" or "213339", 1, x, y, ww, h)
        if fallen then -- red hatching
          love.graphics.setScissor(self:wx(x), self:wy(y), ww * s, h * s)
          hex("55272e", 0.8)
          love.graphics.setLineWidth(s * 2)
          for hx = -h, ww, 6 do love.graphics.line(self:wx(x + hx), self:wy(y + h), self:wx(x + hx + h), self:wy(y)) end
          love.graphics.setLineWidth(1)
          love.graphics.setScissor()
        end
        self:wtLine(o.on and GOLD or (fallen and "a55251" or "648888"), 1, x, y, ww, h)
        if hover and not o.on then self:wtLine("fff1a9", 0.35 + 0.35 * pulse, x - 2, y - 2, ww + 4, h + 4) end
        local label = fallen and (c.name .. "   Fallen") or (c.name .. "   " .. (nxt and "Next in line" or "Held"))
        self:wtText(label, x, y + h / 2 - 4, fallen and RED or (nxt and GOLD or MINT), bf, ww, "center")
      else
        local q = PLAN[c.id] or { 40, 40, 20, 20 }
        local x, y, w, h = at(q)
        x, y, w, h = math.floor(x), math.floor(y), math.floor(w), math.floor(h)
        rects[i] = { x = x, y = y, w = w, h = h }
        self:wtCard(c, x, y, w, h, o.on, hover, pulse)
      end
    end
  end

  -- The panel: the chamber chosen.
  local px = X + LW
  local pw = W - LW - 1
  self:gradRect(self:wx(px + 1), self:wy(ty0), (pw) * s, (Y + H - FOOT - ty0) * s,
    { 0x2b / 255, 0x25 / 255, 0x32 / 255, 1 }, { 0x19 / 255, 0x17 / 255, 0x24 / 255, 1 })
  self:wtFill("655143", 1, px, ty0, 1, Y + H - FOOT - ty0)
  local tx, tyy, tw2 = px + 10, ty0 + 9, pw - 19
  self:wtCaps(d.crumb, tx, tyy, GOLD, 1)
  tyy = tyy + 12
  local c = p.focus
  local t = c and c.tile and TL[c.tile]
  local nameX = tx
  if t then self:screenTile(t, tx, tyy, 18, math.floor(self.game.frame / 10), false, true, 1, true); nameX = tx + 23 end
  self:wtText(d.title, nameX, tyy + 3, "ffe2a6", self.midFont, tx + tw2 - nameX)
  tyy = tyy + 23
  if d.said and c.kind ~= "room" or (d.warn) then
    self:wtText(d.said, tx, tyy, d.warn and RED or MINT, bf, tw2); tyy = tyy + 11
  end
  for _, line in ipairs(d.lines) do
    self:wtText(line, tx, tyy, "cfc8cf", f, tw2)
    tyy = tyy + wrapCount(f, line, tw2, s) * lh + 3
  end
  if d.section then
    tyy = tyy + 2
    self:wtCaps(d.section, tx, tyy, GOLD, 1)
    tyy = tyy + 11
  end
  if d.choice then
    local ch = d.choice
    local th = wrapCount(f, ch.text, tw2 - 12, s) * lh
    local bh = 8 + 10 + th + 4
    self:wtFill(ch.done and "1f2d2c" or "3a3029", 1, tx, tyy, tw2, bh)
    self:wtLine(ch.done and "639e95" or "e5b767", 1, tx, tyy, tw2, bh)
    self:diamond(self:wx(tx + 7), self:wy(tyy + 9), 2.5 * s)
    self:wtText(ch.name, tx + 14, tyy + 5, ch.done and MINT or "ffdb90", bf, tw2 - 18)
    self:wtText(ch.text, tx + 6, tyy + 17, "e0d6cf", f, tw2 - 12)
    tyy = tyy + bh + 6
  end
  if d.cost then -- the cost, each part red if the stores are short of it
    local x = tx
    local first = true
    for _, st in ipairs(p.stores) do
      local n = d.cost[st.id]
      if n then
        if not first then self:wtText("·", x, tyy, MUTED); x = x + 8 end
        local part = ("%d %s"):format(n, st.id)
        self:wtText(part, x, tyy, st.n >= n and MINT or RED)
        x = x + f:getWidth(part) / s + 4
        first = false
      end
    end
    tyy = tyy + 12
  end
  for i, o in ipairs(p.options) do
    if o.kind == "action" then
      local r = { x = tx, y = Y + H - FOOT - 28, w = tw2, h = 20 }
      rects[i] = r
      if o.disabled then
        self:wtFill("2a2733", 1, r.x, r.y, r.w, r.h)
        self:wtLine("4a4556", 1, r.x, r.y, r.w, r.h)
        self:wtText(o.label, r.x, r.y + 6, "9a90a4", bf, r.w, "center")
      else
        local hot = ui.prompt.sel == i
        local top = hot and { 1, 0.93, 0.7, 1 } or { 1, 0.875, 0.6, 1 }
        self:gradRect(self:wx(r.x), self:wy(r.y), r.w * s, r.h * s, top, { 0.86, 0.65, 0.35, 1 })
        self:wtLine("ffedb0", 0.4, r.x + 1, r.y + 1, r.w - 2, r.h - 2)
        love.graphics.setFont(bf); hex("241718")
        love.graphics.printf(o.label, self:wx(r.x), self:wy(r.y + 6), r.w * s, "center")
      end
    end
  end

  -- The foot: the defenses.
  local fy = Y + H - FOOT
  self:wtFill("181722", 1, X + 1, fy, W - 2, FOOT - 1)
  self:wtFill("70553c", 1, X + 1, fy, W - 2, 1)
  self:wtCaps("DEFENSES", X + 10, fy + 12, GOLD, 1.5)
  local lost = p.lost or 0
  self:wtText(lost > 0 and ("%d of 6 fallen"):format(lost) or "All six standing", X + 10, fy + 23, lost > 0 and RED or MINT)
  if p.keep and p.keep.max and p.keep.max > 0 then
    local pct = math.floor(p.keep.health / p.keep.max * 100 + 0.5)
    self:wtText(("Keep %d%%"):format(pct), X + 10, fy + 33, pct >= 60 and "cfc8cf" or GOLD)
  end
  local walls = {}
  for i, o in ipairs(p.options) do if o.kind == "wall" then walls[#walls + 1] = i end end
  local wx0, gap = X + 84, 5
  local cw = (X + W - 10 - wx0 - gap * (#walls - 1)) / math.max(1, #walls)
  for k, i in ipairs(walls) do
    local o, c2 = p.options[i], p.options[i].chamber
    local r = { x = wx0 + (k - 1) * (cw + gap), y = fy + 8, w = cw, h = FOOT - 16 }
    rects[i] = r
    local fallen, nxt = c2.state == "fallen", c2.state == "next"
    self:wtFill(fallen and "281921" or "212032", 1, r.x, r.y, r.w, r.h)
    if fallen then
      love.graphics.setScissor(self:wx(r.x), self:wy(r.y), r.w * s, r.h * s)
      hex("55272e", 0.6); love.graphics.setLineWidth(s * 2)
      for hx = -r.h, r.w, 6 do love.graphics.line(self:wx(r.x + hx), self:wy(r.y + r.h), self:wx(r.x + hx + r.h), self:wy(r.y)) end
      love.graphics.setLineWidth(1); love.graphics.setScissor()
    end
    self:wtLine(o.on and GOLD or (fallen and "a55251" or "464554"), 1, r.x, r.y, r.w, r.h)
    if ui.prompt.sel == i and not o.on then self:wtLine("fff1a9", 0.35 + 0.35 * pulse, r.x - 1, r.y - 1, r.w + 2, r.h + 2) end
    self:wtText(c2.name, r.x + 6, r.y + 5, "f5ead8", bf)
    local colour = fallen and RED or (nxt and GOLD or MINT)
    self:wtText(fallen and "Fallen" or (nxt and "Next in line" or "Held"), r.x + 6, r.y + 15, colour, bf)
    self:wtFill("0a0a13", 1, r.x + 6, r.y + r.h - 7, r.w - 12, 2)
    if not fallen then self:wtFill(colour, 1, r.x + 6, r.y + r.h - 7, r.w - 12, 2) end
  end
end

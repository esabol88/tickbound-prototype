-- The quarters: a playable prototype of the restoration, in the painted upper rooms (art/upper, Erik's
-- SCYLD-Upper-Rooms-Art, 2026-12-19). Two complete paintings, 2048 x 821 each, side by side: the captain's
-- quarters, and east through the passage, the war room. The captain walks their floors; the only way to do
-- anything is to walk into it (Erik: bumping is the sole form of interactivity; the HUD minimal; the map is in
-- the fortress, on the war room's table, not behind a button).
--
--   bump the chest      your pay: silver
--   bump the bed        the winter quilt: what it costs and what it will look like; bump again to restore it
--                       (once restored, bump to sleep until morning, and bump again to sleep)
--   bump the table      the keep's map; any step closes it
--   bump anything else  a line about it
--
-- Walking away from an offer closes it. Esc leaves the prototype. Run from the title (Q) or with --quarters;
-- --quarters-check plays it through and writes report.txt and screenshots (in the market_qa folder).
local Q = {}
local L = love.graphics
local RW, RH = 2048, 821
local ART = "art/upper/"
local SPEED = 380 -- room pixels a second
local FEET_W, FEET_H = 44, 22
local SIEGE_DAY = 5
local QUILT = 7

local saved, back, st, canvas
local A, fonts = {}, {}
local UI

local function img(name)
  if not A[name] then A[name] = L.newImage(ART .. name); A[name]:setFilter("nearest", "nearest") end
  return A[name]
end
local function font(size, display)
  local k = (display and "c" or "a") .. size
  if not fonts[k] then
    fonts[k] = L.newFont("art/fonts/" .. (display and "Cinzel-Bold" or "AtkinsonHyperlegible-Bold") .. ".ttf", size)
  end
  return fonts[k]
end
local function hex(c, a)
  return tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255, a or 1
end
local function text(s, x, y, size, color, w, align, display, alpha)
  L.setFont(font(size, display))
  L.setColor(0, 0, 0, 0.55 * (alpha or 1)); L.printf(s, x + 2, y + 2, w or 2000, align or "left")
  L.setColor(hex(color or "f2eee4", alpha)); L.printf(s, x, y, w or 2000, align or "left")
  L.setColor(1, 1, 1, 1)
end

---------------------------------------------------------------------------
-- The rooms. World x runs 0-4096: the quarters, then the war room (offset 2048). Rects are x1, y1, x2, y2 in
-- room pixels; the captain stands where his feet's box fits the floor and meets nothing solid.
---------------------------------------------------------------------------
local W2 = RW
Q.FLOOR = {
  { 210, 320, 1840, 762 },             -- the quarters
  { 1820, 414, W2 + 225, 500 },        -- the passage between them
  { W2 + 205, 297, W2 + 1907, 764 },   -- the war room
}
-- Things to walk into: solid, with what bumping them does. The wall pieces (window, banner, shelf) stand
-- north of the floor; walking into the wall below them is bumping them.
Q.THINGS = {
  { id = "fire", 296, 240, 542, 336, line = "The fire is low, but it holds." },
  { id = "wood", 230, 240, 300, 332, line = "Split pine. Enough for three nights." },
  { id = "desk", 674, 226, 868, 326, line = "Orders from the south. None of them signed." },
  { id = "books", 668, 296, 792, 374, line = "The keep's ledgers. No one has kept them since the autumn." },
  { id = "stand", 1114, 222, 1186, 318, line = "A candle, and a cup gone cold." },
  { id = "bed", 1186, 180, 1322, 378 },
  { id = "chest", 1340, 262, 1432, 348 },
  { id = "shelf", 212, 570, 390, 780, line = "The shelf gave way. The books are still dry." },
  { id = "tomes", 366, 702, 492, 780, line = "The shelf gave way. The books are still dry." },
  { id = "arms", 1722, 576, 1846, 780, line = "Your old shield. The paint has flaked away." },
  { id = "window", 1580, 0, 1716, 322, line = "Snow on the pass. Nothing moves on it." },
  { id = "banner", 572, 0, 698, 322, line = "The keep's old colours." },
  { id = "table", W2 + 760, 386, W2 + 1304, 664 },
  { id = "rolls", W2 + 896, 0, W2 + 1172, 299, line = "Rolls of the keep's accounts, a hundred years deep." },
  { id = "crates", W2 + 212, 564, W2 + 434, 780, line = "Maps of the passes, rolled tight." },
  { id = "rack", W2 + 1670, 494, W2 + 1902, 780, line = "Spears, waiting for the walls." },
  { id = "westpass", W2 + 416, 0, W2 + 564, 299, line = "The pass, white to the edge of the sky." },
  { id = "eastpass", W2 + 1470, 0, W2 + 1620, 299, line = "The pass, white to the edge of the sky." },
}
local BY = {}
for _, t in ipairs(Q.THINGS) do BY[t.id] = t end

local function inside(px, py, r) return px >= r[1] and px <= r[3] and py >= r[2] and py <= r[4] end
local function overlaps(a1, b1, a2, b2, r) return a1 < r[3] and a2 > r[1] and b1 < r[4] and b2 > r[2] end
local function onFloor(x, y)
  for _, r in ipairs(Q.FLOOR) do if inside(x, y, r) then return true end end
end
-- what the feet's box at (x, y) runs into: false if nothing, else the thing (or "wall")
local function blockedAt(x, y)
  local x1, y1, x2, y2 = x - FEET_W / 2, y - FEET_H / 2, x + FEET_W / 2, y + FEET_H / 2
  for _, t in ipairs(Q.THINGS) do if overlaps(x1, y1, x2, y2, t) then return t end end
  if not (onFloor(x1, y1) and onFloor(x2, y1) and onFloor(x1, y2) and onFloor(x2, y2)) then return "wall" end
  return false
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local function fresh()
  st = {
    x = 1209, y = 476, face = "down", walk = 0, moving = false,
    camx = 0, silver = 0, day = 1, chest = false, restored = false, restoredAt = nil,
    offer = nil,       -- { kind = "quilt" or "sleep", at = time }: an offer stands while you are near the bed
    contact = nil,     -- the thing being walked into this push (a bump fires when a push meets something new)
    nudge = 0, nudgeX = 0, nudgeY = 0,
    line = nil,        -- { text, until }
    map = nil,         -- { at = time } while the war room's map is open
    fade = nil,        -- { at, mid = function } while the screen fades (sleep)
    time = 0, input = nil,
  }
end
Q.state = function() return st end

local function say(s, long) st.line = { s, st.time + (long or 3.2) } end

local function nearBed() return math.abs(st.x - 1254) < 220 and st.y < 560 end

-- What bumping each thing does.
local function bump(t)
  if t == "wall" then return end
  if t.id == "chest" then
    if not st.chest then st.chest = true; st.silver = st.silver + 12; say("Your pay, left in the chest.   +12 silver")
    else say("The chest is empty.") end
  elseif t.id == "bed" then
    if not st.restored then
      if st.offer and st.offer.kind == "quilt" then
        if st.silver >= QUILT then
          st.silver = st.silver - QUILT; st.restored = true; st.restoredAt = st.time; st.offer = nil
          say("The winter quilt.   −" .. QUILT .. " silver", 4)
        else st.offer.short = st.time; say("Not enough silver.") end
      else st.offer = { kind = "quilt", at = st.time } end
    else
      if st.offer and st.offer.kind == "sleep" then
        st.offer = nil
        st.fade = { at = st.time, mid = function()
          st.day = st.day + 1; st.x, st.y, st.face = 1254, 420, "down"
        end }
      else st.offer = { kind = "sleep", at = st.time } end
    end
  elseif t.id == "table" then
    st.map = { at = st.time }
  elseif t.line then say(t.line) end
end

---------------------------------------------------------------------------
-- Update
---------------------------------------------------------------------------
local DIRS = { up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }
local KEYS = { up = { "up", "w" }, down = { "down", "s" }, left = { "left", "a" }, right = { "right", "d" } }
local function held()
  if st.input then return st.input end
  local dx, dy = 0, 0
  for name, keys in pairs(KEYS) do
    for _, k in ipairs(keys) do if love.keyboard.isDown(k) then dx, dy = dx + DIRS[name][1], dy + DIRS[name][2]; break end end
  end
  return { math.max(-1, math.min(1, dx)), math.max(-1, math.min(1, dy)) }
end

function Q.update(dt)
  dt = math.min(dt, 1 / 20)
  st.time = st.time + dt
  if st.fade then
    local a = st.time - st.fade.at
    if a > 0.9 and st.fade.mid then st.fade.mid(); st.fade.mid = nil; say("Morning. Day " .. st.day .. ".") end
    if a > 1.8 then st.fade = nil end
    return
  end
  local d = held()
  if st.map then
    -- a fresh step closes it (not the push that opened it, still held)
    if d[1] == 0 and d[2] == 0 then st.map.released = true
    elseif st.map.released and st.time - st.map.at > 0.25 then st.map = nil; st.contact = nil end
    return
  end
  local pushed = nil
  st.moving = false
  if d[1] ~= 0 or d[2] ~= 0 then
    if d[2] < 0 then st.face = "up" elseif d[2] > 0 then st.face = "down" end
    if d[1] < 0 then st.face = "left" elseif d[1] > 0 then st.face = "right" end
    local len = math.sqrt(d[1] * d[1] + d[2] * d[2])
    local step = SPEED * dt / len
    -- each axis on its own, so you slide along what you meet
    for axis = 1, 2 do
      local v = d[axis]
      if v ~= 0 then
        local nx, ny = st.x + (axis == 1 and v * step or 0), st.y + (axis == 2 and v * step or 0)
        local b = blockedAt(nx, ny)
        if b then pushed = pushed or b
        else st.x, st.y = nx, ny; st.moving = true end
      end
    end
    if st.moving then st.walk = st.walk + dt end
  end
  -- a bump: the push meets something it was not already against
  if pushed and pushed ~= "wall" then
    if st.contact ~= pushed then
      st.contact = pushed; st.nudge = st.time; st.nudgeX, st.nudgeY = d[1], d[2]
      bump(pushed)
    end
  elseif not pushed then st.contact = nil end
  if st.offer and not nearBed() then st.offer = nil end
  if st.line and st.time > st.line[2] then st.line = nil end
  -- the view: the room the captain is in, panned to when he crosses
  local target = st.x < RW and 0 or RW
  st.camx = st.camx + (target - st.camx) * math.min(1, dt * 5)
  if math.abs(target - st.camx) < 0.5 then st.camx = target end
end

---------------------------------------------------------------------------
-- Draw (everything in room pixels, on a 2048 x 821 canvas, then fitted to the window)
---------------------------------------------------------------------------
local ROW = { down = 0, up = 1, right = 2, left = 2 }
local WALKCYCLE = { 1, 2, 3, 4 }
local quads = {}
local function captain()
  local sheet = img("Actor/captain32.png")
  local col = st.moving and WALKCYCLE[math.floor(st.walk * 9) % 4 + 1] or 0
  local row = ROW[st.face]
  local k = row * 7 + col
  quads[k] = quads[k] or L.newQuad(col * 32, row * 32, 32, 32, sheet:getDimensions())
  local nb = math.max(0, 1 - (st.time - st.nudge) / 0.18)
  local ox, oy = st.nudgeX * 10 * math.sin(nb * math.pi), st.nudgeY * 10 * math.sin(nb * math.pi)
  local x, y = math.floor(st.x - 48 + ox), math.floor(st.y - 93 + oy)
  L.setColor(1, 1, 1, 1)
  L.draw(img("Actor/Shadow.png"), math.floor(st.x - 160 + ox), math.floor(st.y - 214 + oy))
  if st.face == "left" then L.draw(sheet, quads[k], x + 96, y, 0, -3, 3)
  else L.draw(sheet, quads[k], x, y, 0, 3, 3) end
end

local function panel(x, y, w, h)
  if UI then UI.panel("panel_navy", x, y, w, h, 0)
  else L.setColor(0.03, 0.05, 0.12, 0.94); L.rectangle("fill", x, y, w, h, 10); L.setColor(1, 1, 1) end
end

-- the bed's offer, beside the bed
local function offer()
  local o = st.offer
  local a = math.min(1, (st.time - o.at) / 0.18)
  local x, y, w = 1452, 150, 540
  L.push(); L.translate(0, (1 - a) * 12)
  L.setColor(1, 1, 1, a)
  if o.kind == "quilt" then
    local h = 470
    panel(x, y, w, h)
    text("The winter quilt", x, y + 26, 34, "ffcc82", w, "center", true, a)
    L.setColor(1, 1, 1, a)
    L.draw(img("Restoration/Before.png"), x + 46, y + 84, 0, 0.9, 0.9)
    L.draw(img("Restoration/After.png"), x + w - 46 - 158, y + 84, 0, 0.9, 0.9)
    L.setColor(hex("ffcc82", a)); local ax, ay = x + w / 2, y + 184 -- the arrow, before to after
    L.rectangle("fill", ax - 18, ay - 6, 22, 12); L.polygon("fill", ax + 2, ay - 17, ax + 22, ay, ax + 2, ay + 17)
    local enough = st.silver >= QUILT
    local shake = o.short and math.max(0, 1 - (st.time - o.short) / 0.4) or 0
    local sx = math.sin(st.time * 60) * 8 * shake
    L.setColor(1, 1, 1, a); L.draw(img("HUD/coin.png"), x + 160 + sx, y + 300, 0, 0.6, 0.6)
    text(QUILT .. " silver", x + 212 + sx, y + 304, 28, enough and "f2eee4" or "e0705a", 300, "left", false, a)
    text("You have " .. st.silver .. ".", x, y + 356, 22, "b9bdcc", w, "center", false, a)
    text(enough and "Walk into the bed again to restore it." or "Look around the room for silver.", x, y + 398, 22,
      enough and "8bdfbf" or "b9bdcc", w, "center", false, a)
  else
    local h = 190
    panel(x, y, w, h)
    text("Your bed", x, y + 26, 34, "ffcc82", w, "center", true, a)
    text("Sleep until morning.", x, y + 86, 24, "f2eee4", w, "center", false, a)
    text("Walk into the bed again to sleep.", x, y + 124, 22, "8bdfbf", w, "center", false, a)
  end
  L.pop(); L.setColor(1, 1, 1, 1)
end

-- the keep's map, open on the war room's table
local MAPQ = { quarters = { 1140, 351, 78, 120 }, warroom = { 1218, 351, 141, 120 } }
local function drawMap(sw, sh)
  local m = img("Map/Keep.png")
  local a = math.min(1, (st.time - st.map.at) / 0.25)
  L.setColor(0, 0, 0, 0.8 * a); L.rectangle("fill", 0, 0, sw, sh)
  local k = math.min(sw / 1440, (sh - 40) / 936) * (0.96 + 0.04 * a)
  local mx, my = (sw - 1440 * k) / 2, (sh - 936 * k) / 2
  L.push(); L.translate(mx, my); L.scale(k)
  L.setColor(1, 1, 1, a); L.draw(m, 0, 0)
  local pulse = 0.55 + 0.45 * math.sin(st.time * 4)
  for id, b in pairs(MAPQ) do
    local here = id == "warroom"
    if id == "quarters" and st.restored then
      L.setBlendMode("add"); L.setColor(1, 0.72, 0.35, 0.22 * a); L.rectangle("fill", b[1], b[2], b[3], b[4]); L.setBlendMode("alpha")
    end
    L.setLineWidth(3); L.setColor(1, 0.8, 0.5, (here and pulse or 0.7) * a); L.rectangle("line", b[1], b[2], b[3], b[4])
  end
  L.pop()
  L.setLineWidth(1)
  local function label(s, b, dy)
    local x, y = mx + (b[1] + b[3] / 2) * k, my + (b[2] + dy) * k
    L.setFont(font(math.max(12, math.floor(15 * k / 0.7)))); local w = L.getFont():getWidth(s) + 16
    L.setColor(0.02, 0.03, 0.08, 0.85 * a); L.rectangle("fill", x - w / 2, y - 4, w, L.getFont():getHeight() + 8, 6)
    L.setColor(1, 0.85, 0.6, a); L.print(s, math.floor(x - w / 2 + 8), math.floor(y))
  end
  label("Your quarters", MAPQ.quarters, -36)
  label("You are here", MAPQ.warroom, MAPQ.warroom[4] + 10)
  L.setColor(1, 1, 1, 1)
end

function Q.draw()
  local sw, sh = L.getDimensions()
  L.setCanvas(canvas); L.clear(0, 0, 0, 1)
  L.push(); L.translate(-math.floor(st.camx), 0)
  L.setColor(1, 1, 1, 1)
  if st.camx < RW - 1 then
    L.draw(img("Rooms/Quarters.png"), 0, 0)
    if st.restored then
      L.setColor(1, 1, 1, math.min(1, (st.time - st.restoredAt) / 1.1)); L.draw(img("Rooms/Quarters-restored.png"), 0, 0)
      L.setColor(1, 1, 1, 1)
    end
  end
  if st.camx > 1 then L.draw(img("Rooms/War-Room.png"), RW, 0) end
  -- the hammer over the bed: there is something to restore here
  if not st.restored then
    L.draw(img("HUD/06-Restore-hammer.png"), 1192, 81 + math.floor(math.sin(st.time * 2.6) * 5))
  elseif UI and st.time - st.restoredAt < 1.2 then
    local m, b = L.getBlendMode(); L.setBlendMode("add", "alphamultiply")
    UI.draw("moment_sparks", st.time - st.restoredAt, 1254 - 480, 280 - 240); L.setBlendMode(m, b)
  end
  captain()
  if st.line then
    local fa = math.min(1, (st.line[2] - st.time) / 0.4)
    L.setFont(font(26)); local w = L.getFont():getWidth(st.line[1]) + 40
    local cx = math.max(w / 2 + 10 + st.camx, math.min(st.camx + RW - w / 2 - 10, st.x))
    local y = st.y - 150
    L.setColor(0.02, 0.03, 0.08, 0.82 * fa); L.rectangle("fill", cx - w / 2, y, w, 46, 10)
    text(st.line[1], cx - w / 2, y + 9, 26, "f2eee4", w, "center", false, fa)
  end
  L.pop()
  if st.offer and st.camx < 1 then offer() end
  -- the HUD: the day, and the days to the siege; nothing else
  L.setColor(1, 1, 1, 1); L.draw(img("HUD/No-text.png"), 0, 0)
  text("Day " .. st.day, 0, 22, 25, "f2eee4", 158, "right", true)
  text("Morning", 192, 22, 25, "ffcc82", 300, "left", true)
  local left = SIEGE_DAY - st.day
  local siege = left > 1 and ("Siege in " .. left .. " days") or left == 1 and "Siege tomorrow" or "Siege tonight"
  text(siege, 1500, 22, 25, left <= 1 and "ffcc82" or "f2eee4", 461, "right", true)
  if st.fade then
    local a = st.time - st.fade.at
    L.setColor(0, 0, 0, a < 0.9 and a / 0.9 or math.max(0, 1 - (a - 0.9) / 0.9)); L.rectangle("fill", 0, 0, RW, RH)
  end
  L.setCanvas()
  -- fitted to the window, letterboxed
  L.clear(0, 0, 0, 1)
  local k = math.min(sw / RW, sh / RH)
  L.setColor(1, 1, 1, 1)
  L.draw(canvas, math.floor((sw - RW * k) / 2), math.floor((sh - RH * k) / 2), 0, k, k)
  if st.map then drawMap(sw, sh) end
end

---------------------------------------------------------------------------
-- Start, leave, and the check
---------------------------------------------------------------------------
function Q.leave()
  if not saved then return end
  for k, v in pairs(saved) do love[k] = v or nil end
  saved = nil
  if back then back() end
end

local function check()
  local function log(s) print(s); love.filesystem.append("report.txt", s .. "\n") end
  love.filesystem.write("report.txt", "QUARTERS\n")
  local function frames(n, dir)
    st.input = dir or { 0, 0 }
    for _ = 1, n do Q.update(1 / 60); coroutine.yield() end
    st.input = { 0, 0 }; Q.update(1 / 60); coroutine.yield()
  end
  local function shot(name) love.graphics.captureScreenshot(name .. ".png"); coroutine.yield(); coroutine.yield() end
  local function walkTo(x, y)
    for _ = 1, 900 do
      local dx, dy = x - st.x, y - st.y
      if math.abs(dx) < 8 and math.abs(dy) < 8 then break end
      st.input = { math.abs(dx) >= 8 and (dx > 0 and 1 or -1) or 0, math.abs(dy) >= 8 and (dy > 0 and 1 or -1) or 0 }
      Q.update(1 / 60); coroutine.yield()
    end
    st.input = { 0, 0 }; Q.update(1 / 60)
    assert(math.abs(st.x - x) < 12 and math.abs(st.y - y) < 12, ("walk to %d,%d stopped at %d,%d"):format(x, y, st.x, st.y))
  end
  fresh()
  frames(20); shot("q_start")
  -- walls hold
  walkTo(1209, 476); frames(120, { 0, 1 }); assert(st.y <= 762 and st.y > 700, "the south wall holds: " .. st.y)
  log("Walls hold")
  -- the bed with no silver: the offer, and no sale
  walkTo(1254, 420); frames(40, { 0, -1 })
  assert(st.offer and st.offer.kind == "quilt", "bumping the bed offers the quilt"); shot("q_offer")
  frames(4); frames(20, { 0, -1 }); assert(not st.restored and st.silver == 0, "no silver, no quilt")
  log("The bed offers the quilt; without silver nothing is bought")
  -- walking away withdraws the offer
  walkTo(1254, 620); assert(not st.offer, "walking away closes the offer")
  -- the chest: silver, once
  walkTo(1386, 420); frames(30, { 0, -1 }); assert(st.silver == 12, "the chest pays 12: " .. st.silver)
  frames(4); frames(20, { 0, -1 }); assert(st.silver == 12, "the chest pays once"); shot("q_chest")
  log("The chest pays once")
  -- the quilt: bump, bump again
  walkTo(1254, 420); frames(30, { 0, -1 }); assert(st.offer, "the offer again")
  frames(4); frames(20, { 0, -1 })
  assert(st.restored and st.silver == 12 - QUILT, "bumping again restores the quilt")
  frames(30); shot("q_sparks"); frames(80); walkTo(1100, 520); shot("q_restored")
  log("Bumping again restores the quilt: " .. st.silver .. " silver left")
  -- sleep: bump, bump again, a new day
  walkTo(1254, 420); frames(30, { 0, -1 }); assert(st.offer and st.offer.kind == "sleep", "the restored bed offers sleep")
  frames(4); frames(20, { 0, -1 }); for _ = 1, 130 do Q.update(1 / 60); coroutine.yield() end
  assert(st.day == 2 and not st.fade, "sleeping brings day 2: " .. st.day)
  log("The restored bed sleeps you to day 2")
  -- a flavour line
  walkTo(420, 400); frames(30, { 0, -1 }); assert(st.line and st.line[1]:find("fire"), "the fire has a line"); shot("q_line")
  -- east through the passage to the war room
  walkTo(1700, 456); walkTo(2300, 456)
  for _ = 1, 90 do Q.update(1 / 60); coroutine.yield() end
  assert(st.camx == RW, "the view moves to the war room: " .. st.camx); shot("q_warroom")
  log("East through the passage to the war room")
  -- the map, on the table; a step closes it
  walkTo(W2 + 1030, 720); frames(30, { 0, -1 }); assert(st.map, "the table opens the map")
  frames(30); shot("q_map")
  frames(10, { 0, 1 }); assert(not st.map, "a step closes the map")
  log("The table opens the map; a step closes it")
  walkTo(W2 + 600, 720); walkTo(W2 + 600, 456); walkTo(2300, 456); walkTo(1500, 456)
  for _ = 1, 90 do Q.update(1 / 60); coroutine.yield() end
  assert(st.camx == 0, "back to the quarters")
  log("PASS")
end

function Q.start(args, onBack)
  back = onBack
  saved = {}
  for _, k in ipairs({ "update", "draw", "keypressed", "keyreleased", "mousepressed", "mousereleased", "mousemoved", "wheelmoved", "textinput", "resize" }) do
    saved[k] = love[k] or false
  end
  canvas = canvas or L.newCanvas(RW, RH)
  local ok, pack = pcall(require, "art.keep8ui.keep8ui")
  if ok and pcall(pack.configure) then UI = pack end
  fresh()
  local runCheck
  for _, a in ipairs(args or {}) do if a == "--quarters-check" then runCheck = true end end
  local co = runCheck and coroutine.create(check)
  love.update = function(dt)
    if co then
      local ok2, err = coroutine.resume(co)
      if not ok2 then love.filesystem.append("report.txt", "FAIL " .. tostring(err) .. "\n"); print(err); love.event.quit(1) end
      if coroutine.status(co) == "dead" then love.event.quit(0) end
    else Q.update(dt) end
  end
  love.draw = Q.draw
  love.keypressed = function(k)
    if k == "escape" then
      if st.map then st.map = nil else Q.leave() end
    end
  end
  love.mousepressed, love.mousereleased, love.mousemoved, love.wheelmoved, love.textinput = nil, nil, nil, nil, nil
  love.keyreleased = nil
  love.resize = nil
end

return Q

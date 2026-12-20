-- The quarters: a playable prototype of the restoration, in the painted upper rooms (art/upper, Erik's
-- SCYLD-Upper-Rooms-Art, 2026-12-19). Two complete paintings, 2048 x 821 each, side by side: the captain's
-- quarters, and east through the passage, the war room. The captain walks their floors; the only way to do
-- anything is to walk into it (Erik: bumping is the sole form of interactivity; the HUD minimal; the map is in
-- the fortress, on the war room's table, not behind a button).
--
--   the chest          opens: your pay
--   the bed            one menu: restore it (what it costs, before and after), rest a watch, or sleep.
--                      Left and right choose; walking into the bed again confirms; stepping back leaves.
--                      The hammer over the bed says there is something to restore: grey until you can afford it.
--   the window         a menu: watch the pass until the next watch (time passes only when you choose it)
--   the table          the keep's map; a fresh step closes it
--   anything else      a line about it
--
-- The day runs in four watches, and the window light follows them. Flames flicker. The siege is a guess: the
-- scouts' estimate, made each morning, is a day out either way, until the host is in sight on the day itself.
-- Esc leaves. Run from the title (Q) or with --quarters;
-- --quarters-check plays it through and writes report.txt and screenshots (in the market_qa folder).
local Q = {}
local L = love.graphics
local RW, RH = 2048, 821
local ART = "art/upper/"
local SPEED = 400 -- room pixels a second
local SCALE = 4   -- the captain's 32 px cells, drawn at 4x: at 3x (the mockup's) the room's candles stood up to his chest
local FEET_W, FEET_H = 56, 26
local QUILT = 7
local WATCHES = { "Morning", "Midday", "Evening", "Night" }

local saved, back, st, canvas, grey, glow
local A, fonts, meshes = {}, {}, {}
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
-- north of the floor; walking into the wall below them is bumping them. `gone` hides a thing.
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
  { id = "window", 1580, 0, 1716, 322 },
  { id = "banner", 572, 0, 698, 322, line = "The keep's old colours." },
  { id = "table", W2 + 760, 386, W2 + 1304, 664 },
  { id = "rolls", W2 + 896, 0, W2 + 1172, 299, line = "Rolls of the keep's accounts, a hundred years deep." },
  { id = "crates", W2 + 212, 564, W2 + 434, 780, line = "Maps of the passes, rolled tight." },
  { id = "rack", W2 + 1670, 494, W2 + 1902, 780, line = "Spears, waiting for the walls." },
  { id = "window", W2 + 416, 0, W2 + 564, 299 },
  { id = "window", W2 + 1470, 0, W2 + 1620, 299 },
}

-- The light: each flame's glow (x, y, radius, strength), and each window's beam (the window's sill, two
-- points, then where the beam meets the floor, two points) and glass.
Q.FLAMES = {
  { 420, 262, 260, 0.30, "fire" }, { 902, 112, 170, 0.28 }, { 1500, 112, 170, 0.28 }, { 1158, 214, 110, 0.30 },
  { 407, 688, 170, 0.30 },
  { W2 + 676, 116, 170, 0.28 }, { W2 + 1380, 116, 170, 0.28 }, { W2 + 826, 400, 130, 0.30 },
  { W2 + 1252, 400, 130, 0.30 }, { W2 + 1715, 664, 170, 0.30 },
}
Q.BEAMS = {
  { 1592, 205, 1716, 205, 1600, 540, 1120, 470 },
  { W2 + 425, 236, W2 + 560, 236, W2 + 720, 480, W2 + 520, 500 },
  { W2 + 1478, 236, W2 + 1612, 236, W2 + 1530, 500, W2 + 1330, 480 },
}
Q.GLASS = { { 1590, 60, 122, 150 }, { W2 + 432, 66, 126, 168 }, { W2 + 1478, 66, 126, 168 } }
-- each watch: the room's grade, the beam's tint (multiplied) and its light (added), the glass's tint, the flames' strength
local LIGHT = {
  { grade = { 1, 1, 1 }, beamMul = { 1, 1, 1 }, beamAdd = { 0.55, 0.72, 1, 0.16 }, glass = { 1, 1, 1 }, flames = 1 },
  { grade = { 1.0, 0.99, 0.96 }, beamMul = { 1, 1, 0.92 }, beamAdd = { 1, 0.97, 0.86, 0.3 }, glass = { 1, 1, 0.95 }, flames = 0.8 },
  { grade = { 0.9, 0.8, 0.7 }, beamMul = { 1, 0.62, 0.42 }, beamAdd = { 1, 0.55, 0.22, 0.32 }, glass = { 1, 0.62, 0.45 }, flames = 1.25 },
  { grade = { 0.42, 0.46, 0.66 }, beamMul = { 0.35, 0.42, 0.62 }, beamAdd = { 0.5, 0.62, 1, 0.05 }, glass = { 0.28, 0.32, 0.55 }, flames = 1.9 },
}

local function inside(px, py, r) return px >= r[1] and px <= r[3] and py >= r[2] and py <= r[4] end
local function overlaps(a1, b1, a2, b2, r) return a1 < r[3] and a2 > r[1] and b1 < r[4] and b2 > r[2] end
local function onFloor(x, y)
  for _, r in ipairs(Q.FLOOR) do if inside(x, y, r) then return true end end
end
-- what the feet's box at (x, y) runs into: false if nothing, else the thing (or "wall")
local function blockedAt(x, y)
  local x1, y1, x2, y2 = x - FEET_W / 2, y - FEET_H / 2, x + FEET_W / 2, y + FEET_H / 2
  for _, t in ipairs(Q.THINGS) do
    if not (t.gone and t.gone()) and overlaps(x1, y1, x2, y2, t) then return t end
  end
  if not (onFloor(x1, y1) and onFloor(x2, y1) and onFloor(x1, y2) and onFloor(x2, y2)) then return "wall" end
  return false
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local function estimate()
  -- the scouts' guess at the days to the siege: right, or a day out either way
  local left = st.siege - st.day
  st.guess = left <= 0 and 0 or math.max(1, left + ({ -1, 0, 0, 1 })[st.rng:random(1, 4)])
end
local function fresh(seed)
  st = {
    x = 1209, y = 500, face = "down", walk = 0, moving = false,
    camx = 0, silver = 0, day = 1, watch = 1, chest = nil, restored = false, restoredAt = nil,
    menu = nil,        -- the bed's menu: { opts = { "restore", "sleep" }, sel, dir = the push that opened it }
    contact = nil,     -- the thing being walked into this push (a bump fires when a push meets something new)
    nudge = -1, nudgeX = 0, nudgeY = 0,
    line = nil,        -- { text, until }
    map = nil,         -- { at = time } while the war room's map is open
    fade = nil,        -- { at, mid = function } while the screen fades (sleep)
    time = 0, input = nil,
    rng = love.math.newRandomGenerator(seed or os.time()),
  }
  st.siege = 1 + st.rng:random(3, 5) -- the host comes on day 4, 5 or 6
  estimate()
end
Q.state = function() return st end

local function say(s, long) st.line = { s, st.time + (long or 3.2) } end
local function pass(n)
  st.watch = math.min(4, st.watch + (n or 1))
end

-- The bed's menu: restore, sleep.
local function restore()
  if st.silver < QUILT then st.menu.short = st.time; say("Not enough silver."); return end
  st.silver = st.silver - QUILT; st.restored = true; st.restoredAt = st.time; st.menu = nil
  local was = WATCHES[st.watch]; pass()
  say("The winter quilt.   −" .. QUILT .. " silver.   The work takes the " .. was:lower() .. ".", 4.5)
end
local function sleep()
  if st.day >= st.siege then st.menu.short = st.time; say("The host is at the walls. There is no sleeping tonight.", 4); return end
  st.menu = nil
  local cold = not st.restored
  st.fade = { at = st.time, mid = function()
    st.day = st.day + 1; st.watch = 1; st.x, st.y, st.face = 1254, 430, "down"; estimate()
    say(st.day >= st.siege and "Morning. Horns on the pass: the host is in sight." or
      (cold and "Morning. A cold night under a torn quilt." or "Morning. You slept warm."), 4)
  end }
end
local function wait(how, after)
  return function()
    st.menu = nil
    local was = WATCHES[st.watch]; pass()
    say(how .. " through the " .. was:lower() .. "." .. (after or ""), 3.6)
  end
end
Q.ACTIONS = { restore = restore, sleep = sleep, rest = wait("You rest"), watch = wait("You watch the pass", " Nothing moves on it.") }
-- while the menu is open the captain stands still: across his push chooses, along it confirms, back leaves.
-- Each counts once per press. Returns true while the menu holds him.
local function menuInput(d)
  local m = st.menu
  local fresh = (d[1] ~= m.last[1] or d[2] ~= m.last[2]) and (d[1] ~= 0 or d[2] ~= 0) and (d[1] == 0 or d[2] == 0)
  m.last = { d[1], d[2] }
  if not fresh then return true end
  local dir = m.dir
  if d[1] == dir[1] and d[2] == dir[2] then Q.ACTIONS[m.opts[m.sel]](); return st.menu ~= nil or st.fade ~= nil
  elseif d[1] == -dir[1] and d[2] == -dir[2] then st.menu = nil; st.contact = nil; return false end
  local across = dir[2] ~= 0 and d[1] or d[2] -- left/right for a push up or down, up/down for one sideways
  m.sel = math.max(1, math.min(#m.opts, m.sel + across))
  return true
end

-- What bumping each thing does.
local function bump(t)
  if t == "wall" then return end
  if t.id == "chest" then
    if not st.chest then st.chest = st.time; st.silver = st.silver + 12; say("Your pay, left in the chest.   +12 silver")
    else say("The chest is empty.") end
  elseif t.id == "bed" then
    local opts = {}
    if not st.restored then opts[#opts + 1] = "restore" end
    if st.watch < 4 then opts[#opts + 1] = "rest" end
    opts[#opts + 1] = "sleep"
    st.menu = { kind = "bed", title = "Your bed", x = 1452, at = st.time, dir = { st.nudgeX, st.nudgeY },
      last = { st.nudgeX, st.nudgeY }, sel = 1, opts = opts }
  elseif t.id == "window" then
    if st.watch < 4 then
      local cx = t[1] < W2 and 1080 or (t[1] < W2 + 1000 and W2 + 620 or W2 + 880)
      st.menu = { kind = "window", title = "The window", x = cx, at = st.time, dir = { st.nudgeX, st.nudgeY },
        last = { st.nudgeX, st.nudgeY }, sel = 1, opts = { "watch" } }
    else say("Too dark to see the pass. Time to sleep.") end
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
    if a > 0.9 and st.fade.mid then st.fade.mid(); st.fade.mid = nil end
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
  if st.menu and menuInput(d) then st.moving = false; return end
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
  local ox, oy = st.nudgeX * 12 * math.sin(nb * math.pi), st.nudgeY * 12 * math.sin(nb * math.pi)
  local size = 32 * SCALE
  local x, y = math.floor(st.x - size / 2 + ox), math.floor(st.y - 31 * SCALE + oy)
  L.setColor(1, 1, 1, 1)
  local sk = SCALE / 3 -- the shadow and his glow were made for the 3x captain
  L.draw(img("Actor/Shadow.png"), math.floor(st.x - 160 * sk + ox), math.floor(st.y - 212 * sk + oy), 0, sk, sk)
  if st.face == "left" then L.draw(sheet, quads[k], x + size, y, 0, -SCALE, SCALE)
  else L.draw(sheet, quads[k], x, y, 0, SCALE, SCALE) end
end

-- The chest, opened: a stand-in until the art (the lid lifted from the painting, the inside dark)
local lidQuad
local function chestOpen()
  if not st.chest then return end
  local room = img("Rooms/Quarters.png")
  lidQuad = lidQuad or L.newQuad(1346, 268, 80, 34, room:getDimensions())
  local a = math.min(1, (st.time - st.chest) / 0.25)
  L.setColor(0.08, 0.05, 0.035, 1); L.rectangle("fill", 1350, 276, 72, 22 * a + 4)
  L.setColor(0.75, 0.75, 0.75, 1); L.draw(room, lidQuad, 1346, 276 - 30 * a, 0, 1, -0.9 * a + (1 - a), 0, 0)
  L.setColor(1, 1, 1, 1)
  local age = st.time - st.chest
  if age < 1.6 then
    local m, b = L.getBlendMode(); L.setBlendMode("add", "alphamultiply")
    local f = math.max(0, 1 - age / 1.6)
    L.setColor(1, 0.85, 0.45, 0.8 * f); L.draw(glow, 1386 - 70, 280 - 70 - age * 30, 0, 140 / 256, 140 / 256)
    L.setBlendMode(m, b)
    L.setColor(1, 1, 1, f); L.draw(img("HUD/coin.png"), 1386 - 24, 220 - age * 60, 0, 48 / 72, 48 / 72)
    L.setColor(1, 1, 1, 1)
  end
end

-- the light of the watch over the room: the grade, the window beams and glass, the flames
local function beamMesh(i, b, top, bottom)
  meshes[i] = meshes[i] or L.newMesh(4, "fan", "dynamic")
  local m = meshes[i]
  m:setVertex(1, b[1], b[2], 0, 0, top[1], top[2], top[3], top[4])
  m:setVertex(2, b[3], b[4], 0, 0, top[1], top[2], top[3], top[4])
  m:setVertex(3, b[5], b[6], 0, 0, bottom[1], bottom[2], bottom[3], bottom[4])
  m:setVertex(4, b[7], b[8], 0, 0, bottom[1], bottom[2], bottom[3], bottom[4])
  return m
end
local function light()
  local W = LIGHT[st.watch]
  local x0 = st.camx
  local bm, ba = L.getBlendMode()
  L.setBlendMode("multiply", "premultiplied")
  L.setColor(W.grade[1], W.grade[2], W.grade[3], 1); L.rectangle("fill", x0, 0, RW, RH)
  for i, b in ipairs(Q.BEAMS) do
    L.setColor(1, 1, 1, 1)
    L.draw(beamMesh(i, b, { W.beamMul[1], W.beamMul[2], W.beamMul[3], 1 }, { 1, 1, 1, 1 }))
  end
  for _, g in ipairs(Q.GLASS) do L.setColor(W.glass[1], W.glass[2], W.glass[3], 1); L.rectangle("fill", g[1], g[2], g[3], g[4]) end
  L.setBlendMode("add", "alphamultiply")
  for i, b in ipairs(Q.BEAMS) do
    local c = W.beamAdd
    L.setColor(1, 1, 1, 1)
    L.draw(beamMesh(10 + i, b, { c[1], c[2], c[3], c[4] }, { c[1], c[2], c[3], 0 }))
  end
  -- flames: each glow breathes on its own noise
  for i, f in ipairs(Q.FLAMES) do
    if f[1] > x0 - 300 and f[1] < x0 + RW + 300 then
      local n = love.math.noise(st.time * (f[5] and 3.2 or 5.5), i * 7.31)
      local n2 = love.math.noise(st.time * 13, i * 3.7)
      local s = f[4] * W.flames * (0.62 + 0.38 * n + 0.12 * (n2 - 0.5))
      local r = f[3] * (0.94 + 0.08 * n)
      L.setColor(1, 0.62, 0.28, math.min(1, s)); L.draw(glow, f[1] - r, f[2] - r, 0, 2 * r / 256, 2 * r / 256)
      L.setColor(1, 0.85, 0.55, math.min(1, s * 0.9)); L.draw(glow, f[1] - r * 0.3, f[2] - r * 0.3, 0, 0.6 * r / 256, 0.6 * r / 256)
    end
  end
  L.setBlendMode(bm, ba); L.setColor(1, 1, 1, 1)
end

-- the hammer over the bed (art/upper Placement.txt): colour when you can afford the restoration, grey when not
local function hammer()
  if st.restored then return end
  local h = img("HUD/06-Restore-hammer.png")
  local k = 1
  local y = 81 + math.floor(math.sin(st.time * 2.6) * 5)
  local can = st.silver >= QUILT
  if not can then L.setShader(grey) end
  L.setColor(1, 1, 1, can and 1 or 0.85)
  L.draw(h, 1192, y, 0, k, k)
  L.setShader(); L.setColor(1, 1, 1, 1)
end

local function panel(x, y, w, h)
  if UI then UI.panel("panel_navy", x, y, w, h, 0)
  else L.setColor(0.03, 0.05, 0.12, 0.94); L.rectangle("fill", x, y, w, h, 10); L.setColor(1, 1, 1) end
end

-- the bed's menu, beside the bed
local function choice(x, y, w, h, on, title, sub, subColor, a, dim)
  L.setColor(on and 0.16 or 0.05, on and 0.13 or 0.07, on and 0.08 or 0.14, 0.95 * a); L.rectangle("fill", x, y, w, h, 8)
  L.setLineWidth(on and 3 or 1.5); L.setColor(hex(on and "ffcc82" or "5a5f78", a)); L.rectangle("line", x, y, w, h, 8); L.setLineWidth(1)
  text(title, x, y + 14, 26, dim and "8a8fa3" or (on and "ffcc82" or "f2eee4"), w, "center", false, a)
  text(sub, x, y + 52, 20, subColor or "b9bdcc", w, "center", false, a)
end
local function optionInfo(id)
  local nxt = WATCHES[math.min(4, st.watch + 1)]:lower()
  if id == "restore" then
    local enough = st.silver >= QUILT
    return "Restore", QUILT .. " silver  ·  a watch", enough and "f2eee4" or "e0705a", not enough
  elseif id == "rest" then return "Rest", "until " .. nxt
  elseif id == "watch" then return "Watch the pass", "until " .. nxt
  else local siege = st.day >= st.siege; return "Sleep", siege and "not tonight" or "until morning", nil, siege end
end
local function menu()
  local m = st.menu
  local a = math.min(1, (st.time - m.at) / 0.18)
  local n = #m.opts
  local w = n >= 3 and 660 or 540
  local x, y = math.min(m.x, (m.x < W2 and 0 or W2) + RW - w - 40), 150
  local shake = m.short and math.max(0, 1 - (st.time - m.short) / 0.4) or 0
  local sx = math.sin(st.time * 60) * 8 * shake
  local preview = m.opts[1] == "restore"
  local h = (preview and 236 or 0) + 322
  L.push(); L.translate(-math.floor(st.camx), (1 - a) * 12)
  L.setColor(1, 1, 1, a)
  panel(x, y, w, h)
  text(m.title, x, y + 26, 34, "ffcc82", w, "center", true, a)
  local cy = y + 90
  if preview then
    L.setColor(1, 1, 1, a)
    local px = x + (w - 2 * 158 - 120) / 2
    L.draw(img("Restoration/Before.png"), px, cy - 6, 0, 0.9, 0.9)
    L.draw(img("Restoration/After.png"), px + 158 + 120, cy - 6, 0, 0.9, 0.9)
    L.setColor(hex("ffcc82", a)); local ax, ay = x + w / 2, cy + 94 -- the arrow, before to after
    L.rectangle("fill", ax - 18, ay - 6, 22, 12); L.polygon("fill", ax + 2, ay - 17, ax + 22, ay, ax + 2, ay + 17)
    cy = cy + 236
  end
  local gap = 20
  local cw = math.min(250, (w - 48 - gap * (n - 1)) / n)
  local x0 = x + (w - (cw * n + gap * (n - 1))) / 2
  for i, id in ipairs(m.opts) do
    local t, sub, sc, dim = optionInfo(id)
    choice(x0 + (i - 1) * (cw + gap) + (m.sel == i and sx or 0), cy, cw, 88, m.sel == i, t, sub, sc, a, dim)
  end
  if preview or m.kind == "bed" then
    text("You have " .. st.silver .. " silver.", x, cy + 104, 22, "b9bdcc", w, "center", false, a)
  end
  local where = m.kind == "bed" and "the bed" or "the window"
  text(n > 1 and ("Left and right choose.  Walk into " .. where .. " to confirm.") or ("Walk into " .. where .. " again to confirm."),
    x, cy + 144, 20, "8bdfbf", w, "center", false, a)
  text("Step back to leave.", x, cy + 172, 18, "8a8fa3", w, "center", false, a)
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

local NUM = { "one", "two", "three", "four", "five", "six" }
function Q.siegeText()
  local left = st.siege - st.day
  if left <= 0 then return "Siege tonight", true end
  if st.guess <= 1 then return "Siege any day now", true end
  return "Siege in about " .. (NUM[st.guess] or st.guess) .. " days", false
end

function Q.draw()
  local sw, sh = L.getDimensions()
  L.setCanvas({ canvas, stencil = false }); L.clear(0, 0, 0, 1)
  L.push(); L.translate(-math.floor(st.camx), 0)
  L.setColor(1, 1, 1, 1)
  if st.camx < RW - 1 then
    L.draw(img("Rooms/Quarters.png"), 0, 0)
    if st.restored then
      L.setColor(1, 1, 1, math.min(1, (st.time - st.restoredAt) / 1.1)); L.draw(img("Rooms/Quarters-restored.png"), 0, 0)
      L.setColor(1, 1, 1, 1)
    end
    chestOpen()
  end
  if st.camx > 1 then L.draw(img("Rooms/War-Room.png"), RW, 0) end
  captain()
  light()
  if st.camx < RW - 1 then
    hammer()
    if st.restored and UI and st.time - st.restoredAt < 1.2 then
      local m, b = L.getBlendMode(); L.setBlendMode("add", "alphamultiply")
      UI.draw("moment_sparks", st.time - st.restoredAt, 1254 - 480, 280 - 240); L.setBlendMode(m, b)
    end
  end
  if st.line then
    local fa = math.min(1, (st.line[2] - st.time) / 0.4)
    L.setFont(font(26)); local w = L.getFont():getWidth(st.line[1]) + 40
    local cx = math.max(w / 2 + 10 + st.camx, math.min(st.camx + RW - w / 2 - 10, st.x))
    local y = st.y - 32 * SCALE - 60
    L.setColor(0.02, 0.03, 0.08, 0.82 * fa); L.rectangle("fill", cx - w / 2, y, w, 46, 10)
    text(st.line[1], cx - w / 2, y + 9, 26, "f2eee4", w, "center", false, fa)
  end
  L.pop()
  if st.menu then menu() end
  -- the HUD: the day and its watch, and the scouts' guess at the siege; nothing else
  L.setColor(1, 1, 1, 1); L.draw(img("HUD/No-text.png"), 0, 0)
  text("Day " .. st.day, 0, 22, 25, "f2eee4", 158, "right", true)
  text(WATCHES[st.watch], 192, 22, 25, "ffcc82", 300, "left", true)
  local siege, close = Q.siegeText()
  text(siege, 1300, 22, 25, close and "ffcc82" or "f2eee4", 661, "right", true)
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
  local function idle(n) for _ = 1, n do Q.update(1 / 60); coroutine.yield() end end
  local function frames(n, dir)
    st.input = dir or { 0, 0 }
    idle(n)
    st.input = { 0, 0 }; idle(1)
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
  local function push(dir) frames(30, dir) end
  local function last() for _ = 1, 3 do frames(4, { 1, 0 }) end end -- choose the menu's last option (Sleep)
  fresh(7)
  idle(20); shot("q_start")
  -- walls hold
  frames(120, { 0, 1 }); assert(st.y <= 762 and st.y > 700, "the south wall holds: " .. st.y)
  log("Walls hold")
  -- the siege is a guess, a day out either way
  for seed = 1, 40 do
    fresh(seed)
    assert(st.siege >= 4 and st.siege <= 6 and math.abs(st.guess - (st.siege - 1)) <= 1, "the guess is a day out at most")
  end
  fresh(7)
  log("The siege is a guess: day " .. st.siege .. ", guessed " .. Q.siegeText())
  -- the bed: one menu, restore or sleep; left and right choose, the bed confirms, a step back leaves
  local UP = { 0, -1 }
  walkTo(1254, 440); push(UP)
  assert(st.menu and #st.menu.opts == 3 and st.menu.sel == 1, "the bed opens its menu: Restore, Rest, Sleep"); shot("q_menu")
  push(UP); assert(not st.restored and st.silver == 0 and st.menu, "no silver, no quilt; the menu stays")
  frames(4, { 1, 0 }); frames(4, { 1, 0 }); frames(4, { 1, 0 }); assert(st.menu.sel == 3, "right walks to Sleep, and stops")
  shot("q_menu_sleep")
  frames(4, { -1, 0 }); frames(4, { -1, 0 }); assert(st.menu.sel == 1, "left walks back to Restore")
  local y0 = st.y; frames(12, { 0, 1 }); assert(not st.menu and st.y > y0, "a step back leaves the menu")
  log("The bed's menu: Restore or Sleep; without silver nothing is bought; a step back leaves")
  -- the chest opens and pays once
  walkTo(1386, 440); push(UP); assert(st.silver == 12 and st.chest, "the chest opens and pays 12: " .. st.silver)
  shot("q_chest")
  push(UP); assert(st.silver == 12, "the chest pays once")
  log("The chest opens and pays once")
  -- the quilt: Restore, confirmed by walking into the bed; it takes a watch
  walkTo(1254, 440); push(UP); assert(st.menu and st.menu.sel == 1); push(UP)
  assert(st.restored and st.silver == 12 - QUILT and st.watch == 2 and not st.menu, "confirming restores the quilt in a watch")
  idle(30); shot("q_sparks"); idle(80); walkTo(1080, 560); shot("q_restored")
  log("Restoring the quilt from the bed's menu: " .. st.silver .. " silver left, midday")
  -- the window passes the watches; the light follows
  walkTo(1648, 400); push(UP); assert(st.menu and st.menu.kind == "window" and st.watch == 2, "the window asks; no time passes")
  shot("q_window")
  frames(12, { 0, 1 }); assert(not st.menu and st.watch == 2, "stepping back from the window loses nothing")
  push(UP); push(UP); assert(st.watch == 3, "watching the pass passes a watch"); idle(10); shot("q_evening")
  walkTo(1254, 440); push(UP); assert(st.menu.opts[1] == "rest" and st.menu.opts[2] == "sleep", "restored: Rest, Sleep"); shot("q_menu_rest"); push(UP)
  assert(st.watch == 4 and not st.menu, "resting at the bed passes a watch"); idle(10); walkTo(1500, 520); shot("q_night")
  walkTo(1648, 400); push(UP); assert(not st.menu and st.watch == 4, "night is the last watch")
  log("Time passes only when chosen: watching from the window, resting at the bed")
  -- sleep: the menu holds only Sleep now; walk in again, a new morning and a new guess
  walkTo(1254, 440); push(UP); assert(st.menu and #st.menu.opts == 1 and st.menu.opts[1] == "sleep", "at night only Sleep is left")
  shot("q_sleep"); push(UP); idle(130)
  assert(st.day == 2 and st.watch == 1 and not st.fade, "sleeping brings the morning of day 2: " .. st.day)
  log("The bed sleeps you to day 2: " .. Q.siegeText())
  -- a flavour line
  walkTo(420, 420); push({ 0, -1 }); assert(st.line and st.line[1]:find("fire"), "the fire has a line"); shot("q_line")
  -- east through the passage to the war room
  walkTo(1700, 456); walkTo(2300, 456)
  idle(90)
  assert(st.camx == RW, "the view moves to the war room: " .. st.camx); shot("q_warroom")
  log("East through the passage to the war room")
  -- the map, on the table; a fresh step closes it
  walkTo(W2 + 1030, 730); push({ 0, -1 }); assert(st.map, "the table opens the map")
  idle(30); shot("q_map")
  frames(10, { 0, 1 }); assert(not st.map, "a step closes the map")
  log("The table opens the map; a step closes it")
  walkTo(W2 + 600, 730); walkTo(W2 + 600, 456); walkTo(2300, 456); walkTo(1500, 456)
  idle(90)
  assert(st.camx == 0, "back to the quarters")
  -- to the siege: no sleeping on the night the host arrives
  while st.day < st.siege do
    walkTo(1254, 440); push(UP); last(); push(UP); idle(130); walkTo(1254, 560)
  end
  assert(Q.siegeText() == "Siege tonight", Q.siegeText())
  walkTo(1254, 440); push(UP); last(); push(UP); assert(st.menu and not st.fade and st.day == st.siege, "no sleep on the siege's night")
  shot("q_siege")
  log("On the siege's day the HUD is certain and the bed refuses")
  log("PASS")
end

function Q.start(args, onBack)
  back = onBack
  saved = {}
  for _, k in ipairs({ "update", "draw", "keypressed", "keyreleased", "mousepressed", "mousereleased", "mousemoved", "wheelmoved", "textinput", "resize" }) do
    saved[k] = love[k] or false
  end
  canvas = canvas or L.newCanvas(RW, RH)
  grey = grey or L.newShader([[
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p = Texel(t, uv) * c;
      float g = dot(p.rgb, vec3(0.3, 0.59, 0.11));
      return vec4(vec3(g * 0.72), p.a);
    }]])
  if not glow then -- a soft round light, for flames
    local d = love.image.newImageData(256, 256)
    d:mapPixel(function(x, y)
      local r = math.sqrt((x - 127.5) ^ 2 + (y - 127.5) ^ 2) / 128
      local a = math.max(0, 1 - r); return 1, 1, 1, a * a
    end)
    glow = L.newImage(d); glow:setFilter("linear", "linear")
  end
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

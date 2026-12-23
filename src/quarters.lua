-- The quarters: a playable prototype of the restoration, in the painted upper rooms (art/upper: Erik's
-- SCYLD-Upper-Rooms-Art and SCYLD-Art-9-The-Two-Rooms, 2026-12-19). Two rooms, 2048 x 821 each, side by side:
-- the captain's quarters, and east through the passage, the war room. The captain walks their floors; the only
-- way to do anything is to walk into it (Erik: bumping is the sole form of interactivity; the HUD minimal; the
-- map is in the fortress, on the war room's table, not behind a button).
--
--   the chest          opens: your pay, left there each morning
--   the desk, a stone  a little silver hidden in each, once
--   the bed            a menu: restore it (three tiers), rest a watch, or sleep until morning
--   the window         a menu: watch the pass until the next watch
--   the rug's hammer   the rug lies on the floor, so its hammer stands on it: walk into the hammer
--   the war room's banners, the war table's map: each can be restored
--   the table          the keep's map (and, until it is done, the passes to mark on it)
--   anything else      a line about it
--
-- Every menu works the same way: while it is open the captain stands still; left and right (or up and down)
-- choose; walking into the thing again confirms; stepping back leaves. Time passes only when you choose it.
-- A hammer floats over each thing that can be restored: gold when you can afford it, iron when you cannot.
-- Restoring takes a watch, and none is done at night.
--
-- The day runs in four watches, and the window light follows them. Flames move. The siege is a guess: the
-- scouts' estimate, made each morning, is a day out either way, until the host is in sight on the day itself.
-- Esc leaves. Run from the title (Q) or with --quarters;
-- --quarters-check plays it through and writes report.txt and screenshots (in the market_qa folder).
local Q = {}
local L = love.graphics
local RW, RH = 2048, 821
local ART = "art/upper/"
local SPEED = 400 -- room pixels a second
local SCALE = 4   -- the captain's 32 px cells, drawn at 4x
local FEET_W, FEET_H = 56, 26
local PAY = 12    -- the chest, each morning
local WATCHES = { "Morning", "Midday", "Evening", "Night" }
local W2 = RW

local saved, back, st, canvas, discard, sfx
local A, fonts, quads = {}, {}, {}
local bakes = {} -- each room's still picture for the watch: [room] = { cur, old, key, watch, fadeAt, from, seen }
local okCut, CUT = pcall(require, "art.upper.cut.cut") -- the full-room layers, cut to what is painted (tools/cut_upper.py)
if not okCut then CUT = {} end
local FADE = 1.6 -- seconds for the light to change from one watch to the next
local lightFade   -- (defined with the rooms' drawing, below)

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
-- text set in the middle of a slot (x, y, w, h), with an optional 48 px icon before it
local function slot(s, r, ox, oy, size, color, display, alpha, icon)
  L.setFont(font(size, display))
  local f = L.getFont()
  local tw = f:getWidth(s)
  local iw = icon and 40 or 0
  local x = ox + r[1] + (r[3] - tw - iw) / 2
  local y = oy + r[2] + (r[4] - f:getHeight()) / 2
  if icon then L.setColor(1, 1, 1, alpha or 1); L.draw(img(icon), math.floor(x - 6), math.floor(y + f:getHeight() / 2 - 18), 0, 0.75, 0.75) end
  text(s, math.floor(x + iw), math.floor(y), size, color, tw + 8, "left", display, alpha)
end
-- a full-room layer, drawn from its cut copy when there is one
local function layer(name, ox, oy)
  local c = CUT[name]
  if c then L.draw(img("cut/" .. name), (ox or 0) + c[1], (oy or 0) + c[2])
  else L.draw(img(name), ox or 0, oy or 0) end
end
-- sound: the game's sfxr-style effects (data/sounds.lua); the bible's footsteps at 0.3
local SFX = { "step", "bump", "ui_tick", "ui_pick", "ui_place", "ui_refuse", "hearth", "crackle", "wind", "chest_open",
  "coins", "hammer", "restored", "parchment" }
local function play(name, vol) if sfx then sfx:play(name, 0, vol) end end
-- one cell of a horizontal strip
local function cell(name, cw, ch, i, x, y, sx, sy)
  local im = img(name)
  local k = name .. i
  quads[k] = quads[k] or L.newQuad(i * cw, 0, cw, ch, im:getDimensions())
  L.draw(im, quads[k], math.floor(x), math.floor(y), 0, sx or 1, sy or sx or 1)
end

---------------------------------------------------------------------------
-- The rooms. World x runs 0-4096: the quarters, then the war room (offset 2048). Rects are x1, y1, x2, y2 in
-- room pixels; the captain stands where his feet's box fits the floor and meets nothing solid.
---------------------------------------------------------------------------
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
  { id = "stone", 552, 268, 616, 340, line = "The loose stone. Nothing more behind it." },
  { id = "desk", 674, 226, 868, 326, line = "Orders from the south. None of them signed." },
  { id = "books", 668, 296, 792, 374, line = "The keep's ledgers. No one has kept them since the autumn." },
  { id = "stand", 1114, 222, 1186, 318, line = "A candle, and a cup gone cold." },
  { id = "bed", 1186, 180, 1322, 378 },
  { id = "chest", 1340, 262, 1432, 348 },
  { id = "rug", 990, 330, 1026, 356, gone = function() return st.done.rug end }, -- the rug's hammer
  -- the fallen shelf: scenery for now. Its restored art faced the south wall (Erik, 19 Dec: nothing tall stands
  -- on a south wall); a north-wall shelf is in art request 10.
  { id = "shelf", 212, 570, 390, 780, line = "The shelf came down in the autumn. The ledgers lie where they fell." },
  { id = "shelf", 366, 702, 492, 780, line = "The shelf came down in the autumn. The ledgers lie where they fell." },
  { id = "arms", 1722, 576, 1846, 780, line = "Your old shield. The paint has flaked away." },
  { id = "window", 1580, 0, 1716, 322 },
  { id = "banner", 572, 0, 698, 322, line = "The keep's old colours." },
  { id = "table", W2 + 840, 420, W2 + 1240, 606 },
  { id = "rolls", W2 + 900, 0, W2 + 1170, 299, line = "Rolls of the keep's accounts, a hundred years deep." },
  { id = "banners", W2 + 764, 0, W2 + 900, 299 },
  { id = "banners", W2 + 1170, 0, W2 + 1296, 299 },
  { id = "crates", W2 + 212, 564, W2 + 434, 780, line = "Maps of the passes, rolled tight." },
  { id = "rack", W2 + 1670, 470, W2 + 1902, 780, line = "Spears, waiting for the walls." }, -- deep: no standing behind the spears
  { id = "window", W2 + 416, 0, W2 + 564, 299, card = W2 + 640 },
  { id = "window", W2 + 1470, 0, W2 + 1620, 299, card = W2 + 880 },
}

-- What can be restored: its tiers, what each costs, where its pieces go (Placement.txt, art 9).
Q.RESTORE = {
  bed = { tiers = 3, cost = { 7, 12, 18 }, offer = { "Bed-1", "Bed-2", "Bed-3" }, where = "the bed",
    title = { "The winter quilt", "A carved bed, and a fur", "The lion canopy" }, pin = { 1256, 178 }, float = true,
    done = { "The winter quilt. The bed is warm again.", "A carved headboard, and a fur over the quilt.",
      "The lion canopy. A captain's bed." } },
  rug = { cost = { 9 }, offer = { "Rug" }, where = "the hammer", title = { "The great rug" }, pin = { 1008, 354 },
    patch = { "Restoration/Rug/After.png", 884, 304 }, done = { "The great rug, rewoven. The lions are whole." } },
  shelf = { cost = { 8 }, offer = { "Bookshelf" }, where = "the shelf", title = { "The bookshelf" }, pin = { 350, 556 },
    float = true, patch = { "Restoration/Bookshelf/After.png", 212, 560 }, done = { "The shelf stands again. The books are back on it." },
    line = "The ledgers of a hundred winters, in order." },
  banners = { cost = { 12 }, offer = { "Banners" }, where = "the banners", title = { "The banners" }, pin = { W2 + 1033, 112 },
    float = true, patch = { "Restoration/Banners/After.png", W2 + 764, 24 }, done = { "The keep's colours, hung whole again." },
    line = "The keep's colours, whole again." },
  passes = { cost = { 10 }, offer = { "Passes" }, where = "the table", title = { "The passes, marked" }, pin = { W2 + 1040, 396 },
    float = true, patch = { "Restoration/Passes/After.png", W2 + 840, 400 }, done = { "Every pass marked, and every ford." } },
}
Q.RESTORE.shelf = nil -- see the shelf in Q.THINGS
local ORDER = { "bed", "rug", "banners", "passes" }
local function level(id) return id == "bed" and st.bed or (st.done[id] and 1 or 0) end
local function maxLevel(id) return Q.RESTORE[id].tiers or 1 end
local function costOf(id) return Q.RESTORE[id].cost[level(id) + 1] end

-- The light (art 9): each flame's light pool and its flame, each window's glass and beam by the watch.
local LIGHTS = {
  { 0, "Rooms/Quarters/Light/hearth.png", "hearth", 422, 308 },
  { 0, "Rooms/Quarters/Light/torch_left.png", "torch", 902, 112 },
  { 0, "Rooms/Quarters/Light/torch_right.png", "torch", 1500, 112 },
  { 0, "Rooms/Quarters/Light/nightstand.png", "candle", 1158, 214 },
  { 0, "Rooms/Quarters/Light/lantern.png", "lantern", 407, 688 },
  { W2, "Rooms/War-Room/Light/torch_left.png", "torch", 676, 116 },
  { W2, "Rooms/War-Room/Light/torch_right.png", "torch", 1380, 116 },
  { W2, "Rooms/War-Room/Light/candle_left.png", "candle", 826, 400 },
  { W2, "Rooms/War-Room/Light/candle_right.png", "candle", 1252, 400 },
  { W2, "Rooms/War-Room/Light/lantern.png", "lantern", 1715, 664 },
}
-- cell w, h, frames, fps, anchor x, y
local FLAME = { torch = { 48, 72, 8, 10, 24, 72 }, candle = { 16, 24, 6, 9, 8, 24 }, lantern = { 24, 32, 6, 8, 12, 28 },
  hearth = { 128, 96, 8, 10, 64, 96 } }
local WINDOWS = { { 0, "Rooms/Quarters/window/" }, { W2, "Rooms/War-Room/window_left/" }, { W2, "Rooms/War-Room/window_right/" } }
local GRADE = { { 1, 1, 1 }, { 1, 1, 1 }, { 0.93, 0.85, 0.77 } } -- night uses the painted night grade
local POOLS = { 0.85, 0.75, 0.95, 1 }
local HALO = { 0.18, 0.1, 0.45, 0.8 }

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
  if st.done.passes and left > 0 then st.guess = left end -- the passes marked: the scouts know the roads (never said)
end
local function fresh(seed)
  st = {
    x = 1209, y = 500, face = "down", walk = 0, moving = false, pushing = false,
    camx = 0, silver = 0, day = 1, watch = 1,
    bed = 0, done = {},  -- the bed's tier; the other restorations done
    work = nil,        -- { id, at }: the restoration just bought (the hammer works, then the room changes)
    chest = nil,       -- { at, full } while open today; paid = the last day the pay was taken
    paid = 0, found = {}, -- found.desk, found.stone: when each hiding place was opened
    menu = nil,        -- { opts, sel, dir = the push that opened it, target, where, x }
    contact = nil,     -- the thing being walked into this push (a bump fires when a push meets something new)
    nudge = -1, nudgeX = 0, nudgeY = 0,
    pose = nil,        -- { "reach", at }
    asleep = nil,      -- time the captain lay down
    line = nil,        -- { text, until }
    map = nil,         -- { at, closing } while the war room's map is open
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

-- The menus' choices.
local function refuse(s) st.menu.short = st.time; say(s, 3.4); play("ui_refuse") end
local function restore()
  local id = st.menu.target
  local cost = costOf(id)
  if st.watch >= 4 then return refuse("Too late for work. In the morning.") end
  if st.silver < cost then return refuse("Not enough silver.") end
  local R = Q.RESTORE[id]
  local lvl = level(id) + 1
  st.silver = st.silver - cost
  if id == "bed" then st.bed = lvl else st.done[id] = true end
  if id == "passes" then estimate() end
  st.work = { id = id, at = st.time, taps = 0 }
  st.menu = nil
  play("ui_place")
  local was = WATCHES[st.watch]; pass()
  say(R.done[lvl] .. "   −" .. cost .. " silver, and the " .. was:lower() .. ".", 4.5)
end
local function sleep()
  if st.day >= st.siege then return refuse("The host is at the walls. There is no sleeping tonight.") end
  st.menu = nil
  st.asleep = st.time; st.line = nil
  play("ui_place")
  local cold = st.bed == 0
  st.fade = { at = st.time + 0.9, mid = function()
    st.day = st.day + 1; st.watch = 1; st.asleep = nil; st.chest = nil
    st.x, st.y, st.face = 1254, 430, "down"; estimate()
    say(st.day >= st.siege and "Morning. Horns on the pass: the host is in sight." or
      (cold and "Morning. A cold night under a torn quilt." or "Morning. You slept warm."), 4)
  end }
end
local function wait(how, after)
  return function()
    st.menu = nil
    play("ui_place")
    local was = WATCHES[st.watch]; pass()
    say(how .. " through the " .. was:lower() .. "." .. (after or ""), 3.6)
  end
end
local function openMap() st.menu = nil; st.map = { at = st.time }; play("parchment") end
Q.ACTIONS = { restore = restore, sleep = sleep, rest = wait("You rest"), watch = wait("You watch the pass", " Nothing moves on it."),
  map = openMap }
local NAMES = { restore = "Restore", rest = "Rest", sleep = "Sleep", watch = "Watch", map = "The map" }

-- while a menu is open the captain stands still: across his push chooses, along it confirms, back leaves.
-- Each counts once per press. Returns true while the menu holds him.
local function menuInput(d)
  local m = st.menu
  local isFresh = (d[1] ~= m.last[1] or d[2] ~= m.last[2]) and (d[1] ~= 0 or d[2] ~= 0) and (d[1] == 0 or d[2] == 0)
  m.last = { d[1], d[2] }
  if not isFresh then return true end
  local dir = m.dir
  if d[1] == dir[1] and d[2] == dir[2] then Q.ACTIONS[m.opts[m.sel]](); return st.menu ~= nil or st.fade ~= nil or st.map ~= nil
  elseif d[1] == -dir[1] and d[2] == -dir[2] then st.menu = nil; st.contact = nil; return false end
  local across = dir[2] ~= 0 and d[1] or d[2] -- left/right for a push up or down, up/down for one sideways
  local was = m.sel
  m.sel = math.max(1, math.min(#m.opts, m.sel + across))
  if m.sel ~= was then play("ui_tick") end
  return true
end
local function openMenu(opts, target, where, x)
  st.menu = { opts = opts, sel = 1, target = target, where = where, x = x, at = st.time,
    dir = { st.nudgeX, st.nudgeY }, last = { st.nudgeX, st.nudgeY } }
  play("ui_pick")
end

-- What bumping each thing does.
local function find(id, amount, s)
  if st.found[id] then return false end
  st.found[id] = st.time; st.silver = st.silver + amount; st.pose = { "reach", st.time }; play("coins")
  say(s .. "   +" .. amount .. " silver")
  return true
end
local function bump(t)
  if t == "wall" then return end
  play("bump", 0.6)
  local id = t.id
  if id == "chest" then
    if st.chest then say("The chest is empty. Your pay comes each morning.")
    else
      local full = st.paid < st.day
      st.chest = { at = st.time, full = full }; st.pose = { "reach", st.time }; play("chest_open")
      if full then play("coins") end
      if full then st.paid = st.day; st.silver = st.silver + PAY; say("Your pay, left in the chest.   +" .. PAY .. " silver")
      else say("Empty. Your pay comes each morning.") end
    end
  elseif id == "desk" then
    if not find("desk", 6, "In the desk's drawer, a purse no one claimed.") then say(t.line) end
  elseif id == "stone" then
    if not find("stone", 9, "Behind a loose stone, an old soldier's savings.") then say(t.line) end
  elseif id == "bed" then
    local opts = {}
    if st.bed < 3 then opts[#opts + 1] = "restore" end
    if st.watch < 4 then opts[#opts + 1] = "rest" end
    opts[#opts + 1] = "sleep"
    openMenu(opts, "bed", "the bed", 1452)
  elseif id == "rug" or id == "banners" then
    if level(id) < maxLevel(id) then openMenu({ "restore" }, id, Q.RESTORE[id].where, id == "banners" and W2 + 1452 or 1452)
    else say(Q.RESTORE[id].line or "") end
  elseif id == "window" then
    if st.watch < 4 then openMenu({ "watch" }, nil, "the window", t.card or 960)
    else say("Too dark to see the pass. Time to sleep.") end
  elseif id == "table" then
    if not st.done.passes then openMenu({ "map", "restore" }, "passes", "the table", W2 + 1452)
    else openMap() end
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
  for _, j in ipairs(love.joystick and love.joystick.getJoysticks() or {}) do -- a gamepad: the pad or the left stick
    if j:isGamepad() then
      local ax, ay = j:getGamepadAxis("leftx"), j:getGamepadAxis("lefty")
      if j:isGamepadDown("dpleft") or ax < -0.5 then dx = dx - 1 end
      if j:isGamepadDown("dpright") or ax > 0.5 then dx = dx + 1 end
      if j:isGamepadDown("dpup") or ay < -0.5 then dy = dy - 1 end
      if j:isGamepadDown("dpdown") or ay > 0.5 then dy = dy + 1 end
    end
  end
  return { math.max(-1, math.min(1, dx)), math.max(-1, math.min(1, dy)) }
end
local MAP_ANIM = 0.5 -- six frames at twelve a second
local function closeMap() if st.map and not st.map.closing then st.map.closing = st.time; play("parchment") end end

local function sounds(dt)
  if not sfx then return end
  local w = st.work and st.time - st.work.at
  if w then -- the hammer's three taps, then the room changes
    local due = w >= 0.75 and 3 or (w >= 0.45 and 2 or (w >= 0.15 and 1 or 0))
    if due > st.work.taps then st.work.taps = due; play("hammer") end
    if w >= 0.9 and not st.work.rang then st.work.rang = true; play("restored") end
  end
  if st.moving then
    st.stepT = (st.stepT or 0) + dt
    if st.stepT > 2 / 9 then st.stepT = 0; play("step", 0.3) end
  end
  local inQ = st.camx < RW / 2
  local fd = math.sqrt((st.x - 422) ^ 2 + (st.y - 330) ^ 2)
  local near = inQ and math.max(0, 1 - fd / 1500) or 0
  sfx:ambience("hearth", 0.08 + 0.4 * near)
  sfx:ambience("wind", 0.1)
  if near > 0 and love.math.random() < dt * 1.4 then play("crackle", 0.15 + 0.5 * near) end
  sfx:update()
end

function Q.update(dt)
  dt = math.min(dt, 1 / 20)
  st.time = st.time + dt
  sounds(dt)
  if st.line and st.time > st.line[2] then st.line = nil end
  if st.fade then
    local a = st.time - st.fade.at
    if a > 0.9 and st.fade.mid then st.fade.mid(); st.fade.mid = nil end
    if a > 1.8 then st.fade = nil end
    return
  end
  local d = held()
  if st.map then
    if st.map.closing then
      if st.time - st.map.closing > MAP_ANIM then st.map = nil; st.contact = nil end
      return
    end
    -- a fresh step closes it (not the push that opened it, still held)
    if d[1] == 0 and d[2] == 0 then st.map.released = true
    elseif st.map.released and st.time - st.map.at > MAP_ANIM then closeMap() end
    return
  end
  st.pushing = false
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
    if st.moving then st.walk = st.walk + dt; st.pose = nil end
  end
  st.pushing = pushed and not st.moving
  -- a bump: the push meets something it was not already against
  if pushed and pushed ~= "wall" then
    if st.contact ~= pushed then
      st.contact = pushed; st.nudge = st.time; st.nudgeX, st.nudgeY = d[1], d[2]
      bump(pushed)
    end
  elseif not pushed then st.contact = nil end
  -- the view: the room the captain is in, panned to when he crosses
  local target = st.x < RW and 0 or RW
  st.camx = st.camx + (target - st.camx) * math.min(1, dt * 5)
  if math.abs(target - st.camx) < 0.5 then st.camx = target end
end

---------------------------------------------------------------------------
-- Draw (everything in room pixels, on a 2048 x 821 canvas, then fitted to the window)
---------------------------------------------------------------------------
local C48 = require("src.chars48")
local STRIP = { down = "front", up = "back", left = "left", right = "right" }
local function captain()
  if st.asleep then return end
  local dir = STRIP[st.face]
  local name, i
  local nb = math.max(0, 1 - (st.time - st.nudge) / 0.18)
  if st.menu and st.menu.where == "the window" then
    name, i = "window_back", math.floor(st.time * 0.8) % 2
  elseif st.pose and st.pose[1] == "reach" and st.time - st.pose[2] < 1.0 and st.face == "up" then
    name, i = "reach_back", math.min(1, math.floor((st.time - st.pose[2]) * 8))
  elseif st.moving then
    name, i = "walk_" .. dir, math.floor(st.walk * 9) % 4
  elseif st.pushing or nb > 0 or st.menu then
    name, i = "push_" .. dir, 0
  else
    name, i = "idle_" .. dir, math.floor(st.time * 1.25) % 2
  end
  local ox, oy = st.nudgeX * 12 * math.sin(nb * math.pi), st.nudgeY * 12 * math.sin(nb * math.pi)
  local fx, fy = math.floor(st.x + ox), math.floor(st.y + oy) -- the feet
  L.setColor(1, 1, 1, 1)
  L.draw(img("Actor/Shadow.png"), fx - 64, fy - 24)
  local from, k = lightFade(st.x < RW and 0 or W2)
  local h = HALO[from] + (HALO[st.watch] - HALO[from]) * k
  if h > 0 then
    local bm, ba = L.getBlendMode(); L.setBlendMode("add", "alphamultiply")
    L.setColor(1, 1, 1, h); L.draw(img("Actor/Halo.png"), fx - 184, fy - 232); L.setBlendMode(bm, ba); L.setColor(1, 1, 1, 1)
  end
  if C48.has("Captain") then -- the 04G captain at x3; he has no push or reach art, so he stands for those
    L.setColor(1, 1, 1, 1)
    local side = (name == "window_back" or name == "reach_back") and "up" or st.face
    C48.walk("Captain", side, st.moving and st.walk * 9 / 4 or nil, fx, fy, 3)
  else
    cell("Actor/" .. name .. ".png", 32, 32, i, fx - 16 * SCALE, fy - 32 * SCALE, SCALE)
  end
end

-- the rooms' changing pieces: restorations, the chest, the hiding places
local function shownLevel(id)
  local lvl = level(id)
  if st.work and st.work.id == id and st.time - st.work.at < 0.9 then return lvl - 1, 0 end
  local a = st.work and st.work.id == id and math.min(1, (st.time - st.work.at - 0.9) / 0.5) or 1
  return lvl, a
end
local function pieces(room)
  if room == 0 then
    local lvl, a = shownLevel("bed")
    local function bed(n, alpha)
      if n < 0 then return end
      L.setColor(1, 1, 1, alpha); L.draw(img("Restoration/Bed/tier_" .. n .. (st.asleep and "_asleep" or "") .. ".png"), 1168, 173)
    end
    if a < 1 then bed(lvl - 1, 1) end
    bed(lvl, a)
  end
  for _, id in ipairs(ORDER) do
    local p = Q.RESTORE[id].patch
    if p and (p[2] < W2) == (room == 0) then
      local lvl, a = shownLevel(id)
      if lvl >= 1 then L.setColor(1, 1, 1, a); L.draw(img(p[1]), p[2], p[3]) end
    end
  end
  L.setColor(1, 1, 1, 1)
  if room ~= 0 then return end
  if st.chest then
    local f = math.min(4, math.floor((st.time - st.chest.at) * 12))
    cell(st.chest.full and "Chest/chest_open.png" or "Chest/chest_open_repeat.png", 92, 132, f, 1340, 216)
  end
  if st.found.desk then cell("Silver/drawer.png", 68, 56, st.time - st.found.desk > 0.125 and 1 or 0, 684, 260) end
  if st.found.stone then cell("Silver/loose_stone.png", 64, 72, st.time - st.found.stone > 0.125 and 1 or 0, 552, 268) end
end

-- snow: flakes over each window's glass and the pines, held to them by the painted masks
local SNOW = {
  { 0, "Rooms/Quarters/window/snow_mask.png", 1604, 72, 72, 120, 10 },
  { W2, "Rooms/War-Room/window_left/snow_mask.png", W2 + 436, 70, 110, 160, 12 },
  { W2, "Rooms/War-Room/window_right/snow_mask.png", W2 + 1486, 70, 110, 160, 12 },
  { 0, nil, 0, 0, 144, 821, 46 },
}
local function snow(room)
  for si, s in ipairs(SNOW) do
    if s[1] == room then
      L.stencil(function()
        if s[2] then discard:send("edge", 0.5); L.setShader(discard); layer(s[2], room, 0); L.setShader()
        else L.rectangle("fill", s[3], s[4], s[5], s[6]) end
      end, "replace", 1)
      L.setStencilTest("greater", 0)
      L.setColor(1, 1, 1, 0.85)
      for i = 1, s[7] do
        local h1, h2, h3 = (i * 0.618 + si * 0.37) % 1, (i * 0.414 + si * 0.21) % 1, (i * 0.732) % 1
        local fy = s[4] + (h2 * s[6] + st.time * (16 + 18 * h3)) % s[6]
        local fx = s[3] + (h1 * s[5] + math.sin(st.time * 0.8 + i) * 5) % s[5]
        L.draw(img("FX/snow.png"), math.floor(fx - 4), math.floor(fy - 4), 0, h3 > 0.6 and 1 or 0.75)
      end
      L.setStencilTest()
    end
  end
  L.setColor(1, 1, 1, 1)
end

-- the room's light for the watch, in two parts. Still (baked once per watch with the room): the grade, the pines,
-- the glass and the beams. Live, every frame: snow, motes in the beams, the light pools and their flames.
local function stillLight(room, w)
  local base = room == 0 and "Rooms/Quarters/" or "Rooms/War-Room/"
  local bm, ba = L.getBlendMode()
  L.setBlendMode("multiply", "premultiplied")
  if w == 4 then L.setColor(1, 1, 1, 1); L.draw(img(base .. "night_grade.png"), room, 0)
  else local g = GRADE[w]; L.setColor(g[1], g[2], g[3], 1); L.rectangle("fill", room, 0, RW, RH) end
  L.setBlendMode(bm, ba); L.setColor(1, 1, 1, 1)
  if room == 0 and w == 4 then layer("Rooms/Quarters/pines_dark.png") end
  if room == 0 and w == 3 then layer("Rooms/Quarters/pines_snowlit.png") end
  local wname = WATCHES[w]:lower()
  for _, win in ipairs(WINDOWS) do
    if win[1] == room then layer(win[2] .. "glass_" .. wname .. ".png", room, 0) end
  end
  L.setBlendMode("add", "alphamultiply")
  for _, win in ipairs(WINDOWS) do
    if win[1] == room then layer(win[2] .. "beam_" .. wname .. ".png", room, 0) end
  end
  L.setBlendMode(bm, ba); L.setColor(1, 1, 1, 1)
end
-- motes drifting in the morning and midday beams, held to each beam by its painted light
local function motes(room)
  if st.watch > 2 then return end
  local wname = WATCHES[st.watch]:lower()
  local bm, ba = L.getBlendMode()
  for wi, win in ipairs(WINDOWS) do
    local name = win[2] .. "beam_" .. wname .. ".png"
    local c = CUT[name]
    if win[1] == room and c then
      local im = img("cut/" .. name)
      local bx, by, bw, bh = room + c[1], c[2], im:getWidth(), im:getHeight()
      L.stencil(function() discard:send("edge", 0.1); L.setShader(discard); L.draw(im, bx, by); L.setShader() end, "replace", 1)
      L.setStencilTest("greater", 0)
      L.setBlendMode("add", "alphamultiply")
      for i = 1, 18 do
        local h1, h2, h3 = (i * 0.618 + wi * 0.29) % 1, (i * 0.414 + wi * 0.53) % 1, (i * 0.732 + wi * 0.11) % 1
        local mx = bx + (h1 * bw + math.sin(st.time * 0.3 + i) * 18) % bw
        local my = by + (h2 * bh - st.time * (3 + 5 * h3)) % bh
        L.setColor(1, 0.95, 0.85, 0.35 + 0.35 * math.sin(st.time * (1 + h3) + i))
        L.draw(img("FX/mote.png"), math.floor(mx - 2), math.floor(my - 2))
      end
      L.setStencilTest(); L.setBlendMode(bm, ba)
    end
  end
  L.setColor(1, 1, 1, 1)
end
local function liveLight(room, fromW, k)
  local w = st.watch
  snow(room)
  motes(room)
  local bm, ba = L.getBlendMode()
  L.setBlendMode("add", "alphamultiply")
  local pool = POOLS[fromW] + (POOLS[w] - POOLS[fromW]) * k
  for i, l in ipairs(LIGHTS) do
    if l[1] == room then
      local n = love.math.noise(st.time * (l[3] == "hearth" and 2.4 or 4.5), i * 7.31)
      L.setColor(1, 1, 1, pool * (0.86 + 0.14 * n)); layer(l[2], room, 0)
    end
  end
  L.setBlendMode(bm, ba); L.setColor(1, 1, 1, 1)
  for i, l in ipairs(LIGHTS) do
    if l[1] == room then
      local f = FLAME[l[3]]
      local fr = math.floor(st.time * f[4] + i * 2.7) % f[3] -- each flame on its own playhead
      cell("Flames/" .. l[3] .. ".png", f[1], f[2], fr, room + l[4] - f[5], l[5] - f[6])
      if l[3] == "hearth" then
        L.setBlendMode("add", "alphamultiply")
        cell("Flames/embers.png", 128, 160, math.floor(st.time * 12) % 12, room + l[4] - 64, l[5] - 160)
        L.setBlendMode(bm, ba)
      end
    end
  end
end

-- the hammers: over each thing that can be restored; gold when you can afford it, iron when you cannot
local function marker(id, behind)
  local R = Q.RESTORE[id]
  local px, py = R.pin[1], R.pin[2]
  if (not R.float) ~= (behind ~= nil) then return end
  if behind ~= nil and behind ~= (py < st.y) then return end
  local work = st.work and st.work.id == id and st.time - st.work.at
  local bm, ba = L.getBlendMode()
  if work and work < 0.9 then
    cell("Markers/marker_working.png", 100, 102, math.floor(work * 8) % 6, px - 50, py - 102)
    return
  elseif work and work < 0.9 + 8 / 12 then
    L.setBlendMode("add", "alphamultiply")
    cell("Markers/marker_done.png", 188, 188, math.floor((work - 0.9) * 12), px - 94, py - 142)
    L.setBlendMode(bm, ba)
  end
  if level(id) >= maxLevel(id) then return end
  if id == "passes" and st.camx < 1 then return end
  local y = py + (R.float and math.floor(math.sin(st.time * 2.6 + px) * 4) or 0)
  if st.silver >= costOf(id) then
    L.draw(img("Markers/marker_ready.png"), px - 50, y - 102)
    L.setBlendMode("add", "alphamultiply")
    cell("Markers/marker_ready_glow.png", 148, 148, math.floor(st.time * 3) % 6, px - 74, y - 126)
    L.setBlendMode(bm, ba)
  else
    L.draw(img("Markers/marker_short.png"), px - 50, y - 102)
  end
end

-- the menu's card: the chosen choice's frame (the offer for a restoration, the plain frame for the rest)
local function card()
  local m = st.menu
  local id = m.opts[m.sel]
  local a = math.min(1, (st.time - m.at) / 0.18)
  local x, y = math.min(m.x, (m.x < W2 and 0 or W2) + RW - 540 - 40), 150
  local shake = m.short and math.max(0, 1 - (st.time - m.short) / 0.4) or 0
  x = x + math.floor(math.sin(st.time * 60) * 8 * shake)
  y = y + math.floor((1 - a) * 12)
  L.setColor(1, 1, 1, a)
  local verb = "Walk into " .. m.where .. " to "
  local night = st.watch >= 4
  if id == "restore" then
    local R = Q.RESTORE[m.target]
    local n = level(m.target) + 1
    local cost = costOf(m.target)
    local enough = st.silver >= cost
    L.draw(img("Offers/offer_frame.png"), x, y)
    slot(R.title[n], { 44, 18, 452, 39 }, x, y, 30, "ffcc82", true, a)
    L.setColor(1, 1, 1, a)
    L.draw(img("Offers/" .. R.offer[n] .. "/Before.png"), x + 62, y + 84, 0, 158 / 176, 200 / 222)
    L.draw(img("Offers/" .. R.offer[n] .. "/After.png"), x + 320, y + 84, 0, 158 / 176, 200 / 222)
    L.draw(img("Offers/arrow.png"), x + 242, y + 170)
    slot(cost .. " silver      you have " .. st.silver, { 48, 308, 444, 46 }, x, y, 24, enough and "f2eee4" or "e0705a", false, a, "Offers/silver.png")
    slot(night and "No work at night: in the morning" or "A watch's work", { 48, 354, 444, 46 }, x, y, 24, night and "e0705a" or "f2eee4", false, a, "Offers/watch.png")
    local hint = not enough and "Look for silver. The chest fills each morning." or (night and "Sleep, and come back in the morning.") or (verb .. "restore it.")
    slot(hint, { 40, 414, 460, 36 }, x, y, 20, (enough and not night) and "8bdfbf" or "b9bdcc", false, a)
  else
    L.draw(img("Offers/sleep_frame.png"), x, y)
    local nxt = WATCHES[math.min(4, st.watch + 1)]:lower()
    local title, time, cost, hint, hc = NAMES[id], "Until " .. nxt, "Costs nothing", verb .. id .. ".", "8bdfbf"
    if id == "sleep" then
      title, time = "Sleep", "Until morning"
      cost = st.bed == 0 and "A cold night under a torn quilt" or "A warm night"
      if st.day >= st.siege then cost, hint, hc = "The host is at the walls", "There is no sleeping tonight.", "e0705a" end
    elseif id == "watch" then title, hint = "Watch the pass", verb .. "watch."
    elseif id == "map" then title, time, cost, hint = "The keep's map", "Takes no time", "Every hall, and where you stand", verb .. "read it."
    end
    slot(title, { 42, 16, 456, 40 }, x, y, 30, "ffcc82", true, a)
    slot(time, { 44, 76, 452, 34 }, x, y, 22, "f2eee4", false, a, id ~= "map" and "Offers/watch.png" or nil)
    slot(cost, { 44, 112, 452, 34 }, x, y, 20, "b9bdcc", false, a)
    slot(hint, { 44, 165, 452, 35 }, x, y, 20, hc, false, a)
  end
  -- the choices, above the card, when there is more than one; and how to leave, below it
  if #m.opts > 1 then
    L.setFont(font(22, true))
    local parts, total = {}, 0
    for i, o in ipairs(m.opts) do parts[i] = NAMES[o]; total = total + L.getFont():getWidth(NAMES[o]) + (i > 1 and 44 or 0) end
    local tx = x + (540 - total) / 2
    L.setColor(0.02, 0.03, 0.08, 0.82 * a); L.rectangle("fill", tx - 70, y - 48, total + 140, 40, 8)
    for i, p in ipairs(parts) do
      text(p, tx, y - 42, 22, i == m.sel and "ffcc82" or "8a8fa3", 400, "left", true, a)
      tx = tx + L.getFont():getWidth(p) + 44
    end
    L.setColor(1, 1, 1, m.sel > 1 and a or 0.25 * a); L.draw(img("Offers/arrow.png"), x + (540 - total) / 2 - 22, y - 42, 0, -0.8, 0.8)
    L.setColor(1, 1, 1, m.sel < #m.opts and a or 0.25 * a); L.draw(img("Offers/arrow.png"), x + (540 + total) / 2 + 22, y - 42, 0, 0.8, 0.8)
  end
  local h = id == "restore" and 470 or 220
  text("Step back to leave.", x, y + h + 8, 18, "8a8fa3", 540, "center", false, a)
  L.setColor(1, 1, 1, 1)
end

-- the keep's map, unrolled on the war room's table: the live map drawn inside each frame's open part
local function mapFrame(name, i)
  local rel = "Map/" .. name .. "_" .. i .. ".png"
  local c = CUT[rel]
  if c then L.draw(img("cut/" .. rel), c[1], c[2]) end
end
local CLIP_UNROLL = { { 720, 0, 0, 936 }, { 615, 0, 210, 936 }, { 419, 0, 602, 936 }, { 227, 0, 986, 936 }, { 65, 0, 1310, 936 }, { 0, 0, 1440, 936 } }
local function drawMap(sw, sh)
  local m = st.map
  local t = m.closing and st.time - m.closing or st.time - m.at
  local f = math.min(5, math.floor(t * 12))
  local open = m.closing and 5 - f or f -- how far unrolled
  local dim = m.closing and math.max(0, 1 - t / MAP_ANIM) or math.min(1, t / 0.2)
  L.setColor(0, 0, 0, 0.8 * dim); L.rectangle("fill", 0, 0, sw, sh)
  local k = math.min(sw / 1440, (sh - 40) / 936)
  local mx, my = (sw - 1440 * k) / 2, (sh - 936 * k) / 2
  local c = CLIP_UNROLL[open + 1]
  local done = not m.closing and t >= MAP_ANIM
  if c[3] > 0 then
    if not done then L.setScissor(math.floor(mx + c[1] * k), math.floor(my), math.ceil(c[3] * k) + 1, math.ceil(936 * k)) end
    L.push(); L.translate(mx, my); L.scale(k)
    L.setColor(1, 1, 1, 1)
    L.draw(img("Map/Keep.png"), 0, 0)
    if st.bed >= 1 or st.done.rug or st.done.shelf then L.draw(img("Map/quarters_restored.png"), 1140, 351) end
    layer("Map/war_room_frame.png")
    local bob = math.floor(math.sin(st.time * 3) * 4)
    L.draw(img("Map/you_are_here.png"), 1288 - 37, 361 - 90 + bob)
    L.pop()
    L.setScissor()
  end
  if not done then
    L.push(); L.translate(mx, my); L.scale(k)
    L.setColor(1, 1, 1, 1)
    mapFrame(m.closing and "roll_up_edges" or "unroll_edges", f)
    L.pop()
  end
  L.setColor(1, 1, 1, 1)
end

local NUM = { "one", "two", "three", "four", "five", "six" }
function Q.siegeText()
  local left = st.siege - st.day
  if left <= 0 then return "Siege tonight", "tonight" end
  if st.guess <= 1 then return "Siege any day now", "close" end
  return "Siege in about " .. (NUM[st.guess] or st.guess) .. " days", st.guess <= 2 and "close" or "calm"
end

-- what the room's still picture depends on, besides the watch
local function pieceKey(r)
  if r == 0 then
    return table.concat({ st.bed, st.done.rug and 1 or 0, st.done.shelf and 1 or 0, st.chest and (st.chest.full and 2 or 1) or 0,
      st.found.desk and 1 or 0, st.found.stone and 1 or 0, st.asleep and 1 or 0 }, ",")
  end
  return (st.done.banners and 1 or 0) .. "," .. (st.done.passes and 1 or 0)
end
-- a piece of the room mid-change: baked every frame until it settles
local function changing(r)
  local t = st.time
  if st.work and t - st.work.at < 1.5 then
    local p = Q.RESTORE[st.work.id].patch
    if ((p and p[2] or 0) >= W2) == (r ~= 0) then return true end
  end
  return r == 0 and ((st.chest and t - st.chest.at < 0.5) or (st.found.desk and t - st.found.desk < 0.25)
    or (st.found.stone and t - st.found.stone < 0.25))
end
local function bakeRoom(r, target)
  L.setCanvas(target); L.clear(0, 0, 0, 1)
  L.push(); L.origin(); L.translate(-r, 0)
  L.setColor(1, 1, 1, 1)
  L.draw(img(r == 0 and "Rooms/Quarters/room_unlit.png" or "Rooms/War-Room/room_unlit.png"), r, 0)
  pieces(r)
  stillLight(r, st.watch)
  L.pop(); L.setCanvas()
end
-- before the frame: bring each room's still picture up to date; when the watch changes, keep the old one to fade from
local function bakeRooms()
  st.frame = (st.frame or 0) + 1
  for _, r in ipairs({ 0, W2 }) do
    if (r == 0 and st.camx < RW - 1) or (r ~= 0 and st.camx > 1) then
      local b = bakes[r]
      if not b then b = { cur = L.newCanvas(RW, RH) }; bakes[r] = b end
      if b.watch and b.watch ~= st.watch and b.seen == st.frame - 1 then
        b.old = b.old or L.newCanvas(RW, RH)
        b.cur, b.old = b.old, b.cur
        b.fadeAt, b.from, b.key = st.time, b.watch, nil
      end
      local key = st.watch .. "|" .. pieceKey(r)
      if b.key ~= key or changing(r) then bakeRoom(r, b.cur); b.key, b.watch = key, st.watch end
      b.seen = st.frame
    end
  end
end
-- how far the light has come from the last watch: the watch it comes from, and 0..1
function lightFade(r)
  local b = bakes[r]
  if not b or not b.fadeAt then return st.watch, 1 end
  local k = (st.time - b.fadeAt) / FADE
  if k >= 1 then b.fadeAt = nil; return st.watch, 1 end
  return b.from, k * k * (3 - 2 * k)
end
local function room(r)
  local b = bakes[r]
  local from, k = lightFade(r)
  L.setBlendMode("alpha", "premultiplied")
  if k < 1 then L.setColor(1, 1, 1, 1); L.draw(b.old, r, 0) end
  L.setColor(k, k, k, k); L.draw(b.cur, r, 0)
  L.setBlendMode("alpha"); L.setColor(1, 1, 1, 1)
  liveLight(r, from, k)
end

-- F3: the collision boxes over the rooms (the floor in green, things in orange, the captain's feet in blue)
local function boxes()
  if not st.debug then return end
  L.setLineWidth(2)
  for _, r in ipairs(Q.FLOOR) do L.setColor(0.3, 1, 0.4, 0.9); L.rectangle("line", r[1], r[2], r[3] - r[1], r[4] - r[2]) end
  for _, t in ipairs(Q.THINGS) do
    if not (t.gone and t.gone()) then
      L.setColor(1, 0.55, 0.1, 0.28); L.rectangle("fill", t[1], t[2], t[3] - t[1], t[4] - t[2])
      L.setColor(1, 0.6, 0.2, 1); L.rectangle("line", t[1], t[2], t[3] - t[1], t[4] - t[2])
      text(t.id, t[1] + 4, math.max(t[2], 112) + 2, 16, "ffcc82")
    end
  end
  L.setColor(0.4, 0.7, 1, 1); L.rectangle("line", st.x - FEET_W / 2, st.y - FEET_H / 2, FEET_W, FEET_H)
  L.setLineWidth(1); L.setColor(1, 1, 1, 1)
end

function Q.draw()
  local sw, sh = L.getDimensions()
  bakeRooms()
  L.setCanvas({ canvas, stencil = true }); L.clear(0, 0, 0, 1)
  L.push(); L.translate(-math.floor(st.camx), 0)
  if st.camx < RW - 1 then room(0) end
  if st.camx > 1 then room(W2) end
  marker("rug", true)
  captain()
  marker("rug", false)
  for _, id in ipairs(ORDER) do marker(id) end
  boxes()
  if st.line then
    local fa = math.min(1, (st.line[2] - st.time) / 0.4)
    L.setFont(font(26)); local w = L.getFont():getWidth(st.line[1]) + 40
    local cx = math.max(w / 2 + 10 + st.camx, math.min(st.camx + RW - w / 2 - 10, st.x))
    local y = math.max(120, st.y - 32 * SCALE - 60)
    L.setColor(0.02, 0.03, 0.08, 0.82 * fa); L.rectangle("fill", cx - w / 2, y, w, 46, 10)
    text(st.line[1], cx - w / 2, y + 9, 26, "f2eee4", w, "center", false, fa)
  end
  if st.menu then card() end
  L.pop()
  -- the HUD: the day and its watch, and the scouts' guess at the siege; nothing else
  L.setColor(1, 1, 1, 1); L.draw(img("HUD/strip_blank.png"), 0, 0)
  L.draw(img("HUD/" .. WATCHES[st.watch]:lower() .. ".png"), 24, 14, 0, 56 / 38, 56 / 38)
  local siege, mood = Q.siegeText()
  L.draw(img("HUD/siege_" .. mood .. ".png"), 1971, 19, 0, 45 / 72, 45 / 72)
  slot("Day " .. st.day, { 90, 22, 77, 32 }, 0, 0, 25, "f2eee4", true)
  text(WATCHES[st.watch], 194, 23, 25, "ffcc82", 160, "left", true)
  text(siege, 1437, 21, 25, mood == "calm" and "f2eee4" or "ffcc82", 520, "right", true)
  if st.fade then
    local a = st.time - st.fade.at
    L.setColor(0, 0, 0, a < 0 and 0 or (a < 0.9 and a / 0.9 or math.max(0, 1 - (a - 0.9) / 0.9))); L.rectangle("fill", 0, 0, RW, RH)
  end
  L.setCanvas()
  -- fitted to the window, letterboxed
  L.clear(0, 0, 0, 1)
  local k = math.min(sw / RW, sh / RH)
  L.setColor(1, 1, 1, 1)
  Q.stats = L.getStats()
  canvas:setFilter(k >= 1 and "nearest" or "linear", k >= 1 and "nearest" or "linear") -- crisp pixels when scaled up
  L.draw(canvas, math.floor((sw - RW * k) / 2), math.floor((sh - RH * k) / 2), 0, k, k)
  if st.map then drawMap(sw, sh) end
end

---------------------------------------------------------------------------
-- Start, leave, and the check
---------------------------------------------------------------------------
function Q.leave()
  if not saved then return end
  if sfx then
    for _, a in pairs(sfx.amb) do a.src:stop() end
    sfx.amb = {}
  end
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
    assert(math.abs(st.x - x) < 12 and math.abs(st.y - y) < 12, ("walk to %d,%d stopped at %d,%d (menu %s, map %s, contact %s)"):format(x, y, st.x, st.y,
      st.menu and tostring(st.menu.target or st.menu.where) or "-", st.map and "open" or "-", type(st.contact) == "table" and tostring(st.contact.id) or tostring(st.contact)))
  end
  local UP, DOWN, LEFT, RIGHT = { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 }
  local function push(dir) frames(30, dir) end
  local function tap(dir, n) for _ = 1, n or 1 do frames(4, dir) end end
  local function sleepNow() -- from the bed's front: the menu, its last choice, confirm, the night
    walkTo(1254, 440); push(UP); tap(RIGHT, 3); push(UP); idle(180)
  end
  fresh(7)
  idle(20); shot("q_start")
  st.debug = true; idle(2); shot("q_boxes_quarters"); st.debug = false
  -- walls hold
  frames(120, DOWN); assert(st.y <= 762 and st.y > 700, "the south wall holds: " .. st.y)
  log("Walls hold")
  -- the siege is a guess, a day out either way
  for seed = 1, 40 do
    fresh(seed)
    assert(st.siege >= 4 and st.siege <= 6 and math.abs(st.guess - (st.siege - 1)) <= 1, "the guess is a day out at most")
  end
  fresh(7)
  log("The siege is a guess: day " .. st.siege .. ", guessed " .. Q.siegeText())
  -- the bed: one menu; left and right choose, the bed confirms, a step back leaves
  walkTo(1254, 440); push(UP)
  assert(st.menu and #st.menu.opts == 3 and st.menu.sel == 1, "the bed opens its menu: Restore, Rest, Sleep"); shot("q_menu")
  push(UP); assert(st.bed == 0 and st.silver == 0 and st.menu, "no silver, no quilt; the menu stays")
  tap(RIGHT, 3); assert(st.menu.sel == 3, "right walks to Sleep, and stops"); shot("q_menu_sleep")
  tap(LEFT, 2); assert(st.menu.sel == 1, "left walks back to Restore")
  local y0 = st.y; frames(12, DOWN); assert(not st.menu and st.y > y0, "a step back leaves the menu")
  log("The bed's menu: Restore, Rest, Sleep; without silver nothing is bought; a step back leaves")
  -- the chest: the day's pay, once
  walkTo(1386, 440); push(UP); assert(st.silver == PAY and st.chest and st.chest.full, "the chest pays: " .. st.silver)
  idle(4); shot("q_chest")
  frames(10, DOWN); push(UP); assert(st.silver == PAY, "the chest pays once a day")
  log("The chest opens and pays " .. PAY .. ", once a day")
  -- the quilt: Restore, confirmed by walking into the bed; the hammer works a moment, then the room changes
  walkTo(1254, 440); push(UP); assert(st.menu and st.menu.sel == 1); push(UP)
  assert(st.bed == 1 and st.silver == PAY - 7 and st.watch == 2 and not st.menu, "confirming restores the quilt in a watch")
  idle(10); shot("q_work"); idle(90); frames(20, DOWN); shot("q_restored")
  log("The quilt restored from the bed's menu: " .. st.silver .. " silver left, midday")
  -- hidden silver: the desk's drawer and the loose stone, once each
  walkTo(830, 400); push(UP); assert(st.silver == 5 + 6 and st.found.desk, "the drawer: " .. st.silver)
  walkTo(584, 400); push(UP); assert(st.silver == 20 and st.found.stone, "the stone: " .. st.silver); idle(10); shot("q_found")
  frames(10, DOWN); push(UP); assert(st.silver == 20, "the stone pays once")
  log("The desk's drawer and the loose stone: " .. st.silver .. " silver")
  -- the rug: its hammer stands on it
  walkTo(1008, 420); push(UP); assert(st.menu and st.menu.target == "rug", "the rug's hammer opens its offer"); shot("q_rug_offer")
  push(UP); assert(st.done.rug and st.silver == 11 and st.watch == 3, "the rug restored"); idle(120); frames(20, DOWN); shot("q_rug")
  log("The rug, by walking into its hammer: evening, " .. st.silver .. " silver")
  -- the window: asks first; stepping back costs nothing
  walkTo(1648, 400); push(UP); assert(st.menu and st.menu.where == "the window" and st.watch == 3, "the window asks; no time passes")
  shot("q_window")
  frames(12, DOWN); assert(not st.menu and st.watch == 3, "stepping back from the window loses nothing")
  push(UP); push(UP); assert(st.watch == 4, "watching the pass passes a watch"); idle(10); shot("q_dusk_fade"); idle(100); frames(20, DOWN); shot("q_night")
  log("Time passes only when chosen: the window asks")
  -- at night: no work; the bed's menu holds Restore (refused) and Sleep
  walkTo(1254, 440); push(UP); assert(#st.menu.opts == 2 and st.menu.opts[2] == "sleep", "at night: Restore, Sleep")
  push(UP); assert(st.bed == 1 and st.menu and st.silver == 11, "no work at night"); shot("q_night_menu")
  tap(RIGHT); push(UP); idle(30); shot("q_asleep"); idle(150)
  assert(st.day == 2 and st.watch == 1 and not st.fade and not st.chest, "sleeping brings the morning of day 2: " .. st.day)
  log("No work at night; the bed sleeps you to day 2: " .. Q.siegeText())
  -- a new morning, new pay; the fallen shelf is only scenery
  walkTo(1386, 440); push(UP); assert(st.silver == 11 + PAY, "the chest refills each morning: " .. st.silver)
  walkTo(1386, 480)
  walkTo(300, 520); push(DOWN); assert(not st.menu and st.line and st.line[1]:find("shelf"), "the fallen shelf has a line")
  st.silver = st.silver - 8 -- (the old route spent 8 on the shelf here; the war room's sums expect it)
  log("Day 2: the chest refilled; the fallen shelf is scenery: " .. st.silver .. " silver")
  walkTo(420, 420); push(UP); assert(st.line and st.line[1]:find("fire"), "the fire has a line"); shot("q_line")
  -- east through the passage to the war room
  walkTo(1700, 456); walkTo(2300, 456)
  idle(90)
  assert(st.camx == RW, "the view moves to the war room: " .. st.camx); shot("q_warroom")
  st.debug = true; idle(2); shot("q_boxes_warroom"); st.debug = false
  log("East through the passage to the war room")
  -- the table: its menu (the map, the passes); the map unrolls, a fresh step rolls it up
  walkTo(W2 + 1030, 680); push(UP); assert(st.menu and st.menu.opts[1] == "map", "the table's menu: the map, the passes")
  shot("q_table")
  tap(UP); assert(st.map and not st.menu, "the table opens the map"); shot("q_map_unroll"); idle(40); shot("q_map")
  frames(10, DOWN); assert(st.map and st.map.closing, "a step rolls the map up"); shot("q_map_rollup"); idle(40); assert(not st.map, "the map is put away")
  log("The table opens the map; it unrolls, and a step rolls it up")
  push(UP); tap(RIGHT); assert(st.menu.opts[st.menu.sel] == "restore"); push(UP)
  assert(st.done.passes and st.silver == 5, "the passes marked: " .. st.silver)
  assert(st.guess == st.siege - st.day, "the passes marked, the scouts' guess is the true day"); idle(120); frames(20, DOWN); shot("q_passes")
  push(UP); assert(st.map and not st.menu, "once the passes are marked the table opens the map at once"); idle(40)
  frames(10, DOWN); idle(40); assert(not st.map)
  log("The passes marked on the war map; the table now opens the map at once")
  -- the banners: an offer you cannot yet afford
  walkTo(W2 + 1030, 700); walkTo(W2 + 700, 700); walkTo(W2 + 700, 360); walkTo(W2 + 830, 360)
  push(UP); assert(st.menu and st.menu.target == "banners", "the banners' offer")
  push(UP); assert(not st.done.banners and st.silver == 5, "not enough silver for the banners"); shot("q_banners")
  frames(12, DOWN); assert(not st.menu)
  log("The banners: offered, and refused without the silver")
  walkTo(W2 + 700, 380); walkTo(W2 + 600, 456); walkTo(2300, 456); walkTo(1500, 456)
  idle(90)
  assert(st.camx == 0, "back to the quarters")
  -- to the siege: no sleeping on the night the host arrives
  while st.day < st.siege do sleepNow(); walkTo(1254, 560) end
  assert(Q.siegeText() == "Siege tonight", Q.siegeText())
  walkTo(1254, 440); push(UP); tap(RIGHT, 3); push(UP); assert(st.menu and not st.fade and st.day == st.siege, "no sleep on the siege's night")
  shot("q_siege")
  log("On the siege's day the HUD is certain and the bed refuses")
  log("PASS")
end

-- --quarters-perf: frame time and graphics memory, both rooms, every watch, with no vsync (report.txt)
local function perf()
  love.filesystem.write("report.txt", "QUARTERS PERF\n")
  love.window.setVSync(0)
  fresh(7)
  local results = {}
  for _, spot in ipairs({ { 1209, 500, 0 }, { W2 + 1000, 700, RW } }) do
    for w = 1, 4 do
      st.x, st.y, st.camx, st.watch = spot[1], spot[2], spot[3], w
      for _ = 1, 30 do Q.update(1 / 60); coroutine.yield() end -- warm up: load what this view needs
      local t0 = love.timer.getTime()
      for _ = 1, 120 do Q.update(1 / 60); coroutine.yield() end
      results[#results + 1] = (love.timer.getTime() - t0) / 120 * 1000
    end
  end
  st.x, st.camx = 2000, 1000 -- mid-pan: both rooms
  for _ = 1, 30 do coroutine.yield() end
  local t0 = love.timer.getTime()
  for _ = 1, 120 do coroutine.yield() end
  local pan = (love.timer.getTime() - t0) / 120 * 1000
  local sum = 0; for _, r in ipairs(results) do sum = sum + r end
  local s = Q.stats
  local line = ("frame %.2f ms average (worst view %.2f), mid-pan %.2f ms; draw calls %d; texture memory %.0f MB; images %d")
    :format(sum / #results, math.max(unpack(results)), pan, s.drawcalls, s.texturememory / 1048576, s.images)
  print(line); love.filesystem.append("report.txt", line .. "\n")
end

function Q.start(args, onBack)
  back = onBack
  saved = {}
  for _, k in ipairs({ "update", "draw", "keypressed", "keyreleased", "mousepressed", "mousereleased", "mousemoved", "wheelmoved", "textinput", "resize" }) do
    saved[k] = love[k] or false
  end
  canvas = canvas or L.newCanvas(RW, RH)
  discard = discard or L.newShader([[
    uniform float edge;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p = Texel(t, uv);
      if (p.a < edge) discard;
      return p * c;
    }]])
  fresh()
  if not sfx then
    local ok, made = pcall(function()
      local D, defs = require("data.sounds"), {}
      for _, n in ipairs(SFX) do defs[n] = D[n] end
      return require("src.sound").new(defs)
    end)
    if ok then sfx = made end
  end
  local runCheck
  local runPerf
  for _, a in ipairs(args or {}) do
    if a == "--quarters-check" then runCheck = true elseif a == "--quarters-perf" then runPerf = true end
  end
  local co = (runCheck and coroutine.create(check)) or (runPerf and coroutine.create(perf))
  if not co then say("Walk into anything to use it.", 6) end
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
      if st.map then closeMap() else Q.leave() end
    elseif k == "f3" then st.debug = not st.debug end
  end
  love.mousepressed, love.mousereleased, love.mousemoved, love.wheelmoved, love.textinput = nil, nil, nil, nil, nil
  love.keyreleased = nil
  love.resize = nil
end

return Q

-- The painted fortress (art request 10, Erik's SCYLD-Art-10-The-Painted-Fortress, 2026-12-20): every room and yard
-- of the fortress between the keep's cellar and the first wall, painted, walkable, and restorable hall by hall.
-- It grew out of the two-room prototype (src/quarters.lua) and keeps its rules:
--   * walking into things is the only way to act (no buttons, no pointing); the HUD is the day, the watch and the
--     scouts' guess at the siege;
--   * every menu is a card beside the thing: across your push chooses, along it confirms, stepping back leaves;
--   * restoring takes a watch, none at night; time passes only when you choose it.
--
-- Everything about a place comes from its placement file (art/painted/Scenes/<id>/placement.lua, imported from the
-- pack by tools/import_painted.py): its bases and layers in each tier, where the captain may walk (the walk masks),
-- its exits and where they lead, flames and windows, the hearts to walk into, decorations, hiding places, clues
-- and the keepers' stations. Nothing is placed by hand here except the captain's pay chest and his desk.
--
-- Halls (data/halls.lua) are at tier 0 (ruin) to 3 (master). A place's tier is its hall's. The whole fortress can
-- be walked from the first morning (Erik, 2026-12-20): only the doors the story bars stay shut (the road home, the
-- cellar, the north gate); fallen doors, ruined stairs and choked gaps are climbed through, and a boarded door is
-- shown shut and opens. Restoring happens at each hall's heart; decorations are fitted there once it is cleared.
-- Keepers with a painted portrait speak in a portrait-left box; everything else speaks in a line over the captain.
--
-- Esc leaves. F3 shows where the captain may walk, the exits and the things to walk into. Testing keys:
-- F6 +100 silver, F7 one more siege held (the banners and trophies), F9 the place's hall one tier up (free).
-- Run from the title (Q) or with --painted; --painted-check plays it through into report.txt (market_qa).
local P = {}
local L = love.graphics
local ROOT = "art/painted/"
local UI = "art/upper/"
local VW, VH = 2048, 821
local SPEED = 400
local SCALE = 4
local FEET_W, FEET_H = 56, 26
local PAY = 30            -- the chest, each morning
local DECOR_COST = 6      -- a decoration's first fitting; restyling is free
local SIEGE_PURSE = 40    -- the watch's purse when the walls hold
local WATCHES = { "Morning", "Midday", "Evening", "Night" }
local WNAME = { "morning", "midday", "evening", "night" }
local POOLS = { 0.85, 0.75, 0.95, 1 }
local HALO = { 0.18, 0.1, 0.45, 0.8 }
local FADE_WATCH, FADE_CHANGE = 1.6, 0.8
local TIER_COST = { 25, 70, 140 } -- where data/halls.lua gives none (tiers that were repairs or great works)
local FIXED = { zone1_garrison = 1 } -- places with no hall of their own, held at their cleared state

local Life = require("src.painted_life")
local LD = Life.D
local INDEX, SHARED, MAP, HALLS
local PLACE = {}      -- every place's data, loaded once
local HALLPIN = {}    -- hall -> { scene, pin }
local saved, back, st, view, discard, sfx, LIMIT
local keepImgs, sceneImgs, keepStrips, sceneStrips = {}, {}, {}, {}
local masks = {}
local fonts = {}
local bake = nil      -- the current place's still picture: { cur, old, fore, key, watch, fadeAt, dur, foreList }
local quad

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------
local function data(path) return love.filesystem.load(ROOT .. path:gsub("%.json$", ".lua"))() end
local function scoped(path) return path:find("^Scenes/") ~= nil end
local function image(path)
  local c = scoped(path) and sceneImgs or keepImgs
  local im = c[path]
  if not im then im = L.newImage(ROOT .. path); im:setFilter("nearest", "nearest"); c[path] = im end
  return im
end
local function ui(name)
  local im = keepImgs["ui:" .. name]
  if not im then im = L.newImage(UI .. name); im:setFilter("nearest", "nearest"); keepImgs["ui:" .. name] = im end
  return im
end
local function plain(path) -- any game image by its full path
  local im = keepImgs["p:" .. path]
  if not im then im = L.newImage(path); im:setFilter("linear", "linear"); keepImgs["p:" .. path] = im end
  return im
end
local function art(path) -- the keepers' strips (art round 5), keyed on pure green
  local im = keepImgs["a:" .. path]
  if not im then
    local d = love.image.newImageData(path)
    d:mapPixel(function(_, _, r, g, b, a) if g > 0.9 and r < 0.15 and b < 0.15 then return 0, 0, 0, 0 end return r, g, b, a end)
    im = L.newImage(d); im:setFilter("nearest", "nearest"); keepImgs["a:" .. path] = im
  end
  return im
end
-- a strip of equal cells; strips wider than the graphics card allows are cut into one image per frame
local function strip(path, cw, ch, n)
  local c = scoped(path) and sceneStrips or keepStrips
  if c[path] then return c[path] end
  local d = love.image.newImageData(ROOT .. path)
  local s = {}
  if d:getWidth() <= LIMIT then
    local im = L.newImage(d); im:setFilter("nearest", "nearest")
    for i = 0, n - 1 do s[i + 1] = { im, L.newQuad(i * cw, 0, cw, ch, d:getWidth(), d:getHeight()) } end
  else
    for i = 0, n - 1 do
      local f = love.image.newImageData(cw, ch); f:paste(d, 0, 0, i * cw, 0, cw, ch)
      local im = L.newImage(f); im:setFilter("nearest", "nearest"); s[i + 1] = { im }
    end
  end
  c[path] = s
  return s
end
local function frame(s, i, x, y)
  local f = s[(i % #s) + 1]
  if f[2] then L.draw(f[1], f[2], math.floor(x), math.floor(y)) else L.draw(f[1], math.floor(x), math.floor(y)) end
end
local function sharedBy(file) -- the shared entry for a file path (flame strips name their file)
  for _, v in pairs(SHARED) do if v.file == file then return v end end
end
local function mask(path)
  if not masks[path] then masks[path] = love.image.newImageData(ROOT .. path) end
  return masks[path]
end
local walkMask -- a place's walk mask in its state, with its doorways open (below, after the doors)
local function releaseScene()
  for _, im in pairs(sceneImgs) do im:release() end
  for _, s in pairs(sceneStrips) do for _, f in ipairs(s) do if not f[2] then f[1]:release() end end; if s[1] and s[1][2] then s[1][1]:release() end end
  sceneImgs, sceneStrips, masks = {}, {}, {}
  if bake then
    for _, k in ipairs({ "cur", "old", "fore" }) do if bake[k] then bake[k]:release() end end
    bake = nil
  end
  collectgarbage()
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------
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
-- a long line is shown three lines at a time; moving turns the page, and closes the box after the last
local TALK_W = VW - 360 - 140
local function talkPages(t)
  if t.pages then return t.pages end
  local _, wrapped = font(28):getWrap(t.line, TALK_W)
  t.pages, t.page = {}, 1
  for i = 1, #wrapped, 3 do t.pages[#t.pages + 1] = table.concat(wrapped, " ", i, math.min(#wrapped, i + 2)) end
  if #t.pages == 0 then t.pages[1] = t.line end
  return t.pages
end
local function text(s, x, y, size, color, w, align, display, alpha)
  L.setFont(font(size, display))
  L.setColor(0, 0, 0, 0.55 * (alpha or 1)); L.printf(s, x + 2, y + 2, w or 2000, align or "left")
  L.setColor(hex(color or "f2eee4", alpha)); L.printf(s, x, y, w or 2000, align or "left")
  L.setColor(1, 1, 1, 1)
end
local function slot(s, r, ox, oy, size, color, display, alpha, icon)
  L.setFont(font(size, display))
  local f = L.getFont()
  local tw = f:getWidth(s)
  local iw = icon and 40 or 0
  local x = ox + r[1] + (r[3] - tw - iw) / 2
  local y = oy + r[2] + (r[4] - f:getHeight()) / 2
  if icon then L.setColor(1, 1, 1, alpha or 1); L.draw(ui(icon), math.floor(x - 6), math.floor(y + f:getHeight() / 2 - 18), 0, 0.75, 0.75) end
  text(s, math.floor(x + iw), math.floor(y), size, color, tw + 8, "left", display, alpha)
end
local function pretty(id)
  local s = id:gsub("_", " ")
  return s:sub(1, 1):upper() .. s:sub(2)
end

---------------------------------------------------------------------------
-- Sound
---------------------------------------------------------------------------
local SFX = { "step", "bump", "ui_tick", "ui_pick", "ui_place", "ui_refuse", "hearth", "crackle", "wind", "chest_open",
  "coins", "hammer", "restored", "parchment", "door" }
local function play(name, vol) if sfx then sfx:play(name, 0, vol) end end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local function has(list, v) for _, x in ipairs(list or {}) do if x == v then return true end end return false end
local function hallTier(h) return st.tiers[h] or 0 end
local function bump_v() st.v = st.v + 1 end
local function say(s, long) st.line = { s, st.time + (long or 3.2) } end

local function place() return PLACE[st.scene] end
local function clampTier(p, t)
  local best, low
  for k in pairs(p.tiers) do
    k = tonumber(k)
    if k <= t and (not best or k > best) then best = k end
    if not low or k < low then low = k end
  end
  return best or low
end
local function sceneTier(p)
  if FIXED[p.id] then return clampTier(p, FIXED[p.id]) end
  local src, t = p.tierSource, 1
  if type(src) == "table" then t = math.max(hallTier(src[1]), hallTier(src[2]))
  elseif src then t = hallTier(src) end
  if p.tierCap then t = math.min(t, p.tierCap) end
  return clampTier(p, t)
end
local function combo(p)
  for _, c in ipairs(p.combinations or {}) do
    if c.garden == hallTier("garden") and c.mews == hallTier("mews") then return c end
  end
end
local function exitTier(p, e)
  if e.follows then return math.min(hallTier(e.follows), #e.default - 1) end
  return sceneTier(p)
end
local function exitState(p, e)
  if e.sealed then return "sealed" end
  return e.default[exitTier(p, e) + 1] or "open"
end
-- the hall a closed door waits on: the one it follows, or its place's own
local function doorHall(p, e)
  if e.follows then return e.follows end
  if type(p.tierSource) == "string" then return p.tierSource end
end

local function estimate()
  local left = st.siege - st.day
  st.guess = left <= 0 and 0 or math.max(1, left + ({ -1, 0, 0, 1 })[st.rng:random(1, 4)])
  if hallTier("warroom") >= 2 and left > 0 then st.guess = left end -- the scouts' board: the guess is the truth (never said)
  if st.win and st.win.known and left > 0 then st.guess = left; st.exact = true else st.exact = false end
end
local function fresh(seed)
  st = {
    scene = "keep_quarters", x = 1180, y = 456, face = "down", walk = 0, moving = false, pushing = false,
    camx = 0, silver = 0, day = 1, watch = 1, sieges = 0, fallen = 0,
    tiers = {}, decor = {}, preview = nil, opened = {}, found = {}, paid = 0,
    menu = nil, contact = nil, nudge = -1, nudgeX = 0, nudgeY = 0, lock = nil,
    pose = nil, asleep = nil, line = nil, map = nil, fade = nil, work = nil,
    time = 0, input = nil, v = 1,
    rng = love.math.newRandomGenerator(seed or os.time()),
  }
  Life.fresh(st)
  Life.arrivals(st)
  st.siege = 1 + st.rng:random(3, 5)
  estimate()
end
P.state = function() return st end

local function costOf(h, t)
  local H = HALLS[h]
  local tier = H and H.tiers[t]
  return (tier and tier.cost) or TIER_COST[t]
end
local function pass(n) st.watch = math.min(4, st.watch + (n or 1)); bump_v() end

---------------------------------------------------------------------------
-- What a place shows: its layers in their state
---------------------------------------------------------------------------
local function decorKey(p, spot) return p.id .. ":" .. spot end
local function optionalOn(p, key, l, t)
  local o = l.optional
  local lt = l.follows and hallTier(l.follows) or t
  if o == "decor" then
    local k = decorKey(p, l.spot)
    local chosen = (st.preview and st.preview.key == k and st.preview.layer) or st.decor[k]
    return chosen == key and has(l.tiers, lt)
  elseif o == "master" and l.sieges then return l.sieges and st.sieges >= l.sieges and has(l.tiers, lt)
  elseif o == "master" and l.step then return st.fallen >= l.step and has(l.tiers, lt)
  elseif o == "clue" or o == "flight" then return has(l.tiers, lt)
  elseif o == "hide" then
    for _, h in ipairs(p.hidingPlaces or {}) do
      if h.id == l.control then
        local states = (h.byTier and h.byTier[lt + 1]) or h.states
        return states[st.opened[h.id] and "open" or h.default] == key
      end
    end
  elseif o == "signal" then return st.watch == 4 and has(l.tiers, lt)
  elseif o == "approach" then return st.day >= st.siege - 1 and has(l.tiers, lt)
  elseif o == "wall" then
    local n = p.wall and p.wall.n
    if not n then return false end
    if l.state == "barred" then return st.lost == n - 1 and st.lost > 0 end
    return st.walls[n] == l.state
  elseif o == "fallen" then return l.slot <= #st.dead and has(l.tiers, lt)
  elseif o == "names" then return st.fallen > 0 and l.step == math.min(5, st.fallen) and has(l.tiers, lt)
  end
  return false
end
local function activeLayers(p)
  local t = sceneTier(p)
  local c = combo(p)
  local defaults
  if c then defaults = {}; for _, k in ipairs(c.defaultLayers) do defaults[k] = true end end
  local on = {}
  for key, l in pairs(p.layers) do
    local yes
    if l.optional then yes = optionalOn(p, key, l, t)
    elseif defaults then yes = defaults[key] or false
    else yes = has(l.tiers, l.follows and hallTier(l.follows) or t) end
    if yes and l.watch and l.watch ~= WNAME[st.watch] then yes = false end
    if yes then on[key] = true end
  end
  for key in pairs(on) do
    local l = p.layers[key]
    if l and l.optional == "fallen" and l.replace then on[l.replace] = nil end
  end
  for _, e in ipairs(p.exits) do
    local s = e.states and e.states.boarded
    if s and on[s] and e.states.shut then on[s] = nil; on[e.states.shut] = true end
  end
  if st.asleep and p.sleep then
    for _, s in ipairs(p.sleep) do
      if has(s.tiers, t) and on[s.replace] then on[s.replace] = nil; on[s.layer] = true end
    end
  end
  local out = {}
  for k in pairs(on) do if p.layers[k] then out[#out + 1] = k end end
  table.sort(out, function(a, b)
    local oa, ob = p.layers[a].order or 0, p.layers[b].order or 0
    if oa ~= ob then return oa < ob end
    return a < b
  end)
  return out
end
local function walkPath(p)
  local c = combo(p)
  if c then return c.walk end
  local td = p.tiers[tostring(sceneTier(p))]
  return td.walk or p.structures[td.structure].walk
end

---------------------------------------------------------------------------
-- The still picture, baked when the state changes
---------------------------------------------------------------------------
-- a multiply layer may be partly clear (the square's evening shadows): it darkens by its alpha, through mulShader
local mulShader
local function blend(b)
  if b == "multiply" then L.setBlendMode("multiply", "premultiplied"); L.setShader(mulShader)
  elseif b == "additive" then L.setBlendMode("add", "alphamultiply")
  else L.setBlendMode("alpha", "alphamultiply") end
end
local function unblend() L.setBlendMode("alpha"); L.setShader(); L.setColor(1, 1, 1, 1) end
local function drawLayer(l, alpha)
  blend(l.blend)
  L.setColor(1, 1, 1, alpha or 1)
  L.draw(image(l.file), l.at[1], l.at[2])
  unblend()
end
local function poolKeys(p)
  if not p._pools then
    p._pools = {}
    for _, f in ipairs(p.flames or {}) do if f.pool then p._pools[f.pool] = true end end
  end
  return p._pools
end
local function bases(p)
  local c = combo(p)
  if c then
    local split = p.splitX or VW
    L.setScissor(0, 0, split, VH); L.draw(image(p.structures[c.bases[1]].base.file), 0, 0)
    L.setScissor(split, 0, p.canvas[1] - split, VH); L.draw(image(p.structures[c.bases[2]].base.file), 0, 0)
    L.setScissor()
  else
    local td = p.tiers[tostring(sceneTier(p))]
    L.draw(image(p.structures[td.structure].base.file), 0, 0)
  end
end
local function bakeInto(p, active, b)
  local pools = poolKeys(p)
  L.push(); L.origin()
  L.setCanvas(b.cur); L.clear(0, 0, 0, 1)
  L.setColor(1, 1, 1, 1)
  bases(p)
  local lights = {}
  for _, key in ipairs(active) do
    local l = p.layers[key]
    if not l.cell and not pools[key] then
      drawLayer(l)
      if l.blend ~= "alpha" then lights[#lights + 1] = l end
    end
  end
  -- the front pieces, lit as the room is, for drawing over whoever walks behind them
  L.setCanvas({ b.fore, stencil = true }); L.clear(0, 0, 0, 0)
  b.foreList = {}
  for _, key in ipairs(active) do
    local l = p.layers[key]
    if l.fore and l.baseline then
      L.draw(image(l.fore.file), l.fore.at[1], l.fore.at[2])
      b.foreList[#b.foreList + 1] = { l.fore.at[1], l.fore.at[2], l.fore.size[1], l.fore.size[2], l.baseline }
    end
  end
  if #b.foreList > 0 and #lights > 0 then
    L.stencil(function()
      discard:send("edge", 0.02); L.setShader(discard)
      for _, key in ipairs(active) do
        local l = p.layers[key]
        if l.fore and l.baseline then L.draw(image(l.fore.file), l.fore.at[1], l.fore.at[2]) end
      end
      L.setShader()
    end, "replace", 1)
    L.setStencilTest("greater", 0)
    for _, l in ipairs(lights) do drawLayer(l) end
    L.setStencilTest()
  end
  L.setCanvas(); L.pop()
  b.mults = {}
  for _, l in ipairs(lights) do if l.blend == "multiply" then b.mults[#b.mults + 1] = l end end
end
local function ensureBake()
  local p = place()
  if not bake then
    local w = p.canvas[1]
    bake = { cur = L.newCanvas(w, VH), old = L.newCanvas(w, VH), fore = L.newCanvas(w, VH) }
  end
  if bake.v == st.v and bake.scene == st.scene then return end
  bake.v, bake.scene = st.v, st.scene
  local active = activeLayers(p)
  bake.active = active
  local key = table.concat(active, "|") .. (st.preview and "*" or "")
  if key == bake.key then return end
  local fade = bake.key and not bake.instant
  if fade then
    bake.cur, bake.old = bake.old, bake.cur
    bake.fadeAt = st.time
    bake.dur = (bake.watch ~= st.watch) and FADE_WATCH or ((st.preview or bake.previewed) and 0 or FADE_CHANGE)
    if bake.dur == 0 then bake.fadeAt = nil end
    bake.from = bake.watch
  end
  bake.previewed = st.preview ~= nil
  bake.instant = nil
  bakeInto(p, active, bake)
  bake.key, bake.watch = key, st.watch
end
local function lightFade()
  if not bake or not bake.fadeAt then return st.watch, 1 end
  local k = (st.time - bake.fadeAt) / bake.dur
  if k >= 1 then bake.fadeAt = nil; return st.watch, 1 end
  return bake.from or st.watch, k * k * (3 - 2 * k)
end

---------------------------------------------------------------------------
-- Walking: the walk masks (white where the feet may go), the keepers, the exits, the things to walk into
---------------------------------------------------------------------------
local PROBE = { { -28, -13 }, { 28, -13 }, { -28, 13 }, { 28, 13 }, { 0, -13 }, { 0, 13 } }
local function maskFree(p, x, y)
  local m = walkMask(p)
  local mw, mh = m:getWidth(), m:getHeight()
  for _, o in ipairs(PROBE) do
    local px, py = math.floor((x + o[1]) / 4), math.floor((y + o[2]) / 4)
    if px < 0 or px >= mw or py < 0 or py >= mh or m:getPixel(px, py) < 0.5 then return false end
  end
  return true
end
local targets
-- places for people to stand in a place: free floor, clear of doors and of things to walk into, well apart
local BANDS = { wait = { 560, 700 }, supper = { 470, 720 }, square = { 470, 720 }, yard = { 470, 720 } }
local function spots(p, kind)
  p._spots = p._spots or {}
  local key = kind .. ":" .. walkPath(p)
  if p._spots[key] then return p._spots[key] end
  local band = BANDS[kind] or { 470, 720 }
  local cand = {}
  local w = p.canvas[1]
  local x0, x1 = 220, w - 220
  if kind == "wait" then x0, x1 = w / 2 - 900, w / 2 + 900 end
  for y = band[1], band[2], 50 do
    for x = x0, x1, 70 do
      local ok = maskFree(p, x, y)
      if ok then
        for _, e in ipairs(p.exits) do
          if math.abs(e.center[1] - x) < (e.width or 192) / 2 + 150 and math.abs(math.min(720, math.max(300, e.center[2])) - y) < 190 then ok = false end
        end
        for _, t in ipairs(targets(p)) do if math.abs(t.at[1] - x) < 170 and math.abs(t.at[2] - y) < 210 then ok = false end end
        for _, s in ipairs(p.stations or {}) do if math.abs(s.feet[1] - x) < 120 and math.abs(s.feet[2] - y) < 70 then ok = false end end
      end
      if ok then cand[#cand + 1] = { x, y } end
    end
  end
  local rng = love.math.newRandomGenerator(#p.id * 7919 + #kind)
  for i = #cand, 2, -1 do local j = rng:random(1, i); cand[i], cand[j] = cand[j], cand[i] end
  local out = {}
  for _, c in ipairs(cand) do
    local far = true
    for _, o in ipairs(out) do if math.abs(o[1] - c[1]) < 130 and math.abs(o[2] - c[2]) < 70 then far = false end end
    if far then out[#out + 1] = c end
  end
  table.sort(out, function(a, b) return math.abs(a[1] - w / 2) < math.abs(b[1] - w / 2) end)
  p._spots[key] = out
  return out
end
local STATION = {} -- hall -> its keeper's station { scene, feet }
local FACES = { "down", "left", "right", "down" }
-- who is in this place this watch: the keepers, the company, and the beds slept in (st.overlays)
local function keepers(p)
  local out, beds = {}, {}
  local used = {}
  local function spot(kind, salt)
    local list = spots(p, kind)
    used[kind] = (used[kind] or 0) + 1
    return list[used[kind]]
  end
  local placeOf = function(id) return PLACE[id] end
  local names = {}
  for k in pairs(LD.keepers) do names[#names + 1] = k end
  table.sort(names)
  local sleepers = {}
  for _, k in ipairs(names) do
    local scene, slot, home = Life.keeperAt(st, k, st.watch, placeOf)
    if scene == p.id then
      local K = LD.keepers[k]
      local e = { kind = "keeper", keeper = k, sheet = K.sheet, name = K.name, slot = slot, hall = home and home.hall or K.halls[1] }
      if slot == "station" then e.feet = { home.s.feet[1], home.s.feet[2] }; e.work = true
      elseif slot == "sleep" then sleepers[#sleepers + 1] = k
      else
        local s = spot(slot); if s then e.feet = { s[1], s[2] } end
      end
      if e.feet then out[#out + 1] = e end
    end
  end
  local cots, bunks = 0, 0
  for _, s in ipairs(st.company) do
    local scene, slot = Life.soldierAt(st, s, st.watch, placeOf)
    if scene == p.id then
      if slot == "cot" then cots = cots + 1
      elseif slot == "bunk" then bunks = bunks + 1
      elseif slot ~= "floor" then
        local sp = spot(slot)
        if sp then
          out[#out + 1] = { kind = "soldier", soldier = s, name = s.name, crowd = s.crowd, slot = slot,
            feet = { sp[1], sp[2] }, home = { sp[1], sp[2] }, face = FACES[(#out % 4) + 1], wander = slot ~= "supper",
            next = st.time + love.math.random() * 3 }
        end
      end
    end
  end
  -- the beds slept in: bunks for the company, cots for the wounded, pallets for keepers asleep at home
  local active = {}
  for _, k in ipairs(activeLayers(p)) do active[k] = true end
  for _, sl in ipairs(p.sleep or {}) do
    if sl.piece and sl.file and active[sl.piece] then
      local take = false
      if sl.kind == "bunk" and bunks > 0 then take = true; bunks = bunks - 1
      elseif sl.kind == "cot" and cots > 0 then take = true; cots = cots - 1
      elseif sl.kind == "pallet" or (sl.kind == "cot" and p.id == "zone1_gatehouse") then take = #sleepers > 0 end
      if take then beds[#beds + 1] = sl end
    end
  end
  -- a candle at supper for each of the fallen, at the places they would have taken
  local candles = {}
  if p.id == "keep_hall" and st.watch == 3 and hallTier("hall") >= 1 then
    for _ = 1, #st.dead do local s = spot("supper"); if s then candles[#candles + 1] = s end end
  end
  st.overlays, st.candles = beds, candles
  return out
end
local function blockedAt(x, y)
  local p = place()
  local m = walkMask(p)
  local mw, mh = m:getWidth(), m:getHeight()
  for _, k in ipairs(st.keepersHere or {}) do
    if math.abs(k.feet[1] - x) < FEET_W and math.abs(k.feet[2] - y) < FEET_H then return k end
  end
  for _, o in ipairs(PROBE) do
    local px, py = math.floor((x + o[1]) / 4), math.floor((y + o[2]) / 4)
    if px < 0 or px >= mw or py < 0 then return "wall" end
    py = math.min(py, mh - 1)
    if m:getPixel(px, py) < 0.5 then return "wall" end
  end
  return false
end
-- an exit's opening, entered walking toward it; when something stops the feet short of it (rubble, a fallen
-- door), the reach is longer, so walking into the blockage still finds the door
local function exitZone(e, x, y, d, pushed)
  local cx, cy, w = e.center[1], e.center[2], e.width or 192
  local s = pushed and 130 or 0
  local t = e.type
  if t == "east" then return d[1] > 0 and x >= cx - 80 - s and math.abs(y - 457) <= 52
  elseif t == "west" then return d[1] < 0 and x <= cx + 80 + s and math.abs(y - 457) <= 52
  elseif t == "south" then return d[2] > 0 and math.abs(x - cx) <= w / 2 and y >= cy - 48 - s
  elseif t == "down" or t == "hut" then return d[2] < 0 and math.abs(x - cx) <= w / 2 + 8 and y <= cy + 80 + s and y >= cy - 120
  else return d[2] < 0 and math.abs(x - cx) <= w / 2 and y <= cy + 48 + s end
end
local function inZone(e, x, y)
  local cx, cy, w = e.center[1], e.center[2], e.width or 192
  local t = e.type
  if t == "east" then return x >= cx - 110 and math.abs(y - 457) <= 70
  elseif t == "west" then return x <= cx + 110 and math.abs(y - 457) <= 70
  elseif t == "south" then return math.abs(x - cx) <= w / 2 + 20 and y >= cy - 80
  elseif t == "down" or t == "hut" then return math.abs(x - cx) <= w / 2 + 20 and y <= cy + 110 and y >= cy - 140
  else return math.abs(x - cx) <= w / 2 + 20 and y <= cy + 80 end
end
local function otherSide(e)
  local q = PLACE[e.to]
  if not q then return nil end
  for _, x in ipairs(q.exits) do if x.id == e.id then return q, x end end
end
local function freeNear(x, y)
  if not blockedAt(x, y) then return x, y end
  for r = 8, 160, 8 do
    for _, o in ipairs({ { 0, r }, { 0, -r }, { r, 0 }, { -r, 0 }, { r, r }, { -r, r }, { r, -r }, { -r, -r } }) do
      if not blockedAt(x + o[1], y + o[2]) then return x + o[1], y + o[2] end
    end
  end
  return x, y
end
local function enter(id, link)
  if st.scene ~= id then releaseScene() elseif bake then bake.instant = true end
  st.scene = id
  local p = place()
  st.keepersHere = keepers(p)
  local x, y = p.canvas[1] / 2, 560
  for _, e in ipairs(p.exits) do
    if e.id == link then
      local eb = e.entryByTier or {}
      local pos = eb[tostring(sceneTier(p))]
      if not pos then for _, v in pairs(eb) do pos = v; break end end
      pos = pos or { e.center[1], math.max(340, math.min(720, e.center[2])) }
      x, y = pos[1], pos[2]
      st.lock = e.id
    end
  end
  st.x, st.y = freeNear(x, y)
  st.camx = math.max(0, math.min(p.canvas[1] - VW, st.x - VW / 2))
  st.menu, st.contact, st.preview, st.talk = nil, nil, nil, nil
  bump_v()
end
P.enter = enter

-- the things in a place to walk into, beside its exits and keepers
local CLUES = {
  cuthwulf = "A mark burned into the oldest hive's board: an open hand, six lines under it.",
  aesc = "A feather tied to the perch with red thread. Not a hawk's.",
  hrothmund = "Initials cut deep into the oldest bunk post: H. R.",
  wyrdwyn = "A rune scratched inside the bell's rim. It is not a letter you know.",
  sorhwine = "Scratches on the cell wall, counting days. Hundreds of them.",
  ulfkell = "A broken shackle. The break is clean, as if it was cut.",
}
local LOOK = {
  well = "The old well. The water is black and very still.",
  wall_walk = "The stair to the wall walk. Up there the wind would take your breath.",
}
local SEALED = {
  road_home = "The road home. Not yet.",
  cellar = "The cellar grate is locked. Not yet.",
  northern_road = "The gate to the north is barred. The host is out there.",
}
local HIDING = { -- kind (maps/fortress.lua secrets) and what it holds
  library_stair = { "bookcase", 14, "One bookcase swings aside. Behind it, a niche, and a purse gone green." },
  kitchen_chute = { "choked", 18, "You clear the old chute. At the bottom, a cook's hoard of coins." },
  barracks_hide = { "loose", 11, "Behind a loose stone, a soldier's savings, wrapped in a sock." },
  yard_hollow = { "loose", 12, "A hollow behind the tower's stones. Someone hid their pay here." },
  house_cellar = { "bricked", 20, "You break through the bricked door. A cellar, and a strongbox." },
  burned_cellar = { "bricked", 16, "Behind the bricks, a cellar the fire never reached." },
  cistern = { "choked", 15, "The passage clears. An old offering lies in the dark: silver." },
  old_sally = { "loose", 13, "Fitted stones come away. An old sally port, and a dead man's purse." },
}
local KEEPER_SHEET = { osric = "osric", hanna = "hanna", wenna = "wenna", pell = "pell", garmund = "garm", rusk = "rusk",
  hild = "hild", bram = "bram", asta = "asta", hrefna = "archer", beorn = "axe", cuthred = "cuth", halvar = "hal",
  ealhstan = "old" }
local KEEPER_LINE = {
  cuthred = "Drill. Every day. The day you skip is the day they come.",
  halvar = "The winch turns. The gate holds. That's all I ask.",
  ealhstan = "The bell, captain. When it rings again, they'll know we're still here.",
}
targets = function(p)
  if p._targets then return p._targets end
  local out = {}
  for _, h in ipairs(p.hammerPins or {}) do out[#out + 1] = { kind = "heart", at = h.center, pin = h } end
  if p.interaction then out[#out + 1] = { kind = "table", at = p.interaction.at } end
  for _, w in ipairs(p.windows or {}) do if w.sill then out[#out + 1] = { kind = "window", at = { w.sill[1], w.sill[2] + 40 } } end end
  for _, h in ipairs(p.hidingPlaces or {}) do out[#out + 1] = { kind = "hiding", at = h.at, hiding = h } end
  for _, c in ipairs(p.clues or {}) do out[#out + 1] = { kind = "clue", at = c.at, id = c.id } end
  for _, o in ipairs(p.lookOnly or {}) do out[#out + 1] = { kind = "look", at = o.at, id = o.id } end
  if p.id == "keep_quarters" then
    out[#out + 1] = { kind = "chest", at = { 1438, 318 } }
    out[#out + 1] = { kind = "desk", at = { 986, 312 } }
  end
  p._targets = out
  return out
end
local function peopleKey()
  local n, w = 0, 0
  for _, s in ipairs(st.company) do if not s.dead then n = n + 1; if s.wounded > 0 then w = w + 1 end end end
  local t = {}
  for h, v in pairs(st.tiers) do t[#t + 1] = h .. v end
  table.sort(t)
  local a = 0 for _ in pairs(st.arrived) do a = a + 1 end
  return table.concat({ st.scene, st.watch, n, w, a, st.lost, #st.dead, table.concat(t) }, "|")
end
local function refreshPeople(force)
  local k = peopleKey()
  if force or k ~= st.peopleKey then st.peopleKey = k; st.keepersHere = keepers(place()) end
end
local function nearestTarget(x, y, d)
  local px, py = x + d[1] * 50, y + d[2] * 50 - 10
  local best, bd = nil, 175
  for _, t in ipairs(targets(place())) do
    local dd = math.sqrt((t.at[1] - px) ^ 2 + (t.at[2] - py) ^ 2)
    if dd < bd then best, bd = t, dd end
  end
  return best
end

---------------------------------------------------------------------------
-- Menus
---------------------------------------------------------------------------
local ACTIONS, NAMES = {}, {}
local function refuse(s) st.menu.short = st.time; say(s, 3.4); play("ui_refuse") end
local function openMenu(opts, info)
  info = info or {}
  st.menu = { opts = opts, sel = info.sel or 1, at = st.time, info = info,
    dir = info.dir or { st.nudgeX, st.nudgeY }, last = info.last or { st.nudgeX, st.nudgeY } }
  play("ui_pick")
end
local function menuInput(d)
  local m = st.menu
  local isFresh = (d[1] ~= m.last[1] or d[2] ~= m.last[2]) and (d[1] ~= 0 or d[2] ~= 0) and (d[1] == 0 or d[2] == 0)
  m.last = { d[1], d[2] }
  if not isFresh then return true end
  local dir = m.dir
  if d[1] == dir[1] and d[2] == dir[2] then
    ACTIONS[m.opts[m.sel]:match("^[^:]+")](m.opts[m.sel])
    return st.menu ~= nil or st.fade ~= nil or st.map ~= nil
  elseif d[1] == -dir[1] and d[2] == -dir[2] then
    if st.preview then st.preview = nil; bump_v() end
    st.menu = nil; st.contact = nil; return false
  end
  local across = dir[2] ~= 0 and d[1] or d[2]
  local was = m.sel
  m.sel = math.max(1, math.min(#m.opts, m.sel + across))
  if m.sel ~= was then
    play("ui_tick")
    if m.info.onMove then m.info.onMove(m) end
  end
  return true
end

local LABEL = { "Clear it", "Restore it", "Make it a master's hall" }
local DONE = { "cleared", "restored", "made a master's hall" }
local function keeperOf(h)
  for _, q in pairs(PLACE) do
    for _, s in ipairs(q.stations or {}) do if s.hall == h and s.keeper ~= "captain" then return s.keeper end end
  end
end
-- a restoration is a moment (Erik, 2026-12-20): the people here gather, the hammers sound, the room is lit and
-- its keeper speaks; the tier is finished in the middle of it (update: st.moment)
ACTIONS.restore = function()
  local h = st.menu.info.hall
  local t = hallTier(h) + 1
  local cost = costOf(h, t)
  local why, words = Life.ask(st, h, t)
  if why then return refuse(words) end
  if st.watch >= 4 then return refuse("Too late for work. In the morning.") end
  if st.silver < cost then return refuse("Not enough silver.") end
  st.silver = st.silver - cost
  local pin = HALLPIN[h]
  st.menu = nil
  play("ui_place")
  st.moment = { hall = h, tier = t, at = st.time, cost = cost, was = WATCHES[st.watch], pin = pin and pin.pin.center }
  for _, e in ipairs(st.keepersHere or {}) do
    if e.kind == "soldier" and pin then
      e.goal = { pin.pin.center[1] + love.math.random(-260, 260), math.min(700, pin.pin.center[2] + 200 + love.math.random(0, 90)) }
    end
  end
end
local function finishMoment()
  local m = st.moment
  st.tiers[m.hall] = m.tier
  Life.finished(st, m.hall, m.tier)
  pass()
  estimate()
  m.arrivals = Life.arrivals(st)
  refreshPeople(true)
end
ACTIONS.rest = function()
  st.menu = nil; play("ui_place")
  local was = WATCHES[st.watch]; pass()
  say("You rest through the " .. was:lower() .. ".", 3.4)
end
ACTIONS.watch = function()
  st.menu = nil; play("ui_place")
  local was = WATCHES[st.watch]; pass()
  say("You watch the pass through the " .. was:lower() .. "." .. (st.day >= st.siege - 1 and " Fires on the far road." or " Nothing moves on it."), 3.8)
end
-- a panel of lines (the dawn report, arrivals); it stays until the captain moves
local function report(title, lines) st.report = { title = title, lines = lines, at = st.time } end
local function morning(s, lines)
  st.day = st.day + 1; st.watch = 1; st.asleep = nil
  local p = PLACE.keep_quarters
  if st.scene ~= "keep_quarters" then enter("keep_quarters") end
  st.x, st.y, st.face = freeNear(1284, 430); st.face = "down"
  local healed = Life.morning(st, HALLS)
  local all = {}
  for _, l in ipairs(lines or {}) do all[#all + 1] = l end
  for _, l in ipairs(Life.arrivals(st)) do all[#all + 1] = l end
  if #healed > 0 then all[#all + 1] = table.concat(healed, ", ") .. (#healed > 1 and " are" or " is") .. " back on their feet." end
  if hallTier("square") >= 2 then local n = 4 * hallTier("square"); st.silver = st.silver + n; all[#all + 1] = "Market dues from the square: +" .. n .. " silver." end
  estimate(); bump_v(); refreshPeople(true)
  if #all > 0 then report(s or ("Day " .. st.day), all) elseif s then say(s, 4.2) end
  return p
end
ACTIONS.sleep = function()
  st.menu = nil; st.asleep = st.time; st.line = nil; bump_v(); play("ui_place")
  local cold = hallTier("quarters") == 0
  st.fade = { at = st.time + 0.9, mid = function()
    morning(st.day + 1 >= st.siege and "Horns on the pass: the host is in sight" or
      (cold and "A cold night in a ruined room" or "Morning. You slept warm"))
  end }
end
ACTIONS.walls = function()
  st.menu = nil; play("ui_place")
  st.fade = { at = st.time + 0.3, mid = function()
    local out = Life.siege(st, st.rng)
    st.fallen = #st.dead
    if out.held then st.silver = st.silver + SIEGE_PURSE; out.lines[#out.lines + 1] = "The watch's purse: +" .. SIEGE_PURSE .. " silver." end
    st.siege = st.day + 1 + st.rng:random(3, 5)
    if out.won or not out.held then
      local lines = {}
      for _, e in ipairs(st.history) do
        local burned = not out.won and e.text:find("^The captain") and (e.text:gsub("^The captain (%a+)", "You %1") .. " Now it burns.")
        lines[#lines + 1] = "Day " .. e.day .. ": " .. (burned or e.text)
      end
      for _, n in ipairs(st.dead) do lines[#lines + 1] = "Remembered: " .. n end
      st.ending = { won = out.won, lines = lines, at = st.time }
      return
    end
    morning("Siege " .. out.n, out.lines)
  end }
end
local function openMap() st.menu = nil; st.map = { at = st.time }; play("parchment") end
ACTIONS.map = openMap
ACTIONS.decorate = function()
  local info = st.menu.info
  local p = place()
  local spots = {}
  for _, d in ipairs(p.decor or {}) do
    if (d.follows or p.tierSource) == info.hall or (type(p.tierSource) ~= "string" and d.follows == info.hall) then spots[#spots + 1] = "spot:" .. d.id end
  end
  openMenu(spots, { hall = info.hall, x = info.x, dir = st.menu.dir, last = st.menu.last, decor = true })
end
local function decorOf(p, id) for _, d in ipairs(p.decor or {}) do if d.id == id then return d end end end
ACTIONS.spot = function(opt)
  local p = place()
  local d = decorOf(p, opt:sub(6))
  local k = decorKey(p, d.id)
  local opts, sel = {}, 1
  for i, v in ipairs(d.variants) do opts[i] = "fit:" .. v; if st.decor[k] == v then sel = i end end
  local function onMove(m) st.preview = { key = k, layer = m.opts[m.sel]:sub(5) }; bump_v() end
  openMenu(opts, { hall = st.menu.info.hall, x = st.menu.info.x, dir = st.menu.dir, last = st.menu.last, spot = d, sel = sel, onMove = onMove })
  onMove(st.menu)
end
ACTIONS.fit = function(opt)
  local p = place()
  local d = st.menu.info.spot
  local k = decorKey(p, d.id)
  local v = opt:sub(5)
  local first = st.decor[k] == nil
  if first and st.silver < DECOR_COST then return refuse("Not enough silver.") end
  if first then st.silver = st.silver - DECOR_COST end
  st.decor[k] = v
  st.preview = nil; st.menu = nil; bump_v(); play("ui_place")
  say(pretty(d.id) .. ": fitted." .. (first and ("   −" .. DECOR_COST .. " silver") or "   Restyled, free."), 3.4)
end
---------------------------------------------------------------------------
-- Each hall's own action, once it is cleared (Erik, 2026-12-20, idea 2). What it does on the walls is found by
-- playing; only recovery is stated. ACTION_CARD gives each its card: title, time, cost.
---------------------------------------------------------------------------
local function spend(n) if st.silver < n then refuse("Not enough silver."); return false end st.silver = st.silver - n; return true end
local function busy() if st.watch >= 4 then refuse("Too late for that. In the morning."); return true end end
local function done(s, watch) st.menu = nil; play("ui_place"); if watch then pass() end; bump_v(); say(s, 4.2) end
local function sub(opts, info) info = info or {}; info.hall = st.menu.info.hall; info.x = st.menu.info.x; info.dir = st.menu.dir; info.last = st.menu.last; openMenu(opts, info) end
local ACTION_CARD = {}
ACTIONS.feast = function()
  if st.watch ~= 3 then return refuse("A feast is an evening thing.") end
  if st.win.feast then return refuse("One feast before each siege. Any more and Hanna walks out.") end
  if not spend(12) then return end
  st.win.feast = true; st.win.morale = st.win.morale + 2
  done("A feast in the great hall. Garmund starts a song; nobody knows all the words.")
end
ACTION_CARD.feast = function() return "Hold a feast", "This evening", "12 silver" end
ACTIONS.supper = function()
  if st.watch ~= 3 then return refuse("Supper is at evening.") end
  if st.day_.supper then return refuse("Supper's eaten. Hanna is scrubbing pots.") end
  local opts = { "meal:stew", "meal:pork" }
  if hallTier("garden") >= 1 then opts[#opts + 1] = "meal:honey" end
  sub(opts)
end
ACTION_CARD.supper = function() return "Tonight's supper", "This evening", "Choose what Hanna cooks" end
local MEALS = { stew = { "Barley stew", 0, 0, "Barley stew again. Nobody complains out loud." },
  pork = { "Salt pork and beans", 5, 1, "Salt pork. The hall goes quiet while they eat." },
  honey = { "Honey bread and roast roots", 8, 2, "Honey bread from Rusk's hives. Someone actually laughs." } }
ACTIONS.meal = function(opt)
  local m = MEALS[opt:sub(6)]
  if not spend(m[2]) then return end
  st.day_.supper = true; st.win.morale = st.win.morale + m[3]
  done(m[4])
end
ACTION_CARD.meal = function(opt) local m = MEALS[opt:sub(6)]; return m[1], "This evening", m[2] > 0 and (m[2] .. " silver") or "Costs nothing" end
ACTIONS.read = function()
  local n = 0
  for _ in pairs(st.opened) do n = n + 1 end
  local lines = { "Osric reads to you from what the fire left." }
  if hallTier("library") >= 2 then
    local left = 0
    for _, q in pairs(PLACE) do for _, hp in ipairs(q.hidingPlaces or {}) do if not st.opened[hp.id] and not Life.lostPlace(st, q) then left = left + 1 end end end
    lines[#lines + 1] = "On the old plans he marks " .. left .. " places in the fortress where something is hidden, not yet opened."
  end
  -- the chronicle: what Osric has written down since the first morning (more of it as the library grows)
  local keep = ({ 4, 6, 9 })[hallTier("library")] or 4
  if #st.history > 0 then
    lines[#lines + 1] = "The chronicle so far:"
    for i = math.max(1, #st.history - keep + 1), #st.history do lines[#lines + 1] = "Day " .. st.history[i].day .. ": " .. st.history[i].text end
  end
  st.menu = nil; report("The library", lines)
end
ACTION_CARD.read = function() return "Osric reads", "Takes no time", hallTier("library") >= 2 and "The chronicle, and the old plans" or "The chronicle" end
local LIFT = { "keep_quarters", "keep_roof", "keep_hall", "keep_entrance", "town_square" }
ACTIONS.lift = function()
  local opts = {}
  for i, id in ipairs(LIFT) do if (i <= 4 or hallTier("tower") >= 3) and id ~= st.scene then opts[#opts + 1] = "go:" .. id end end
  sub(opts)
end
ACTION_CARD.lift = function() return "Pell's lift", "Takes no time", "Up or down the keep" end
local PLACE_NAME = { keep_quarters = "Your quarters", keep_roof = "The roof", keep_hall = "The great hall",
  keep_entrance = "The entrance hall", town_square = "The market square" }
ACTIONS.go = function(opt)
  local id = opt:sub(4)
  st.menu = nil; play("door", 0.5)
  st.fade = { at = st.time, quick = true, mid = function() enter(id); say("Pell's lift creaks to a stop.", 2.6) end }
end
ACTION_CARD.go = function(opt) return PLACE_NAME[opt:sub(4)] or pretty(opt:sub(4)), "Takes no time", "Pell works the winch" end
ACTIONS.muster = function()
  local fit, hurt = Life.soldiers(st, "fit"), Life.soldiers(st, "wounded")
  local lines = {}
  local names = {}
  for _, s in ipairs(fit) do names[#names + 1] = s.name end
  lines[1] = "Fit to fight (" .. #fit .. "): " .. table.concat(names, ", ")
  if #hurt > 0 then
    names = {}
    for _, s in ipairs(hurt) do names[#names + 1] = s.name .. " (" .. s.wounded .. " days)" end
    lines[#lines + 1] = "Wounded: " .. table.concat(names, ", ")
    lines[#lines + 1] = "Recovery between sieges: " .. Life.recovery(HALLS) .. " a day."
  end
  if #st.dead > 0 then lines[#lines + 1] = "Fallen: " .. table.concat(st.dead, ", ") end
  st.menu = nil; report("Garmund's muster", lines)
end
ACTION_CARD.muster = function() return "Muster the company", "Takes no time", "Who is fit, who is hurt" end
ACTIONS.visit = function()
  local hurt = Life.soldiers(st, "wounded")
  if #hurt == 0 then return refuse("No one in the cots. Wenna is grinding herbs.") end
  if busy() then return end
  for _, s in ipairs(hurt) do s.wounded = math.max(0, s.wounded - 1) end
  local s = hurt[love.math.random(1, #hurt)]
  done("You sit with the wounded a while. " .. s.name .. " tells you about home.", true)
end
ACTION_CARD.visit = function() return "Visit the wounded", "A watch", "Each of them mends a day sooner" end
ACTIONS.bell = function()
  if st.watch ~= 3 then return refuse("The bell rings at dusk.") end
  if st.day_.bell then return refuse("It has rung today.") end
  st.day_.bell = true; st.win.morale = st.win.morale + 1
  done(#st.dead > 0 and ("The bell rings for " .. #st.dead .. " names. The whole fortress stops.") or "The bell rings over the pass. Down in the town, people stop and listen.")
end
ACTION_CARD.bell = function() return "Ring the bell", "At dusk", "Costs nothing" end
local ARMS = { 40, 80, 130 }
ACTIONS.arms = function()
  if st.arms >= hallTier("forge") then return refuse(st.arms >= 3 and "Every blade is steel now." or "Hild needs a better forge for better blades.") end
  if busy() then return end
  if not spend(ARMS[st.arms + 1]) then return end
  st.arms = st.arms + 1
  done(({ "Hild puts an edge on every blade in the company.", "Steel heads for every spear.", "Steel for every hand. Hild sleeps for a day." })[st.arms], true)
end
ACTION_CARD.arms = function() return "Arm the company", "A watch", st.arms >= 3 and "Done" or (ARMS[st.arms + 1] .. " silver") end
ACTIONS.fittings = function()
  local opts = { "make:vats" }
  if hallTier("joinery") >= 2 and st.walls[st.lost + 1] == "battered" then opts[#opts + 1] = "make:mend" end
  sub(opts)
end
ACTION_CARD.fittings = function() return "The joinery", "A watch", "Oil vats, or mending" end
ACTIONS.make = function(opt)
  if busy() then return end
  if opt == "make:vats" then
    if st.win.vats >= 3 then return refuse("Three vats is all the wall can hold.") end
    if not spend(12) then return end
    st.win.vats = st.win.vats + 1
    done("Bram's men haul an oil vat up to the wall.", true)
  else
    if not spend(25) then return end
    st.walls[st.lost + 1] = "mended"
    Life.chronicle(st, "The masons mended the " .. ({ "first", "second", "third", "fourth", "fifth", "sixth" })[st.lost + 1] .. " wall.")
    done("The masons mend the battered wall. It is stronger than it was.", true)
  end
end
ACTION_CARD.make = function(opt)
  if opt == "make:vats" then return "An oil vat for the wall", "A watch", "12 silver" end
  return "Mend the wall", "A watch", "25 silver"
end
ACTIONS.trade = function()
  if st.day_.trade then return refuse("The market's done for today.") end
  st.day_.trade = true
  local n = 3 + 3 * hallTier("square")
  st.silver = st.silver + n
  done("Asta's carts are in. You sell what the fortress can spare.   +" .. n .. " silver")
end
ACTION_CARD.trade = function() return "Market day", "Takes no time", "Sell what the fortress can spare" end
ACTIONS.harvest = function()
  if st.day - st.lastHarvest < 2 then return refuse("Nothing ready yet. Rusk says the day after tomorrow.") end
  st.lastHarvest = st.day
  local n = 5 * hallTier("garden")
  st.silver = st.silver + n
  done("Honey and winter greens from the roof.   +" .. n .. " silver")
end
ACTION_CARD.harvest = function() return "Harvest the roof", "Takes no time", "Every second day" end
ACTIONS.hawk = function()
  if st.win.known then return refuse("The hawks have already seen the host.") end
  if busy() then return end
  st.win.known = true; estimate()
  local left = st.siege - st.day
  done("Hrefna's hawk comes back at dusk. The host is " .. (left <= 0 and "here" or (left .. (left == 1 and " day" or " days") .. " out")) .. ".", true)
end
ACTION_CARD.hawk = function() return "Send a hawk", "A watch", "Find the host" end
ACTIONS.spar = function()
  local cap = 1 + 2 * hallTier("drill")
  if st.win.drill >= cap then return refuse("Cuthred: \"They're as sharp as they'll get in this yard.\"") end
  if busy() then return end
  st.win.drill = st.win.drill + 1
  done("You spar with the company until your arms ache. Cuthred almost smiles.", true)
end
ACTION_CARD.spar = function() return "Drill the company", "A watch", "Costs nothing" end
ACTIONS.nightwatch = function()
  if st.watch < 3 then return refuse("The watch is set at dusk.") end
  if st.day_.watchset then return refuse("The watch is set.") end
  st.day_.watchset = true
  if st.siege - st.day <= 2 then st.win.known = true; estimate() end
  done(st.win.known and "Hrefna's archers see fires on the far road. They'll be here soon." or "Hrefna's archers take the night watch. The road is dark.")
end
ACTION_CARD.nightwatch = function() return "Set the night watch", "At dusk", "Costs nothing" end
ACTIONS.gatedrill = function()
  if st.win.gate >= 1 + hallTier("gatehouse") then return refuse("Halvar: \"They could close her in their sleep.\"") end
  if busy() then return end
  st.win.gate = st.win.gate + 1
  done("Halvar drills the gate crew until the winch sings.", true)
end
ACTION_CARD.gatedrill = function() return "Drill the gate crew", "A watch", "Costs nothing" end
ACTIONS.beacon = function()
  if st.watch ~= 4 then return refuse("Beorn: \"Light it at night, captain. That's the point.\"") end
  if st.day_.beacon then return refuse("It's burning.") end
  if not spend(5) then return end
  st.day_.beacon = true
  local first = not st.beaconLit
  st.beaconLit = true
  st.win.morale = st.win.morale + 1
  local lines = Life.arrivals(st)
  refreshPeople(true)
  done(first and "The beacon roars up into the dark. Far down the valley, one light answers." or "The beacon burns. The valley answers.")
  if #lines > 0 then report("The beacon", lines) end
end
ACTION_CARD.beacon = function() return "Light the beacon", "At night", "5 silver of wood" end
ACTIONS.rest = ACTIONS.rest

NAMES = { restore = "Restore", rest = "Rest", sleep = "Sleep", watch = "Watch", map = "The map", decorate = "Decorate",
  walls = "To the walls", feast = "Feast", supper = "Supper", read = "Read", lift = "The lift", muster = "Muster",
  visit = "Visit", bell = "The bell", arms = "Arms", fittings = "The joinery", trade = "Market", harvest = "Harvest",
  hawk = "A hawk", spar = "Drill", nightwatch = "Night watch", gatedrill = "Gate drill", beacon = "Beacon" }
local function optName(o)
  if NAMES[o] then return NAMES[o] end
  if o:find("^meal:") then return MEALS[o:sub(6)][1] end
  if o:find("^go:") then return PLACE_NAME[o:sub(4)] or o end
  if o == "make:vats" then return "Oil vat" end
  if o == "make:mend" then return "Mend the wall" end
  if o:find("^spot:") then return pretty(o:sub(6)) end
  if o:find("^fit:") then
    local v = o:sub(5)
    local design = v:find("_ornate_") and "Ornate" or (v:find("_bound_") and "Bound" or "House")
    local colour = v:match("_(%a+)$")
    return design .. ", " .. ({ lion = "lion red", winter = "winter blue", bone = "bone" })[colour]
  end
  return o
end

-- what walking into each thing does
local function heartMenu(h, x, extra)
  local opts = {}
  for _, o in ipairs(extra or {}) do opts[#opts + 1] = o end
  local act = LD.halls[h] and LD.halls[h].action
  if hallTier(h) >= 1 and act and ACTIONS[act] and act ~= "rest" and act ~= "map" then table.insert(opts, 1, act) end
  if hallTier(h) < 3 then table.insert(opts, 1, "restore") end
  local p = place()
  if hallTier(h) >= 1 then
    for _, d in ipairs(p.decor or {}) do
      if (d.follows or p.tierSource) == h then opts[#opts + 1] = "decorate"; break end
    end
  end
  if #opts == 0 then
    say((HALLS[h] and HALLS[h].name or pretty(h)) .. ": a master's hall.", 3)
    return
  end
  openMenu(opts, { hall = h, x = x })
end
local function bumpTarget(t)
  play("bump", 0.6)
  local p = place()
  if t.kind == "heart" then
    local h = t.pin.hall
    local extra = {}
    if h == "quarters" then
      if st.watch < 4 then extra[#extra + 1] = "rest" end
      extra[#extra + 1] = st.day >= st.siege and "walls" or "sleep"
    end
    if p.interaction and t.pin.center[1] == p.interaction.at[1] then extra[#extra + 1] = "map" end
    heartMenu(h, t.at[1], extra)
  elseif t.kind == "table" then
    heartMenu("warroom", t.at[1], { "map" })
  elseif t.kind == "window" then
    if st.watch < 4 then openMenu({ "watch" }, { x = t.at[1] }) else say("Too dark to see the pass. Time to sleep.") end
  elseif t.kind == "chest" then
    if st.paid < st.day then
      st.paid = st.day; st.silver = st.silver + PAY; play("chest_open"); play("coins"); st.pose = { "reach", st.time }
      say("Your pay, left in the chest.   +" .. PAY .. " silver")
    else say("The chest is empty. Your pay comes each morning.") end
  elseif t.kind == "desk" then
    if not st.found.desk then st.found.desk = true; st.silver = st.silver + 6; play("coins"); say("In the desk's drawer, a purse no one claimed.   +6 silver")
    else say("Orders from the south. None of them signed.") end
  elseif t.kind == "hiding" then
    local h = t.hiding
    local info = HIDING[h.id] or { "loose", 10, "Something hidden here." }
    if st.opened[h.id] then say("Nothing more in it.") return end
    local slow = info[1] == "bricked" or info[1] == "choked"
    if slow and st.watch >= 4 then say("Too dark to dig. In the morning.") return end
    st.opened[h.id] = true; st.silver = st.silver + info[2]; play("coins")
    if slow then st.watch = 4 end
    bump_v()
    say(info[3] .. "   +" .. info[2] .. " silver" .. (slow and ", and the rest of the day." or ""), 4.5)
  elseif t.kind == "clue" then say(CLUES[t.id] or "Someone was here before you.", 4)
  elseif t.kind == "look" then say(LOOK[t.id] or "", 3.6)
  end
end
-- whether a door can be walked through: everything but what the story bars
local BARS = { sealed = true, barred = true }
local function passable(p, e)
  local q, other = otherSide(e)
  if not q then return false end
  if st and Life.lostPlace(st, q) then return false end
  return not BARS[exitState(p, e)] and not BARS[exitState(q, other)]
end
P.passable = passable

-- A ruin's walk mask can wall off a doorway (the quarters' fallen door, 2026-12-20: Erik was shut in). Every door
-- that can be passed gets the floor in front of it from the place's most restored mask, so the way through a
-- ruined doorway is climbed over, and the rest of the ruin keeps its own walls.
local function openMask(p)
  if p.combinations then
    for _, c in ipairs(p.combinations) do if c.garden == 3 and c.mews == 3 then return c.walk end end
  end
  local best
  for k in pairs(p.tiers) do if not best or tonumber(k) > tonumber(best) then best = k end end
  local td = p.tiers[best]
  return td.walk or p.structures[td.structure].walk
end
local function doorBox(e)
  local cx, cy, w = e.center[1], e.center[2], e.width or 192
  local t = e.type
  if t == "east" then return cx - 320, 380, 320, 170
  elseif t == "west" then return cx, 380, 320, 170
  elseif t == "south" then return cx - w / 2 - 24, cy - 260, w + 48, 300
  else return cx - w / 2 - 24, cy - 140, w + 48, 330 end
end
walkMask = function(p)
  local path = walkPath(p)
  local key = p.id .. ":" .. path
  if masks[key] then return masks[key] end
  local d = mask(path)
  local ref = openMask(p)
  if ref ~= path then
    d = d:clone()
    local r = mask(ref)
    local mw, mh = d:getWidth(), d:getHeight()
    for _, e in ipairs(p.exits) do
      if passable(p, e) then
        local x, y, w, h = doorBox(e)
        local x0, y0 = math.max(0, math.floor(x / 4)), math.max(0, math.floor(y / 4))
        local x1, y1 = math.min(mw - 1, math.floor((x + w) / 4)), math.min(mh - 1, math.floor((y + h) / 4))
        for py = y0, y1 do
          for px = x0, x1 do
            local v = r:getPixel(px, py)
            if v >= 0.5 then d:setPixel(px, py, 1, 1, 1, 1) end
          end
        end
      end
    end
  end
  masks[key] = d
  return d
end
local function bumpExit(e)
  local p = place()
  if not passable(p, e) then
    play("bump", 0.6)
    local q = PLACE[e.to]
    say((q and Life.lostPlace(st, q)) and "The gate is barred. The host holds the ground beyond." or (SEALED[e.to] or "The way is shut."), 3.6)
    return
  end
  play("door", 0.5)
  st.talk = nil
  st.fade = { at = st.time, quick = true, mid = function() enter(e.to, e.id) end }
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
  for _, j in ipairs(love.joystick and love.joystick.getJoysticks() or {}) do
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
local MAP_ANIM = 0.5
local function closeMap() if st.map and not st.map.closing then st.map.closing = st.time; play("parchment") end end

local function sounds(dt)
  if not sfx then return end
  local w = st.work and st.time - st.work.at
  if w then
    local due = w >= 0.75 and 3 or (w >= 0.45 and 2 or (w >= 0.15 and 1 or 0))
    if due > st.work.taps then st.work.taps = due; play("hammer") end
    if w >= 0.9 and not st.work.rang then st.work.rang = true; play("restored") end
  end
  if st.moving then
    st.stepT = (st.stepT or 0) + dt
    if st.stepT > 2 / 9 then st.stepT = 0; play("step", 0.3) end
  end
  local p, t = place(), sceneTier(place())
  local near = 0
  for _, f in ipairs(p.flames or {}) do
    if (f.kind == "hearth" or f.kind == "brazier") and has(f.tiers, t) then
      local d = math.sqrt((st.x - f.at[1]) ^ 2 + (st.y - f.at[2]) ^ 2)
      near = math.max(near, 1 - d / 1500)
    end
  end
  sfx:ambience("hearth", 0.05 + 0.4 * near)
  sfx:ambience("wind", p.floorY >= 380 and 0.3 or 0.1)
  if near > 0 and love.math.random() < dt * 1.4 then play("crackle", 0.15 + 0.5 * near) end
  sfx:update()
end

function P.update(dt)
  dt = math.min(dt, 1 / 20)
  st.time = st.time + dt
  sounds(dt)
  if st.line and st.time > st.line[2] then st.line = nil end
  if st.fade then
    local dur = st.fade.quick and 0.22 or 0.9
    local a = st.time - st.fade.at
    if a > dur and st.fade.mid then st.fade.mid(); st.fade.mid = nil end
    if a > dur * 2 then st.fade = nil end
    return
  end
  if st.ending then return end
  if st.moment then
    local m = st.moment
    local k = st.time - m.at
    if k > 0.3 and not st.work then
      st.work = { hall = m.hall, at = st.time, taps = 0, scene = st.scene, pin = m.pin }
    end
    if k > 1.4 and not m.finished then m.finished = true; finishMoment() end
    if k > 2.5 and not m.spoke then
      m.spoke = true
      local k2 = LD.halls[m.hall] and LD.halls[m.hall].keeper
      local K = k2 and LD.keepers[k2]
      local line = K and LD.halls[m.hall].thanks and LD.halls[m.hall].thanks[m.tier]
      if line then
        st.talk = { name = K.name, role = K.trade, line = line, face = "art/keep5/people/" .. K.sheet .. "/portrait.png", at = st.time,
          s = { feet = { st.x, st.y } } }
      end
    end
    P.people(dt)
    if k > 4.2 then
      st.moment = nil
      if m.arrivals and #m.arrivals > 0 then report("Word spreads", m.arrivals) end
      say("−" .. m.cost .. " silver, and the " .. m.was:lower() .. ".", 3.2)
    end
    return
  end
  local d = held()
  if st.report then
    if d[1] == 0 and d[2] == 0 then st.report.armed = true
    elseif st.report.armed and st.time - st.report.at > 0.3 then st.report = nil; st.contact = "report"; play("ui_tick", 0.4); st.moving = false; return end
    if st.report then return end
  end
  refreshPeople()
  P.people(dt)
  if st.map then
    if st.map.closing then
      if st.time - st.map.closing > MAP_ANIM then st.map = nil; st.contact = nil end
      return
    end
    if d[1] == 0 and d[2] == 0 then st.map.released = true
    elseif st.map.released and st.time - st.map.at > MAP_ANIM then closeMap() end
    return
  end
  st.pushing = false
  if st.talk and not st.menu then
    local t = st.talk
    if d[1] == 0 and d[2] == 0 then t.armed = true
    elseif t.armed and st.time - t.at > 0.15 then
      t.armed = false
      local pages = talkPages(t)
      if t.page < #pages then t.page = t.page + 1; t.turned = st.time; play("ui_tick", 0.4)
      else
        st.talk = nil
        st.contact = t.s and ("k:" .. (t.s.keeper or t.s.name or "")) or "talk"
        play("ui_tick", 0.3)
      end
    end
    st.moving = false
    return
  end
  if st.menu and menuInput(d) then st.moving = false; return end
  local p = place()
  local pushed
  st.moving = false
  if d[1] ~= 0 or d[2] ~= 0 then
    if d[2] < 0 then st.face = "up" elseif d[2] > 0 then st.face = "down" end
    if d[1] < 0 then st.face = "left" elseif d[1] > 0 then st.face = "right" end
    local len = math.sqrt(d[1] * d[1] + d[2] * d[2])
    local step = SPEED * dt / len
    for axis = 1, 2 do
      local v = d[axis]
      if v ~= 0 then
        local nx, ny = st.x + (axis == 1 and v * step or 0), st.y + (axis == 2 and v * step or 0)
        local b = blockedAt(nx, ny)
        if b then pushed = pushed or b else st.x, st.y = nx, ny; st.moving = true end
      end
    end
    if st.moving then st.walk = st.walk + dt; st.pose = nil end
  end
  st.pushing = pushed and not st.moving
  if st.lock then
    local still
    for _, e in ipairs(p.exits) do if e.id == st.lock and inZone(e, st.x, st.y) then still = true end end
    if not still or (d[1] == 0 and d[2] == 0) then st.lock = nil end
  end
  -- what the push meets: an exit, a keeper, or the thing nearest the push
  local hit, key
  if (d[1] ~= 0 or d[2] ~= 0) and not st.lock and type(pushed) ~= "table" then
    for _, e in ipairs(p.exits) do
      if exitZone(e, st.x, st.y, d, false) then hit, key = { kind = "exit", e = e }, "e:" .. e.id end
    end
    -- stopped short (rubble before a gap): the door's longer reach, unless the push is into something to use
    if not hit and pushed and not nearestTarget(st.x, st.y, d) then
      for _, e in ipairs(p.exits) do
        if exitZone(e, st.x, st.y, d, true) then hit, key = { kind = "exit", e = e }, "e:" .. e.id end
      end
    end
  end
  if pushed and not hit then
    if type(pushed) == "table" then
      hit, key = { kind = "keeper", s = pushed }, "k:" .. (pushed.keeper or pushed.name)
    else
      do
        local t = nearestTarget(st.x, st.y, d)
        if t then hit, key = t, "t:" .. t.kind .. t.at[1] .. "," .. t.at[2] end
      end
    end
  end
  if hit then
    if st.contact ~= key then
      st.contact = key; st.nudge = st.time; st.nudgeX, st.nudgeY = d[1], d[2]
      if hit.kind == "exit" then bumpExit(hit.e)
      elseif hit.kind == "keeper" then
        play("bump", 0.4)
        P.talkTo(hit.s)
      else bumpTarget(hit) end
    end
  elseif d[1] == 0 and d[2] == 0 or not pushed then st.contact = nil end
  if st.talk and (st.menu or math.abs(st.x - st.talk.s.feet[1]) > 260 or math.abs(st.y - st.talk.s.feet[2]) > 220) then st.talk = nil end
  local target = math.max(0, math.min(p.canvas[1] - VW, st.x - VW / 2))
  st.camx = st.camx + (target - st.camx) * math.min(1, dt * 5)
  if math.abs(target - st.camx) < 0.5 then st.camx = target end
end

---------------------------------------------------------------------------
-- Draw
---------------------------------------------------------------------------
local tmp = {}
local function tmpCanvas(w, h)
  local k = w .. "x" .. h
  if not tmp[k] then tmp[k] = L.newCanvas(w, h) end
  return tmp[k]
end
-- draw something lit by the room's multiply layers (the night's grade): strength 0..1
local function lit(x, y, w, h, fn, strength)
  local mults = bake and bake.mults or {}
  if #mults == 0 or (strength or 1) <= 0 then fn(x, y); return end
  x, y = math.floor(x), math.floor(y)
  local c = tmpCanvas(w, h)
  local prev = L.getCanvas()
  L.push(); L.origin()
  L.setCanvas({ c, stencil = true }); L.clear(0, 0, 0, 0)
  fn(0, 0)
  L.stencil(function() discard:send("edge", 0.02); L.setShader(discard); fn(0, 0); L.setShader() end, "replace", 1)
  L.setStencilTest("greater", 0)
  blend("multiply"); L.setColor(1, 1, 1, 1)
  for _, l in ipairs(mults) do L.draw(image(l.file), l.at[1] - x, l.at[2] - y) end
  L.setStencilTest(); unblend()
  L.setCanvas({ prev, stencil = true })
  L.pop()
  if (strength or 1) < 1 then fn(x, y) end
  L.setBlendMode("alpha", "premultiplied"); L.setColor(strength or 1, strength or 1, strength or 1, strength or 1)
  L.draw(c, x, y)
  L.setBlendMode("alpha"); L.setColor(1, 1, 1, 1)
end

local function animated(p)
  for _, key in ipairs(bake.active) do
    local l = p.layers[key]
    if l.cell then
      local n = l.frames or 1
      local i = 0
      if l.mode == "loop" then i = math.floor(st.time * (l.fps or 8)) % n
      elseif l.mode == "once" then i = math.min(n - 1, math.floor((st.time % 5) * (l.fps or 8))) end
      local s = strip(l.file, l.cell[1], l.cell[2], n)
      if l.blend == "alpha" and (l.order or 0) < 400 then
        lit(l.at[1], l.at[2], l.cell[1], l.cell[2], function(x, y) L.setColor(1, 1, 1, 1); frame(s, i, x, y) end)
      else
        blend(l.blend); frame(s, i, l.at[1], l.at[2]); unblend()
      end
    end
  end
  for _, e in ipairs(p.emissions or {}) do
    if hallTier(e.follows) >= (e.from or 1) and (not e.watch or e.watch == WNAME[st.watch]) then
      local i = e.mode == "once" and math.min(e.frames - 1, math.floor((st.time % 3) * e.fps)) or math.floor(st.time * e.fps) % e.frames
      blend(e.blend); frame(strip(e.file, e.cell[1], e.cell[2], e.frames), i, e.at[1], e.at[2]); unblend()
    end
  end
end
local function flames(p, fromW, k)
  local t = sceneTier(p)
  local pool = POOLS[fromW] + (POOLS[st.watch] - POOLS[fromW]) * k
  for i, f in ipairs(p.flames or {}) do
    if has(f.tiers, t) then
      local n = love.math.noise(st.time * (f.kind == "hearth" and 2.4 or 4.5), i * 7.31)
      local flick = 0.86 + 0.14 * n
      local l = f.pool and p.layers[f.pool]
      if l then drawLayer(l, pool * flick) end
      local b = f.bounce and SHARED[f.bounce]
      if b then
        L.setBlendMode("add", "alphamultiply"); L.setColor(1, 1, 1, 0.3 * pool * flick)
        L.draw(image(b.file), f.at[1] - b.anchor[1], f.at[2] - b.anchor[2])
        L.setBlendMode("alpha"); L.setColor(1, 1, 1, 1)
      end
      local sh = sharedBy(f.strip)
      if sh then
        local fr = math.floor(st.time * sh.fps + i * 2.7) % sh.frames
        frame(strip(f.strip, sh.cell[1], sh.cell[2], sh.frames), fr, f.at[1] - f.anchor[1], f.at[2] - f.anchor[2])
        if f.kind == "hearth" then
          local em = SHARED["fire/embers"]
          L.setBlendMode("add", "alphamultiply")
          frame(strip(em.file, em.cell[1], em.cell[2], em.frames), math.floor(st.time * em.fps) % em.frames,
            f.at[1] - em.anchor[1], f.at[2] - em.anchor[2])
          L.setBlendMode("alpha")
        end
      end
    end
  end
end

local STRIP = { down = "front", up = "back", left = "left", right = "right" }
local actorQuad
local function foreOver(ax, ay)
  local rx, ry, rw, rh = ax - 72, ay - 144, 144, 156
  local fw = bake.fore:getWidth()
  for _, f in ipairs(bake.foreList or {}) do
    if ay < f[5] then
      local ix, iy = math.max(rx, f[1]), math.max(ry, f[2], 0)
      local iw, ih = math.min(rx + rw, f[1] + f[3]) - ix, math.min(ry + rh, f[2] + f[4], VH) - iy
      if iw > 0 and ih > 0 then
        quad:setViewport(ix, iy, iw, ih, fw, VH)
        L.setBlendMode("alpha", "premultiplied"); L.setColor(1, 1, 1, 1)
        L.draw(bake.fore, quad, ix, iy)
        L.setBlendMode("alpha")
      end
    end
  end
end
-- One of the ten (src/chars48.lua) at x3 on the room canvas (D16), its feet where the old figure's anchor was.
local C48 = require("src.chars48")
local function lit48(fx, fy, fn)
  lit(fx - 72, fy - 141, 144, 144, function(x, y) L.setColor(1, 1, 1, 1); fn(x + 72, y + 141) end, 0.55)
end
local function captain()
  if st.asleep then return end
  -- the captain in the keepers' style (art/upper/Actor/captain32.png, Erik 2026-12-20): rows face down, up,
  -- right, left; column 0 stands, 1-4 walk
  local row = ({ down = 0, up = 1, right = 2, left = 3 })[st.face]
  local i = st.moving and 1 + math.floor(st.walk * 9) % 4 or 0
  local fx, fy = math.floor(st.x), math.floor(st.y)
  L.setColor(1, 1, 1, 1)
  L.draw(ui("Actor/Shadow.png"), fx - 64, fy - 24)
  local from, k = lightFade()
  local h = HALO[from] + (HALO[st.watch] - HALO[from]) * k
  if h > 0 then
    L.setBlendMode("add", "alphamultiply"); L.setColor(1, 1, 1, h * 0.7)
    L.draw(ui("Actor/Halo.png"), fx - 184, fy - 232); L.setBlendMode("alpha"); L.setColor(1, 1, 1, 1)
  end
  if C48.has("Captain") then
    lit48(fx, fy, function(x, y) C48.walk("Captain", st.face, st.moving and st.walk * 9 / 4 or nil, x, y, 3) end)
    foreOver(st.x, st.y)
    return
  end
  local im = ui("Actor/captain32.png")
  actorQuad = actorQuad or L.newQuad(0, 0, 32, 32, 32, 32)
  actorQuad:setViewport(i * 32, row * 32, 32, 32, im:getDimensions())
  lit(fx - 64, fy - 128, 128, 128, function(x, y) L.setColor(1, 1, 1, 1); L.draw(im, actorQuad, x, y, 0, SCALE, SCALE) end, 0.55)
  foreOver(st.x, st.y)
end
local keeperQuad
local CROWD_ROW = { down = 0, right = 1, up = 2, left = 3 }
local function keeper(s)
  local fx, fy = math.floor(s.feet[1]), math.floor(s.feet[2])
  local im, qx, qy
  local name
  if s.kind == "soldier" then name = s.crowd else name = C48.keeper[s.sheet or KEEPER_SHEET[s.keeper] or ""] end
  if name and C48.has(name) then
    L.setColor(1, 1, 1, 1); L.draw(ui("Actor/Shadow.png"), fx - 64, fy - 24)
    lit48(fx, fy, function(x, y)
      if s.walking then C48.walk(name, s.face or "down", st.time * 2 + fx % 4 / 8, x, y, 3)
      elseif s.kind == "soldier" and s.face and s.face ~= "down" then C48.walk(name, s.face, nil, x, y, 3)
      else C48.idle(name, st.time + fx * 0.013, x, y, 3) end
    end)
    foreOver(fx, fy)
    return
  end
  if s.kind == "soldier" then
    local ok
    ok, im = pcall(art, "art/crowd/" .. s.crowd .. ".png")
    if not ok then return end
    if s.walking then qx, qy = math.floor(st.time * 8 + fx) % 4, CROWD_ROW[s.face] or 0
    else qx, qy = CROWD_ROW[s.face] or 0, 8 end
  else
    local sheet = s.sheet or KEEPER_SHEET[s.keeper]
    if not sheet then return end
    local ok
    if s.work then
      ok, im = pcall(art, "art/keep5/people/" .. sheet .. "/work.png")
      qx, qy = math.floor(st.time * 1.6 + fx * 0.013) % 2, 0
    else
      ok, im = pcall(art, "art/keep5/people/" .. sheet .. "/sheet.png")
      qx, qy = 0, 0
    end
    if not ok then return end
  end
  L.setColor(1, 1, 1, 1); L.draw(ui("Actor/Shadow.png"), fx - 64, fy - 24)
  keeperQuad = keeperQuad or L.newQuad(0, 0, 32, 32, im:getDimensions())
  keeperQuad:setViewport(qx * 32, qy * 32, 32, 32, im:getDimensions())
  lit(fx - 64, fy - 128, 128, 128, function(x, y) L.setColor(1, 1, 1, 1); L.draw(im, keeperQuad, x, y, 0, SCALE, SCALE) end, 0.55)
  foreOver(fx, fy)
end

local function marker(pin)
  local h = pin.hall
  local px, py = pin.at[1], pin.at[2]
  local work = st.work and st.work.hall == h and st.time - st.work.at
  local M = SHARED
  if work and work < 0.9 then
    local m = M["Markers/marker_working"]
    frame(strip(m.file, m.cell[1], m.cell[2], m.frames), math.floor(work * 8), px - m.anchor[1], py - m.anchor[2])
    return
  elseif work and work < 0.9 + 8 / 12 then
    local m = M["Markers/marker_done"]
    L.setBlendMode("add", "alphamultiply")
    frame(strip(m.file, m.cell[1], m.cell[2], m.frames), math.floor((work - 0.9) * 12), px - m.anchor[1], py - m.anchor[2])
    L.setBlendMode("alpha")
  end
  local t = hallTier(h)
  if t >= 3 then return end
  local y = py + math.floor(math.sin(st.time * 2.6 + px) * 4)
  if st.silver >= costOf(h, t + 1) then
    local m = M["Markers/marker_ready"]
    L.draw(image(m.file), px - m.anchor[1], y - m.anchor[2])
    local g = M["Markers/marker_ready_glow"]
    L.setBlendMode("add", "alphamultiply")
    frame(strip(g.file, g.cell[1], g.cell[2], g.frames), math.floor(st.time * 3), px - g.anchor[1], y - g.anchor[2])
    L.setBlendMode("alpha")
  else
    local m = M["Markers/marker_short"]
    L.draw(image(m.file), px - m.anchor[1], y - m.anchor[2])
  end
end

-- the menu's card, beside the thing, kept inside the view
local function card()
  local m = st.menu
  local id = m.opts[m.sel]
  local kind = id:match("^[^:]+")
  local a = math.min(1, (st.time - m.at) / 0.18)
  local cx = st.camx
  local wantX = (m.info.x or st.x) + 160
  if wantX + 540 > cx + VW - 40 then wantX = (m.info.x or st.x) - 160 - 540 end
  local x = math.max(cx + 40, math.min(cx + VW - 580, wantX))
  local y = 150
  -- the keeper's ask panel takes the bottom of the screen while the restore card is up
  if id == "restore" and m.info.hall and LD.halls[m.info.hall] and st.arrived[LD.halls[m.info.hall].keeper or ""] then y = 70 end
  local shake = m.short and math.max(0, 1 - (st.time - m.short) / 0.4) or 0
  x = math.floor(x + math.sin(st.time * 60) * 8 * shake)
  y = y + math.floor((1 - a) * 12)
  L.setColor(1, 1, 1, a)
  local night = st.watch >= 4
  local h = 220
  if kind == "restore" then
    local hall = m.info.hall
    local t = hallTier(hall) + 1
    local cost = costOf(hall, t)
    local enough = st.silver >= cost
    local pin = HALLPIN[hall]
    L.draw(ui("Offers/offer_frame.png"), x, y)
    slot(HALLS[hall] and HALLS[hall].name or pretty(hall), { 44, 18, 452, 39 }, x, y, 30, "ffcc82", true, a)
    local cards = pin and pin.pin.cards and pin.pin.cards[tostring(t)]
    L.setColor(1, 1, 1, a)
    if cards then
      L.draw(image(cards[1]), x + 62, y + 84, 0, 158 / 176, 200 / 222)
      L.draw(image(cards[2]), x + 320, y + 84, 0, 158 / 176, 200 / 222)
    end
    L.draw(ui("Offers/arrow.png"), x + 242, y + 170)
    local why, words = Life.ask(st, hall, t)
    local heal = HALLS[hall] and HALLS[hall].tiers[t] and HALLS[hall].tiers[t].fx == "heal"
    slot(cost .. " silver      you have " .. st.silver, { 48, 308, 444, 46 }, x, y, 24, enough and "f2eee4" or "e0705a", false, a, "Offers/silver.png")
    slot(night and "No work at night: in the morning" or (LABEL[t] .. ": a watch's work"), { 48, 354, 444, 46 }, x, y, 24, night and "e0705a" or "f2eee4", false, a, "Offers/watch.png")
    local hint = why and words or (not enough and "Look for silver. The chest fills each morning.") or (night and "Sleep, and come back in the morning.")
      or "Walk into it again to restore it."
    local ok = not why and enough and not night
    if why then text(hint, x + 30, y + 400, 19, "e0a070", 480, "center", false, a)
    else slot(hint, { 40, 404, 460, 30 }, x, y, 20, ok and "8bdfbf" or "b9bdcc", false, a) end
    if heal then text("Recovery between sieges +1", x + 20, y + 476, 20, "8bdfbf", 500, "center", false, a) end
    h = heal and 510 or 480
  elseif kind == "fit" or kind == "spot" then
    local p = place()
    local d = kind == "fit" and m.info.spot or decorOf(p, id:sub(6))
    local v = kind == "fit" and id:sub(5) or (st.decor[decorKey(p, d.id)] or d.variants[1])
    local style = v:sub(#("decor/" .. d.id .. "_") + 1)
    local cards = d.cards and d.cards[style]
    L.draw(ui("Offers/offer_frame.png"), x, y)
    slot(pretty(d.id), { 44, 18, 452, 39 }, x, y, 30, "ffcc82", true, a)
    L.setColor(1, 1, 1, a)
    if cards then
      L.draw(image(cards[1]), x + 62, y + 84, 0, 158 / 176, 200 / 222)
      L.draw(image(cards[2]), x + 320, y + 84, 0, 158 / 176, 200 / 222)
    end
    L.draw(ui("Offers/arrow.png"), x + 242, y + 170)
    local first = st.decor[decorKey(p, d.id)] == nil
    slot(kind == "fit" and optName(id) or "Nine styles", { 48, 308, 444, 46 }, x, y, 24, "f2eee4", false, a)
    slot(first and (DECOR_COST .. " silver to fit; restyling is free") or "Restyling is free", { 48, 354, 444, 46 }, x, y, 22,
      (first and st.silver < DECOR_COST) and "e0705a" or "b9bdcc", false, a, "Offers/silver.png")
    slot(kind == "fit" and "Walk in again to fit it." or "Walk in again to choose a style.", { 40, 414, 460, 36 }, x, y, 20, "8bdfbf", false, a)
    h = 470
  else
    L.draw(ui("Offers/sleep_frame.png"), x, y)
    local nxt = WATCHES[math.min(4, st.watch + 1)]:lower()
    local title, time, cost, hint, hc = NAMES[kind] or optName(id), "Until " .. nxt, "Costs nothing", "Walk in again.", "8bdfbf"
    if kind == "sleep" then
      title, time = "Sleep", "Until morning"
      cost = hallTier("quarters") == 0 and "A cold night in a ruined room" or "A warm night"
    elseif kind == "walls" then
      title, time, cost, hint = "To the walls", "Tonight the host comes", "Hold until dawn", "Walk in again to go."
    elseif kind == "watch" then title = "Watch the pass"
    elseif kind == "map" then title, time, cost = "The keep's map", "Takes no time", "Every hall, and where you stand"
    elseif kind == "decorate" then title, time, cost = "Decorate", "Takes no time", "Fit or restyle what is here"
    elseif kind == "rest" then title = "Rest"
    elseif ACTION_CARD[kind] then title, time, cost = ACTION_CARD[kind](id)
    end
    slot(title, { 42, 16, 456, 40 }, x, y, 30, "ffcc82", true, a)
    slot(time, { 44, 76, 452, 34 }, x, y, 22, "f2eee4", false, a, time ~= "Takes no time" and "Offers/watch.png" or nil)
    slot(cost, { 44, 112, 452, 34 }, x, y, 20, "b9bdcc", false, a)
    slot(hint, { 44, 165, 452, 35 }, x, y, 20, hc, false, a)
  end
  if #m.opts > 1 then
    L.setFont(font(22, true))
    local f = L.getFont()
    local names, total = {}, 0
    local from, to = 1, #m.opts
    if #m.opts > 4 then from = math.max(1, math.min(#m.opts - 3, m.sel - 1)); to = from + 3 end
    for i = from, to do names[#names + 1] = { i, optName(m.opts[i]) }; total = total + f:getWidth(names[#names][2]) + (#names > 1 and 40 or 0) end
    local tx = x + (540 - total) / 2
    L.setColor(0.02, 0.03, 0.08, 0.82 * a); L.rectangle("fill", tx - 70, y - 48, total + 140, 40, 8)
    for _, n in ipairs(names) do
      text(n[2], tx, y - 42, 22, n[1] == m.sel and "ffcc82" or "8a8fa3", 600, "left", true, a)
      tx = tx + f:getWidth(n[2]) + 40
    end
    L.setColor(1, 1, 1, m.sel > 1 and a or 0.25 * a); L.draw(ui("Offers/arrow.png"), x + (540 - total) / 2 - 22, y - 42, 0, -0.8, 0.8)
    L.setColor(1, 1, 1, m.sel < #m.opts and a or 0.25 * a); L.draw(ui("Offers/arrow.png"), x + (540 + total) / 2 + 22, y - 42, 0, 0.8, 0.8)
  end
  if not (st.talk or (y < 150 and id == "restore")) then text("Step back to leave.", x, y + h + 8, 18, "8a8fa3", 540, "center", false, a) end
  L.setColor(1, 1, 1, 1)
end

-- the keep's map on the war table: the parchment, every hall in its tier, a lit window for each room lived in
local function occupied(sceneId)
  if sceneId == "keep_quarters" then return true end
  local q = PLACE[sceneId]
  if not q then return false end
  local src = q.tierSource
  if type(src) == "string" then return hallTier(src) >= 1 end
  return false
end
local function drawMap(sw, sh)
  local m = st.map
  local R = MAP
  local t = m.closing and st.time - m.closing or st.time - m.at
  local f = math.min(5, math.floor(t * 12))
  local dim = m.closing and math.max(0, 1 - t / MAP_ANIM) or math.min(1, t / 0.2)
  L.setColor(0, 0, 0, 0.8 * dim); L.rectangle("fill", 0, 0, sw, sh)
  local k = math.min(sw / R.size[1], (sh - 40) / R.size[2])
  local mx, my = (sw - R.size[1] * k) / 2, (sh - R.size[2] * k) / 2
  local anim = R.animation[m.closing and "roll_up_edges" or "unroll_edges"]
  local clip = anim.clip[f + 1]
  local done = not m.closing and t >= MAP_ANIM
  if clip and clip[3] > 0 then
    if not done then L.setScissor(math.floor(mx + clip[1] * k), math.floor(my), math.ceil(clip[3] * k) + 1, math.ceil(R.size[2] * k)) end
    L.push(); L.translate(mx, my); L.scale(k)
    L.setColor(1, 1, 1, 1)
    L.draw(image(R.base.file), 0, 0)
    for h, e in pairs(R.halls) do
      local tl = e.tiers[hallTier(h) + 1]
      if tl then L.draw(image(tl.file), tl.at[1], tl.at[2]) end
    end
    for n, w in pairs(R.walls) do local s = w[st.walls[tonumber(n)] or "whole"] or w.whole; if s then L.draw(image(s.file), s.at[1], s.at[2]) end end
    L.setBlendMode("add", "alphamultiply")
    for sid, r in pairs(R.rooms) do
      if r.halves then
        for h, half in pairs(r.halves) do if hallTier(h) >= 1 and half.window then L.draw(image(half.window.file), half.window.at[1], half.window.at[2]) end end
      elseif r.window and occupied(sid) then L.draw(image(r.window.file), r.window.at[1], r.window.at[2]) end
    end
    L.setBlendMode("alpha")
    local r = R.rooms[st.scene]
    if r then
      local pin = r.pin
      if r.halves then pin = (st.x < (PLACE.keep_roof.splitX or VW) and r.halves.garden or r.halves.mews).pin end
      local y = R.animation.you_are_here
      L.draw(image(y.file), pin[1] - y.anchor[1], pin[2] - y.anchor[2] + math.floor(math.sin(st.time * 3) * 4))
    end
    L.pop(); L.setScissor()
  end
  if not done then
    L.push(); L.translate(mx, my); L.scale(k); L.setColor(1, 1, 1, 1)
    frame(strip(anim.file, anim.cell[1], anim.cell[2], anim.frames), f, 0, 0)
    L.pop()
  end
  L.setColor(1, 1, 1, 1)
end

-- a keeper speaking: their painted portrait on the left, their name and hall, the words (as the keep's
-- conversations drew them, src/houseview.lua), along the bottom of the view
local faces = {}
local function talkBox(t)
  t = t or st.talk
  local a = math.min(1, (st.time - t.at) / 0.18)
  local im = faces[t.face]
  if not im then
    im = L.newImage(t.face, { mipmaps = true }); im:setFilter("linear", "linear"); im:setMipmapFilter("linear")
    faces[t.face] = im
  end
  -- the siege board's speech panel (src/render/board.lua, art/dialogue): full width along the bottom, a gold rule
  -- on top, the portrait standing up out of it on the left with its shadow and the fade at its foot
  local h, ps = 250, 360
  local top = VH - h + math.floor((1 - a) * 18)
  L.setColor(1, 1, 1, a); L.draw(plain("art/dialogue/Panel.png"), 0, top, 0, VW / 1428, h / 292)
  L.setColor(hex("d6a664", a)); L.rectangle("fill", 0, top, VW, 3)
  local px, py = 24, VH - ps + math.floor((1 - a) * 18)
  L.setColor(0.035, 0.03, 0.07, 0.5 * a); L.draw(im, px + 8, py - 4, 0, ps / im:getWidth(), ps / im:getHeight())
  L.setColor(1, 1, 1, a); L.draw(im, px, py, 0, ps / im:getWidth(), ps / im:getHeight())
  L.draw(plain("art/dialogue/Fade.png"), 0, VH - 74 * 1.2, 0, 1.2, 1.2)
  local tx, tw = px + ps + 48, VW - ps - 140
  text(t.name, tx, top + 22, 38, "ffcc82", tw, "left", true, a)
  if t.role then text(t.role, tx, top + 70, 22, "b9a98a", tw, "left", true, a) end
  L.setColor(hex("d6a664", 0.45 * a)); L.rectangle("fill", tx, top + 104, tw, 2)
  local pages = talkPages(t)
  local pa = t.turned and math.min(1, (st.time - t.turned) / 0.15) or 1
  text(pages[t.page] or t.line, tx, top + 124, 28, "f2eee4", tw, "left", false, a * pa)
  if t.page < #pages then
    -- more to come: a small gold arrow at the bottom right, bobbing
    local bx, by = tx + tw + 50, VH - 40 + math.floor(math.sin(st.time * 6) * 3)
    L.setColor(hex("d6a664", a)); L.polygon("fill", bx - 9, by - 6, bx + 9, by - 6, bx, by + 5)
  end
  L.setColor(1, 1, 1, 1)
end

-- what a person says when the captain walks into them
function P.talkTo(e)
  if e.kind == "soldier" then
    local s = e.soldier
    local SL = LD.soldierLines
    local pool
    if #st.dead > 0 and love.math.random() < 0.5 then
      pool = {}
      for _, l in ipairs(SL.grief) do pool[#pool + 1] = l:format(st.dead[love.math.random(1, #st.dead)]) end
    elseif st.win.morale > 0 then pool = SL.fed
    elseif hallTier("hall") >= 1 and st.watch == 3 then pool = SL.hall
    else pool = SL.fresh end
    e.face = ({ up = "down", down = "up", left = "right", right = "left" })[st.face] or "down"
    say(s.name .. ": " .. pool[love.math.random(1, #pool)], 4)
    return
  end
  local K = LD.keepers[e.keeper]
  if not K then return end
  local line
  local mine
  for _, h in ipairs(K.halls) do if hallTier(h) < 1 then mine = mine or h end end
  if e.slot == "wait" and mine then line = K.wait
  else
    -- their next ask, if they have one; else how they are
    for _, h in ipairs(K.halls) do
      local t = hallTier(h) + 1
      if t <= 3 and not Life.ask(st, h, t) then line = LD.halls[h].asks[t]; break end
    end
    line = line or KEEPER_LINE[e.keeper] or K.later
  end
  st.talk = { name = K.name, role = K.trade, line = line, face = "art/keep5/people/" .. K.sheet .. "/portrait.png", at = st.time, s = e }
  st.line = nil
end

-- the company moving about: wandering near their places, gathering for a restoration
function P.people(dt)
  for _, e in ipairs(st.keepersHere or {}) do
    if e.kind == "soldier" then
      local goal = e.goal
      if not goal and e.wander and st.time > e.next then
        e.next = st.time + 2 + love.math.random() * 4
        e.go = { e.home[1] + love.math.random(-120, 120), e.home[2] + love.math.random(-50, 50) }
      end
      local to = goal or e.go
      e.walking = false
      if to then
        local dx, dy = to[1] - e.feet[1], to[2] - e.feet[2]
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist < 4 then if not goal then e.go = nil end
        else
          local sp = (goal and 220 or 70) * dt
          local nx, ny = e.feet[1] + dx / dist * math.min(sp, dist), e.feet[2] + dy / dist * math.min(sp, dist)
          local clear = maskFree(place(), nx, ny) and not (math.abs(nx - st.x) < FEET_W and math.abs(ny - st.y) < FEET_H)
          if clear then
            e.feet[1], e.feet[2] = nx, ny; e.walking = true
            if math.abs(dx) > math.abs(dy) then e.face = dx > 0 and "right" or "left" else e.face = dy > 0 and "down" or "up" end
          else e.go = nil; if goal then e.goal = nil end end
        end
      end
    end
  end
end

local NUM = { "one", "two", "three", "four", "five", "six" }
function P.siegeText()
  local left = st.siege - st.day
  if left <= 0 then return "Siege tonight", "tonight" end
  if st.guess <= 1 then return "Siege any day now", "close" end
  return "Siege in about " .. (NUM[st.guess] or st.guess) .. " days", st.guess <= 2 and "close" or "calm"
end

local maskImg
local function debugOverlay(p)
  if not st.debug then return end
  local path = p.id .. ":" .. walkPath(p)
  if not maskImg or maskImg.path ~= path then
    if maskImg then maskImg.im:release() end
    local im = L.newImage(walkMask(p)); im:setFilter("nearest", "nearest")
    maskImg = { path = path, im = im }
  end
  L.setBlendMode("multiply", "premultiplied"); L.setColor(1, 1, 1, 1)
  L.setColor(1, 0.55, 0.55, 1); L.draw(maskImg.im, 0, 0, 0, 4, 4)
  L.setBlendMode("alpha")
  L.setLineWidth(3)
  for _, e in ipairs(p.exits) do
    local st2 = exitState(p, e)
    L.setColor(st2 == "open" and 0.3 or 1, st2 == "open" and 1 or 0.4, 0.3, 1)
    local w = e.width or 192
    L.rectangle("line", e.center[1] - w / 2, e.center[2] - 40, w, 80)
    text(e.id .. " " .. st2 .. " > " .. tostring(e.to), e.center[1] - w / 2, e.center[2] - 66, 18, "ffcc82")
  end
  for _, t in ipairs(targets(p)) do
    L.setColor(0.4, 0.8, 1, 1); L.circle("line", t.at[1], t.at[2], 18)
    text(t.kind, t.at[1] + 22, t.at[2] - 10, 16, "a8d8ff")
  end
  L.setColor(0.4, 0.7, 1, 1); L.rectangle("line", st.x - FEET_W / 2, st.y - FEET_H / 2, FEET_W, FEET_H)
  L.setLineWidth(1); L.setColor(1, 1, 1, 1)
end

function P.draw()
  local sw, sh = L.getDimensions()
  local p = place()
  ensureBake()
  local from, k = lightFade()
  L.setCanvas({ view, stencil = true }); L.clear(0, 0, 0, 1)
  local cx = math.floor(st.camx / 4) * 4
  L.push(); L.translate(-cx, 0)
  L.setBlendMode("alpha", "premultiplied")
  if k < 1 then L.setColor(1, 1, 1, 1); L.draw(bake.old, 0, 0) end
  L.setColor(k, k, k, k); L.draw(bake.cur, 0, 0)
  L.setBlendMode("alpha"); L.setColor(1, 1, 1, 1)
  animated(p)
  flames(p, from, k)
  -- the people, feet first
  -- the beds slept in, the candles for the fallen, smoke over the ground the host holds
  for _, sl in ipairs(st.overlays or {}) do
    lit(sl.at[1], sl.at[2], sl.size[1], sl.size[2], function(x, y) L.setColor(1, 1, 1, 1); L.draw(image(sl.file), x, y) end)
  end
  local cs = SHARED["fire/candle"]
  for i, c in ipairs(st.candles or {}) do
    frame(strip(cs.file, cs.cell[1], cs.cell[2], cs.frames), math.floor(st.time * cs.fps + i * 3), c[1] - cs.anchor[1], c[2] - 40 - cs.anchor[2])
  end
  if p.wall and st.lost == p.wall.n - 1 and st.lost > 0 then
    local sm = SHARED["fall/smoke"]
    for i, an in ipairs(p.wall.smoke.anchors) do
      frame(strip(sm.file, sm.cell[1], sm.cell[2], sm.frames), math.floor(st.time * (sm.fps or 8) + i * 4), an[1] - (sm.anchor and sm.anchor[1] or 0), an[2] - (sm.anchor and sm.anchor[2] or 0))
    end
  end
  local actors = { { y = st.y, f = captain } }
  for _, s in ipairs(st.keepersHere or {}) do actors[#actors + 1] = { y = s.feet[2], f = function() keeper(s) end } end
  table.sort(actors, function(a, b) return a.y < b.y end)
  for _, a in ipairs(actors) do a.f() end
  for _, pin in ipairs(p.hammerPins or {}) do marker(pin) end
  debugOverlay(p)
  if st.line then
    local fa = math.min(1, (st.line[2] - st.time) / 0.4)
    L.setFont(font(26)); local w = math.min(1900, L.getFont():getWidth(st.line[1]) + 40)
    local lx = math.max(w / 2 + 10 + cx, math.min(cx + VW - w / 2 - 10, st.x))
    local y = math.max(120, st.y - 32 * SCALE - 60)
    L.setColor(0.02, 0.03, 0.08, 0.82 * fa); L.rectangle("fill", lx - w / 2, y, w, 46, 10)
    text(st.line[1], lx - w / 2, y + 9, 26, "f2eee4", w, "center", false, fa)
  end
  if st.menu then card() end
  L.pop()
  if st.moment then
    -- the room goes dim while the work is done, comes up lit with its name
    local m = st.moment
    local k = (st.time - m.at)
    local dark = k < 1.4 and math.min(1, k / 0.4) or math.max(0.25, 1 - (k - 1.4) / 0.8)
    if k > 3.6 then dark = dark * math.max(0, 1 - (k - 3.6) / 0.6) end
    L.setColor(0, 0, 0, 0.5 * dark); L.rectangle("fill", 0, 0, VW, VH)
    if k > 1.4 then
      local a = math.min(1, (k - 1.4) / 0.4) * math.min(1, math.max(0, (4.2 - k) / 0.6))
      local name = HALLS[m.hall] and HALLS[m.hall].name or pretty(m.hall)
      text(name, 0, 120, 52, "ffcc82", VW, "center", true, a)
      text(({ "Cleared", "Restored", "A master's hall" })[m.tier] .. "  ·  day " .. st.day, 0, 186, 26, "f2eee4", VW, "center", true, a)
    end
  end
  if st.talk then talkBox()
  elseif st.menu and st.menu.opts[st.menu.sel] == "restore" and not st.moment then
    -- the keeper asks for it, in their own words
    local h = st.menu.info.hall
    local t = hallTier(h) + 1
    local line, who = Life.askLine(h, t)
    local k = LD.halls[h] and LD.halls[h].keeper
    if k and st.arrived[k] and line then
      local K = LD.keepers[k]
      if not st.askFace or st.askFace.k ~= k then st.askFace = { k = k, at = st.time } end
      talkBox({ name = K.name, role = K.trade, line = "\"" .. line .. "\"", face = "art/keep5/people/" .. K.sheet .. "/portrait.png", at = st.askFace.at })
    end
  end
  if st.report then
    local r = st.report
    local a = math.min(1, (st.time - r.at) / 0.25)
    L.setFont(font(26))
    local w = 1300
    local lh = {}
    local total = 0
    for i, l in ipairs(r.lines) do local _, wr = L.getFont():getWrap(l, w - 80); lh[i] = #wr; total = total + #wr end
    local h = 130 + total * 36 + (#r.lines - 1) * 8
    local x, y = (VW - w) / 2, math.max(70, (VH - h) / 2 + math.floor((1 - a) * 14))
    L.setColor(1, 1, 1, a); L.draw(plain("art/dialogue/Panel.png"), x, y, 0, w / 1428, h / 292)
    L.setColor(hex("d6a664", a)); L.rectangle("fill", x, y, w, 3); L.rectangle("fill", x, y + h - 3, w, 3)
    text(r.title, x + 40, y + 22, 34, "ffcc82", w - 80, "left", true, a)
    local ty = y + 82
    for i, l in ipairs(r.lines) do text(l, x + 40, ty, 26, i == 1 and "f2eee4" or "d8d2c4", w - 80, "left", false, a); ty = ty + lh[i] * 36 + 8 end
    if st.time - r.at > 0.8 then text("Walk on.", x, y + h - 40, 18, "8a8fa3", w - 40, "right", false, a) end
  end
  local edge = SHARED["light/edge"]
  if edge then blend("multiply"); L.draw(image(edge.file), 0, 0); unblend() end
  L.setColor(1, 1, 1, 1); L.draw(ui("HUD/strip_blank.png"), 0, 0)
  L.draw(ui("HUD/" .. WNAME[st.watch] .. ".png"), 24, 14, 0, 56 / 38, 56 / 38)
  local siege, mood = P.siegeText()
  L.draw(ui("HUD/siege_" .. mood .. ".png"), 1971, 19, 0, 45 / 72, 45 / 72)
  slot("Day " .. st.day, { 90, 22, 77, 32 }, 0, 0, 25, "f2eee4", true)
  text(WATCHES[st.watch], 194, 23, 25, "ffcc82", 160, "left", true)
  text(siege, 1437, 21, 25, mood == "calm" and "f2eee4" or "ffcc82", 520, "right", true)
  if st.fade then
    local dur = st.fade.quick and 0.22 or 0.9
    local a = st.time - st.fade.at
    L.setColor(0, 0, 0, a < 0 and 0 or (a < dur and a / dur or math.max(0, 1 - (a - dur) / dur))); L.rectangle("fill", 0, 0, VW, VH)
  end
  if st.ending then
    local e = st.ending
    local a = math.min(1, (st.time - e.at) / 1.2)
    L.setColor(0.01, 0.01, 0.03, 0.94 * a); L.rectangle("fill", 0, 0, VW, VH)
    text(e.won and "The winter ends. The fortress held." or "The keep falls.", 0, 60, 48, e.won and "ffcc82" or "e0705a", VW, "center", true, a)
    local ty = 140
    for i = math.max(1, #e.lines - 15), #e.lines do text(e.lines[i], 300, ty, 22, "d8d2c4", VW - 600, "left", false, a); ty = ty + 34 end
    text("Esc returns to the title.", 0, VH - 50, 20, "8a8fa3", VW, "center", false, a)
  end
  L.setCanvas()
  L.clear(0, 0, 0, 1)
  local s = math.min(sw / VW, sh / VH)
  L.setColor(1, 1, 1, 1)
  P.stats = L.getStats()
  view:setFilter(s >= 1 and "nearest" or "linear", s >= 1 and "nearest" or "linear")
  L.draw(view, math.floor((sw - VW * s) / 2), math.floor((sh - VH * s) / 2), 0, s, s)
  if st.map then drawMap(sw, sh) end
end

---------------------------------------------------------------------------
-- Start, leave, and the check
---------------------------------------------------------------------------
function P.leave()
  if not saved then return end
  if sfx then for _, a in pairs(sfx.amb) do a.src:stop() end; sfx.amb = {} end
  releaseScene()
  for k, v in pairs(saved) do love[k] = v or nil end
  saved = nil
  if back then back() end
end

local function check()
  local function log(s) print(s); love.filesystem.append("report.txt", s .. "\n") end
  love.filesystem.write("report.txt", "PAINTED FORTRESS\n")
  local function idle(n) for _ = 1, n do P.update(1 / 60); coroutine.yield() end end
  -- the window's own picture goes black when the window is hidden, so the view is saved beside it (_view.png)
  local function shot(name)
    love.graphics.captureScreenshot(name .. ".png"); coroutine.yield(); coroutine.yield()
    pcall(function() view:newImageData():encode("png", name .. "_view.png") end)
  end
  local function push(dir, n) st.input = dir; idle(n or 20); st.input = { 0, 0 }; idle(2) end
  local function tap(dir) st.input = dir; idle(1); st.input = { 0, 0 }; idle(2) end
  local UP, DOWN, LEFT, RIGHT = { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 }
  local DIR = { east = RIGHT, west = LEFT, south = DOWN }
  local function exitOf(id) for _, e in ipairs(place().exits) do if e.id == id then return e end end end
  -- stand at an exit's entry and walk into it; returns true if the place changed
  local function through(id)
    local e = assert(exitOf(id), "no exit " .. id .. " in " .. st.scene)
    local eb = e.entryByTier or {}
    local pos = eb[tostring(sceneTier(place()))]
    if not pos then for _, v in pairs(eb) do pos = v; break end end
    if not pos then
      local c = e.center
      pos = ({ east = { c[1] - 150, 457 }, west = { c[1] + 150, 457 }, south = { c[1], c[2] - 80 } })[e.type] or { c[1], c[2] + 90 }
    end
    st.x, st.y = freeNear(pos[1], pos[2]); st.lock = nil; st.contact = nil; st.menu = nil
    local was = st.scene
    st.input = DIR[e.type] or UP
    for _ = 1, 90 do
      P.update(1 / 60); coroutine.yield()
      if st.scene ~= was or st.menu then break end
    end
    st.input = { 0, 0 }; idle(30)
    return st.scene ~= was
  end
  local function at(x, y) st.x, st.y = freeNear(x, y); st.contact = nil; st.menu = nil; idle(2) end
  local function confirm() local d = st.menu.dir; tap(d) end

  -- every place in every state, morning and night: it draws, and its walk mask loads
  local n = 0
  for id, meta in pairs(INDEX.scenes) do
    local p = PLACE[id]
    for tk in pairs(p.tiers) do
      local t = tonumber(tk)
      for h in pairs(HALLS) do if type(h) == "string" then st.tiers[h] = t end end
      enter(id)
      for _, w in ipairs({ 1, 4 }) do st.watch = w; bump_v(); idle(1); n = n + 1 end
      assert(walkMask(p), "walk mask " .. id)
    end
  end
  log(n .. " states drawn in " .. #(function() local l = {} for k in pairs(INDEX.scenes) do l[#l + 1] = k end return l end)() .. " places")
  -- the camera proofs: every place at its top tier at evening, and its ruin in the morning
  local ids = {}
  for id in pairs(INDEX.scenes) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    for h in pairs(HALLS) do if type(h) == "string" then st.tiers[h] = 3 end end
    st.sieges = 10
    enter(id); st.watch = 3; bump_v(); idle(100); shot("p_" .. id .. "_3")
    for h in pairs(HALLS) do if type(h) == "string" then st.tiers[h] = 0 end end
    st.sieges = 0
    enter(id); st.watch = 1; bump_v(); idle(4); shot("p_" .. id .. "_0")
  end
  log("Proof screenshots of all " .. #ids .. " places")

  -- every door that can be passed is walked through, in every place, with every hall a ruin
  local crossed = 0
  for _, id in ipairs(ids) do
    for _, e in ipairs(PLACE[id].exits) do
      if passable(PLACE[id], e) then
        fresh(3); enter(id); idle(2)
        assert(through(e.id) and st.scene == e.to, "can't walk through " .. e.id .. " from " .. id .. " (all ruined): at " .. math.floor(st.x) .. "," .. math.floor(st.y))
        crossed = crossed + 1
      end
    end
  end
  log("Walked through all " .. crossed .. " open doors with every hall a ruin")

  -- the play: a new winter
  fresh(7)
  enter("keep_quarters")
  st.x, st.y = 1180, 456
  idle(10)
  -- the whole fortress can be walked from the first morning: every place is reached through doors that pass
  local seen, queue, barred = { keep_quarters = true }, { "keep_quarters" }, {}
  while #queue > 0 do
    local id = table.remove(queue, 1)
    for _, e in ipairs(PLACE[id].exits) do
      if passable(PLACE[id], e) then
        if not seen[e.to] then seen[e.to] = true; queue[#queue + 1] = e.to end
      else barred[#barred + 1] = e.to end
    end
  end
  for id in pairs(INDEX.scenes) do assert(seen[id], "not reachable at the start: " .. id) end
  table.sort(barred)
  log("All " .. #ids .. " places reachable on the first morning; barred only: " .. table.concat(barred, ", "))
  at(1438, 400); push(UP); assert(st.silver == PAY, "the chest pays: " .. st.silver)
  at(1284, 420); push(UP); assert(st.menu and st.menu.opts[1] == "restore", "the bed's menu offers the quarters")
  idle(20); shot("q_card")
  confirm(); idle(60); assert(st.moment and hallTier("quarters") == 0, "a restoration is a moment, not a swap")
  idle(70); shot("q_moment")
  idle(150); assert(not st.moment and hallTier("quarters") == 1 and st.silver == PAY - costOf("quarters", 1) and st.watch == 2, "the quarters cleared")
  idle(60); shot("q_quarters_1")
  log("The chest paid; the quarters cleared: " .. st.silver .. " silver")
  assert(through("link_10") and st.scene == "keep_warroom", "east to the war room")
  st.silver = 1000
  assert(through("link_6") and st.scene == "keep_tower", "down to the stair tower")
  assert(through("link_4") and st.scene == "keep_hall", "west into the great hall")
  assert(through("link_1") and st.scene == "keep_library", "west into the library")
  assert(through("link_1") and st.scene == "keep_hall", "back to the hall")
  assert(through("link_5") and st.scene == "keep_entrance", "south to the entrance hall")
  assert(through("link_7") and st.scene == "keep_kitchen", "west to the kitchen")
  assert(through("link_7") and st.scene == "keep_entrance", "back")
  assert(not through("link_8") and not st.menu and st.line and st.line[1]:find("road home"), "the south gate is barred")
  assert(through("link_5") and st.scene == "keep_hall", "north to the hall")
  log("The keep's ground floor: tower, hall, library, entrance, kitchen; the south gate barred")
  assert(through("link_2") and st.scene == "town_square", "north into the square")
  assert(through("link_12") and st.scene == "town_barracks", "into the barracks")
  assert(through("link_12") and st.scene == "town_square", "out again")
  assert(through("link_18") and st.scene == "zone5_drill", "through the sixth wall's gate")
  assert(through("link_19") and st.scene == "zone4_streets", "the fifth")
  assert(through("link_20") and st.scene == "zone3_burned", "the fourth")
  assert(through("link_21") and st.scene == "zone2_lower", "the third")
  assert(through("link_24") and st.scene == "zone2_cave", "into the cave")
  assert(through("link_24") and st.scene == "zone2_lower", "out of the cave")
  assert(through("link_22") and st.scene == "zone1_garrison", "the second")
  assert(through("link_25") and st.scene == "zone1_gatehouse", "into the gatehouse")
  assert(through("link_27") and st.scene == "zone1_gaol", "down to the gaol")
  assert(hallTier("tower") == 0 and hallTier("hall") == 0 and hallTier("gatehouse") == 0, "walked with the halls still ruined")
  log("Out through the town and all five gates to the gaol, every hall on the way still a ruin")
  -- home, a decoration, the map, a siege
  enter("keep_hall"); idle(5)
  st.watch = 1; bump_v()
  at(2048, 470); push(UP)
  assert(st.menu and st.menu.opts[1] == "restore", "the high table offers the hall")
  assert(not st.arrived.bram, "Bram has not come yet")
  idle(10); shot("q_ask")
  confirm(); idle(160); shot("q_thanks"); idle(110); assert(hallTier("hall") == 1, "the hall cleared")
  assert(st.arrived.bram, "word of the lit hall brings Bram")
  st.report = nil; st.talk = nil; st.watch = 1; bump_v(); idle(60)
  at(2048, 600); push(UP)
  assert(st.talk and st.talk.name == "Osric" and not st.menu, "Osric speaks with his portrait")
  idle(20); shot("q_talk")
  push(RIGHT, 45); assert(not st.talk and st.scene == "keep_hall", "walking away ends the talk: " .. st.scene .. " " .. st.y)
  -- moving turns the page of a long line, and closes the box after the last; holding never does
  local long = string.rep("The roof leaks over the high table and the rafters groan in the wind every night. ", 6)
  st.input = LEFT
  st.talk = { name = "Osric", role = "the steward", line = long, face = "art/keep5/people/osric/portrait.png", at = st.time, s = { feet = { st.x, st.y }, keeper = "osric" } }
  local x0 = st.x
  idle(40)
  assert(st.talk and st.talk.page == 1 and st.x == x0, "holding a direction neither turns the page nor walks")
  st.input = { 0, 0 }; idle(2)
  assert(#talkPages(st.talk) >= 2, "a long line is split into pages: " .. #talkPages(st.talk))
  shot("q_talk_pages")
  local pages = #st.talk.pages
  for i = 2, pages do tap(LEFT); assert(st.talk and st.talk.page == i, "a press turns to page " .. i) end
  tap(LEFT); assert(not st.talk and st.x == x0, "a press on the last page closes the box, and the captain stays put")
  report("Test", { "One line." }); st.input = DOWN; idle(60)
  assert(st.report, "a held direction does not close a report")
  st.input = { 0, 0 }; idle(2); tap(DOWN)
  assert(not st.report, "a fresh press closes it")
  log("Dialogue: " .. pages .. " pages turned by moving; holding never skips; reports the same")
  log("Osric moved into the hall and spoke from a portrait box")
  at(2048, 470); push(UP)
  assert(st.menu and st.menu.info.hall == "hall", ("the high table's menu: at %d,%d contact %s line %s"):format(st.x, st.y, tostring(st.contact), tostring(st.line and st.line[1])))
  st.menu.sel = #st.menu.opts; assert(st.menu.opts[st.menu.sel] == "decorate", "decorate is offered")
  confirm(); assert(st.menu and st.menu.opts[1]:find("^spot:"), "the spots")
  confirm(); assert(st.menu and st.menu.opts[1]:find("^fit:") and st.preview, "the styles, previewed")
  tap(RIGHT); tap(RIGHT); local chosen, spot = st.preview.layer, st.menu.info.spot.id
  local before = st.silver
  confirm(); assert(not st.menu and st.decor["keep_hall:" .. spot] == chosen and st.silver == before - DECOR_COST, "fitted: " .. chosen)
  idle(60); shot("q_hall_decor")
  log("A decoration fitted in the great hall: " .. chosen)
  enter("keep_quarters"); idle(5)
  through("link_10")
  at(1024, 640); push(UP)
  assert(st.menu and has(st.menu.opts, "map"), "the war table's menu holds the map")
  local mi; for i, o in ipairs(st.menu.opts) do if o == "map" then mi = i end end
  st.menu.sel = mi; confirm(); idle(40); assert(st.map, "the map unrolls"); shot("q_map")
  push(DOWN, 10); idle(40); assert(not st.map, "a step rolls it up")
  log("The war table's map")
  enter("keep_quarters"); idle(5)
  st.day = st.siege
  at(1284, 420); push(UP); assert(st.menu and has(st.menu.opts, "walls"), "on the siege's night the bed sends you to the walls")
  for i, o in ipairs(st.menu.opts) do if o == "walls" then st.menu.sel = i end end
  confirm(); idle(120)
  assert(st.sieges == 1 and st.watch == 1, "the walls held: " .. st.sieges)
  log("Siege 1: " .. (st.report and st.report.lines[1] or "?") .. " The next is " .. (st.siege - st.day) .. " days off")
  shot("q_report"); st.report = nil

  -- people first: a tier waits for its keeper, for a siege lived through, and for the halls it needs
  local function why(h, t) return (Life.ask(st, h, t)) end
  local f2 = fresh; f2(11); enter("keep_quarters"); idle(2)
  assert(why("forge", 1) == "absent", "no smith, no forge")
  assert(why("hall", 1) == nil, "Osric asks for the hall from the first day")
  st.tiers.hall = 1; Life.finished(st, "hall", 1); Life.arrivals(st)
  assert(why("hall", 2) == "settling", "the hall's second tier waits for a siege lived through")
  st.sieges = 1
  assert(why("hall", 2) == "needs", "then for the joinery")
  st.tiers.joinery = 1
  assert(why("hall", 2) == nil, "then it can be done")
  assert(why("square", 1) == "absent" or why("square", 1) == "needs", "the square grows with its people")
  log("Asks: a keeper first, a siege lived through, the halls a tier needs")

  -- the day: supper in the great hall, bunks at night, the wounded in cots
  for _, h in ipairs({ "hall", "kitchen", "barracks", "infirmary" }) do st.tiers[h] = 1 end
  st.arrived.wenna = 1
  Life.arrivals(st)
  st.company[1].wounded = 3
  enter("keep_hall"); st.watch = 3; bump_v(); refreshPeople(true); idle(80)
  local eating = 0
  for _, e in ipairs(st.keepersHere) do if e.slot == "supper" then eating = eating + 1 end end
  assert(eating >= 8, "the company and the keepers eat in the great hall: " .. eating)
  st.x, st.y = 2048, 760; idle(2); shot("q_supper")
  enter("town_barracks"); st.watch = 4; bump_v(); refreshPeople(true); idle(80)
  assert(#st.overlays >= 4, "the company asleep in the bunks: " .. #st.overlays)
  shot("q_barracks_night")
  enter("town_infirmary"); st.watch = 2; bump_v(); refreshPeople(true); idle(40)
  assert(#st.overlays >= 1, "the wounded in the cots")
  log(("The day: %d at supper, %d bunks slept in, the wounded in cots"):format(eating, 4))

  -- a hall's action: supper in the kitchen
  enter("keep_kitchen"); st.watch = 3; bump_v(); idle(5)
  local function choose(opt, h) openMenu({ opt }, { hall = h, x = st.x, dir = { 0, -1 }, last = { 0, 0 } }); tap(UP) end
  st.silver = 100
  choose("supper", "kitchen"); assert(st.menu and st.menu.opts[2] == "meal:pork", "the supper choices")
  st.menu.sel = 2; st.menu.last = { 0, 0 }; tap(UP)
  assert(st.day_.supper and st.win.morale == 1 and st.silver == 95, "salt pork tonight")
  choose("muster", "barracks"); assert(st.report and st.report.lines[1]:find("Fit to fight"), "Garmund's muster"); st.report = nil
  st.tiers.library = 1
  choose("read", "library")
  local chron = false
  for _, l in ipairs(st.report and st.report.lines or {}) do if l:find("chronicle") then chron = true end end
  assert(chron, "Osric reads the chronicle from the cleared library")
  idle(30); shot("q_chronicle"); st.report = nil
  log("Hall actions: supper chosen, the muster read, the chronicle read (" .. #st.history .. " entries)")
  -- every restored hall has its one thing to do, and doing it never breaks
  local acted = {}
  for h, Hd in pairs(LD.halls) do
    local a = Hd.action
    if a ~= "rest" and a ~= "map" then
      assert(ACTIONS[a] and ACTION_CARD[a], "no action for " .. h .. ": " .. tostring(a))
      st.tiers[h] = math.max(1, st.tiers[h] or 0)
    end
  end
  Life.arrivals(st)
  for h, Hd in pairs(LD.halls) do
    local a = Hd.action
    if a ~= "rest" and a ~= "map" then
      enter(HALLPIN[h] and HALLPIN[h].scene or "keep_hall"); idle(2)
      st.menu, st.report, st.talk, st.line, st.map = nil, nil, nil, nil, nil
      st.watch = 1; st.day_ = {}; st.silver = 2000
      local ok, err = pcall(choose, a, h)
      assert(ok, a .. " in " .. h .. ": " .. tostring(err))
      assert(st.menu or st.report or st.line or st.talk or st.fade or st.map, a .. " in " .. h .. " answered nothing")
      acted[#acted + 1] = a
      st.menu, st.report, st.map = nil, nil, nil
      idle(70)
    end
  end
  table.sort(acted)
  log("Every hall's action answered: " .. table.concat(acted, ", "))

  -- the day: keepers at their stations by morning, the square at midday
  local st0 = STATION.kitchen
  assert(st0, "the kitchen has a station")
  enter(st0.scene); st.watch = 1; bump_v(); refreshPeople(true); idle(20)
  local working = 0
  for _, e in ipairs(st.keepersHere) do if e.slot == "station" and e.work then working = working + 1 end end
  assert(working >= 1, "by morning the keepers work at their stations in " .. st0.scene)
  shot("q_morning_station")
  enter("town_square"); st.watch = 2; bump_v(); refreshPeople(true); idle(40)
  local market = 0
  for _, e in ipairs(st.keepersHere) do if e.slot == "square" then market = market + 1 end end
  assert(market >= 3, "at midday the people gather in the square: " .. market)
  shot("q_midday_square")
  log(("The day: %d at work in %s by morning, %d in the square at midday"):format(working, st0.scene, market))

  -- a siege that goes badly: a wall falls, a soldier dies, and the fortress remembers
  st.sieges = 8; st.walls[1] = "battered"; st.arms = 0; st.win = { morale = 0, drill = 0, gate = 0, vats = 0, known = false }
  local out = Life.siege(st, love.math.newRandomGenerator(5))
  st.fallen = #st.dead
  assert(st.lost == 1 and #st.dead >= 1, "the first wall lost and someone fell: " .. table.concat(out.lines, " / "))
  local cut
  for _, e in ipairs(PLACE.zone2_lower.exits) do if e.to == "zone1_garrison" then cut = not passable(PLACE.zone2_lower, e) end end
  assert(cut, "the gate to the ground the host holds is barred")
  enter("town_barracks"); st.watch = 1; bump_v(); idle(40)
  local cold = false
  for _, k in ipairs(activeLayers(place())) do if k:find("cold_bunk_1") then cold = true end end
  assert(cold, "a cold bunk for the fallen")
  shot("q_cold_bunk")
  enter("zone2_lower"); st.watch = 2; bump_v(); idle(60); shot("q_wall_barred")
  enter("keep_hall"); st.watch = 3; bump_v(); refreshPeople(true); idle(60)
  assert(#st.candles == #st.dead, "a candle at supper for each of the fallen")
  enter("town_chapel"); st.watch = 2; bump_v(); idle(40)
  local cut = false
  for _, k in ipairs(activeLayers(place())) do if k:find("memory/cuts_") then cut = true end end
  assert(cut, "the names of the fallen cut in the chapel")
  shot("q_chapel_names")
  log("A lost siege: " .. out.lines[1] .. " " .. #st.dead .. " fallen, remembered in the barracks, the chapel and at supper")

  -- the fall: the last wall taken, and the winter read back as it burns
  st.lost = 5; st.sieges = 9; st.walls[6] = "whole"
  for _, s in ipairs(st.company) do s.wounded = 9 end
  for _, h in ipairs({ "gatehouse", "battlements", "hall" }) do st.tiers[h] = 0 end
  st.arms = 0; st.win = { morale = 0, drill = 0, gate = 0, vats = 0, known = false }
  enter("keep_quarters"); idle(5)
  ACTIONS.walls(); idle(170)
  assert(st.ending and not st.ending.won, "the sixth wall falls and the keep with it")
  local burns = false
  for _, l in ipairs(st.ending.lines) do if l:find("Now it burns") then burns = true end end
  assert(burns, "the winter is read back, and what you restored burns")
  shot("q_fall")
  log("The fall: " .. #st.ending.lines .. " lines of the winter read back")
  local s = P.stats
  log(("draw calls %d; texture memory %.0f MB; images %d"):format(s.drawcalls, s.texturememory / 1048576, s.images))
  log("PASS")
end

function P.start(args, onBack)
  back = onBack
  saved = {}
  for _, k in ipairs({ "update", "draw", "keypressed", "keyreleased", "mousepressed", "mousereleased", "mousemoved", "wheelmoved", "textinput", "resize" }) do
    saved[k] = love[k] or false
  end
  LIMIT = math.min(8192, L.getSystemLimits().texturesize)
  INDEX = INDEX or data("index.json")
  SHARED = SHARED or data("Shared/index.json")
  MAP = MAP or data("Map/registration.json")
  HALLS = HALLS or require("data.halls")
  if not next(PLACE) then
    for id, meta in pairs(INDEX.scenes) do PLACE[id] = data(meta.placement) end
    for id, q in pairs(PLACE) do
      for _, h in ipairs(q.hammerPins or {}) do HALLPIN[h.hall] = { scene = id, pin = h } end
    end
    -- each hall's keeper station: the one in the place with the hall's heart, else the first found
    for id, q in pairs(PLACE) do
      for _, s in ipairs(q.stations or {}) do
        if s.keeper ~= "captain" and (not STATION[s.hall] or (HALLPIN[s.hall] and HALLPIN[s.hall].scene == id)) then
          STATION[s.hall] = { scene = id, feet = s.feet }
        end
      end
    end
  end
  Life.bind(hallTier)
  Life.bindStations(STATION)
  view = view or L.newCanvas(VW, VH)
  mulShader = mulShader or L.newShader([[
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
      vec4 p = Texel(t, uv);
      return vec4(mix(vec3(1.0), p.rgb, p.a * c.a), 1.0);
    }]])
  quad = quad or L.newQuad(0, 0, 1, 1, 1, 1)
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
  enter("keep_quarters")
  st.x, st.y = 1180, 456
  local runCheck
  for _, a in ipairs(args or {}) do if a == "--painted-check" then runCheck = true end end
  local co = runCheck and coroutine.create(check)
  if not co then say("Walk into anything to use it.", 6) end
  love.update = function(dt)
    if co then
      local ok2, err = coroutine.resume(co)
      if not ok2 then love.filesystem.append("report.txt", "FAIL " .. tostring(err) .. "\n"); print(err); love.event.quit(1) end
      if coroutine.status(co) == "dead" then love.event.quit(0) end
    else P.update(dt) end
  end
  love.draw = P.draw
  love.keypressed = function(k)
    if k == "escape" then
      if st.map then closeMap() elseif st.menu then st.menu = nil; st.preview = nil; bump_v() else P.leave() end
    elseif k == "f3" then st.debug = not st.debug
    elseif k == "f6" then st.silver = st.silver + 100; say("+100 silver (testing)")
    elseif k == "f7" then st.sieges = st.sieges + 1; bump_v(); say("Sieges held: " .. st.sieges .. " (testing)")
    elseif k == "f9" then
      local src = place().tierSource
      local h = type(src) == "table" and (st.x < (place().splitX or VW) and src[1] or src[2]) or src
      if h then st.tiers[h] = (hallTier(h) + 1) % 4; Life.arrivals(st); refreshPeople(true); bump_v(); say(pretty(h) .. ": tier " .. st.tiers[h] .. " (testing)") end
    end
  end
  love.mousepressed, love.mousereleased, love.mousemoved, love.wheelmoved, love.textinput = nil, nil, nil, nil, nil
  love.keyreleased = nil
  love.resize = nil
end

return P

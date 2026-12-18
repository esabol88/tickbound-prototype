-- The Muster: before a siege, choose up to X defenders from the company and set each on a post of the first two
-- standing walls. Art: art/siege4 (Erik's Muster pack: its INTEGRATION.md and manifest layout). The pack is drawn
-- on a 1536 x 1024 origin; this screen draws in that space inside the board's (1184 x 806: down 8.33, then x 0.7708).
--   Roster (left): the heroes, 4 across, scrolling past two rows (the scroll bar: wheel, drag or click the track).
--     Click a card to choose it (it takes its usual post, or the first free one); click again to send it back.
--   The posts (bottom): the two walls' lanes. Click a chosen hero's post, then another post, to move or swap them;
--     right-click a post to send its hero back. The host's first troops show above the front wall's posts.
--   What comes (right): the enemy captain (veiled, then revealed), the sub-captain, the host by troop type with a
--     count and a threat mark, and how many arrive each round, nightfall to dawn.
-- Muster closes the gates (the wipe) and the siege opens behind them with the heroes where they were set.
local W = require("src.bells.rules")
local MA = require("art.siege4.muster")
local A = require("src.bells.siege_art")
local WA = require("art.siege3.watch")
local L = love.graphics

local M = {}
local K = 1184 / 1536
local TY = (806 - 1024 * K) / 2 -- (8.33: the pack's origin centred in the board's height)
local CAP = W.cap or 6

-- Roles (muster_role order: spear pike bow axe shield healer leader old-guard scout lone-fighter) and troop icons
-- (muster_troop order: Spears Axes Bows Shields Berserkers Sixfingers champion unknown).
local ROLE = { g = 0, o = 1, f = 2, m = 3, c = 4, d = 5, k = 6, e = 7 }
local TROOP = { s = 0, a = 1, b = 2, t = 3, r = 4, H = 5, B = 6 }
local TYPES = { "s", "a", "b", "t", "r" }
local HOURS = { "nightfall", "night", "deep night", "the small hours", "false dawn", "the blue hour", "dawn" }
local ROMAN = { "I", "II", "III", "IV", "V", "VI" }

-- The host this siege will bring, read from the waves as src/bells/rules.lua reinforce() fields them: each round
-- up to its count of troops (left to right), and the captains apart.
local function host()
  local count, per, leaders = {}, {}, {}
  for r, wave in ipairs(W.waves) do
    local spec, cap, n = wave[1], wave[2], 0
    for i = 1, #spec do
      local t = spec:sub(i, i)
      if t == "H" or t == "B" then leaders[t] = true; n = n + 1
      elseif t ~= "." and n < cap then count[t] = (count[t] or 0) + 1; n = n + 1 end
    end
    per[r] = n
  end
  return count, per, leaders
end

-- How a hero stands against this host: 0 strong, 1 very strong, 2 weak (muster_match), and why, from the abilities.
local function matchup(t, count, leaders)
  if t == "g" and count.s then return 0, "Takes half damage from the Spears coming." end
  if t == "k" and leaders.H and leaders.B then return 1, "Extra damage to both enemy captains." end
  if t == "k" and (leaders.H or leaders.B) then return 0, "Extra damage to the enemy captain." end
  if t == "f" and count.t then return 2, "The Shields coming take half damage from her arrows." end
end

local function weapon(t) local w = M.pack.weapons; return w.byUnit[t] or w.fallback end

function M.new(s, kit)
  M.pack = MA.manifest()
  local z = { s = s, kit = kit, t0 = love.timer.getTime(), scroll = 0, place = {}, roster = {}, anim = {}, drop = {} }
  z.walls = { s.front }
  if s.front < 6 then z.walls[2] = s.front + 1 end
  z.count, z.per, z.leaders = host()
  -- the roster: the heroes here, in the formation's order, then those the company does not have yet
  local here = {}
  for _, u in ipairs(s.heroes) do here[u.t] = u end
  for _, v in ipairs(W.form) do
    local t = v[1]
    local u = here[t]
    z.roster[#z.roster + 1] = { t = t, u = u, seat = { v[2], v[3] }, reason = not u and 2 or nil }
    here[t] = nil
  end
  for t, u in pairs(here) do z.roster[#z.roster + 1] = { t = t, u = u, seat = { 1, 1 } } end
  for i, r in ipairs(z.roster) do r.match, r.why = matchup(r.t, z.count, z.leaders) end
  if kit.extra then for i = 1, kit.extra do local r = z.roster[(i - 1) % 8 + 1]; z.roster[#z.roster + 1] = { t = r.t, u = r.u and W.copy({ r.u })[1], seat = r.seat, reason = r.reason } end end
  -- start with the heroes on the posts the campaign gave them, up to the number allowed
  local n = 0
  for i, r in ipairs(z.roster) do
    if r.u and n < CAP and i <= #W.form then
      local key = M.free(z, r.u.w, r.u.l) and (r.u.w .. "/" .. r.u.l) or M.seat(z, r)
      if key then z.place[key] = i; n = n + 1 end
    end
  end
  MA.cell("muster_wipe", 0) -- (warm the gates: the strip is paged before upload)
  return z
end

-- Posts: the two walls' lanes that are on the wall (W.span), keyed "wall/lane" as the board keys them.
function M.open(z, w, l) local sp = W.span[w]; return sp and l >= sp[1] and l <= sp[2] end
function M.free(z, w, l)
  local ok = false
  for _, x in ipairs(z.walls) do if x == w then ok = true end end
  return ok and M.open(z, w, l) and not z.place[w .. "/" .. l]
end
function M.seat(z, r)
  local w, l = z.walls[1] + r.seat[1] - 1, r.seat[2]
  if M.free(z, w, l) then return w .. "/" .. l end
  for _, x in ipairs(z.walls) do for k = 1, 6 do if M.free(z, x, k) then return x .. "/" .. k end end end
end
local function chosen(z) local n = 0; for _ in pairs(z.place) do n = n + 1 end; return n end
local function keyOf(z, i) for k, v in pairs(z.place) do if v == i then return k end end end

-- Layout, on the 1536 origin.
local RX, RY, SX, SY, COLS, VIS = 131, 179, 202, 283, 4, 2
local CLIP = { 112, 168, 820, 556 }
local BAR = { 940, 179, 18, 535 }
local SLOT = 0.85
local function slotXY(gi, l)
  local x0 = 31 + (gi - 1) * (512 + 44)
  return x0 + (l - 1) * 86, 891
end
local function rows(z) return math.ceil(#z.roster / COLS) end
local function maxScroll(z) return math.max(0, (rows(z) - VIS) * SY) end
local function cardXY(z, i) return RX + (i - 1) % COLS * SX, RY + math.floor((i - 1) / COLS) * SY - z.scroll end
local function mouse(z)
  local x, y = z.kit.coords(love.mouse.getPosition())
  return x / K, (y - TY) / K
end
local function inside(x, y, b) return x >= b[1] and x < b[1] + b[3] and y >= b[2] and y < b[2] + b[4] end
local function thumb(z)
  local total = rows(z) * SY - (SY - 252)
  local h = math.max(70, BAR[4] * math.min(1, (VIS * SY - (SY - 252)) / total))
  local m = maxScroll(z)
  return BAR[1], BAR[2] + (m > 0 and (BAR[4] - h) * z.scroll / m or 0), BAR[3], h
end
local BTN = { muster = { 1143, 869, 354, 72 }, clear = { 1143, 950, 354, 60 } }

-- Input -------------------------------------------------------------------------------------------------------
function M.wheel(z, dy) z.scroll = math.max(0, math.min(maxScroll(z), z.scroll - dy * 90)) end
local function pick(z, i, now)
  local r = z.roster[i]
  local key = keyOf(z, i)
  if key then -- send it back
    z.place[key] = nil; z.anim[i] = { "muster_card_unpick", now }; z.sel = nil; z.kit.sfx("ui_pick"); return
  end
  if not r.u or chosen(z) >= CAP then z.refuse = { i, now }; return end
  local seat = M.seat(z, r)
  if not seat then z.refuse = { i, now }; return end
  z.place[seat] = i; z.anim[i] = { "muster_card_pick", now }; z.drop[seat] = now; z.kit.sfx("ui_place")
end
function M.click(z, bx, by, b)
  local x, y = bx / K, (by - TY) / K
  local now = love.timer.getTime()
  if z.wipeAt then return end
  if inside(x, y, BTN.muster) then if chosen(z) > 0 then return M.muster(z, now) end; return end
  if inside(x, y, BTN.clear) then z.place = {}; z.sel = nil; z.kit.sfx("ui_pick"); return end
  -- the scroll bar: drag the thumb, or page with the track
  if inside(x, y, { BAR[1] - 6, BAR[2], BAR[3] + 12, BAR[4] }) and maxScroll(z) > 0 then
    local tx, ty, tw, th = thumb(z)
    if y >= ty and y < ty + th then z.drag = { y, z.scroll }
    else M.wheel(z, y < ty and VIS or -VIS) end
    return
  end
  -- the posts
  for gi, w in ipairs(z.walls) do
    for l = 1, 6 do
      local sx, sy = slotXY(gi, l)
      if M.open(z, w, l) and inside(x, y, { sx, sy, 96 * SLOT, 112 * SLOT }) then
        local key = w .. "/" .. l
        if b == 2 then if z.place[key] then pick(z, z.place[key], now) end; return end
        if z.sel == key then z.sel = nil
        elseif z.sel then
          z.place[key], z.place[z.sel] = z.place[z.sel], z.place[key]
          z.drop[key] = now; if z.place[z.sel] then z.drop[z.sel] = now end
          z.sel = nil; z.kit.sfx("ui_place")
        elseif z.place[key] then z.sel = key; z.kit.sfx("ui_pick") end
        return
      end
    end
  end
  -- the roster
  if inside(x, y, CLIP) then
    for i = 1, #z.roster do
      local cx, cy = cardXY(z, i)
      if inside(x, y, { cx, cy, 184, 252 }) then return pick(z, i, now) end
    end
  end
  z.sel = nil
end
function M.key(z, k)
  if z.wipeAt then return end
  if (k == "return" or k == "space") and chosen(z) > 0 then M.muster(z, love.timer.getTime())
  elseif k == "backspace" or k == "c" then z.place = {}; z.sel = nil
  elseif k == "escape" then z.sel = nil
  elseif k == "down" or k == "pagedown" then M.wheel(z, -VIS)
  elseif k == "up" or k == "pageup" then M.wheel(z, VIS) end
end
function M.update(z, dt)
  if z.drag then
    if not love.mouse.isDown(1) then z.drag = nil
    else
      local _, y = mouse(z)
      local _, _, _, th = thumb(z)
      local span = BAR[4] - th
      if span > 0 then z.scroll = math.max(0, math.min(maxScroll(z), z.drag[2] + (y - z.drag[1]) * maxScroll(z) / span)) end
    end
  end
end

-- Muster: the horn and the gates; the siege's heroes are set from the posts (the copies of the units the campaign
-- gave, so their recruits and strength carry), and the board opens behind the closed gates.
function M.muster(z, now)
  z.wipeAt = now; z.kit.sfx("drum")
end
function M.commit(z)
  local heroes = {}
  for key, i in pairs(z.place) do
    local w, l = key:match("(%d+)/(%d+)")
    local u = W.copy({ z.roster[i].u })[1]
    u.w, u.l = tonumber(w), tonumber(l); u.moved = nil
    heroes[#heroes + 1] = u
  end
  table.sort(heroes, function(a, b) return a.w * 10 + a.l < b.w * 10 + b.l end)
  z.s.heroes = heroes; z.s.muster = nil; z.s.mustered = true
  return z.s
end
M.WIPE = 12 / 20

-- Drawing ------------------------------------------------------------------------------------------------------
local function white(a) L.setColor(1, 1, 1, a or 1) end
local function add() L.setBlendMode("add", "alphamultiply") end
local function alpha() L.setBlendMode("alpha", "alphamultiply") end

local function card(z, i, x, y, now, over)
  local kit, r = z.kit, z.roster[i]
  local picked = keyOf(z, i)
  local an = z.anim[i]
  -- the portrait behind the frame, clipped to its window
  local sx, sy = L.transformPoint(x + 16, y + 14)
  local ex, ey = L.transformPoint(x + 168, y + 166)
  L.push("all"); L.intersectScissor(sx, sy, ex - sx, ey - sy)
  if r.reason then kit.greyscale(true); kit.face(r.t, x + 16, y + 14, 152, nil, 0.55); kit.greyscale(false)
  else kit.face(r.t, x + 16, y + 14, 152) end
  L.pop()
  white()
  local shake = z.refuse and z.refuse[1] == i and now - z.refuse[2] < 0.3 and math.sin((now - z.refuse[2]) * 60) * 5 or 0
  x = x + shake
  if r.reason then MA.draw("muster_card_locked", 0, x, y)
  elseif an and now - an[2] < 0.4 then MA.draw(an[1], now - an[2], x, y, 1, 1, 0, true)
  elseif picked then MA.draw("muster_card_picked", 0, x, y)
  elseif over then MA.draw("muster_card_hover", now, x, y)
  else MA.draw("muster_card", 0, x, y) end
  if picked and over then add(); white(0.12); L.rectangle("fill", x + 16, y + 14, 152, 152); alpha() end
  white()
  -- the badges: role (top left), how it stands against this host (bottom right of the portrait), or why not
  if ROLE[r.t] then local im, q = MA.cell("muster_role", ROLE[r.t]); L.draw(im, q, x + 31 - 16, y + 29 - 16) end
  if r.match and not r.reason then local im, q = MA.cell("muster_match", r.match); L.draw(im, q, x + 152 - 12, y + 150 - 12) end
  if r.reason then local im, q = MA.cell("muster_reason", r.reason); L.draw(im, q, x + 92 - 21, y + 90 - 21, 0, 1.5, 1.5) end
  -- name, the unit's own weapon with its attack, the heart with its health
  local dim = r.reason and "8c93a8" or nil
  kit.text(W.book[r.t][1], x + 13, y + 175, 23, dim or "f7ead4", 158, "center")
  local im, q = MA.cell("muster_weapon_ally", weapon(r.t)); white(r.reason and 0.45 or 1); L.draw(im, q, x + 22, y + 208)
  local atk = r.u and W.power(z.s, r.u) or W.book[r.t][3]
  kit.text(tostring(atk), x + 55, y + 210, 23, dim or "f7ead4", 30, "center")
  kit.icon("heart", x + 99, y + 208, 32, r.reason and 0.45 or 1)
  kit.text(tostring(r.u and r.u.h or W.book[r.t][4]), x + 131, y + 210, 23, dim or "f7ead4", 36, "center")
end

-- What the hovered card does, beside it.
local function tip(z, i, x, y)
  local kit, r = z.kit, z.roster[i]
  local b = W.book[r.t]
  local lines = { { b[5], "f7ead4" } }
  if r.why then lines[#lines + 1] = { r.why, r.match == 2 and "ff9683" or "82e4c5" } end
  if r.reason then lines[#lines + 1] = { "Not in the company yet.", "bdc7d7" } end
  local w = 360
  local f = kit.face_of(21)
  local h = 64
  for _, v in ipairs(lines) do local _, wr = f:getWrap(v[1], w - 36); h = h + #wr * (f:getHeight() + 2) + 6 end
  local px = x + 184 + 10
  if px + w > 930 then px = x - w - 10 end
  local py = math.max(CLIP[2], math.min(y + 20, CLIP[2] + CLIP[4] - h))
  white(); A.panel("hover_panel", px, py, w, h)
  kit.text(b[1], px + 18, py + 12, 27, "ffcf83", w - 36)
  local yy = py + 50
  for _, v in ipairs(lines) do
    kit.text(v[1], px + 18, yy, 21, v[2], w - 36)
    local _, wr = f:getWrap(v[1], w - 36); yy = yy + #wr * (f:getHeight() + 2) + 6
  end
end

local function scrollbar(z, mx, my)
  local m = maxScroll(z)
  local x, y, w, h = unpack(BAR)
  z.kit.box(x, y, w, h, "070a14", 0.85)
  L.setLineWidth(2); z.kit.box(x, y, w, h, "20695f", m > 0 and 1 or 0.4, true); L.setLineWidth(1)
  local tx, ty, tw, th = thumb(z)
  local hot = m > 0 and (z.drag or (mx >= tx - 6 and mx < tx + tw + 6 and my >= ty and my < ty + th))
  z.kit.box(tx + 3, ty + 3, tw - 6, th - 6, m == 0 and "3a3f50" or hot and "ffcf83" or "c98a3b", 1)
  z.kit.box(tx + 3, ty + 3, tw - 6, 3, m == 0 and "586277" or "ffe77e", m > 0 and 0.9 or 0.5)
  if m > 0 then for k = -1, 1 do z.kit.box(tx + 5, ty + th / 2 + k * 7 - 1, tw - 10, 2, "6b3a1c", 0.9) end end
end

local function report(z, now)
  local kit = z.kit
  local age = now - z.t0
  local open = MA.frame("muster_report_open", age, true)
  if open < 9 then
    local h = M.pack.frames.muster_report_open.openHeights[open + 1] * 762 / 860
    white(); MA.panel("muster_report_open", 960, 92, 560, math.max(96, h), open)
    return
  end
  white(); MA.panel("muster_report", 960, 92, 560, 762)
  MA.panel("muster_report_title", 980, 72, 520, 72)
  kit.text("What comes", 1116, 86, 30, "f7ead4", 248, "center")
  local a = math.min(1, (age - 0.45) / 0.3)
  -- the enemy captain: veiled, then the veil tears
  local rev = age - 1.1
  add(); white(0.8 * a); MA.draw("muster_champion_aura", now, 1118, 266, 0.75); alpha()
  local sx, sy = L.transformPoint(1027, 165)
  local ex, ey = L.transformPoint(1207, 345)
  L.push("all"); L.intersectScissor(sx, sy, ex - sx, ey - sy)
  kit.face("B", 1027, 165, 180, nil, a)
  white(a)
  if rev < 0 then MA.draw("muster_champion_veil", 0, 1027, 165, 0.75)
  else MA.draw("muster_champion_reveal", rev, 1027, 165, 0.75, 0.75, 0, false) end
  L.pop()
  white(a); MA.draw("muster_champion_frame", 0, 1005, 138, 0.75)
  if rev > 0.6 then
    white(math.min(1, (rev - 0.6) / 0.3)); WA.draw("watch_crown", now, 1118, 158, 1)
    kit.text(W.book.B[1], 1034, 358, 22, "f7ead4", 168, "center")
  end
  -- the sub-captain
  if z.leaders.H then
    kit.text("Sub-captain", 1250, 152, 22, "ff9683", 226, "center")
    local px, py = L.transformPoint(1307, 202)
    local qx, qy = L.transformPoint(1419, 314)
    L.push("all"); L.intersectScissor(px, py, qx - px, qy - py); kit.face("H", 1307, 202, 112, nil, a); L.pop()
    white(a); MA.draw("muster_leader_frame", 0, 1288, 185)
    kit.text(W.book.H[1], 1312, 328, 19, "f7ead4", 102, "center")
  end
  white(a); MA.draw("muster_divider", 0, 1000, 394)
  -- the host by type: count and threat (troops times their attack)
  local i = 0
  for _, t in ipairs(TYPES) do
    local n = z.count[t]
    if n then
      local y = 414 + i * 47; i = i + 1
      white(a); MA.panel("muster_troop_row", 1000, y, 480, 44)
      local im, q = MA.cell("muster_troop", TROOP[t]); L.draw(im, q, 1000 + 14, y + 1, 0, 42 / 56, 42 / 56)
      kit.text(W.book[t][1], 1086, y + 9, 22, "f7ead4", 158)
      kit.text("× " .. n, 1248, y + 9, 22, "ffcf83", 100, "center")
      local score = n * W.book[t][3]
      local threat = score >= 20 and 3 or score >= 12 and 2 or 1
      for k = 1, 3 do
        local im2, q2 = MA.cell("muster_threat", k <= threat and 1 or 0)
        white(a); L.draw(im2, q2, 1000 + 382 + (k - 1) * 28, y + 10, 0, 1.2, 1.2)
      end
    end
  end
  -- the arrivals, nightfall to dawn: one tick a troop, the heaviest round pulsing
  white(a); MA.draw("muster_arrival_track", 0, 1000, 704)
  local best, bi = -1, 1
  for r, n in ipairs(z.per) do if n >= best then best, bi = n, r end end
  local cs = M.pack.layout.arrivals.centres
  for r, n in ipairs(z.per) do
    for k = 1, math.min(6, n) do white(a); MA.draw("muster_arrival_tick", 0, cs[r] - 7, 781 - (k - 1) * 8) end
  end
  add(); white(a); MA.draw("muster_arrival_peak", now, cs[bi], 726); alpha()
  kit.text("The largest wave comes at " .. HOURS[bi] .. ".", 998, 801, 21, "f7ead4", 484, "center")
end

function M.draw(z)
  local kit = z.kit
  local now = love.timer.getTime()
  local mx, my = mouse(z)
  L.push("all")
  L.translate(0, TY); L.scale(K)
  -- the hall at dusk: snow past the window, the table, the hearth and the candles
  white(); MA.draw("muster_backdrop", 0, 0, 0)
  MA.draw("muster_window_snow", now, 1209, 149)
  MA.draw("muster_table", 0, 0, 604)
  add()
  white(0.8); MA.draw("muster_hearth", now, 0, 674)
  for _, p in ipairs(M.pack.layout.backdrop.sconces) do white(0.9); MA.draw("muster_candle_glow", now + p[1], p[1], p[2] - 12, 0.75) end
  white(0.9); MA.draw("muster_candle_glow", now, 1405, 764, 0.75)
  alpha()
  for _, p in ipairs(M.pack.layout.backdrop.sconces) do white(); MA.draw("muster_candle", now + p[1] * 0.01, p[1], p[2], 0.5) end
  white(); MA.draw("muster_candle", now, 1405, 776, 0.5)
  -- the header: how many are chosen (no title: Erik), and what to do
  white(); MA.draw("muster_header", 0, 0, 0)
  local n = chosen(z)
  kit.text(n .. " / " .. CAP .. " chosen", 578, 14, 30, "ffcf83", 380, "center")
  kit.text("Choose up to " .. CAP .. " defenders", 1207, 20, 22, "f7ead4", 292, "center")
  -- the company
  white(); MA.panel("muster_report_title", 266, 82, 520, 72)
  kit.text("Your company", 402, 96, 30, "f7ead4", 248, "center")
  local over
  local ax, ay = L.transformPoint(CLIP[1], CLIP[2])
  local bx, by = L.transformPoint(CLIP[1] + CLIP[3], CLIP[2] + CLIP[4])
  L.push("all"); L.intersectScissor(ax, ay, bx - ax, by - ay)
  for i = 1, #z.roster do
    local x, y = cardXY(z, i)
    if y + 252 > CLIP[2] and y < CLIP[2] + CLIP[4] then
      local hit = not z.wipeAt and inside(mx, my, CLIP) and inside(mx, my, { x, y, 184, 252 })
      if hit then over = { i, x, y } end
      card(z, i, x, y, now, hit)
    end
  end
  L.pop()
  scrollbar(z, mx, my)
  report(z, now)
  -- the posts: the rail, the two walls' names, each lane's post; the host's first troops over the front wall
  white(); MA.panel("muster_line", 15, 864, 1100, 150)
  for gi, w in ipairs(z.walls) do
    local x0 = slotXY(gi, 1)
    white(); MA.panel("muster_count", x0 + 46, 800, 420, 64)
    kit.text(ROMAN[w] .. "   " .. W.walls[w], x0 + 46, 817, 24, "ffcf83", 420, "center")
    for l = 1, 6 do
      local x, y = slotXY(gi, l)
      local key = w .. "/" .. l
      local i = z.place[key]
      white()
      if not M.open(z, w, l) then MA.draw("muster_slot_locked", 0, x, y, SLOT)
      elseif i then
        local d = z.drop[key] and now - z.drop[key]
        local dropping = d and d < 8 / 22
        local off = dropping and M.pack.frames.muster_slot_drop.portraitOffsets[MA.frame("muster_slot_drop", d, true) + 1] or { 0, 0 }
        local px, py = L.transformPoint(x + 10 * SLOT, y + 10 * SLOT)
        local qx, qy = L.transformPoint(x + 86 * SLOT, y + 86 * SLOT)
        L.push("all"); L.intersectScissor(px, py, qx - px, qy - py)
        kit.face(z.roster[i].t, x + 10 * SLOT, y + (10 + off[2]) * SLOT, 76 * SLOT)
        L.pop(); white()
        if dropping then MA.draw("muster_slot_drop", d, x, y, SLOT) else MA.draw("muster_slot_filled", 0, x, y, SLOT) end
        local im, q = MA.cell("muster_weapon_ally", weapon(z.roster[i].t)); L.draw(im, q, x + 48 * SLOT - 11, y + 86 * SLOT - 4, 0, 22 / 32, 22 / 32)
      else MA.draw("muster_slot_empty", 0, x, y, SLOT) end
      if M.open(z, w, l) then
        local hot = inside(mx, my, { x, y, 96 * SLOT, 112 * SLOT }) and not z.wipeAt
        if z.sel == key then L.setLineWidth(4); kit.box(x + 2, y + 2, 96 * SLOT - 4, 112 * SLOT - 4, "ffcf83", 0.75 + 0.25 * math.sin(now * 8), true); L.setLineWidth(1)
        elseif z.sel and hot then L.setLineWidth(3); kit.box(x + 2, y + 2, 96 * SLOT - 4, 112 * SLOT - 4, "82e4c5", 0.9, true); L.setLineWidth(1)
        elseif hot and i then L.setLineWidth(2); kit.box(x + 2, y + 2, 96 * SLOT - 4, 112 * SLOT - 4, "82e4c5", 0.5, true); L.setLineWidth(1) end
      end
      local foe = gi == 1 and z.s.foes[l]
      if foe and TROOP[foe.t] then
        local im, q = MA.cell("muster_troop", TROOP[foe.t]); white(0.95); L.draw(im, q, x + 48 * SLOT - 15, y - 30, 0, 30 / 56, 30 / 56)
      end
    end
  end
  -- the buttons
  local ready = n > 0
  local function state(b) if not ready and b == BTN.muster then return 3 end; if inside(mx, my, b) then return love.mouse.isDown(1) and 2 or 1 end; return 0 end
  local sm, sc = state(BTN.muster), state(BTN.clear)
  white(); MA.panel("muster_button_primary", 1143, 869, 354, 72, sm)
  if ready then add(); white(0.7); MA.panel("muster_button_ready", 1143, 869, 354, 72, MA.frame("muster_button_ready", now)); alpha() end
  kit.text("Muster", 1208, 880 + (sm == 2 and 3 or 0) + 4, 32, ready and "fff2d9" or "8c93a8", 250, "center")
  white(); MA.panel("muster_button_secondary", 1143, 950, 354, 60, sc)
  kit.text("Clear", 1171, 961 + (sc == 2 and 3 or 0), 24, "f7ead4", 298, "center")
  if over then tip(z, over[1], over[2], over[3]) end
  -- the horn and the gates closing
  if z.wipeAt then
    local age = now - z.wipeAt
    add(); white(); MA.draw("muster_horn", age, 1191, 906); alpha()
    white(); MA.draw("muster_wipe", age, 0, 0, 1, 1, 0, true)
  end
  L.pop()
end

-- The gates opening again over the board (the wipe played backwards), in the board's space.
function M.drawOpen(age)
  if age < 0 or age >= M.WIPE then return false end
  L.push("all"); L.translate(0, TY); L.scale(K)
  local i = math.max(0, 11 - math.floor(age * 20))
  local im, q = MA.cell("muster_wipe", i)
  white(); L.draw(im, q, 0, 0)
  -- (the gate art leaves the board's top and bottom margins: cover them while it is shut)
  L.pop()
  return true
end

return M

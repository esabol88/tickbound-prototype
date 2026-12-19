-- The Muster: before a siege, choose up to X defenders from the company and set each on any post of any standing
-- wall. Art: art/siege4 (Erik's Muster pack: its INTEGRATION.md and manifest layout). The pack is drawn on a
-- 1536 x 1024 origin; this screen draws in that space inside the board's (1184 x 806: down 8.33, then x 0.7708).
--   Your company (left): the heroes, 4 across, scrolling past two rows (the scroll bar: wheel, drag or the track).
--   The walls (bottom): a tab for each standing wall (with how many stand on it) and the chosen wall's posts, one a
--     lane, as many as the wall is wide (the walls narrow toward the keep: W.span).
--   Placing (Erik: any hero on any post, his call): drag a card or a manned post onto a post (or onto a wall's tab:
--     its first free post); or click a hero, then a post. A double-click sends a hero to the shown wall's first free
--     post. Dragging a hero off the posts, or right-clicking, sends it back to the company.
--   What comes (right): the enemy captain (veiled, then revealed), the sub-captain, the host by troop type with a
--     count and a threat mark, and how many arrive each round, nightfall to dawn.
-- Muster needs at least one hero on the front wall. It closes the gates (the wipe) and the siege opens behind them with the heroes where they were set. A wall
-- left empty falls when the host reaches it (src/bells/rules.lua advance): that is the player's call.
local W = require("src.bells.rules")
local MA = require("art.siege4.muster")
local S5ok, S5 = pcall(require, "art.siege5.siege5") -- art round 5: the fallen's memorial card, the wounded's bar
if not S5ok then S5 = nil end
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
local function host(s)
  local count, per, leaders = {}, {}, {}
  for r, wave in ipairs(W.wavesOf(s)) do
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

-- How a hero stands against this host: 0 strong, 1 very strong, 2 weak (muster_match), from the abilities; and a
-- line for the card only where the ability does not already say it (Erik: no info twice).
local function matchup(t, count, leaders)
  if t == "g" and count.s then return 0 end
  if t == "k" and leaders.H and leaders.B then return 1 end
  if t == "k" and (leaders.H or leaders.B) then return 0 end
  if t == "f" and count.t then return 2, "The Shields coming take half damage from her arrows." end
end

local function weapon(t) local w = M.pack.weapons; local b = W.book[t]; return w.byUnit[t] or (b and type(b.weapon) == "number" and b.weapon) or w.fallback end
local F6 = require("src.bells.faces6")
-- The Unsung's legend border (art round 7, art/siege7): on their cards and posts; drawn as before without it.
local okS7, S7 = pcall(require, "art.siege7.siege7")
if not okS7 then S7 = nil end
local smoothed = {}
local function legend(t, where, x, y, now, state, age, wideArt)
  local id = W.book[t] and W.book[t].unsung
  if not (S7 and id) then return false end
  local p = "portrait_" .. id .. (wideArt and "_wide" or "")
  if not smoothed[p] then local im = S7.cell(p, 0); im:setFilter("linear", "linear"); smoothed[p] = true end
  S7.legend(id, where, x, y, now, state, age, wideArt)
  return true
end
local function legendIcon(t, what, x, y, k)
  local id = W.book[t] and W.book[t].unsung
  if not (S7 and id) then return false end
  local im, q = S7.cell(what == "role" and "role_legend" or "weapon_" .. id, 0)
  L.draw(im, q, x, y, 0, k or 1, k or 1)
  return true
end
-- Dunnmaw fills two posts: both keys hold his roster index; he counts as two.
local function wideAt(z, i) local r = z.roster[i]; return r and r.t and W.book[r.t].posts == 2 end

-- Posts: a standing wall's lanes that are on the wall (W.span), keyed "wall/lane" as the board keys them.
function M.open(z, w, l) local sp = W.span[w]; return w >= z.s.front and sp and l >= sp[1] and l <= sp[2] end
local function chosen(z) local n = 0; for _ in pairs(z.place) do n = n + 1 end; return n end
-- How many can be chosen: the cap (25, every post), but never more than the posts on the walls still standing.
local function capOf(z)
  local n = 0
  for w = z.s.front, 6 do local sp = W.span[w]; n = n + sp[2] - sp[1] + 1 end
  return math.min(z.s.cap or CAP, n)
end
M.capOf = capOf
-- (the leftmost, for a hero across two posts)
local function keyOf(z, i)
  local best, bl
  for k, v in pairs(z.place) do
    if v == i then local l = tonumber(k:match("/(%d+)$")); if not bl or l < bl then best, bl = k, l end end
  end
  return best
end
local function onWall(z, w) local n = 0; for k in pairs(z.place) do if tonumber(k:match("^(%d+)")) == w then n = n + 1 end end; return n end
-- Muster needs at least one hero on the front wall (Erik: or the walls just fall, one after another).
local function ready(z) return onWall(z, z.s.front) > 0 end
local function firstFree(z, w)
  local sp = W.span[w]
  if not sp or w < z.s.front then return end
  for l = sp[1], sp[2] do if not z.place[w .. "/" .. l] then return w .. "/" .. l end end
end

local RX, RY, SX, SY, COLS, VIS = 131, 179, 202, 283, 4, 2
function M.new(s, kit)
  M.pack = MA.manifest()
  local z = { s = s, kit = kit, t0 = love.timer.getTime(), scroll = 0, place = {}, roster = {}, anim = {}, drop = {},
              wall = s.front }
  z.count, z.per, z.leaders = host(s)
  -- the roster: the heroes here, in the formation's order, then those the company does not have yet
  local here = {}
  for _, u in ipairs(s.heroes) do here[u.t] = u end
  for _, v in ipairs(W.form) do
    local t = v[1]
    local u = here[t]
    z.roster[#z.roster + 1] = { t = t, u = u, reason = not u and 2 or nil, fallen = not u and s.fallen and s.fallen[t] or nil }
    here[t] = nil
  end
  for t, u in pairs(here) do z.roster[#z.roster + 1] = { t = t, u = u } end
  for _, u in ipairs(s.reserve or {}) do z.roster[#z.roster + 1] = { t = u.t, u = u } end -- (Siege Mode's test roster)
  for _, r in ipairs(z.roster) do r.match, r.why = matchup(r.t, z.count, z.leaders) end
  -- a wide card (Dunnmaw) takes two places in the grid, never split across a row's end
  local grid = {}
  for i, r in ipairs(z.roster) do
    if W.book[r.t].posts == 2 then
      if #grid % COLS == COLS - 1 then grid[#grid + 1] = { blank = true } end
      grid[#grid + 1] = r; grid[#grid + 1] = { blank = true, span = #grid }
    else grid[#grid + 1] = r end
  end
  z.roster = grid
  if kit.extra then for i = 1, kit.extra do local r = z.roster[(i - 1) % 8 + 1]; z.roster[#z.roster + 1] = { t = r.t, u = r.u and W.copy({ r.u })[1], reason = r.reason, match = r.match, why = r.why } end end
  -- start with the heroes on the posts the campaign gave them, up to the number allowed
  local n = 0
  for i, r in ipairs(z.roster) do
    if r.u and n < capOf(z) and i <= #W.form then
      local key = r.u.w .. "/" .. r.u.l
      if not (M.open(z, r.u.w, r.u.l) and not z.place[key]) then key = firstFree(z, s.front) or firstFree(z, s.front + 1) end
      if key then z.place[key] = i; n = n + 1 end
    end
  end
  -- (warm the strips: the first use of one uploads it, a hitch mid-animation; the gates' strip is paged first)
  for _, id in ipairs({ "muster_wipe", "muster_card_pick", "muster_card_unpick", "muster_card_hover", "muster_slot_drop",
    "muster_champion_reveal", "muster_report_open", "muster_horn", "muster_hearth", "muster_candle", "muster_candle_glow" }) do
    MA.cell(id, 0)
  end
  return z
end

-- Layout, on the 1536 origin.
local CLIP = { 112, 168, 820, 556 }
local BAR = { 940, 179, 18, 535 }
local TAB = { x = 24, y = 790, w = 150, h = 64, gap = 2 } -- the six walls' tabs, above the rail
local function tabBox(w) return { TAB.x + (w - 1) * (TAB.w + TAB.gap), TAB.y, TAB.w, TAB.h } end
local POST = { y = 884, step = 112 } -- the shown wall's posts, at the pack's full size, centred on the rail
local function postXY(l) return 15 + (1100 - (6 * POST.step - 16)) / 2 + (l - 1) * POST.step, POST.y end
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

-- What is under the pointer: a card, a post of the shown wall, a wall's tab, or the company's area.
local function hit(z, x, y)
  for w = 1, 6 do if inside(x, y, tabBox(w)) then return "tab", w end end
  for l = 1, 6 do
    local px, py = postXY(l)
    if M.open(z, z.wall, l) and inside(x, y, { px, py, 96, 112 }) then return "post", z.wall .. "/" .. l end
  end
  if inside(x, y, CLIP) then
    for i = 1, #z.roster do
      local cx, cy = cardXY(z, i)
      local r = z.roster[i]
      if (not r.blank or r.span) and inside(x, y, { cx, cy, 184, 252 }) then return "card", r.span or i end
    end
    return "company"
  end
end

-- Moves -------------------------------------------------------------------------------------------------------
local function sendBack(z, i, now)
  local key = keyOf(z, i)
  if key then
    for k, v in pairs(z.place) do if v == i then z.place[k] = nil end end
    z.anim[i] = { "muster_card_unpick", now }; z.kit.sfx("ui_pick")
  end
end
-- A hero across two posts onto the posts at key and beside it (the right, else the left; else any two free side
-- by side on that wall). Both must be free, or his own. He swaps with no one.
local function putWide(z, i, key, now)
  local w, l = key:match("(%d+)/(%d+)"); w, l = tonumber(w), tonumber(l)
  local function ok(a) return M.open(z, w, a) and M.open(z, w, a + 1) and (not z.place[w .. "/" .. a] or z.place[w .. "/" .. a] == i)
    and (not z.place[w .. "/" .. (a + 1)] or z.place[w .. "/" .. (a + 1)] == i) end
  local a = ok(l) and l or ok(l - 1) and l - 1
  if not a then for b = 1, 5 do if ok(b) then a = b; break end end end
  local from = keyOf(z, i)
  if not a or (not from and chosen(z) + 2 > capOf(z)) then z.refuse = { i, now }; return false end
  for k, v in pairs(z.place) do if v == i then z.place[k] = nil end end
  z.place[w .. "/" .. a] = i; z.place[w .. "/" .. (a + 1)] = i; z.drop[w .. "/" .. a] = now
  if not from then z.anim[i] = { "muster_card_pick", now } end
  z.kit.sfx("ui_place")
  return true
end
-- Put hero i on post key: a hero already there swaps to i's old post, or goes back to the company if i had none.
local function put(z, i, key, now)
  local r = z.roster[i]
  if not r.u or not key then z.refuse = { i, now }; return false end
  if wideAt(z, i) then return putWide(z, i, key, now) end
  local from = keyOf(z, i)
  if from == key then return true end
  local there = z.place[key]
  if there and wideAt(z, there) then z.refuse = { i, now }; return false end -- (no one swaps with Dunnmaw)
  if not from and not there and chosen(z) >= capOf(z) then z.refuse = { i, now }; return false end
  if from then z.place[from] = there; if there then z.drop[from] = now end
  elseif there then z.anim[there] = { "muster_card_unpick", now } end
  z.place[key] = i; z.drop[key] = now
  if not from then z.anim[i] = { "muster_card_pick", now } end
  z.kit.sfx("ui_place")
  return true
end

-- Input -------------------------------------------------------------------------------------------------------
function M.wheel(z, dy) z.scroll = math.max(0, math.min(maxScroll(z), z.scroll - dy * 90)) end
function M.click(z, bx, by, b)
  local x, y = bx / K, (by - TY) / K
  local now = love.timer.getTime()
  if z.wipeAt then return end
  if b == 2 then -- send back
    local what, v = hit(z, x, y)
    if what == "post" and z.place[v] then sendBack(z, z.place[v], now) end
    if what == "card" then sendBack(z, v, now) end
    z.sel = nil
    return
  end
  if inside(x, y, BTN.muster) then
    if ready(z) then return M.muster(z, now) end
    z.wall = z.s.front; z.need = now; return -- (no one on the front wall: show it, and say so)
  end
  if inside(x, y, BTN.clear) then z.place = {}; z.sel = nil; z.kit.sfx("ui_pick"); return end
  -- the scroll bar: drag the thumb, or page with the track
  if inside(x, y, { BAR[1] - 6, BAR[2], BAR[3] + 12, BAR[4] }) and maxScroll(z) > 0 then
    local tx, ty, tw, th = thumb(z)
    if y >= ty and y < ty + th then z.bar = { y, z.scroll }
    else M.wheel(z, y < ty and VIS or -VIS) end
    return
  end
  -- a press: a drag if the pointer moves, a click if it is let go where it was (handled in M.update)
  local what, v = hit(z, x, y)
  local i = what == "card" and v or what == "post" and z.place[v] or nil
  z.press = { x = x, y = y, what = what, v = v, i = i, at = now }
end
local function release(z, x, y, now)
  local p = z.press; z.press = nil
  local what, v = hit(z, x, y)
  if p.dragging then -- the drop
    local i = p.i
    if what == "post" then put(z, i, v, now)
    elseif what == "tab" then if M.open(z, v, W.span[v][1]) then z.wall = v; put(z, i, firstFree(z, v), now) end
    elseif p.what == "post" then sendBack(z, i, now) end -- dragged off the posts: back to the company
    z.sel = nil
    return
  end
  -- a click
  if what == "tab" then if v >= z.s.front then z.wall = v; z.kit.sfx("ui_pick") end; return end
  if what == "card" then
    local r = z.roster[v]
    if z.last and z.last[1] == v and now - z.last[2] < 0.35 then -- a double-click: to the shown wall's first free post
      z.last = nil; z.sel = nil
      if not keyOf(z, v) then put(z, v, firstFree(z, z.wall) or firstFree(z, z.s.front), now) end
      return
    end
    z.last = { v, now }
    if r.reason then z.refuse = { v, now }; return end
    z.sel = z.sel ~= v and v or nil
    local key = keyOf(z, v)
    if z.sel and key then z.wall = tonumber(key:match("^(%d+)")) end
    z.kit.sfx("ui_pick")
    return
  end
  if what == "post" then
    if z.sel then put(z, z.sel, v, now); z.sel = nil
    elseif z.place[v] then z.sel = z.place[v]; z.kit.sfx("ui_pick") end
    return
  end
  z.sel = nil
end
function M.key(z, k)
  if z.wipeAt then return end
  if k == "return" or k == "space" then
    if ready(z) then M.muster(z, love.timer.getTime()) else z.wall = z.s.front; z.need = love.timer.getTime() end
  elseif k == "backspace" or k == "c" then z.place = {}; z.sel = nil
  elseif k == "escape" then z.sel = nil
  elseif k == "left" then for w = z.wall - 1, z.s.front, -1 do if W.span[w] then z.wall = w; break end end
  elseif k == "right" then if z.wall < 6 then z.wall = z.wall + 1 end
  elseif k == "down" or k == "pagedown" then M.wheel(z, -VIS)
  elseif k == "up" or k == "pageup" then M.wheel(z, VIS) end
end
function M.update(z, dt)
  local now = love.timer.getTime()
  local x, y = mouse(z)
  if z.bar then
    if not love.mouse.isDown(1) then z.bar = nil
    else
      local _, _, _, th = thumb(z)
      local span = BAR[4] - th
      if span > 0 then z.scroll = math.max(0, math.min(maxScroll(z), z.bar[2] + (y - z.bar[1]) * maxScroll(z) / span)) end
    end
  end
  local p = z.press
  if p then
    if not p.dragging and p.i and z.roster[p.i].u and (math.abs(x - p.x) + math.abs(y - p.y)) > 10 then
      p.dragging = true; z.sel = nil; z.kit.sfx("ui_pick")
    end
    -- while dragging, resting on a wall's tab shows that wall
    if p.dragging then
      local what, v = hit(z, x, y)
      if what == "tab" and v >= z.s.front and v ~= z.wall then
        p.tab = p.tab and p.tab[1] == v and p.tab or { v, now }
        if now - p.tab[2] > 0.3 then z.wall = v end
      else p.tab = nil end
    end
    if not love.mouse.isDown(1) then release(z, x, y, now) end
  end
end

-- Muster: the horn and the gates; the siege's heroes are set from the posts (the copies of the units the campaign
-- gave, so their recruits and strength carry), and the board opens behind the closed gates.
function M.muster(z, now)
  z.wipeAt = now; z.sel = nil; z.press = nil; z.kit.sfx("drum")
end
function M.commit(z)
  local heroes, seen = {}, {}
  for key, i in pairs(z.place) do
    if not seen[i] then
      seen[i] = true
      local w, l = keyOf(z, i):match("(%d+)/(%d+)")
      local u = W.copy({ z.roster[i].u })[1]
      u.w, u.l = tonumber(w), tonumber(l); u.moved = nil
      heroes[#heroes + 1] = u
    end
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

local function cellAt(id, i, x, y, sx, sy)
  local im, q = MA.cell(id, i)
  local p = M.pack.frames[id].pivot
  L.draw(im, q, x, y, 0, sx or 1, sy or sx or 1, p[1], p[2])
end
-- A looping strip drawn smoothly: each frame fades into the next (Erik: the 6 and 8 a second loops looked laggy).
local function smooth(id, t, x, y, sx, sy, a)
  local f = M.pack.frames[id]
  local p = t * f.fps
  local i = math.floor(p) % f.count
  local k = p - math.floor(p)
  local r, g, b = L.getColor()
  -- the frame solid, the next faded in over it: fading both let the wall show through mid-blend (a flicker)
  L.setColor(r, g, b, a or 1); cellAt(id, i, x, y, sx, sy)
  L.setColor(r, g, b, (a or 1) * k); cellAt(id, (i + 1) % f.count, x, y, sx, sy)
  L.setColor(r, g, b, a or 1)
end
local function smoothPanel(id, t, x, y, w, h, a)
  local f = M.pack.frames[id]
  local p = t * f.fps
  local i = math.floor(p) % f.count
  local k = p - math.floor(p)
  white(a or 1); MA.panel(id, x, y, w, h, i)
  white((a or 1) * k); MA.panel(id, x, y, w, h, (i + 1) % f.count)
end

-- Embers drifting up over the enemy captain, drawn here and not from the pack's strip (its 8 frames scatter the
-- sparks afresh each frame, so they jump: Erik, "laggy"). Each rises, sways and fades on its own clock.
local function embers(now, a)
  add()
  for i = 1, 34 do
    local seed = i * 7.31
    local speed = 22 + (i * 13 % 23)
    local span = 290
    local p = ((now * speed + seed * 37) % span)
    local life = p / span
    local x = 1012 + (i * 61 % 211) + math.sin(now * (0.9 + i % 5 * 0.17) + seed) * 7
    local y = 392 - p
    local fade = math.min(1, life * 5) * (1 - life) ^ 1.4
    local hot = i % 3 == 0
    L.setColor(1, hot and 0.78 or 0.42, hot and 0.35 or 0.16, a * fade * (hot and 0.95 or 0.75))
    local sz = (i % 4 == 0) and 4 or 3
    L.rectangle("fill", math.floor(x), math.floor(y), sz, sz)
  end
  alpha(); white()
end

-- The sheen across the Muster button: one band of light gliding over it every few seconds, clipped to the button
-- (drawn here, not from the pack's 6-a-second strip, whose band jumped).
local function sheen(now, b, a)
  local period, run = 2.8, 1.3
  local p = (now % period) / run
  if p > 1 then return end
  local x0, y0, w, h = b[1] + 10, b[2] + 8, b[3] - 20, b[4] - 16
  local sx, sy = L.transformPoint(x0, y0)
  local ex, ey = L.transformPoint(x0 + w, y0 + h)
  L.push("all"); L.intersectScissor(sx, sy, ex - sx, ey - sy)
  add()
  local cx = x0 - 60 + (w + 120) * (p * p * (3 - 2 * p))
  local function band(half, al)
    L.setColor(1, 0.86, 0.55, a * al)
    L.polygon("fill", cx - half + 22, y0, cx + half + 22, y0, cx + half - 22, y0 + h, cx - half - 22, y0 + h)
  end
  band(26, 0.10); band(12, 0.18); band(4, 0.35)
  L.pop()
end

local function portrait(z, t, x, y, d, a, grey)
  local sx, sy = L.transformPoint(x, y)
  local ex, ey = L.transformPoint(x + d, y + d)
  L.push("all"); L.intersectScissor(sx, sy, ex - sx, ey - sy)
  if grey then z.kit.greyscale(true) end
  z.kit.face(t, x, y, d, nil, a)
  if grey then z.kit.greyscale(false) end
  L.pop()
end

-- A name on one line: shrunk a size at a time until it fits (Father Cynewald, Brother Eormund), kept centred.
local function name(kit, t, x, y, n, c, w, align)
  local k = n
  while k > 14 and kit.face_of(k):getWidth(t) > w - 6 do k = k - 1 end
  kit.text(t, x, y + (kit.face_of(n):getHeight() - kit.face_of(k):getHeight()) / 2, k, c, w, align)
end

local function card(z, i, x, y, now, over)
  local kit, r = z.kit, z.roster[i]
  if r.blank then return end -- (the second half of a wide card's place, or a gap before one)
  local key = keyOf(z, i)
  local an = z.anim[i]
  local lifted = z.press and z.press.dragging and z.press.i == i
  if r.fallen and S5 then -- a hero who fell in an earlier siege: grey, under the memorial card, a candle lit
    portrait(z, r.t, x + 16, y + 14, 152, 0.8, true)
    white(); S5.draw("muster_card_fallen", 0, x, y)
    L.setBlendMode("add", "alphamultiply"); white(0.8); S5.draw("muster_card_fallen_candle_glow", now, x + 92, y + 114)
    L.setBlendMode("alpha"); white(); S5.draw("muster_card_fallen_candle", now, x + 92, y + 128)
    name(kit, W.book[r.t][1], x + 13, y + 175, 23, "8c93a8", 158, "center")
    local im, q = S5.cell("muster_reason", 4); L.draw(im, q, x + 92 - 14, y + 224 - 14)
    return
  end
  local wideCard = W.book[r.t].posts == 2
  local cw = wideCard and 376 or 184
  local dx = (cw - 184) / 2
  local full = W.book[r.t][4]
  local hurt = S5 and r.u and r.u.h < full
  local shake = z.refuse and z.refuse[1] == i and now - z.refuse[2] < 0.3 and math.sin((now - z.refuse[2]) * 60) * 5 or 0
  local un = S7 and W.book[r.t].unsung and not r.reason
  if un then -- the Unsung: their own border, in its own states (art/siege7)
    x = x + shake
    local state, age
    if an and now - an[2] < 0.4 then state = an[1] == "muster_card_pick" and "pick" or "unpick"; age = now - an[2]
    elseif key then state = "picked"
    elseif over or z.sel == i then state = "hover" end
    L.setColor(1, 1, 1, lifted and 0.5 or 1)
    legend(r.t, "card", x, y, now, state, age, wideCard)
  else
  portrait(z, r.t, x + 16, y + 14, 152, r.reason and 0.55 or lifted and 0.4 or 1, r.reason)
  white(lifted and 0.5 or 1)
  x = x + shake
  if r.reason then MA.draw("muster_card_locked", 0, x, y)
  elseif an and now - an[2] < 0.4 then MA.draw(an[1], now - an[2], x, y, 1, 1, 0, true)
  elseif key then MA.draw("muster_card_picked", 0, x, y)
  elseif over or z.sel == i then smooth("muster_card_hover", now, x, y)
  elseif hurt then S5.draw("muster_wounded", 0, x, y)
  else MA.draw("muster_card", 0, x, y) end
  end
  if hurt and not r.reason and not un then -- the wounded's bar: what is left of their health
    local b = S5.spec("muster_wounded").barBox
    kit.box(x + b[1], y + b[2], b[3] * math.max(0, r.u.h) / full, b[4], "e45137", 1)
  end
  if z.sel == i then L.setLineWidth(5); kit.box(x + 4, y + 4, cw - 8, 244, "ffcf83", 0.7 + 0.3 * math.sin(now * 7), true); L.setLineWidth(1) end
  white()
  -- the badges: role (top left), how it stands against this host (bottom right of the portrait), or why not
  local role = ROLE[r.t] or W.book[r.t].role
  if un then legendIcon(r.t, "role", x + 31 - 16, y + 29 - 16)
  elseif role then local im, q = MA.cell("muster_role", role); L.draw(im, q, x + 31 - 16, y + 29 - 16) end
  if r.match and not r.reason then local im, q = MA.cell("muster_match", r.match); L.draw(im, q, x + cw - 32 - 12, y + 150 - 12) end
  if r.reason then local im, q = MA.cell("muster_reason", r.reason); L.draw(im, q, x + 92 - 21, y + 90 - 21, 0, 1.5, 1.5) end
  -- which wall it stands on, over the portrait's foot
  if key then
    local w = tonumber(key:match("^(%d+)"))
    kit.box(x + 18, y + 136, 44, 28, "0b1431", 0.88); L.setLineWidth(2); kit.box(x + 18, y + 136, 44, 28, "ffcf83", 0.9, true); L.setLineWidth(1)
    kit.text(ROMAN[w], x + 18, y + 137, 21, "ffcf83", 44, "center")
  end
  -- name, the unit's own weapon with its attack, the heart with its health
  local dim = r.reason and "8c93a8" or nil
  name(kit, W.book[r.t].short or W.book[r.t][1], x + 13, y + 175, 23, dim or "f7ead4", cw - 26, "center")
  white(r.reason and 0.45 or 1)
  x = x + dx -- (a wide card's stats, centred)
  if not (un and legendIcon(r.t, "weapon", x + 22, y + 208)) and not F6.weapon(r.t, false, x + 22, y + 208, 1) then local im, q = MA.cell("muster_weapon_ally", weapon(r.t)); L.draw(im, q, x + 22, y + 208) end
  local atk = r.u and W.power(z.s, r.u) or W.book[r.t][3]
  kit.text(tostring(atk), x + 55, y + 210, 23, dim or "f7ead4", 30, "center")
  kit.icon("heart", x + 99, y + 208, 32, r.reason and 0.45 or 1)
  kit.text(tostring(r.u and r.u.h or W.book[r.t][4]), x + 131, y + 210, 23, dim or "f7ead4", 36, "center")
end

-- What the hovered card does, beside it: the ability, and only what the card and the ability do not already say.
local function tip(z, i, x, y)
  local kit, r = z.kit, z.roster[i]
  local b = W.book[r.t]
  local lines = { { b[5], "f7ead4" } }
  if r.why then lines[#lines + 1] = { r.why, r.match == 2 and "ff9683" or "82e4c5" } end
  if r.fallen then lines = { { "Fell in an earlier siege. The company keeps a light for them.", "bdc7d7" } }
  elseif r.reason then lines[#lines + 1] = { "Not in the company yet.", "bdc7d7" } end
  local w = 360
  local f = kit.face_of(21)
  local h = 64
  for _, v in ipairs(lines) do local _, wr = f:getWrap(v[1], w - 36); h = h + #wr * (f:getHeight() + 2) + 6 end
  local px = x + (b.posts == 2 and 376 or 184) + 10
  if px + w > 930 then px = x - w - 10 end
  local py = math.max(CLIP[2], math.min(y + 20, CLIP[2] + CLIP[4] - h))
  white(); A.panel("hover_panel", px, py, w, h)
  name(kit, b[1], px + 18, py + 12, 27, "ffcf83", w - 36)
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
  local hot = m > 0 and (z.bar or (mx >= tx - 6 and mx < tx + tw + 6 and my >= ty and my < ty + th))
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
  -- the enemy captain: veiled, then the veil tears; on a night he does not come (the keep's earlier sieges) the
  -- veil stays, and the line under it says so
  local rev = z.leaders.B and age - 1.1 or -1
  -- the red glow behind his frame, breathing (one still frame of the pack's aura; the embers are drawn below)
  add(); L.setColor(1, 1, 1, (0.62 + 0.18 * math.sin(now * 1.7)) * a)
  cellAt("muster_champion_aura", 0, 1118, 266, 0.75, 0.75); alpha(); white()
  local sx, sy = L.transformPoint(1027, 165)
  local ex, ey = L.transformPoint(1207, 345)
  L.push("all"); L.intersectScissor(sx, sy, ex - sx, ey - sy)
  kit.face("B", 1027, 165, 180, nil, a)
  white(a)
  if rev < 0 then MA.draw("muster_champion_veil", 0, 1027, 165, 0.75)
  else MA.draw("muster_champion_reveal", rev, 1027, 165, 0.75, 0.75, 0, false) end
  L.pop()
  white(a); MA.draw("muster_champion_frame", 0, 1005, 138, 0.75)
  embers(now, a)
  if rev > 0.6 then
    white(math.min(1, (rev - 0.6) / 0.3)); WA.draw("watch_crown", now, 1118, 158, 1)
    kit.text(W.book.B[1], 1034, 358, 22, "f7ead4", 168, "center")
  elseif not z.leaders.B then
    kit.text("Not tonight", 1034, 358, 20, "8c93a8", 168, "center")
  end
  -- the sub-captain
  if z.leaders.H then
    kit.text("Sub-captain", 1250, 152, 22, "ff9683", 226, "center")
    portrait(z, "H", 1307, 202, 112, a)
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
      name(kit, W.book[t][1], 1086, y + 9, 22, "f7ead4", 158)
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
  add(); white(); smooth("muster_arrival_peak", now, cs[bi], 726, 1, 1, a); alpha()
  kit.text("The largest wave comes at " .. HOURS[bi] .. ".", 998, 801, 21, "f7ead4", 484, "center")
end

-- The walls: a tab each (its numeral and how many stand on it), and the shown wall's posts on the rail.
local function walls(z, now, mx, my)
  local kit = z.kit
  local dragging = z.press and z.press.dragging
  for w = 1, 6 do
    local b = tabBox(w)
    local lost = w < z.s.front
    local here = w == z.wall
    local hot = not lost and inside(mx, my, b)
    white(lost and 0.45 or 1); MA.panel("muster_count", b[1], b[2], b[3], b[4])
    if w == z.s.front and onWall(z, w) == 0 then
      local f = z.need and now - z.need < 0.9 and 0.6 + 0.4 * math.sin((now - z.need) * 20) or 0.55
      L.setLineWidth(3); kit.box(b[1] + 5, b[2] + 6, b[3] - 10, b[4] - 12, "ff9683", f, true); L.setLineWidth(1)
    elseif here then L.setLineWidth(3); kit.box(b[1] + 5, b[2] + 6, b[3] - 10, b[4] - 12, "ffcf83", 0.95, true); L.setLineWidth(1)
    elseif hot then L.setLineWidth(2); kit.box(b[1] + 5, b[2] + 6, b[3] - 10, b[4] - 12, "82e4c5", dragging and 0.95 or 0.6, true); L.setLineWidth(1) end
    kit.text(ROMAN[w], b[1] + 6, b[2] + 12, 27, lost and "586277" or here and "ffcf83" or "f7ead4", 64, "center")
    local n = onWall(z, w)
    local sp = W.span[w]
    if lost then kit.text("lost", b[1] + 64, b[2] + 18, 19, "586277", 74, "center")
    else kit.text(n .. " / " .. (sp[2] - sp[1] + 1), b[1] + 64, b[2] + 18, 20, n > 0 and "82e4c5" or "8c93a8", 74, "center") end
  end
  -- the shown wall's name at the rail's ends is the tab's job; the posts, one a lane
  for l = 1, 6 do
    local x, y = postXY(l)
    local key = z.wall .. "/" .. l
    local i = z.place[key]
    local lifted = i and dragging and z.press.i == i
    white()
    if not M.open(z, z.wall, l) then MA.draw("muster_slot_locked", 0, x, y)
    elseif i and S7 and W.book[z.roster[i].t].unsung then -- an Unsung on its post (Dunnmaw across two: drawn from the left)
      local t = z.roster[i].t
      local wd = W.book[t].posts == 2
      if keyOf(z, i) == key then
        MA.draw("muster_slot_filled", 0, x, y)
        L.setColor(1, 1, 1, lifted and 0.35 or 1)
        local lx = wd and x + 104 - 96 or x
        legend(t, "rail", lx, y, now, nil, nil, wd)
        white(); legendIcon(t, "weapon", lx + (wd and 96 or 48) - 12, y + 84, 24 / 32)
      end
    elseif i then
      local d = z.drop[key] and now - z.drop[key]
      local dropping = d and d < 8 / 22
      local off = dropping and M.pack.frames.muster_slot_drop.portraitOffsets[MA.frame("muster_slot_drop", d, true) + 1] or { 0, 0 }
      portrait(z, z.roster[i].t, x + 10, y + 10 + off[2], 76, lifted and 0.35 or 1)
      white()
      if dropping then MA.draw("muster_slot_drop", d, x, y) else MA.draw("muster_slot_filled", 0, x, y) end
      if not F6.weapon(z.roster[i].t, false, x + 48 - 12, y + 84, 24 / 32) then local im, q = MA.cell("muster_weapon_ally", weapon(z.roster[i].t)); L.draw(im, q, x + 48 - 12, y + 84, 0, 24 / 32, 24 / 32) end
    else MA.draw("muster_slot_empty", 0, x, y) end
    if M.open(z, z.wall, l) and not z.wipeAt then
      local hot = inside(mx, my, { x, y, 96, 112 })
      if (z.sel or dragging) and hot then L.setLineWidth(4); kit.box(x + 3, y + 3, 90, 106, "82e4c5", 0.95, true); L.setLineWidth(1)
      elseif z.sel and not i then L.setLineWidth(2); kit.box(x + 3, y + 3, 90, 106, "82e4c5", 0.35 + 0.25 * math.sin(now * 5), true); L.setLineWidth(1)
      elseif hot and i then L.setLineWidth(2); kit.box(x + 3, y + 3, 90, 106, "82e4c5", 0.5, true); L.setLineWidth(1) end
    end
    -- (the host's first troops over the front wall's posts are gone: Erik, 2026-12-18)
  end
  -- (the wall's name at the rail's left end is gone: Erik, 2026-12-18, "not necessary and it's ugly")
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
  white(); smooth("muster_hearth", now, 0, 674, 1, 1, 0.8)
  for _, p in ipairs(M.pack.layout.backdrop.sconces) do white(); smooth("muster_candle_glow", now + p[1], p[1], p[2] - 12, 0.75, 0.75, 0.9) end
  alpha()
  for _, p in ipairs(M.pack.layout.backdrop.sconces) do white(); smooth("muster_candle", now + p[1] * 0.01, p[1], p[2], 0.5, 0.5) end
  -- the header: how many are chosen (no title: Erik), and what to do
  white(); MA.draw("muster_header", 0, 0, 0)
  local n = chosen(z)
  kit.text(n .. " / " .. capOf(z) .. " chosen", 578, 14, 30, "ffcf83", 380, "center")
  if ready(z) then kit.text("Choose up to " .. capOf(z) .. " defenders", 1207, 20, 22, "f7ead4", 292, "center")
  else -- nobody on the front wall yet: the one thing still needed (it flashes when Muster is pressed)
    local f = z.need and now - z.need < 0.9 and (0.5 + 0.5 * math.sin((now - z.need) * 20)) or 1
    kit.text("Set one on " .. W.walls[z.s.front], 1207, 20, 22, f > 0.5 and "ff9683" or "ffcf83", 292, "center")
  end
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
      local cw = z.roster[i].t and W.book[z.roster[i].t].posts == 2 and 376 or 184
      local h = not z.roster[i].blank and not z.wipeAt and not (z.press and z.press.dragging) and inside(mx, my, CLIP) and inside(mx, my, { x, y, cw, 252 })
      if h then over = { i, x, y } end
      card(z, i, x, y, now, h)
    end
  end
  L.pop()
  scrollbar(z, mx, my)
  report(z, now)
  white(); MA.panel("muster_line", 15, 864, 1100, 150)
  walls(z, now, mx, my)
  -- the buttons
  local ready = ready(z)
  local function state(b) if not ready and b == BTN.muster then return 3 end; if inside(mx, my, b) then return love.mouse.isDown(1) and 2 or 1 end; return 0 end
  local sm, sc = state(BTN.muster), state(BTN.clear)
  white(); MA.panel("muster_button_primary", 1143, 869, 354, 72, sm)
  if ready then sheen(now - z.t0, BTN.muster, 1) end
  kit.text("Muster", 1208, 880 + (sm == 2 and 3 or 0) + 4, 32, ready and "fff2d9" or "8c93a8", 250, "center")
  white(); MA.panel("muster_button_secondary", 1143, 950, 354, 60, sc)
  kit.text("Clear", 1171, 961 + (sc == 2 and 3 or 0), 24, "f7ead4", 298, "center")
  if over and not z.sel then tip(z, over[1], over[2], over[3]) end
  -- the hero being dragged, under the pointer
  if z.press and z.press.dragging then
    local t = z.roster[z.press.i].t
    portrait(z, t, mx - 38, my - 48, 76, 0.95)
    white(); MA.draw("muster_slot_filled", 0, mx - 48, my - 58)
  end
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
  L.pop()
  return true
end

return M

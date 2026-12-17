-- The siege's set pieces, on top of the Three Bells board (src/bells/board.lua), as the old war board had them
-- (Erik, 2026-12-17: "a battle you're commanding and a story you're witnessing"): a company close-up when a clash
-- decides something, the champions' portraits clashing when a hero meets Sixfingers or Black Swerting, and a line
-- with a horn as each round's host comes up. Display only: everything is read from the frames the resolver
-- already made (W.resolve), so a scene shows what happened and changes nothing. Rare by design: at most one scene
-- a round, only at moments of consequence (a company broken, a hero killed or badly hurt, a champion engaged), and
-- never the same kind of moment two rounds running unless someone died. Space or a click skips any of it.
-- This file picks and describes; src/bells/scenebook.lua draws.
local W = require("src.bells.rules")
local book = W.book

local S = {}

S.HEROES = { g = true, o = true, e = true, f = true, c = true, d = true, k = true, m = true }
S.LEADERS = { H = true, B = true }
-- What a hero's company is called in a line ("Garmund's spears break the Axes").
S.MEN = { g = "spears", o = "pikes", e = "guard", f = "bows", c = "militia", d = "orderlies", k = "shields", m = "axes" }

local function parse(key)
  local w, l, t = key:match("^(%d+)/(%d+)/(.+)$")
  return tonumber(w), tonumber(l), t
end

-- The units a frame touched, with their health before and after it: { t, w, l, before, after, max, hero }.
local function touched(f)
  local out = {}
  if type(f.info) ~= "table" then return out end
  for key, d in pairs(f.info) do
    local w, l, t = parse(key)
    if w and book[t] then
      local now
      if S.HEROES[t] then
        for _, u in ipairs(f.state.heroes) do if u.t == t and u.w == w and u.l == l then now = u.h end end
        if not now then -- (a hero who died this frame may already be off the post)
          for _, u in ipairs(f.state.heroes) do if u.t == t then now = u.h end end
        end
      else
        local v = f.state.foes[l]
        now = (v and v.t == t) and v.h or 0
      end
      now = now or 0
      out[#out + 1] = { t = t, w = w, l = l, before = now - d, after = now, max = book[t][4], hero = S.HEROES[t] or false,
                        delta = d }
    end
  end
  table.sort(out, function(a, b) return a.l < b.l end)
  return out
end
S.touched = touched

-- The pairs a clash made: a hero and the foe in the same lane (or, if the lane had none, the nearest foe hit).
local function pairs_(list)
  local heroes, foes = {}, {}
  for _, u in ipairs(list) do if u.hero then heroes[#heroes + 1] = u else foes[#foes + 1] = u end end
  local out = {}
  for _, h in ipairs(heroes) do
    local best, bd
    for _, v in ipairs(foes) do
      local d = math.abs(v.l - h.l)
      if not best or d < bd then best, bd = v, d end
    end
    if best then out[#out + 1] = { hero = h, foe = best } end
  end
  return out
end

local function weight(p)
  local h, v = p.hero, p.foe
  local n = 0
  if v.after <= 0 and v.before > 0 then n = n + 3 end
  if h.after <= 0 and h.before > 0 then n = n + 5 end
  n = n + (v.before - v.after) / v.max + (h.before - h.after) / h.max
  if S.LEADERS[v.t] then n = n + 2 end
  return n
end

-- The picture for a champions' exchange (art/siege/duels, the old duel's set): who struck whom.
local function duelPicture(h, v)
  local hurtH, hurtV = h.after < h.before, v.after < v.before
  if h.after <= 0 or v.after <= 0 then return "12-killing-blow", "Killing blow" end
  if hurtH and hurtV then return "01-strike-strike", "Blade clash" end
  if hurtV then return "03-strike-feint", "Clean hit" end
  if hurtH then return "02-strike-guard", "Enemy counter" end
  return "05-guard-guard", "Standoff"
end

-- The scene for a frame, or nil. mem (z.cine on the board) remembers what has been shown this siege.
function S.pick(mem, f, round)
  if not f or f.kind ~= "Clash" then return nil end
  local list = touched(f)
  local best
  for _, p in ipairs(pairs_(list)) do
    if not best or weight(p) > weight(best) then best = p end
  end
  if not best then return nil end
  local h, v = best.hero, best.foe
  local heroDied = h.after <= 0 and h.before > 0
  local foeDied = v.after <= 0 and v.before > 0
  if mem.round == round and not heroDied then return nil end -- one a round
  local wall = W.walls[math.min(6, v.w or h.w)]
  if S.LEADERS[v.t] then
    local met = mem.met or {}
    mem.met = met
    if heroDied or foeDied or not met[h.t .. v.t] then
      met[h.t .. v.t] = true
      mem.round, mem.last = round, "champion"
      mem.closeups = mem.closeups or 0 -- (the siege has had its first set piece)
      local pic, title = duelPicture(h, v)
      local hn, vn = book[h.t][1], book[v.t][1]
      local line
      if foeDied then line = ("%s cuts down %s."):format(hn, vn)
      elseif heroDied then line = ("%s kills %s."):format(vn, hn)
      elseif h.after < h.before and v.after < v.before then line = ("%s and %s trade blows."):format(hn, vn)
      elseif v.after < v.before then line = ("%s gets through %s's guard."):format(hn, vn)
      elseif h.after < h.before then line = ("%s drives %s back."):format(vn, hn)
      else line = ("%s and %s measure each other."):format(hn, vn) end
      return { kind = "champion", hero = h, foe = v, wall = wall, picture = pic, title = title, line = line, dur = 3.0 }
    end
  end
  if S.LEADERS[v.t] then return nil end -- a champion's fight is shown as theirs, or not at all
  local heavy = (h.before - h.after) >= 0.4 * h.max
  local first = not mem.closeups
  local decisive = heroDied or foeDied or heavy
  if not (decisive or first) then return nil end
  if mem.last == "close" and mem.round == round - 1 and not (heroDied or foeDied) then return nil end -- not two in a row
  mem.closeups = (mem.closeups or 0) + 1
  mem.round, mem.last = round, "close"
  local hn, vn, men = book[h.t][1], book[v.t][1], S.MEN[h.t] or "company"
  local head
  if heroDied then head = ("The %s cut down %s"):format(vn, hn)
  elseif foeDied then head = ("%s's %s break the %s"):format(hn, men, vn)
  elseif (v.before - v.after) / v.max >= (h.before - h.after) / h.max then head = ("%s's %s drive into the %s"):format(hn, men, vn)
  else head = ("The %s press %s's %s"):format(vn, hn, men) end
  return { kind = "close", hero = h, foe = v, wall = wall, head = head, dur = 2.6,
           sub = ("−%d to the %s   ·   −%d to %s"):format(v.before - v.after, vn, h.before - h.after, hn) }
end

-- The line as a round's host comes up: who is at which wall. notes: the run's lines for this siege (round 1 only).
function S.banner(s, notes)
  local names, seen = {}, {}
  for l = 1, 6 do
    local v = s.foes[l]
    if v and v.h > 0 then
      local n = book[v.t][1]
      if not seen[n] then seen[n] = true; names[#names + 1] = n end
    end
  end
  if #names == 0 then return nil end
  local list = #names == 1 and names[1] or (table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names])
  local text = ("Round %d   ·   %s come up to %s"):format(s.turn, list, W.walls[math.min(6, s.front)])
  local sub = s.turn == 1 and notes and #notes > 0 and table.concat(notes, "  ") or nil
  return { text = text, sub = sub, t = 0, dur = sub and 6 or 3.5 }
end

return S

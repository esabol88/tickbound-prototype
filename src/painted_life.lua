-- The painted fortress's life (Erik, 2026-12-20: six ideas so restoring is not a checklist; data/painted_life.lua
-- says what they are). This module holds the rules and no drawing: who has come, who asks for what, where each
-- person is in each watch, the company, the sieges' outcomes and the fortress's history. src/painted.lua draws it.
--
-- Everything lives in the painted fortress's state table st (src/painted.lua fresh()); tier(h) gives a hall's tier.
local D = require("data.painted_life")
local M = { D = D }

local tier
function M.bind(fn) tier = fn end

local function has(list, v) for _, x in ipairs(list or {}) do if x == v then return true end end return false end

---------------------------------------------------------------------------
-- A new winter
---------------------------------------------------------------------------
function M.fresh(st)
  st.arrived = {}       -- keeper -> day they came
  st.settled = {}       -- hall -> sieges held when its present tier was finished
  st.company = {}       -- the soldiers: { name, crowd, wounded (days left), dead (siege), joined (day) }
  for _, s in ipairs(D.company) do st.company[#st.company + 1] = { name = s.name, crowd = s.crowd, wounded = 0, joined = 1 } end
  st.joined = {}        -- joiner name -> true
  st.walls = { "whole", "whole", "whole", "whole", "whole", "whole" }
  st.lost = 0           -- walls held by the host, from the first
  st.history = {}       -- { day, text }: the chronicle
  st.dead = {}          -- names of the fallen, in order
  st.day_ = {}          -- flags reset each morning: supper, bell, trade, watchset, harvest
  st.win = { morale = 0, drill = 0, gate = 0, vats = 0, known = false, feast = false } -- reset after each siege
  st.arms = 0           -- the forge's arms for the company, 0-3
  st.beaconLit = false
  st.lastHarvest = -9
end

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
function M.chronicle(st, text) st.history[#st.history + 1] = { day = st.day, text = text } end

---------------------------------------------------------------------------
-- People first: who has come, who lives here, what they ask
---------------------------------------------------------------------------
-- a keeper is settled when one of their halls is cleared
function M.settled(st, k)
  if not st.arrived[k] then return false end
  for _, h in ipairs(D.keepers[k].halls) do if tier(h) >= 1 then return true end end
  return false
end
function M.residents(st)
  local n = 0
  for k in pairs(D.keepers) do if M.settled(st, k) then n = n + 1 end end
  return n
end
function M.soldiers(st, filter)
  local out = {}
  for _, s in ipairs(st.company) do
    if not s.dead and (filter == nil or (filter == "fit" and s.wounded <= 0) or (filter == "wounded" and s.wounded > 0)) then
      out[#out + 1] = s
    end
  end
  return out
end

local function met(st, cond)
  if not cond then return true end
  for k, v in pairs(cond) do
    if k == "day" then if st.day < v then return false end
    elseif k == "residents" then if M.residents(st) < v then return false end
    elseif k == "sieges" then if st.sieges < v then return false end
    elseif k == "beacon_lit" then if not st.beaconLit then return false end
    elseif k == "after" then if not met(st, v) then return false end
    elseif tier(k) < v then return false end
  end
  return true
end
M.met = met

-- anyone who comes today (called each morning and after each restoration); returns their arrival lines
function M.arrivals(st)
  local lines = {}
  local names = {}
  for k in pairs(D.keepers) do names[#names + 1] = k end
  table.sort(names)
  for _, k in ipairs(names) do
    local K = D.keepers[k]
    if not st.arrived[k] and met(st, K.arrives) then
      st.arrived[k] = st.day
      if st.day > 1 then lines[#lines + 1] = K.come .. " They wait in the great hall." end
      M.chronicle(st, K.name .. ", " .. K.trade .. ", came to the fortress.")
    end
  end
  for _, j in ipairs(D.joiners) do
    if not st.joined[j.name] and met(st, j.when) then
      st.joined[j.name] = true
      st.company[#st.company + 1] = { name = j.name, crowd = j.crowd, wounded = 0, joined = st.day }
      lines[#lines + 1] = j.come
      M.chronicle(st, j.name .. " joined the company.")
    end
  end
  return lines
end

local NEEDNAME = { joinery = "the joinery", forge = "the forge", garden = "the roof garden", mews = "the mews",
  library = "the library", kitchen = "the kitchen", hall = "the great hall", barracks = "the barracks" }
local TIERNAME = { "cleared", "restored", "a master's hall" }
-- What restoring hall h to tier t is waiting on, if anything: nil when it can be done.
--   returns reason ("absent" | "settling" | "needs"), and the words to show
function M.ask(st, h, t)
  local H = D.halls[h]
  local k = H.keeper
  local K = k and D.keepers[k]
  if K and not st.arrived[k] then return "absent", "No one here knows this place yet." end
  if t >= 2 and K and st.sieges <= (st.settled[h] or 0) then
    return "settling", K.name .. ": \"" .. K.later .. "\""
  end
  local needs = H.needs[t]
  if needs then
    local miss = {}
    for n, v in pairs(needs) do
      if n == "residents" then
        if M.residents(st) < v then miss[#miss + 1] = v .. " people living here (now " .. M.residents(st) .. ")" end
      elseif tier(n) < v then
        miss[#miss + 1] = (NEEDNAME[n] or n) .. " " .. TIERNAME[v]
      end
    end
    table.sort(miss)
    if #miss > 0 then return "needs", "First: " .. table.concat(miss, ", ") end
  end
  return nil
end
function M.askLine(h, t)
  local H = D.halls[h]
  local K = H.keeper and D.keepers[H.keeper]
  return H.asks[t], K and K.name
end
function M.finished(st, h, t)
  st.settled[h] = st.sieges
  local H = D.halls[h]
  local K = H.keeper and D.keepers[H.keeper]
  local verb = ({ "cleared", "restored", "made a master's hall of" })[t]
  M.chronicle(st, "The captain " .. verb .. " " .. (NEEDNAME[h] or h) .. (K and (", for " .. K.name) or "") .. ".")
end

---------------------------------------------------------------------------
-- The day: where each person is in each watch
---------------------------------------------------------------------------
-- slots: "station" (their station in a hall's place), "wait" (the great hall's waiting row), "supper" (the great
-- hall's tables), "square" (the market square), "yard" (drill), "sleep" (their bed's sleeper, at night), nil (away)
local STATION = {} -- filled by bindStations: hall -> { scene, feet }
function M.bindStations(map) STATION = map end
local function hash(s) local n = 0 for i = 1, #s do n = (n * 31 + s:byte(i)) % 997 end return n end

-- whether a place is held by the host (its ground lies behind a lost wall)
function M.lostPlace(st, p) return p.lostWithWall and p.lostWithWall <= st.lost end
M.isLost = function(st, sceneOf) return sceneOf and M.lostPlace(st, sceneOf) end

function M.keeperAt(st, k, watch, placeOf)
  local K = D.keepers[k]
  if not st.arrived[k] then return nil end
  local homes = {}
  for _, h in ipairs(K.halls) do
    local s = STATION[h]
    if tier(h) >= 1 and s and not M.lostPlace(st, placeOf(s.scene)) then homes[#homes + 1] = { hall = h, s = s } end
  end
  if #homes == 0 then return "keep_hall", "wait" end
  if watch == 4 then
    if k == "beorn" or k == "hrefna" then return homes[#homes].s.scene, "station", homes[#homes] end
    return homes[1].s.scene, "sleep", homes[1]
  end
  if watch == 3 and tier("hall") >= 1 and k ~= "beorn" then return "keep_hall", "supper" end
  if watch == 2 then
    if tier("square") >= 1 and hash(k) % 2 == 0 and k ~= "asta" then return "town_square", "square" end
    local h = homes[2] or homes[1]
    return h.s.scene, "station", h
  end
  return homes[1].s.scene, "station", homes[1]
end
function M.soldierAt(st, s, watch, placeOf)
  if s.dead then return nil end
  if s.wounded > 0 then
    if tier("infirmary") >= 1 then return "town_infirmary", "cot" end
    return "keep_hall", "floor"
  end
  if watch == 4 then
    if tier("barracks") >= 1 then return "town_barracks", "bunk" end
    return "keep_hall", "floor"
  end
  if watch == 3 then return "keep_hall", tier("hall") >= 1 and "supper" or "wait" end
  if watch == 1 and tier("drill") >= 1 and not M.lostPlace(st, placeOf("zone5_drill")) then return "zone5_drill", "yard" end
  if watch == 1 or watch == 2 then
    if hash(s.name) % 3 == 0 then return "keep_hall", "wait" end
    return "town_square", "square"
  end
end

---------------------------------------------------------------------------
-- Sieges with stakes (the abstract siege, until the painted fortress is joined to the war board)
---------------------------------------------------------------------------
-- What the fortress brings to the walls; each term is { value, what the dawn report says when it mattered }.
function M.strength(st)
  local terms = {}
  local function add(v, why) if v ~= 0 then terms[#terms + 1] = { v, why } end end
  add(2 * #M.soldiers(st, "fit"), nil)
  add(3 * st.arms, "Hild's blades held their edge on the wall.")
  add(st.win.drill, "Cuthred's drill showed: the line never broke.")
  add(2 * st.win.vats, "The oil vats from the joinery broke the ladders at the wall.")
  add(math.min(4, st.win.morale), "The company fought on full bellies and a rung bell.")
  add(tier("gatehouse") + st.win.gate, "Halvar's gate took the ram and stood.")
  add(2 * tier("battlements"), "Hrefna's archers on the towers thinned the ladders.")
  add(tier("hall") >= 3 and 2 or 0, "Every man had a place at the table, and fought for it.")
  local w = st.walls[st.lost + 1]
  add(w == "battered" and -3 or (w == "mended" and 2 or 0), w == "mended" and "The mended wall took the ram and didn't crack." or "The battered wall gave at the north tower.")
  if st.win.known then add(2, "Warned in time, every post was manned before the first horn.") end
  -- deeper walls are shorter: every wall lost leaves fewer yards to hold
  add(4 * st.lost, "Fewer yards of wall to hold. The company stood shoulder to shoulder.")
  return terms
end

function M.siege(st, rng)
  local i = st.sieges + 1
  local terms = M.strength(st)
  local S = 0
  for _, t in ipairs(terms) do S = S + t[1] end
  local F = D.ferocity(i)
  local margin = S - F + rng:random(-6, 6)
  local out = { n = i, margin = margin, lines = {}, held = true }
  local wall = st.lost + 1
  local deaths, wounds, lose = 0, 0, false
  if margin >= 3 then
  elseif margin >= 0 then wounds = 1; st.walls[wall] = "battered"
  elseif margin >= -2 then wounds = 2; st.walls[wall] = "battered"
  elseif margin >= -5 then deaths, wounds = 1, 2; st.walls[wall] = "battered"
  elseif margin >= -11 then deaths, wounds, lose = 1, 2, true
  else deaths, wounds, lose = 2, 2, true end
  -- the infirmary saves some who would have died (found, not printed)
  local saved = 0
  for _ = 1, deaths do
    if rng:random() < 0.2 * tier("infirmary") then saved = saved + 1 end
  end
  deaths, wounds = deaths - saved, wounds + saved
  if margin >= 0 then out.lines[1] = "Dawn. The walls held through the night."
  elseif not lose then out.lines[1] = "Dawn. The walls held, barely."
  else out.lines[1] = "Dawn. The host took the " .. ({ "first", "second", "third", "fourth", "fifth", "sixth" })[wall] .. " wall." end
  -- what mattered: the two biggest helps, and anything that hurt
  table.sort(terms, function(a, b) return a[1] > b[1] end)
  local said = 0
  for _, t in ipairs(terms) do
    if t[2] and t[1] > 0 and said < 2 then out.lines[#out.lines + 1] = t[2]; said = said + 1 end
  end
  for _, t in ipairs(terms) do if t[2] and t[1] < 0 then out.lines[#out.lines + 1] = t[2] end end
  -- the cost
  local fit = M.soldiers(st, "fit")
  for _ = 1, deaths do
    if #fit == 0 then break end
    local s = table.remove(fit, rng:random(1, #fit))
    s.dead = i
    st.dead[#st.dead + 1] = s.name
    out.lines[#out.lines + 1] = s.name .. " fell on the wall."
    M.chronicle(st, s.name .. " fell in siege " .. i .. ".")
  end
  for _ = 1, wounds do
    if #fit == 0 then break end
    local s = table.remove(fit, rng:random(1, #fit))
    s.wounded = 4
    out.lines[#out.lines + 1] = s.name .. " is wounded."
  end
  if lose then
    st.walls[wall] = "held"
    st.lost = wall
    out.lost = wall
    out.held = wall < 6
    out.lines[#out.lines + 1] = "The host camps on the ground behind it. That ground is theirs now."
    M.chronicle(st, "The host took the " .. ({ "first", "second", "third", "fourth", "fifth", "sixth" })[wall] .. " wall in siege " .. i .. ".")
  else
    M.chronicle(st, "Siege " .. i .. " held.")
  end
  st.sieges = i
  st.win = { morale = 0, drill = 0, gate = 0, vats = 0, known = false, feast = false }
  out.won = out.held and i >= D.sieges
  return out
end

-- each morning: the wounded mend at the stated rate (base 1, +1 for each hall whose effect is recovery)
function M.recovery(halls)
  local n = 1
  for _, H in ipairs(halls) do
    for t = 1, tier(H.id) do if H.tiers[t] and H.tiers[t].fx == "heal" then n = n + 1 end end
  end
  return n
end
function M.morning(st, halls)
  st.day_ = {}
  local r = M.recovery(halls)
  local healed = {}
  for _, s in ipairs(M.soldiers(st, "wounded")) do
    s.wounded = s.wounded - r
    if s.wounded <= 0 then s.wounded = 0; healed[#healed + 1] = s.name end
  end
  return healed
end

return M

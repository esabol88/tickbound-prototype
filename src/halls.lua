-- The halls (data/halls.lua; Desktop/SCYLD-Keep-Design-Draft.md). Each hall's tier is worked out from the save:
-- an existing repair (r.done) or great work (r.design) that is a tier counts as built, and tiers commissioned here
-- are kept in r.halls. So a campaign saved before the halls keeps its progress.
--   tier(id)     0 (ruin) .. 3 (master)
--   has(fx)      the sum of n (or the count) over standing halls whose built tiers give that effect
--   recovery()   healing between sieges: base, +1 fed, +1 per healing hall at II, capped
--   open(id)     the hall panel (bump a hall's heart)
--   dawn()       finished commissions and the halls' silver, as a line for the morning note
local D = require("data.halls")
return function(H)
  local Hl = { D = D }
  H.halls = Hl
  local P = require("data.renew")

  local function r() return H.r end
  local function lastDay() local d = H.D.dates; return d[#d] end
  function Hl.lost(h) h = type(h) == "string" and D[h] or h; return h.zone and (r().front or 1) > h.zone or false end
  local function built(h, n)
    local t = h.tiers[n]; local s = r()
    if t.job then return s.done[t.job] and true or false end
    if t.great then return s.design[t.great] and true or false end
    return (s.halls[h.id] or 0) >= n
  end
  function Hl.tier(id)
    local h = D[id]; local n = 0
    for i = 1, 3 do if built(h, i) then n = i else break end end
    return n
  end
  -- standing halls only: a hall behind a fallen wall gives nothing
  function Hl.has(fx)
    local total = 0
    for _, h in ipairs(D) do
      if not Hl.lost(h) then
        for i = 1, Hl.tier(h.id) do local t = h.tiers[i]; if t.fx == fx then total = total + (t.n or 1) end end
      end
    end
    return total
  end
  function Hl.standing() local n = 0; for _, h in ipairs(D) do n = n + Hl.tier(h.id) end; return n end
  function Hl.rank(standing)
    standing = standing or Hl.standing()
    local k = 1; for i, v in ipairs(D.ranks) do if standing >= v[1] then k = i end end
    return k, D.ranks[k][2]
  end
  -- A rank's lasting gift (data/halls.lua ranks): purse, crew, heal.
  function Hl.rankGift(gift)
    local k = Hl.rank()
    for i = 2, k do if D.ranks[i].gift == gift then return true end end
    return false
  end
  function Hl.recovery()
    return math.min(D.heal.cap, D.heal.base + (r().fed and 1 or 0) + Hl.has("heal") + (Hl.rankGift("heal") and 1 or 0))
  end
  -- bunks for new recruits (src/halls.lua join): from the barracks and the bell tower
  function Hl.bunks() return Hl.has("bunks") end

  -- The price of a tier in silver (silver only: an old great work's timber and stone are folded in), its nights.
  local WOOD, STONE = 6, 8
  function Hl.price(h, n)
    local t = h.tiers[n]
    local fast = Hl.has("crewFast") > 0
    if t.great then
      local p = P[t.great]
      local nights = p.nights
      if fast then nights = math.max(1, nights - 1) end
      return p.cost + WOOD * p.wood + STONE * p.stone, nights
    end
    if t.job then return H.D.jobs[t.job].price or 0, 0 end
    local nights = t.nights or 1
    if fast then nights = math.max(1, nights - 1) end
    return t.cost, nights
  end
  Hl.WOOD, Hl.STONE = WOOD, STONE

  -- Why the next tier cannot be commissioned now, or nil.
  function Hl.problem(id)
    local h = D[id]; local s = r()
    local n = Hl.tier(id) + 1
    if n > 3 then return "This hall is at its finest." end
    if s.finished then return "Winter has ended." end
    if Hl.lost(h) then return "Lost with wall " .. h.zone .. "." end
    if Hl.building(id) then return "The crew is already at work here." end
    local t = h.tiers[n]
    if t.job then
      if t.job == "extension" and not s.done.forge then return "The forge must be working first." end
      if s.silver < (H.D.jobs[t.job].price or 0) then return "Short of silver: " .. H.D.jobs[t.job].price .. " needed, " .. s.silver .. " in hand." end
      return nil
    end
    local cost, nights = Hl.price(h, n)
    if nights > 0 and H.R.busy() then return "The crew is busy until day " .. H.R.busy().day .. "." end
    if s.day + nights > lastDay() then return "Too late in the winter to finish it." end
    if s.silver < cost then return "Short of silver: " .. cost .. " needed, " .. s.silver .. " in hand." end
  end
  function Hl.building(id)
    local s = r()
    for _, b in ipairs({ s.hbuild or false, s.build or false, s.build2 or false }) do
      if b and (b.hall == id or (b.key and D[id] and (function() for _, t in ipairs(D[id].tiers) do if t.great == b.key then return true end end end)())) then return b end
    end
  end

  -- Commission the next tier. A tier that is a repair goes to the repair (src/home.lua work); a great work goes
  -- to the restoration crews (src/renew.lua); a new tier to its own slot, which takes a crew like the others.
  function Hl.commission(id)
    local h = D[id]; local s = r()
    local n = Hl.tier(id) + 1
    local why = Hl.problem(id); if why then H.say(h.name, why); return false end
    local t = h.tiers[n]
    if t.job then return H.work(t.job) end
    local cost, nights = Hl.price(h, n)
    s.silver = s.silver - cost; H.fx("wood")
    if t.great then
      local b = { key = t.great, day = s.day + nights, style = 1 }
      s.found[t.great] = s.found[t.great] or s.day
      if s.build then s.build2 = b else s.build = b end
    else
      s.hbuild = { hall = id, tier = n, day = s.day + nights }
    end
    H.tick(h.name .. ": the crew starts work. Ready at dawn on day " .. (s.day + nights) .. ".")
    return true
  end

  local TIER = { "I · cleared", "II · restored", "III · master" }
  Hl.TIER = TIER
  local function keeperLine(h)
    if not h.keeper then return "Your own rooms." end
    local name
    for _, p in ipairs(H.D.people) do if p[1] == h.keeper then name = p[2] end end
    if not name then return "" end
    local t = H.D.roster and H.D.roster[h.keeper]
    if t and H.r.dead and H.r.dead[t] then return name .. " kept this hall. Their place stands empty." end
    return "Keeper   /   " .. name
  end
  function Hl.text(id)
    local h = D[id]; local n = Hl.tier(id)
    local lines = {}
    lines[#lines + 1] = (n == 0 and "A ruin" or "Tier " .. TIER[n]) .. "     (" .. n .. " of 3)"
    lines[#lines + 1] = keeperLine(h)
    if Hl.lost(h) then lines[#lines + 1] = "Lost with wall " .. h.zone .. ". Nothing it gives reaches the keep now." end
    if n > 0 then lines[#lines + 1] = "\nNow   /   " .. h.tiers[n].text end
    if n < 3 then
      local t = h.tiers[n + 1]
      local cost, nights = Hl.price(h, n + 1)
      lines[#lines + 1] = "\nNext   /   " .. TIER[n + 1] .. "\n" .. t.text
      lines[#lines + 1] = (t.job and (cost .. " silver   ·   a period's work, or Bram by dawn") or (cost .. " silver   ·   " .. nights .. (nights == 1 and " night" or " nights")))
      local b = Hl.building(id)
      if b then lines[#lines + 1] = "The crew is at work. Ready at dawn on day " .. b.day .. "." end
    end
    lines[#lines + 1] = "\n" .. Hl.standingLine()
    return table.concat(lines, "\n")
  end
  function Hl.open(id)
    local h = D[id]
    local why = Hl.problem(id)
    local n = Hl.tier(id)
    local opts = {}
    if n < 3 and not Hl.building(id) then
      local cost = Hl.price(h, n + 1)
      if why then opts[1] = { why }
      else opts[1] = { (h.tiers[n + 1].job and "Repair" or "Commission") .. "   /   " .. cost .. " silver", function() Hl.commission(id) end } end
    end
    opts[#opts + 1] = { "Leave" }
    H.say(h.name, Hl.text(id), opts)
    H.dialog.hall = id
  end

  -- The hearts: halls whose first tier is a repair use that repair's object; the others get their own, on a free
  -- floor tile found near data/halls.lua's heart (kept for the session, so the hearts never wander).
  Hl.spots = {}
  local LOOK = { [0] = "heap", "crate", "workbench", "brazier" }
  function Hl.decorate(obj, set)
    local w = H.g.world
    for _, h in ipairs(D) do
      if h.heart then
        local spot = Hl.spots[h.id]
        if not spot then
          local x0, y0 = h.heart[1], h.heart[2]
          for rad = 0, 4 do
            for dy = -rad, rad do for dx = -rad, rad do
              if not spot and math.max(math.abs(dx), math.abs(dy)) == rad then
                local x, y = x0 + dx, y0 + dy
                local t = w:terrain(x, y)
                if t and t.walkable and t.door == "none" and not H.objects[w:idx(x, y)] then spot = { x, y } end
              end
            end end
          end
          Hl.spots[h.id] = spot or false
        end
        if spot and not H.objects[w:idx(spot[1], spot[2])] then
          obj(spot[1], spot[2], "hall", h.name, LOOK[Hl.tier(h.id)])
          H.objects[w:idx(spot[1], spot[2])].hall = h.id
        end
      end
    end
  end
  function Hl.ofJob(k) for _, h in ipairs(D) do if h.job == k then return h end end end

  -- At dawn: a finished commission, the halls' silver, and a new rank.
  function Hl.dawn()
    local s = r(); local note = ""
    local before = s.rankSeen or Hl.rank()
    local b = s.hbuild
    if b and s.day >= b.day then
      s.halls[b.hall] = math.max(s.halls[b.hall] or 0, b.tier); s.hbuild = nil
      local h = D[b.hall]
      note = note .. "\nFinished   /   " .. h.name .. ", tier " .. TIER[b.tier] .. "\n" .. h.tiers[b.tier].text
      if h.tiers[b.tier].fx == "fair" then s.fairs = (s.fairs or 0) + 1 end
    end
    local income = Hl.has("silverDawn")
    if income > 0 then s.silver = s.silver + income; note = note .. "\nThe halls bring " .. income .. " silver." end
    local k, name = Hl.rank()
    if k > before then
      local rk = D.ranks[k]
      note = note .. "\n\nThe keep is a " .. name .. " now   /   standing " .. Hl.standing() .. "\n" .. rk.scene .. "\n" .. rk.benefit
      H.rankMoment = { k = k, name = name } -- (the banner, src/moments8.lua)
    end
    s.rankSeen = math.max(before, k)
    return note
  end
  -- Each siege held: the halls' share of the watch's purse.
  function Hl.siegeSilver() return Hl.has("silverSiege") + (Hl.rankGift("purse") and 10 or 0) end
  -- Standing, rank and the next rank, for the hall panel and the ledger.
  function Hl.standingLine()
    local n = Hl.standing(); local k, name = Hl.rank(n); local nxt = D.ranks[k + 1]
    return "The keep   /   " .. name .. "   ·   standing " .. n .. (nxt and ("   ·   " .. nxt[2] .. " at " .. nxt[1]) or "")
  end

  function Hl.init()
    local s = r(); s.halls = s.halls or {}
    s.rankSeen = s.rankSeen or Hl.rank()
  end
  return Hl
end

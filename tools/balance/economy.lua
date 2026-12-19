-- The keep's economy over a ten-siege winter, then those winters through the siege (tools/balance/run.py).
-- A buyer with a daily income (passive, steady or busy) spends by a sensible order: healing first, then bunks,
-- then the halls that bring recruits, then the cheapest standing. Crews limit the work: one, two with the
-- masons' lodge (joinery II), one more at Stronghold. Repairs (job tiers) take a period, not a crew.
-- Recruits: two hall milestones (here the barracks II and chapel II), the keep's people at ranks 2 and 3, and
-- strangers after sieges 1, 3, 5 and 7 held (outsiders need bunks). The result per siege, healing and company,
-- is played through the real rules with the greedy planner (campcore's player).
-- It ignores the halls' siege effects (the toll, the hawks, the surgeon and the rest), so it errs on the hard side.
-- Results, 2026-12-19 (8 attack patterns, recruits drawn at random; k = the greedy planner's depth):
--   10/day (passive):          healing 3-5, company +3-4, standing ~27  -> loses (k2 holds ~8 of 10)
--   20/day, healing first:     healing 6 by siege 6, standing ~35        -> k2 wins 5 of 8
--   35/day, healing first:     healing 6 by siege 4, company +7, ~41     -> k2 wins 7 of 8
--   halls for looks first:     every income does clearly worse (k2 wins 0-2 of 8)
--   raising the rank thresholds to 16/32/48 changed little: kept at 12/26/42.
local W = require("src.bells.rules"); local S = require("sim")
local D = require("data.halls"); local J = require("data.home").jobs; local P = require("data.renew")
local DATES = require("data.home").dates
local LAST = DATES[#DATES]
local byId = {}; for _, h in ipairs(D) do byId[h.id] = h end

local function price(h, i)
  local t = h.tiers[i]
  if t.job then local j = J[t.job]; return 6 * j[4] + 8 * j[5], 0 end
  if t.great then local p = P[t.great]; return p.cost + 6 * p.wood + 8 * p.stone, math.max(1, p.nights) end
  return t.cost, t.nights or 1
end

function winter(daily, order)
  local tier = {}; for _, h in ipairs(D) do tier[h.id] = 0 end
  local silver, crews, fairs = 45, {}, 0
  local held, joinedOut, joinedKeep = 0, 0, 0
  local log = { rec = {}, company = {}, standing = {}, silver = {} }
  local function has(fx) local n = 0; for _, h in ipairs(D) do for i = 1, tier[h.id] do if h.tiers[i].fx == fx then n = n + (h.tiers[i].n or 1) end end end; return n end
  local function standing() local n = 0; for _, v in pairs(tier) do n = n + v end; return n end
  local function rank() local k = 1; for i, v in ipairs(D.ranks) do if standing() >= v[1] then k = i end end; return k end
  local function crewMax() return 1 + (tier.joinery >= 2 and 1 or 0) + (rank() >= 3 and 1 or 0) end
  local strangers, hallRecruits = 0, { barracks = false, chapel = false }
  for day = 1, LAST do
    -- finish work at dawn
    for i = #crews, 1, -1 do if crews[i].day <= day then tier[crews[i].hall] = crews[i].tier; table.remove(crews, i) end end
    -- income
    silver = silver + daily + has("silverDawn")
    -- recruits at dawn: hall milestones and ranks
    local bunks = has("bunks")
    for hid, done in pairs(hallRecruits) do
      if not done and tier[hid] >= 2 and joinedOut < bunks then hallRecruits[hid] = true; joinedOut = joinedOut + 1 end
    end
    joinedKeep = math.max(joinedKeep, (rank() >= 2 and 1 or 0) + (rank() >= 3 and 1 or 0))
    -- strangers, met by walking (one a day at most, once their siege is held)
    if strangers < 4 and held >= 2 * strangers + 1 and joinedOut < bunks then strangers = strangers + 1; joinedOut = joinedOut + 1 end
    -- spend: by the order, one purchase a pass, while silver and crews last
    local bought = true; local periods = 2
    while bought do
      bought = false
      for _, id in ipairs(order) do
        local h = byId[id]; local n = tier[id] + 1
        local busy = false; for _, c in ipairs(crews) do if c.hall == id then busy = true end end
        if n <= 3 and not busy then
          local t = h.tiers[n]; local cost, nights = price(h, n)
          local crewOk = t.job and periods > 0 or (not t.job and #crews < crewMax())
          if silver >= cost and crewOk and day + nights <= LAST then
            silver = silver - cost
            if t.job then tier[id] = n; periods = periods - 1 else crews[#crews + 1] = { hall = id, tier = n, day = day + nights } end
            bought = true; break
          end
        end
      end
    end
    for k, d in ipairs(DATES) do if d == day then
      held = held + 1
      silver = silver + 20 + has("silverSiege") + (rank() >= 2 and 10 or 0)
      log.rec[k] = math.min(D.heal.cap, D.heal.base + (tier.kitchen >= 1 and 1 or 0) + has("heal") + (rank() >= 4 and 1 or 0))
      log.company[k] = joinedOut + joinedKeep
      log.standing[k] = standing(); log.silver[k] = silver
    end end
  end
  return log
end

-- the siege with a per-siege healing and company (recruits joining: the strongest of the 32 are not assumed)
local ALL = {}; for _, b in ipairs(require("data.bells_recruits")) do ALL[#ALL + 1] = b[1] end
local POOL
local function campaign(log, k, p)
  -- a winter's recruits drawn at random, as the game draws them (seeded by the attack pattern)
  local seed = p * 7 + 3; local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return seed % n + 1 end
  POOL = {}; local pool = { unpack(ALL) }
  for i = 1, 8 do local j = rnd(#pool); POOL[i] = table.remove(pool, j) end
  local dead, hp, front = {}, {}, 1
  for n = 1, 10 do
    local rec = log.rec[n]
    local s = W.new({ night = n, dead = dead, hp = hp, front = front, recovery = rec, sella = n >= 3, bram = n >= 5, pattern = p })
    for i = 1, log.company[n] or 0 do
      local t = POOL[i]
      if not dead[t] then
        local u = { t = t, h = math.min(W.book[t][4], (hp[t] or W.book[t][4]) + rec), limit = s.front }
        for w = math.max(s.front, 2), 6 do local sp = W.span[w]; for l = sp[1], sp[2] do if not u.w and not W.at(s, w, l) then u.w = w; u.l = l end end end
        if u.w then table.insert(s.heroes, u) end
      end
    end
    local g = 0
    while not s.outcome and g < 20 do g = g + 1; if k > 0 then S.plan(s, k) end; s = W.resolve(s, true) end
    for _, t in ipairs(s.dead) do dead[t] = true end
    hp = {}; for _, u in ipairs(s.heroes) do if u.h > 0 then hp[u.t] = u.h end end
    front = math.min(6, s.front)
    if s.outcome == "Lost" then return n - 1 end
  end
  return 10
end

local ORDER = {
  wise = { "kitchen", "barracks", "bathhouse", "infirmary", "chapel", "hall", "library", "warroom", "quarters", "square",
    "garden", "joinery", "tower", "cellar", "forge", "mews", "drill", "battlements", "gatehouse", "beacon" },
  pretty = { "hall", "library", "quarters", "square", "garden", "mews", "warroom", "tower", "battlements", "gatehouse",
    "beacon", "kitchen", "chapel", "barracks", "bathhouse", "infirmary", "joinery", "cellar", "forge", "drill" },
}
local out = {}
if RANKS then for i, v in ipairs(RANKS) do D.ranks[i][1] = v end end
for _, daily in ipairs(DAILY or { 10, 20, 35 }) do
  for _, name in ipairs({ "wise", "pretty" }) do
    local log = winter(daily, ORDER[name])
    local held, won = { 0, 0 }, { 0, 0 }
    for kk, k in ipairs({ 1, 2 }) do for p = 0, 7 do local n = campaign(log, k, p); held[kk] = held[kk] + n; if n == 10 then won[kk] = won[kk] + 1 end end end
    out[#out + 1] = ("%2d/day %-6s healing %s | company +%s | standing %s | k1 held %.1f won %d/8 | k2 held %.1f won %d/8"):format(
      daily, name, table.concat(log.rec, ""), table.concat(log.company, ""), table.concat(log.standing, ","), held[1] / 8, won[1], held[2] / 8, won[2])
  end
end
return table.concat(out, "\n")

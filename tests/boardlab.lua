-- The board lab: the war board measured for fun, balance and challenge (lovec . --boardlab [campaigns]).
-- It takes the sieges real campaigns reach (the builder bot plays the days between) and plays each one several
-- times, once per kind of player, from the same start:
--   pass    starts each wave and ends each round; gives no orders, refuses duels (a floor);
--   bot     what tests/bot.lua does: strongest spear in the outer place, swap a tired vanguard, every ability;
--   greedy  a careful player: each order is the one the round's forecast says helps most, until none helps;
--           takes a duel and reads the champion's tells.
-- A board where skill matters shows a wide gap between pass and greedy. It prints, per siege and player:
-- held %, keep lost, walls lost, men lost %, rounds a wave, orders given a round, captains broken.
local Data = require("src.data")
local Run = require("src.run")
local Board = require("src.board")
local U = require("src.util")
local RNG = require("src.rng")

local D = Data.load()

local function sorted(t, key)
  local ids = U.keys(t)
  table.sort(ids, function(a, b) return (t[a][key] or 0) < (t[b][key] or 0) end)
  return ids
end
local TASKS, ROOMS, RECIPES = sorted(D.tasks, "order"), sorted(D.rooms, "order"), sorted(D.recipes, "order")

local function stories(r, rng)
  for _ = 1, 20 do
    local id = r:storyDue("morning")
    if not id then
      for _, rc in ipairs(r.recruits) do id = id or r:storyDue("talk", rc.rid) end
      for _, f in ipairs(r.folk) do id = id or r:storyDue("talk", f) end
    end
    if not id then return end
    local sc = r:storyScene(id)
    local open = {}
    for i, c in ipairs(sc.choices) do if not c.disabled then open[#open + 1] = i end end
    if #open == 0 or not r:storyChoose(id, open[rng:int(1, #open)]) then return end
  end
end
local function busy(r, t)
  for _, rec in ipairs(r.recruits) do if rec.task and rec.task.id == t then return true end end
end
local function builder(r, rng)
  for _, id in ipairs(ROOMS) do if r:canRestore(id) then r:restore(id) end end
  for _, id in ipairs(ROOMS) do if r:canUpgrade(id) then r:upgrade(id) end end
  for _, id in ipairs(RECIPES) do
    local rc = D.recipes[id]
    if rc.makes.gear then
      for _, rec in ipairs(r.recruits) do if not rec.task then r:craft(id, rec.rid) end end
    elseif rc.makes.repair_keep then
      if r.keep.health < r.keep.max * 0.6 then r:craft(id) end
    elseif #r.stock < 4 then r:craft(id) end
  end
  for _, rec in ipairs(r.recruits) do
    if not rec.task and rec.recruit.company and not rec.wounded and rec.health >= rec.max * 0.5 then
      local best
      for _, t in ipairs(TASKS) do
        if r:canAssign(rec.rid, t) and not busy(r, t) then
          local score = rng:float() + ((D.tasks[t].recruit or D.tasks[t].folk) and not r.visited[t] and 3 or 0)
          if not best or score > best[2] then best = { t, score } end
        end
      end
      if best then r:assign(rec.rid, best[1]) end
    end
  end
end

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------
local function melee(b, u) return not Board.isRanged(b, u) end
local function fresh(b, u) return b:pips(u) / b:maxPips(u) end

-- What a position is worth: your strength, your walls and keep, against the host's strength and footholds.
local function worth(b, f)
  local s = 0
  for _, u in ipairs(b.roster) do s = s + 3 * (f and f.hp[u] or b:pips(u)) end
  for wi, w in ipairs(b.walls) do if not w.lost then s = s + 0.6 * (f and f.wall[wi] or w.hp) end end
  s = s + 0.3 * (f and f.keep or b.keep.health)
  for _, e in ipairs(b.enemies) do
    s = s - 2 * (f and f.hp[e] or b:pips(e))
    if f and f.foothold[e] then s = s - 8 end
    if e.stage == "wall" then s = s - 8 end
  end
  return s
end

-- Every order that can be given now, as a function that tries it on a board (by index, so it works on a copy).
local function orders(b)
  local list = {}
  for i, u in ipairs(b.units) do
    if u.recruit.ability then list[#list + 1] = { u.recruit.ability, function(c) return c:useAbility(c.units[i], 1) end } end
    if u.second then list[#list + 1] = { "second", function(c) return c:useAbility(c.units[i], 2) end } end
    for _, p in ipairs(b:places(u)) do
      list[#list + 1] = { "move", function(c) return c:move(c.units[i], p.wall, p.slot, p.field) end }
    end
  end
  for wi = 1, #b.walls do
    list[#list + 1] = { "repair", function(c) return c:repair(wi) end }
    list[#list + 1] = { "fitting", function(c) return c:useFitting(wi) end }
  end
  return list
end

USED = {}
local function copy(b)
  local memo = { [b.D] = b.D, [b.G] = b.G, [b.def] = b.def }
  for _, t in pairs(b.D) do memo[t] = t end
  local function cl(v)
    if type(v) ~= "table" then return v end
    if memo[v] then return memo[v] end
    local c = {}; memo[v] = c
    for k, x in pairs(v) do c[cl(k)] = cl(x) end
    return setmetatable(c, getmetatable(v))
  end
  local c = cl(b)
  c.events, c.log = {}, {}
  return c
end

-- The score a round would end on, with this order given first (nil if the order can't be given).
local function tryOrder(b, o)
  local c = copy(b)
  if not o(c) then return nil end
  if c.phase ~= "orders" then return c.phase == "lost" and -1e9 or 1e9 end
  return worth(c, c:forecast())
end

local function greedyRound(b, stat)
  for _ = 1, 12 do
    if b.phase ~= "orders" then return end
    local base = worth(b, b:forecast())
    local best, bestS
    for _, o in ipairs(orders(b)) do
      local s = tryOrder(b, o[2])
      if s and s > base + 0.5 and (not bestS or s > bestS) then best, bestS = o, s end
    end
    if not best then return end
    best[2](b)
    stat.orders = stat.orders + 1
    USED[best[1]] = (USED[best[1]] or 0) + 1
  end
end

local function deployFront(b)
  local fw = b.lost + 1
  local best
  for _, u in ipairs(b.units) do
    if melee(b, u) and (not best or b:pips(u) > b:pips(best)) then best = u end
  end
  if best and not (best.wall == fw and best.slot == 1 and not best.field) then b:move(best, fw, 1, false) end
  -- the fittings on the front wall
  if not b.walls[fw].fitting then b:cycleFitting(fw) end
end

-- A careful deployment: the strongest hand-to-hand companies at the front wall's ladders, archers beside them.
local function deploySmart(b)
  local fw = b.lost + 1
  local ms, rs = {}, {}
  for _, u in ipairs(b.units) do if melee(b, u) then ms[#ms + 1] = u else rs[#rs + 1] = u end end
  table.sort(ms, function(x, y) return b:pips(x) > b:pips(y) end)
  table.sort(rs, function(x, y) return b:pips(x) > b:pips(y) end)
  local want = {}
  for k = 1, b:ladderCount(fw) do want[#want + 1] = ms[k] end
  for k = 1, #rs do want[#want + 1] = rs[k] end
  for k = b:ladderCount(fw) + 1, #ms do want[#want + 1] = ms[k] end
  for slot = 1, b.walls[fw].size do
    local u = want[slot]
    if u and not (u.wall == fw and u.slot == slot and not u.field) then b:move(u, fw, slot, false) end
  end
  if not b.walls[fw].fitting then b:cycleFitting(fw) end
end

local function duelMove(b)
  -- read the tell: the move his tell names is the one he means more often than not; beat it
  local d = b.duel
  local said
  for m, lines in pairs(b.D.duels.tells) do for _, l in ipairs(lines) do if l == d.tell then said = m end end end
  for k, m in pairs(b.D.duels.moves) do if m.beats == said then return k end end
  return "guard"
end

local PLAYER = {}
function PLAYER.pass(b, stat)
  if b.phase == "deploy" then b:startWave()
  elseif b.phase == "challenge" then b:answerChallenge(nil)
  elseif b.phase == "event" then b:choose(#b.event.choices)
  elseif b.phase == "orders" then b:endRound(); stat.rounds = stat.rounds + 1 end
end
function PLAYER.bot(b, stat)
  if b.phase == "deploy" then deployFront(b); b:startWave()
  elseif b.phase == "challenge" then b:answerChallenge(nil)
  elseif b.phase == "event" then b:choose(1)
  elseif b.phase == "orders" then
    local fw = b:frontWall() or 1
    local v = b:vanguard(fw)
    if v and fresh(b, v) <= 0.4 then
      local n = b:unitAt(fw, 2, false)
      if n and melee(b, n) and fresh(b, n) > fresh(b, v) + 0.2 then b:move(n, fw, 1, false) end
    end
    for _, u in ipairs(b.units) do
      if b.phase ~= "orders" then break end
      if b:useAbility(u, 1) then stat.orders = stat.orders + 1 end
    end
    if b.phase == "orders" then for wi = 1, #b.walls do if b:repair(wi) then stat.orders = stat.orders + 1 end end end
    if b.phase == "orders" then b:endRound(); stat.rounds = stat.rounds + 1 end
  end
end
function PLAYER.greedy(b, stat)
  if b.phase == "deploy" then deploySmart(b); b:startWave()
  elseif b.phase == "challenge" then
    local u = b:duelists()[1]
    if u and (u.recruit.arms or 2) >= 2 then b:answerChallenge(1); stat.duels = stat.duels + 1 else b:answerChallenge(nil) end
  elseif b.phase == "duel" then
    b:duelMove(duelMove(b))
    if b.duelDone and not b.duelCounted then b.duelCounted = true; if b.duelDone.won then stat.duelsWon = (stat.duelsWon or 0) + 1 end end
  elseif b.phase == "event" then b:choose(1)
  elseif b.phase == "orders" then
    greedyRound(b, stat)
    if b.phase == "orders" then b:endRound(); stat.rounds = stat.rounds + 1 end
  end
end

local function deepcopy(t, memo)
  memo = memo or {}
  if type(t) ~= "table" then return t end
  if memo[t] then return memo[t] end
  local c = {}; memo[t] = c
  for k, v in pairs(t) do c[k] = deepcopy(v, memo) end
  return c
end

local function playBoard(opts, who)
  local o = {}
  for k, v in pairs(opts) do o[k] = v end
  o.units, o.keep, o.events_seen = deepcopy(opts.units), deepcopy(opts.keep), deepcopy(opts.events_seen or {})
  o.data = D
  o.threat_mult = (o.threat_mult or 1) * (tonumber(os.getenv("LAB_THREAT") or "") or 1)
  local b = Board.new(o)
  local stat = { rounds = 0, orders = 0, duels = 0 }
  local men0 = 0
  for _, u in ipairs(b.roster) do men0 = men0 + u.health end
  for _ = 1, 3000 do
    if b.phase == "won" or b.phase == "lost" then break end
    PLAYER[who](b, stat)
    if b.phase ~= "duel" then b.duelCounted = nil end
  end
  local men1, broken = 0, 0
  for _, u in ipairs(b.roster) do
    men1 = men1 + math.max(0, u.health) + (u.second and 0 or 0)
    if u.broken then broken = broken + 1 end
  end
  stat.held = b.phase == "won"
  stat.keepLost = (o.keep.health - b.keep.health)
  stat.walls = (b.deepest or 1) - 1 - b.lost
  stat.menLost = men0 > 0 and (1 - men1 / men0) or 0
  stat.broken = broken
  stat.waves = b.wave
  stat.board = b
  return stat
end

return function(args)
  local runs = tonumber(args[1]) or 12
  local players = { "pass", "bot", "greedy" }
  local acc = {}
  for s = 1, 3 do acc[s] = {}; for _, p in ipairs(players) do acc[s][p] = { n = 0, held = 0, keep = 0, walls = 0, men = 0, rounds = 0, orders = 0, broken = 0, duels = 0, waves = 0 } end end
  for i = 1, runs do
    local seed = 2000 + i
    local r = Run.new({ data = D, seed = seed })
    local rng = RNG.new(seed * 3 + 1)
    for _ = 1, 400 do
      if r.phase == "camp" then stories(r, rng); builder(r, rng); r:endDay()
      elseif r.phase == "siege" then
        local opts = r:boardOptions()
        local keep
        for _, p in ipairs(players) do
          local st = playBoard(opts, p)
          local a = acc[r.siege][p]
          a.n = a.n + 1; a.held = a.held + (st.held and 1 or 0); a.keep = a.keep + st.keepLost; a.walls = a.walls + st.walls
          a.men = a.men + st.menLost; a.rounds = a.rounds + st.rounds; a.orders = a.orders + st.orders
          a.broken = a.broken + st.broken; a.duels = a.duels + st.duels; a.waves = a.waves + st.waves
          a.won = (a.won or 0) + (st.duelsWon or 0); a.rpsiege = (a.rpsiege or 0) + st.rounds
          if p == "greedy" then keep = st.board end
        end
        -- the campaign goes on as the careful player left it
        local o = {}
        for k, v in pairs(opts) do o[k] = v end
        o.threat_mult = (o.threat_mult or 1) * (tonumber(os.getenv("LAB_THREAT") or "") or 1)
        local b = Board.new(o)
        local st = { rounds = 0, orders = 0, duels = 0 }
        for _ = 1, 3000 do if b.phase == "won" or b.phase == "lost" then break end; PLAYER.greedy(b, st) end
        r:afterSiege(b)
      else break end
    end
  end
  print(("%-7s %-7s %5s %6s %6s %6s %7s %7s %6s %9s %6s"):format("siege", "player", "held", "keep-", "walls-", "men-", "rnd/wv", "ord/rnd", "broken", "duels won", "rounds"))
  for s = 1, 3 do
    for _, p in ipairs(players) do
      local a = acc[s][p]
      if a.n > 0 then
        print(("%-7d %-7s %4d%% %6.0f %6.2f %5.0f%% %7.1f %7.2f %6.2f %4d/%-4d %6.1f"):format(s, p, math.floor(100 * a.held / a.n + 0.5),
          a.keep / a.n, a.walls / a.n, 100 * a.men / a.n, a.rounds / math.max(1, a.waves), a.orders / math.max(1, a.rounds),
          a.broken / a.n, a.won or 0, a.duels, (a.rpsiege or 0) / a.n))
      end
    end
  end
  local u = {}
  for k, n in pairs(USED) do u[#u + 1] = k .. " " .. n end
  table.sort(u)
  print("careful player's orders: " .. table.concat(u, ", "))
  return true
end

-- A bot that plays whole campaigns headlessly, to find crashes, dead ends and balance problems before a person
-- spends an evening on them. Run with `lovec . --bot [runs] [strategy]`; strategy is one of the keys of STRATEGY
-- below (default: all of them). It prints one line per run and a summary per strategy.
--
-- The bot plays through the same calls the fortress and the war board make (src/run.lua, src/board.lua,
-- src/story.lua): it never walks the fortress on foot, so it skips expeditions, the delve and the hiding places.
local Data = require("src.data")
local Run = require("src.run")
local Board = require("src.board")
local U = require("src.util")
local RNG = require("src.rng")

local D = Data.load()
local TRACE
local out = {}
local function say(s) out[#out + 1] = s; print(s) end

local function sorted(t, key)
  local ids = U.keys(t)
  table.sort(ids, function(a, b) return (t[a][key] or 0) < (t[b][key] or 0) end)
  return ids
end
local TASKS, ROOMS, RECIPES = sorted(D.tasks, "order"), sorted(D.rooms, "order"), sorted(D.recipes, "order")

---------------------------------------------------------------------------
-- The days between sieges
---------------------------------------------------------------------------
-- Answer every story beat that is due this morning or waits on someone in the hall. pick(n) chooses a choice.
local function stories(r, pick, stat)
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
    if #open == 0 then stat.stuck[id] = true; return end
    local ok, why = r:storyChoose(id, open[pick(#open)])
    if not ok then stat.stuck[id] = why or true; return end
    stat.beats = stat.beats + 1
  end
end

local function need(r)
  -- The resource the bot is shortest of, against the cheapest ruin still standing.
  for _, id in ipairs(ROOMS) do
    if not r.rooms[id] and not r.lostRooms[id] then
      for res, n in pairs(r:restoreCost(id)) do if (r.res[res] or 0) < n then return res end end
    end
  end
end

local function busy(r, t)
  for _, rec in ipairs(r.recruits) do if rec.task and rec.task.id == t then return true end end
end

local STRATEGY = {}

-- Does nothing between sieges: a floor for how hard the sieges are on their own.
function STRATEGY.idle(r) end

-- A sensible player: restore what they can afford, forge for the front companies, and keep every company busy,
-- fetching what the next room needs, finding people first.
function STRATEGY.builder(r, rng)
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
  local short = need(r)
  for _, rec in ipairs(r.recruits) do
    if not rec.task and rec.recruit.company and not rec.wounded and rec.health >= rec.max * 0.5 then
      local best
      for _, t in ipairs(TASKS) do
        local td = D.tasks[t]
        if r:canAssign(rec.rid, t) and not busy(r, t) then
          local score = rng:float()
          if (td.recruit or td.folk) and not r.visited[t] then score = score + 3 end
          if short and td.resource == short then score = score + 2 end
          if td.gives and r.visited[t] then score = score - 2 end
          if not best or score > best[2] then best = { t, score } end
        end
      end
      if best then r:assign(rec.rid, best[1]) end
    end
  end
end

-- Sends everyone out every day and never rests or builds: does neglecting the fortress cost a run?
function STRATEGY.gatherer(r, rng)
  for _, rec in ipairs(r.recruits) do
    if not rec.task and rec.recruit.company then
      local t = TASKS[rng:int(1, #TASKS)]
      if r:canAssign(rec.rid, t) then r:assign(rec.rid, t) end
    end
  end
end

---------------------------------------------------------------------------
-- The war board
---------------------------------------------------------------------------
-- What a player who pays attention does: put the strongest melee company in the outer place before each wave,
-- and swap a tired vanguard for the fresher company beside it during one.
local SMART = true
local function fresh(b, u) return b:pips(u) / b:maxPips(u) end
-- The strongest hand-to-hand companies at the front wall's ladders (one a ladder), archers in the places beside.
local function deployFront(b)
  local fw = b.lost + 1
  local ms, rs = {}, {}
  for _, u in ipairs(b.units) do if Board.isRanged(b, u) then rs[#rs + 1] = u else ms[#ms + 1] = u end end
  table.sort(ms, function(x, y) return b:pips(x) > b:pips(y) end)
  local want = {}
  for k = 1, b:ladderCount(fw) do want[#want + 1] = ms[k] end
  for _, u in ipairs(rs) do want[#want + 1] = u end
  for k = b:ladderCount(fw) + 1, #ms do want[#want + 1] = ms[k] end
  for slot = 1, b.walls[fw].size do
    local u = want[slot]
    if u and not (u.wall == fw and u.slot == slot and not u.field) then b:move(u, fw, slot, false) end
  end
end
local function rotate(b)
  local fw = b:frontWall()
  local v = b:vanguard(fw)
  if not v or fresh(b, v) > 0.4 then return end
  local n = b:unitAt(fw, 2, false)
  if n and not Board.isRanged(b, n) and fresh(b, n) > fresh(b, v) + 0.2 then b:move(n, fw, 1, false) end
end

local function fight(b, rng, stat, duel)
  for _ = 1, 4000 do
    if b.phase == "won" or b.phase == "lost" then return end
    if b.phase == "deploy" then if SMART then deployFront(b) end; b:startWave()
    elseif b.phase == "challenge" then
      if duel then b:answerChallenge(1); stat.duels = stat.duels + 1 else b:answerChallenge(nil); stat.refused = stat.refused + 1 end
    elseif b.phase == "duel" then
      local moves = U.keys(D.duels.moves)
      b:duelMove(moves[rng:int(1, #moves)])
    elseif b.phase == "event" then b:choose(1)
    elseif b.phase == "orders" then
      if SMART then rotate(b) end
      for _, u in ipairs(b.units) do
        if b.phase ~= "orders" then break end
        b:useAbility(u, 1)
        if b.phase == "orders" and u.second then b:useAbility(u, 2) end
      end
      if b.phase == "orders" then
        for wi = 1, #b.walls do b:repair(wi) end
        b:endRound()
      end
      stat.rounds = stat.rounds + 1
    else error("the bot does not know the board phase " .. tostring(b.phase)) end
  end
  local parts = {}
  for _, e in ipairs(b.enemies) do if e.health > 0 then parts[#parts + 1] = ("%s wall%d %s hp%d"):format(e.kind, e.wall, e.stage or "?", e.health) end end
  local us = {}
  for _, u in ipairs(b.units) do us[#us + 1] = ("%s w%s s%s%s p%d"):format(u.rid, tostring(u.wall), tostring(u.slot), u.field and "f" or "", b:pips(u)) end
  local lines = {}
  for i = math.max(1, #b.log - 8), #b.log do lines[#lines + 1] = tostring(b.log[i]) end
  error("the siege did not end in 4000 steps; wave " .. b.wave .. " round " .. b.round .. "; bands: " .. table.concat(parts, ", ")
    .. "; companies: " .. table.concat(us, ", ") .. "; last: " .. table.concat(lines, " / "))
end

---------------------------------------------------------------------------
-- One run
---------------------------------------------------------------------------
local function playRun(seed, strategy, duel)
  local r = Run.new({ data = D, seed = seed })
  local rng = RNG.new(seed * 7 + 1)
  local stat = { beats = 0, stuck = {}, duels = 0, refused = 0, rounds = 0, sieges = {} }
  local pick = function(n) return rng:int(1, n) end
  for _ = 1, 400 do
    if r.phase == "camp" then
      stories(r, pick, stat)
      STRATEGY[strategy](r, rng)
      r:endDay()
    elseif r.phase == "siege" then
      local res = {}
      for k, v in pairs(r.res) do res[k] = v end
      local s = { day = r.day, recruits = #r.recruits, rooms = #U.keys(r.rooms), ups = #U.keys(r.upgrades or {}), res = res, keep0 = r.keep.health, lost0 = r.lost }
      local opts = r:boardOptions()
      opts.threat_mult = (opts.threat_mult or 1) * (tonumber(os.getenv("BOT_THREAT") or "") or 1)
      local b = Board.new(opts)
      fight(b, rng, stat, duel)
      s.result, s.waves, s.deepest = b.phase, b.wave, b.deepest
      if TRACE and (TRACE == true or TRACE == seed) then
        print(("---- seed %d siege %d (%s)"):format(seed, r.siege, b.phase))
        for _, l in ipairs(b.log) do print("   " .. (type(l) == "table" and (l.text or l[1]) or tostring(l)):gsub("{%w+}", "")) end
      end
      local before = #r.recruits
      r:afterSiege(b)
      s.dead = before - #r.recruits
      s.keep1, s.lost1 = r.keep.health, r.lost
      local wounded = 0
      for _, rc in ipairs(r.recruits) do if rc.wounded then wounded = wounded + 1 end end
      s.wounded = wounded
      stat.sieges[#stat.sieges + 1] = s
    else break end
  end
  stat.phase, stat.day, stat.fallen, stat.rooms = r.phase, r.day, #r.fallen, #U.keys(r.rooms)
  stat.recruits = #r.recruits
  return stat
end

return function(args)
  local runs = tonumber(args[1]) or 20
  local only = args[2]
  if os.getenv("BOT_DUMB") then SMART = false end
  if args[3] then TRACE = tonumber(args[3]) or true end
  local names = only and { only } or { "idle", "builder", "gatherer" }
  local crashes = 0
  for _, name in ipairs(names) do
    local won, lost, sieges, deaths, rooms, days = 0, 0, { 0, 0, 0 }, 0, 0, 0
    local lostAt, stuck = {}, {}
    for i = 1, runs do
      local ok, st = xpcall(function() return playRun(1000 + i, name, i % 2 == 0) end, debug.traceback)
      if not ok then
        crashes = crashes + 1
        say(("%-8s seed %d CRASH %s"):format(name, 1000 + i, st))
      else
        if st.phase == "won" then won = won + 1 else lost = lost + 1; lostAt[#st.sieges] = (lostAt[#st.sieges] or 0) + 1 end
        deaths, rooms, days = deaths + st.fallen, rooms + st.rooms, days + st.day
        for k in pairs(st.stuck) do stuck[k] = (stuck[k] or 0) + 1 end
        local parts = {}
        for j, s in ipairs(st.sieges) do
          sieges[j] = sieges[j] + (s.result == "won" and 1 or 0)
          parts[#parts + 1] = ("S%d d%d %s w%d keep%d->%d walls%d->%d dead%d wnd%d rooms%d+%d wood%d stone%d iron%d pitch%d"):format(
            j, s.day, s.result, s.waves, s.keep0, s.keep1, s.lost0, s.lost1, s.dead, s.wounded, s.rooms, s.ups,
            s.res.wood or 0, s.res.stone or 0, s.res.iron or 0, s.res.pitch or 0)
        end
        say(("%-8s seed %d %-4s day %d fallen %d recruits %d beats %d duels %d | %s"):format(name, 1000 + i, st.phase,
          st.day, st.fallen, st.recruits, st.beats, st.duels, table.concat(parts, " | ")))
      end
    end
    local sk = {}
    for k, n in pairs(stuck) do sk[#sk + 1] = k .. "x" .. n end
    say(("== %s: won %d / %d; sieges held %d, %d, %d; lost after siege %s; fallen %.1f, rooms %.1f, days %.1f; stuck stories: %s"):format(
      name, won, runs, sieges[1], sieges[2], sieges[3],
      ("1:%d 2:%d 3:%d"):format(lostAt[1] or 0, lostAt[2] or 0, lostAt[3] or 0),
      deaths / runs, rooms / runs, days / runs, table.concat(sk, ", ")))
  end
  return crashes == 0
end

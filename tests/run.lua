-- Headless tests of the engine against the design bible. Run with `lovec . --test`,
-- or with any Lua 5.1 / LuaJIT from the project root: `luajit tests/run.lua`.
local U = require("src.util")
local R = require("src.rules")
local S = require("src.status")
local C = require("src.combat")
local A = require("src.actions")
local P = require("src.perception")
local Game = require("src.game")
local Data = require("src.data")

local D = Data.load()
local passed, failed, lines = 0, 0, {}
local function out(s) lines[#lines + 1] = s; if print then print(s) end end

local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then passed = passed + 1; out("  ok   " .. name)
  else failed = failed + 1; out("  FAIL " .. name .. "\n       " .. tostring(err)) end
end

local function eq(a, b, msg) if a ~= b then error((msg or "") .. " expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end
local function near(a, b, tol, msg)
  if math.abs(a - b) > (tol or 1e-6) then error((msg or "") .. " expected ~" .. tostring(b) .. ", got " .. tostring(a), 2) end
end
local function truthy(v, msg) if not v then error(msg or "expected true", 2) end end
local function falsy(v, msg) if v then error(msg or "expected false", 2) end end

-- A fresh game on an empty test room: the player at (2,2), nothing else.
local ROOM = {
  name = "Test room", legend = { ["#"] = "wall", ["."] = "floor", ["~"] = "water", ["+"] = "door_closed", ["*"] = "brazier" },
  rows = [[
##############
#*..........*#
#............#
#............#
#............#
#............#
#*..........*#
##############
]], start = { 2, 2 }, actors = {}, items = {},
}
package.loaded["maps.testroom"] = ROOM
package.loaded["modes.test"] = { id = "test", name = "Test", map = "testroom", globals = {},
  on_death = function(g) g.state = "dead" end }

local function newGame(seed) return Game.new({ data = D, mode = "test", seed = seed or 1 }) end

-- Run ticks until the player can act again (or a limit).
local function settle(g, limit)
  for _ = 1, limit or 2000 do
    if g:canAct() then return end
    g:tick()
  end
end

out("Scyld engine tests")

test("stat curve matches the bible", function()
  local G = D.globals
  near(R.curve(G, 0), 1); near(R.curve(G, 35), 2); near(R.curve(G, 8), 1 + 8 / 35)
  near(R.curve(G, 99), 2 + 64 / 128); near(R.frac(G, 70), 1)
end)

test("step cost = ceil(8 / speed)", function()
  local g = newGame()
  local p = g.player
  p.inventory = {} -- unburdened: burden 0.8
  eq(R.stepCost(g, p, 3, 2), math.ceil(8 / (1 / 0.8)))
  local h = g:spawn("bog_hound", 5, 5, { awake = true })
  eq(R.stepCost(g, h, 5, 4), math.ceil(8 / 1.5))
  g.world:setTerrain(5, 4, "water")
  eq(R.stepCost(g, h, 5, 4), math.ceil(8 / 0.75))
end)

test("player action adds its time to running time and every budget", function()
  local g = newGame()
  local h = g:spawn("bog_hound", 10, 5, { awake = true })
  h.awareness = "unaware"
  truthy(g:canAct())
  local cost = math.ceil(8 * R.timeMult(g, g.player))
  g:playerWait()
  eq(g.running, cost)
  eq(h.budget, cost)
  truthy(not g:canAct())
end)

test("faster creatures act more often in the same time", function()
  local g = newGame()
  local hound = g:spawn("bog_hound", 4, 5, { awake = true })
  local rat = g:spawn("marsh_rat", 9, 5, { awake = true })
  local hc, rc = 0, 0
  local orig = A.perform
  A.perform = function(game, a, id, ctx)
    local ok, why = orig(game, a, id, ctx)
    if ok and a == hound then hc = hc + 1 elseif ok and a == rat then rc = rc + 1 end
    return ok, why
  end
  -- Both wander toward a far-off searching point so they keep stepping.
  for _ = 1, 20 do
    hound.awareness, rat.awareness = "searching", "searching"
    hound.search, rat.search = 999, 999
    hound.last_known = { x = hound.x == 4 and 11 or 4, y = 5 }
    rat.last_known = { x = rat.x == 9 and 2 or 11, y = 3 }
    settle(g); g:playerWait(); settle(g)
  end
  A.perform = orig
  truthy(hc > rc, ("hound acted %d times, rat %d"):format(hc, rc))
end)

test("poise absorbs a whole hit and nothing spills into health", function()
  local g = newGame()
  local p = g.player
  p.poise = 5
  local h0 = p.health
  C.applyDamage(g, p, 30, nil, {})
  eq(p.poise, 0); eq(p.health, h0)
  C.applyDamage(g, p, 7, nil, {})
  eq(p.health, h0 - 7)
end)

test("armour cuts at most 60% at 40 defence", function()
  local g = newGame()
  local s = g:spawn("stone_sentry", 6, 2, { awake = true })
  s.poise = 0
  s.awareness = "alert" -- no surprise bonus
  local before = s.health
  g.rng = require("src.rng").new(5)
  local w = { phys = 10, mag = 0, variance = 0, crit = 0, statuses = {}, verb = "hit" }
  C.hit(g, nil, s, w, { always_hits = true })
  near(before - s.health, math.ceil(10 * 0.4), 0.001)
end)

test("engaged players do not regain poise", function()
  local g = newGame()
  local p = g.player
  local h = g:spawn("bog_hound", 3, 2, { awake = true })
  h.awareness = "alert"
  p.poise = 0
  p.since_hurt = 1000
  g:playerRegen(p)
  eq(p.poise, 0)
  g.world:remove(h)
  g:playerRegen(p)
  truthy(p.poise > 0)
end)

test("statuses do not drain in the tick they were raised, then drain by decay", function()
  local g = newGame()
  local p = g.player
  S.add(g, p, "poisoned", 0.5)
  local v0 = p.status.poisoned
  S.tick(g, p)
  eq(p.status.poisoned, v0)
  S.tick(g, p)
  near(p.status.poisoned, v0 - D.statuses.poisoned.decay)
end)

test("water puts out fire and makes you wet", function()
  local g = newGame()
  local p = g.player
  S.add(g, p, "aflame", 0.5)
  g.world:setTerrain(p.x, p.y, "water")
  S.tick(g, p)
  eq(S.level(p, "aflame"), 0); eq(p.status.wet, 1)
end)

test("brains keep the contract: one action or a pass", function()
  local g = newGame()
  local B = require("src.brains")
  for _, kind in ipairs({ "bog_hound", "marsh_rat", "marsh_spitter", "cultist", "stone_sentry", "lantern_bearer" }) do
    local a = g:spawn(kind, 8, 4, { awake = true })
    for _ = 1, 30 do
      a.budget = 20
      local x, y = a.x, a.y
      B.think(g, a)
      truthy(a.budget < 20 or a.budget == 0, kind .. " neither acted nor passed")
      truthy(U.manhattan(x, y, a.x, a.y) <= 3, kind .. " moved too far in one decision")
    end
    g.world:remove(a)
  end
end)

test("noise can wake a sleeping creature nearby", function()
  local g = newGame()
  local h = g:spawn("bog_hound", 3, 3)
  h.awareness, h.sleep = "asleep", 99999
  P.noise(g, 2, 3, 5, g.player)
  eq(h.awareness, "unaware")
end)

test("bump table: wall nudges, door opens, enemy is attacked", function()
  local g = newGame()
  local p = g.player
  g.world:moveActor(p, 1, 2)
  A.tryMove(g, p, -1, 0)
  eq(g.running, 0, "nudge costs no time")
  g.world:setTerrain(2, 2, "door_closed")
  settle(g); A.tryMove(g, p, 1, 0)
  eq(g.world:terrainId(2, 2), "door_open")
  settle(g)
  local h = g:spawn("bog_hound", 2, 2, { awake = true })
  h.awareness = "alert"
  h.health = 999
  local hp = h.health + h.poise
  for _ = 1, 10 do settle(g); A.tryMove(g, p, 1, 0) end
  truthy(h.health + h.poise < hp, "the hound was never hurt")
end)

test("threat formula: bog hound is level 4", function()
  local g = newGame()
  local t, lvl = R.threat(g, D.actors.bog_hound)
  near(t, 42, 1.5); eq(lvl, 4)
end)

test("content stays inside its balance budgets", function()
  local g = newGame()
  for id, act in pairs(D.actions) do
    if act.energy > 0 then
      local b = R.spellBudget(g, act)
      truthy(math.abs(b - act.energy) <= 5, ("%s costs %d energy, budget says %d"):format(id, act.energy, b))
    end
  end
  for id, it in pairs(D.items) do
    local v = R.itemValue(g, it)
    if v then truthy(math.abs(v - it.value) <= 10, ("%s value %d, budget says %d"):format(id, it.value, v)) end
  end
end)

test("the same seed and inputs give the same game (law 8)", function()
  local function run(seed)
    local g = Game.new({ data = D, mode = "dungeon", seed = seed })
    local moves = { { 1, 0 }, { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 }, { 0, 1 } }
    for i = 1, 120 do
      settle(g)
      local m = moves[(i % #moves) + 1]
      g:playerMove(m[1], m[2])
    end
    settle(g)
    return g:stateHash()
  end
  eq(run(42), run(42))
  truthy(run(42) ~= run(43), "different seeds should differ")
end)

test("modes may only change tunable globals", function()
  package.loaded["modes.badmode"] = { id = "badmode", map = "testroom", globals = { tick_rate = 60 } }
  local ok = pcall(Game.new, { data = D, mode = "badmode" })
  truthy(not ok, "a mode changed tick_rate")
end)

---------------------------------------------------------------------------
-- Siege slice (bible: Recruits and companies, Fortress and sieges)
---------------------------------------------------------------------------
local Siege = require("modes.siege")
local function siegeGame(seed) return Game.new({ data = D, mode = "siege", seed = seed or 5 }) end
local function companies(g)
  local t = {}
  for _, a in ipairs(g.world.actors) do if a.def.men and not a.dead then t[a.kind] = a end end
  return t
end
-- Wait until the first wave is on the field.
local function toAssault(g)
  for _ = 1, 400 do
    if g.modeState.phase == "assault" then return end
    settle(g); g:playerWait()
  end
  error("the first wave never came")
end

test("a company's health is its men x health_per_man; its damage falls with its men", function()
  local G = D.globals
  eq(D.actors.infantry_company.health, D.actors.infantry_company.men * G.health_per_man)
  local g = siegeGame()
  local inf = companies(g).infantry_company
  near(R.companyStrength(g, inf), 1)
  inf.health = R.maxHealth(g, inf) / 2
  near(R.companyStrength(g, inf), G.company_min_strength + (1 - G.company_min_strength) * 0.5)
  near(R.companyStrength(g, g.player), 1, 1e-9, "the player is not a company")
end)

test("siege wave budgets grow by siege_wave_growth", function()
  local G = D.globals
  near(Siege.waveBudget(G, 1), G.siege_wave_threat)
  near(Siege.waveBudget(G, 3), G.siege_wave_threat * G.siege_wave_growth ^ 2)
end)

test("falling back between waves moves the companies whole; during a wave it is refused", function()
  local g = siegeGame()
  local c = companies(g)
  truthy(g:modeCommand("fall_back"), "fall back in the lull")
  eq(g.modeState.wall, 2)
  local wall2 = g.world.def.walls[2]
  eq(c.infantry_company.x, wall2.slots[1][1]); eq(c.infantry_company.y, wall2.slots[1][2])
  eq(c.archer_company.x, wall2.posts[1][1]); eq(c.archer_company.y, wall2.posts[1][2])
  near(c.infantry_company.health, R.maxHealth(g, c.infantry_company), 1e-9, "no men lost")
  truthy(not g:modeCommand("fall_back"), "no wall behind the last one")
  local g2 = siegeGame()
  toAssault(g2)
  truthy(not g2:modeCommand("fall_back"), "no planned retreat during a wave")
  eq(g2.modeState.wall, 1)
end)

test("an attacker behind the wall overruns it: companies rout to the next wall and lose men", function()
  local g = siegeGame()
  toAssault(g)
  local arch = companies(g).archer_company
  local before = arch.health
  g:spawn("marsh_rat", 3, g.world.def.walls[1].row + 2, { awake = true }).brain = "brain_assault"
  g.modeState.phase = "assault"
  require("modes.siege").on_tick(g)
  eq(g.modeState.wall, 2)
  eq(arch.wall, 2)
  near(arch.health, before * (1 - D.globals.rout_loss), 1e-6)
  truthy(arch.y > g.world.def.walls[2].row, "the archers are behind wall 2")
end)

test("the run is lost when the keep falls", function()
  local g = siegeGame()
  C.kill(g, g.modeState.keep, nil)
  eq(g.state, "dead")
end)

test("the siege is deterministic: same seed, same waits, same state", function()
  local function run(seed)
    local g = siegeGame(seed)
    for _ = 1, 150 do settle(g, 4000); if g.state ~= "play" then break end; g:playerWait() end
    return g:stateHash() .. g.state
  end
  eq(run(11), run(11))
end)

---------------------------------------------------------------------------
-- War board (bible: Defense mode)
---------------------------------------------------------------------------
local Board = require("src.board")
local function board(def, seed) return Board.new({ data = D, def = def, seed = seed or 3 }) end
local TWO = { name = "Test pass", walls = { { name = "Low wall", slots = 2 }, { name = "High wall", slots = 2 } },
              keep_health = 100, waves = 1, garrison = { { "mirel", 2, 1 } } }

test("board: moves are free before a wave and cost orders during one", function()
  local b = board()
  local aldo = b.units[1]
  truthy(b:move(aldo, 3, 1)); eq(b.points, 0, "free in deploy")
  truthy(b:moveFitting(1, 2) == false, "no fitting on wall 1 to move")
  b:cycleFitting(1); truthy(b:moveFitting(1, 2)); truthy(b.walls[2].fitting and not b.walls[1].fitting, "fitting moved")
  b:startWave()
  truthy(not b:moveFitting(2, 1), "fittings stay put during a wave")
  eq(b.points, D.globals.board_order_points)
  truthy(b:move(aldo, 3, 2)); eq(b.points, D.globals.board_order_points - D.globals.board_move_cost)
  b.points = 0
  truthy(not b:move(aldo, 3, 1), "no orders left")
end)

test("board: archers shoot only at their own wall; a taken wall is crossed toward the next", function()
  local b = board(TWO)
  b.phase = "orders"; b.points = 3
  local band = b:newBand("bog_hound", 3, 1)
  eq(band.stage, "ground", "new bands arrive crossing the ground")
  b:endRound()
  near(band.health, band.max, 1e-9, "archers on the second wall do not shoot past it")
  eq(band.wall, 2, "nobody held the first wall, so the band crossed it")
  eq(band.stage, "ground", "it now crosses the killing ground toward the second wall")
  b:endRound()
  truthy(band.health < band.max, "the second wall's archers shoot it on the killing ground")
  eq(band.stage, "foot", "after crossing it reaches the foot of the held wall")
end)

test("board: a shield wall turns aside the first blow against each company on that wall, once a round", function()
  local b = board(nil, 9)
  b.phase = "orders"; b.points = 3; b.shielded, b.repaired = {}, {}
  local u = b.units[1]
  local garmund
  for _, c in ipairs(b.units) do if c.rid == "aldo" then garmund = c end end
  truthy(b:useAbility(garmund, 1), "Garmund locks shields")
  eq(b.points, 1, "two orders")
  local h = u.health
  b:hurt(u, 2); eq(u.health, h, "the first blow is turned aside, however hard")
  b:hurt(u, 1); truthy(u.health < h, "the second lands")
  b.points = 3
  eq(b:useAbility(garmund, 1), false, "once a round")
end)

test("board: strength is a row of pips; a blow takes 1, or 2 with an edge; armour turns edges aside", function()
  local b = board(nil, 4)
  local aldo = b.units[1]
  eq(aldo.rid, "aldo")
  eq(b:pips(aldo), math.ceil(aldo.health / (D.globals.board_pip_men * D.globals.health_per_man)))
  eq(b:maxPips(aldo), 10)
  local axes = b:newBand("host_axeman", 4, 1)
  eq(b:pips(axes), 4, "one axeman to a pip")
  eq(b:blow(axes, aldo), 2, "a band strikes a pip per three fighters, rounded up: four strike 2")
  eq(b:blow(axes, "wall"), 3, "axemen have an edge against the wall")
  axes.stage = "foot"
  eq(b:blow(aldo, axes), 3, "a fresh company strikes 2, and spears have an edge against a band on the ladders")
  local spears = b:newBand("host_spearman", 4, 1); spears.stage = "foot"
  eq(b:blow(aldo, spears), 2, "armour turns the edge aside")
  axes.stage = "ground"
  eq(b:blow(aldo, axes), 2, "no edge against a band still crossing")
  local bows = b:newBand("host_bowman", 4, 1)
  eq(b:blow(bows, aldo), 2, "bowmen have no edge against a company on a standing wall")
  b.walls[1].hp = 0
  eq(b:blow(bows, b.units[2]), 3, "but through a breach the company stands in the open")
  b:hurt(axes, 1)
  eq(b:pips(axes), 3); eq(b:blow(axes, aldo), 1, "worn down to three, it strikes softer")
  b:hurt(aldo, 5)
  eq(b:blow(aldo, spears), 1, "at half strength or less a company strikes 1")
end)

test("board: each band shows what it will do; orders change it at once; the round does exactly that", function()
  local b = board({ name = "Test wall", walls = { { name = "Wall", slots = 2 } }, keep_health = 100, waves = 1,
                    garrison = { { "aldo", 1, 1 } } })
  b.phase = "orders"; b.points = 3
  local aldo = b.units[1]
  local axes = b:newBand("host_axeman", 4, 1) -- 4 pips: it outlasts the vanguard's 3
  axes.stage = "foot"
  local bows = b:newBand("host_bowman", 4, 1)
  b:plan()
  eq(axes.intent.act, "hack"); eq(axes.intent.dmg, 3, "four axemen take three pips of the wall")
  eq(bows.intent.act, "shoot"); eq(bows.intent.target, aldo)
  local f = b:forecast()
  local wall0 = b.walls[1].hp
  b:endRound()
  eq(b.walls[1].hp, f.wall[1], "the forecast was right about the wall")
  eq(b:hp(aldo), f.hp[aldo], "and about the vanguard")
  eq(b:hp(axes), f.hp[axes], "and about the band")
  truthy(b.walls[1].hp < wall0)
  -- An order changes the intents at once: oil burns the axemen off the ladders, and the next band steps up.
  b.walls[1].fitting = { id = "oil_vats", def = D.fittings.oil_vats, charges = 1 }
  b.points = 3
  for _, e in ipairs(b.enemies) do e.health = 0 end
  local fresh = b:newBand("host_axeman", 2, 1); fresh.stage = "foot"
  b:plan()
  eq(fresh.intent.act, "hack")
  truthy(b:useFitting(1))
  truthy(fresh.health <= 0, "two pips of oil")
end)

test("board: the forecast names every blow, and an order tried on it leaves the real board alone", function()
  local b = board({ name = "Test wall", walls = { { name = "Wall", slots = 3 } }, keep_health = 100, waves = 1,
                    garrison = { { "aldo", 1, 1 }, { "tam", 1, 2 }, { "mirel", 1, 3 } } })
  b.phase = "orders"; b.points = 3; b.shielded, b.repaired = {}, {}
  local aldo, tam, mirel = b.units[1], b.units[2], b.units[3]
  local spears = b:newBand("host_spearman", 6, 1); spears.stage = "foot"; spears.ladderAt = 1
  local bows = b:newBand("host_bowman", 3, 1)
  b:plan()
  local f = b:forecast()
  truthy(f.acts[aldo] and f.acts[aldo][1].to == spears, "the vanguard strikes the band on its ladder")
  truthy(f.acts[mirel] and f.acts[mirel][1].to == bows and f.acts[mirel][1].ranged, "the archers shoot the bowmen")
  truthy(f.idle[tam], "nobody on ladder 2: the militia waits, and the forecast says so")
  -- An order tried on the copy: the shield wall turns the blows aside there, and nothing changes here.
  local pts, hp = b.points, aldo.health
  local g = b:forecast(function(c, m) return c:useAbility(m[aldo], 1) end)
  eq(b.points, pts, "the real orders are untouched"); eq(aldo.health, hp); truthy(not b.shielded[1])
  eq(g.points, pts - D.abilities.shield_wall.cost, "the copy paid for it")
  truthy(g.hp[aldo] >= f.hp[aldo], "behind locked shields the vanguard loses no more")
  truthy((g.blocked[aldo] or 0) > 0 or g.hp[aldo] == b:pips(aldo), "a blow turned aside, or none came")
  local none, why = b:forecast(function(c, m) c:useAbility(m[tam], 1); return c:useAbility(m[tam], 1) end)
  truthy(none == nil and why, "an order the copy refuses gives no forecast, and says why")
  -- What the round really does is what the forecast said.
  b:endRound()
  eq(b:hp(aldo), f.hp[aldo]); eq(b:hp(spears), f.hp[spears]); eq(b:hp(bows), f.hp[bows])
end)

test("board: canMove agrees with move, and changes nothing", function()
  local b = board()
  b:startWave()
  if b.phase == "challenge" then b:answerChallenge(0) end
  for _, u in ipairs(b.units) do
    for _, p in ipairs(b:places(u)) do
      local pts = b.points
      local ok = b:canMove(u, p.wall, p.slot, p.field)
      eq(b.points, pts, "canMove spends nothing")
      if ok then
        local c = b:forecast(function(cp, m) return cp:move(m[u], p.wall, p.slot, p.field) end)
        truthy(c, "a move canMove allows, move makes")
      end
    end
  end
end)

test("board: the run is lost when the keep falls", function()
  local b = board(TWO)
  b.phase = "orders"; b.points = 3
  b.keep.health = 0.5
  b:newBand("bog_hound", 3, 3)
  b:endRound()
  eq(b.phase, "lost")
end)

test("board: a war event follows wave 1 and its choice runs its effects", function()
  local b = board()
  b:startWave()
  b.enemies = {}
  truthy(b:checkWaveOver())
  eq(b.phase, "event")
  local tam
  for _, u in ipairs(b.units) do if u.rid == "tam" then tam = u end end
  b:runEffects({ { "unit_loss", "tam", 0.5 } })
  near(tam.health, tam.max * 0.5, 1e-9)
  truthy(b:choose(2)); eq(b.phase, "deploy")
end)

test("board: same seed and orders, same result", function()
  local function run(seed)
    local b = board(nil, seed)
    for _ = 1, 300 do
      if b.phase == "deploy" then b:startWave()
      elseif b.phase == "event" then b:choose(1)
      elseif b.phase == "orders" then
        for _, u in ipairs(b.units) do if u.recruit.ability then b:useAbility(u) end end
        if b.phase == "orders" then b:endRound() end
      else break end
    end
    return b:stateHash() .. b.phase
  end
  eq(run(21), run(21))
  truthy(run(21) ~= run(22), "different seeds should differ")
end)

local ONE = { name = "Test wall", walls = { { name = "Wall", slots = 2 }, { name = "Second wall", slots = 2 } },
              keep_health = 100, waves = 1, garrison = { { "aldo", 1, 1 } }, fittings = { "oil_vats", "ladder_poles" } }

test("board: the vanguard and the band on the ladders fight each other; axemen hack the wall; no ladders go up", function()
  local b = board(ONE)
  b.phase = "orders"; b.points = 3
  local band = b:newBand("host_spearman", 6, 1)
  band.stage = "foot"
  local aldo = b.units[1]
  eq(b:vanguard(1), aldo, "the company in the outer slot is the vanguard")
  b:plan()
  eq(band.intent.act, "fight"); eq(band.intent.target, aldo, "spearmen on the ladders fight the company next to them")
  for _ = 1, 3 do if b.phase == "orders" and band.health > 0 then b:endRound() end end
  truthy(band.health < band.max, "the vanguard struck the band on the ladders")
  truthy(aldo.health < aldo.max, "and was struck back")
  eq(band.stage, band.health > 0 and "foot" or band.stage, "the vanguard holds: no ladders go up")
  local b2 = board(ONE)
  b2.phase = "orders"; b2.points = 3
  local axes = b2:newBand("host_axeman", 6, 1); axes.stage = "foot"
  b2:plan()
  eq(axes.intent.act, "hack", "axemen hack at the wall instead")
  b2:endRound()
  truthy(b2.walls[1].hp < b2.walls[1].max_hp)
end)

test("board: a round plays one company at a time; archers shoot enemy bowmen first; idle companies say why", function()
  local AB = { name = "Test wall", walls = { { name = "Wall", slots = 2 }, { name = "Second wall", slots = 2 } },
               keep_health = 100, waves = 1, garrison = { { "aldo", 1, 1 }, { "mirel", 1, 2 } } }
  local b = board(AB)
  b.phase = "orders"; b.points = 3
  local spears = b:newBand("host_spearman", 6, 1)
  local bows = b:newBand("host_bowman", 6, 1)
  eq(b:frontWall(), 1, "the wall the bands are coming at")
  eq(b:archerTarget(1), bows, "the archers pick out the enemy bowmen, though spearmen lead the column")
  b.events = {}
  b:endRound()
  local beats, idle, strikesInBeat = {}, nil, {}
  for _, e in ipairs(b.events) do
    if e.kind == "strike" then strikesInBeat[e.beat] = (strikesInBeat[e.beat] or 0) + 1 end
    if e.kind == "idle" and e.unit == b.units[1] then idle = e end
  end
  for _, n in pairs(strikesInBeat) do eq(n, 1, "one blow to a beat") end
  truthy(bows.health < bows.max, "the bowmen were shot")
  truthy(idle and idle.text:find("no one is on its ladder"), "Garmund waits, with nobody on his ladder, and says so")
end)

test("board: melee strikes only what is next to it; swapping a fresh company into the outer place rotates the fight", function()
  local AT = { name = "Test wall", walls = { { name = "Wall", slots = 2 }, { name = "Second wall", slots = 2 } },
               keep_health = 100, waves = 1, garrison = { { "aldo", 1, 1 }, { "tam", 1, 2 } } }
  local b = board(AT)
  b.phase = "orders"; b.points = 3
  local aldo, tam = b.units[1], b.units[2]
  local band = b:newBand("host_spearman", 30, 1); band.stage = "foot"
  b:plan()
  b.events = {}
  b:endRound()
  local struck = {}
  for _, e in ipairs(b.events) do if e.kind == "strike" and e.from.side == "ally" then struck[e.from] = true end end
  truthy(struck[aldo], "the company in the outer place strikes the band on the ladders")
  falsy(struck[tam], "the company behind it cannot reach")
  truthy(b:move(tam, 1, 1), "a swap into the outer place, for an order")
  eq(tam.slot, 1); eq(aldo.slot, 2)
  b.events = {}
  b:endRound()
  struck = {}
  for _, e in ipairs(b.events) do if e.kind == "strike" and e.from.side == "ally" then struck[e.from] = true end end
  truthy(struck[tam]); falsy(struck[aldo])
end)

test("board: with the vanguard's slot empty the ladders go up in so many rounds; a breach lets them up past the vanguard", function()
  local b = board(ONE)
  b.phase = "orders"; b.points = 3
  local aldo = b.units[1]
  b:place(aldo, 1, 2)
  eq(b:vanguard(1), nil, "nobody in the outer slot")
  local band = b:newBand("host_spearman", 20, 1)
  band.stage = "foot"
  b:plan()
  eq(band.ladder, D.globals.board_climb_rounds)
  for k = 1, D.globals.board_climb_rounds - 1 do b:endRound(); eq(band.stage, "foot", "the ladders are not up yet") end
  b:endRound()
  eq(band.stage, "wall", "it won a foothold")
  local b2 = board(ONE)
  b2.phase = "orders"; b2.points = 3
  b2.walls[1].hp = 0
  truthy(b2:breached(1))
  local e1 = b2:newBand("host_spearman", 20, 1)
  e1.stage = "foot"
  local b3, b4 = board(ONE, 5), board(ONE, 5)
  b4.walls[1].hp = 0
  local x3, x4 = b3:newBand("host_spearman", 6, 1), b4:newBand("host_spearman", 6, 1)
  local h3, h4 = b3:newBand("war_hound", 2, 1), b4:newBand("war_hound", 2, 1)
  truthy(b4:edge(h4, b4.units[1]), "a breach leaves the defenders in the open: hounds have their edge")
  truthy(not b3:edge(h3, b3.units[1]))
  for _ = 1, D.globals.board_climb_rounds do b2:endRound() end
  eq(e1.stage, "wall", "through the breach, past the vanguard")
end)

test("board: a wave is a column; when the band at the foot falls, the next steps up", function()
  local b = board(ONE)
  b:startWave()
  truthy(b:bandsLeft() >= 5 and b:bandsLeft() <= 14, "a short column you can keep in your head: " .. b:bandsLeft())
  b.enemies = {}
  local first, second, third, fourth = b:newBand("host_spearman", 5, 1), b:newBand("host_spearman", 5, 1),
    b:newBand("host_spearman", 5, 1), b:newBand("host_spearman", 5, 1)
  first.stage, first.ladderAt = "foot", 1
  b:hurt(first, first.health + 1)
  eq(b:ladderCount(1), 2, "a wall of two places takes two ladders")
  b:endRound()
  eq(second.stage, "foot", "the next band in line stepped up to the first ladder"); eq(second.ladderAt, 1)
  eq(third.stage, "foot", "and the one after it to the second"); eq(third.ladderAt, 2)
  eq(fourth.stage, "ground", "the one behind them waits")
end)

test("board: only bowmen near the head of the column can reach the wall's defenders", function()
  local b = board(ONE)
  b.phase = "orders"; b.points = 3
  local aldo = b.units[1]
  local bands = {}
  for i = 1, D.globals.board_enemy_reach + 2 do bands[i] = b:newBand(i <= D.globals.board_enemy_reach + 1 and "host_spearman" or "host_bowman", 5, 1) end
  bands[1].stage = "foot"
  b:endRound()
  for _, e in ipairs(b.events) do
    truthy(not (e.kind == "strike" and e.from == bands[#bands]), "a bowman band past the reach did not shoot")
  end
  local hurtBy = {}
  for _, e in ipairs(b.events) do if e.kind == "strike" and e.to == aldo then hurtBy[e.from] = true end end
  for k = 2, #bands do falsy(hurtBy[bands[k]], "only the band next to the vanguard, on the ladders, struck it") end
end)

test("board: ladder poles hold the ladders off a round longer; fittings come from stock, only before a wave", function()
  local b = board(ONE)
  local base = b:climbRounds(1)
  truthy(b:cycleFitting(1)); eq(b.walls[1].fitting.id, "ladder_poles")
  eq(b:climbRounds(1), base + D.fittings.ladder_poles.climb_rounds)
  truthy(b:cycleFitting(2)); eq(b.walls[2].fitting.id, "oil_vats", "the only poles are on wall 1")
  truthy(b:cycleFitting(2)); eq(b.walls[2].fitting, nil, "nothing else in stock")
  b:startWave()
  truthy(not b:cycleFitting(1), "fittings are fixed during a wave")
end)

test("board: oil burns the front band at the foot, costs an order and a charge", function()
  local b = board(ONE)
  b:cycleFitting(1); b:cycleFitting(1)
  eq(b.walls[1].fitting.id, "oil_vats")
  b:startWave()
  b.enemies = {}
  local band = b:newBand("bog_hound", 5, 1)
  truthy(not b:useFitting(1), "oil cannot reach a band still crossing the ground")
  band.stage = "foot"
  local pts = b.points
  truthy(b:useFitting(1))
  eq(b:pips(band), b:maxPips(band) - D.fittings.oil_vats.pips)
  eq(b.points, pts - D.fittings.oil_vats.cost)
  eq(b.walls[1].fitting.charges, D.fittings.oil_vats.charges - 1)
  band.stage = "wall"
  truthy(not b:useFitting(1), "oil cannot reach a band already on the wall")
end)

local FIELD = { name = "Test field", walls = { { name = "Low wall", slots = 2 }, { name = "High wall", slots = 2, field = 2 } },
                keep_health = 100, waves = 1, garrison = { { "mirel", 2, 1 }, { "aldo", 2, 1, "field" }, { "tam", 1, 2 } } }

test("board: during a wave a company steps to the slot next to it, or swaps with the company there, once a round", function()
  local b = board(FIELD)
  local mirel, aldo, tam = b.units[1], b.units[2], b.units[3]
  truthy(not b:move(mirel, 2, 2, true), "archers cannot stand on open ground")
  truthy(b:move(tam, 2, 1), "before a wave: anywhere, swapping")
  eq(mirel.wall, 1); eq(mirel.slot, 2)
  truthy(b:move(tam, 1, 2), "and back"); eq(mirel.wall, 2)
  b:startWave()
  b.enemies = {}; b:newBand("host_spearman", 3, 1)
  truthy(not b:move(tam, 2, 2), "not two places along the pass")
  truthy(not b:move(tam, 2, 1), "not a swap two places along either")
  truthy(b:move(tam, 1, 1), "a free slot next to it")
  eq(b.points, D.globals.board_order_points - D.globals.board_move_cost)
  truthy(not b:move(tam, 1, 2), "only once a round")
  -- For archers the killing ground is not a place: the next slot along is the wall in front.
  truthy(b:move(mirel, 1, 2), "an archer steps from wall 2 to wall 1's inner slot")
  b:beginRound()
  truthy(b:move(tam, 1, 2), "a swap with the company next to it")
  eq(tam.slot, 2); eq(mirel.slot, 1); eq(mirel.wall, 1)
  truthy(mirel.moved, "the other company has moved too")
  truthy(not b:move(mirel, 2, 1), "so it cannot move again this round")
  b:beginRound()
  truthy(b:move(tam, 1, 1)); eq(mirel.slot, 2, "swapped back: the archers are next to the killing ground")
  b:beginRound()
  local ok, why = b:move(aldo, 1, 2)
  truthy(not ok and why:match("open ground"), "a swap cannot put archers on open ground")
end)

test("board: companies on the killing ground hold crossing bands; the archers behind them hold their fire", function()
  local b = board(FIELD)
  local mirel, aldo = b.units[1], b.units[2]
  b.phase = "orders"; b.points = 3
  local band = b:newBand("host_spearman", 6, 2)
  b:endRound()
  eq(band.stage, "ground", "the band is held on the killing ground")
  truthy(band.health < band.max, "the company in the field fights it")
  truthy(aldo.health < aldo.max, "and takes its blows")
  for _, e in ipairs(b.events) do
    truthy(not (e.kind == "strike" and e.from == mirel), "the archers did not shoot into their own men")
  end
  b.events = {}
  b:hurt(aldo, aldo.health + 1)
  b:endRound()
  eq(band.stage, "foot", "with the field cleared, the band reaches the foot")
end)

test("board: the killing ground is open ground; a champion strikes a pip harder", function()
  local b1 = board(FIELD, 5)
  local e1 = b1:newBand("host_bowman", 4, 2)
  local onWall = b1:blow(e1, b1.units[1])
  local inField = b1:blow(e1, { side = "ally", field = true, wall = 2, def = b1.units[1].def, status = {}, buffs = {}, health = 10 })
  eq(onWall, 2); eq(inField, 3, "bowmen have an edge against companies in the open")
  local b3 = board(FIELD, 6)
  local plain, led = b3:newBand("host_axeman", 4, 2), b3:newBand("host_axeman", 4, 2)
  led.champion = "Test"
  eq(b3:blow(led, b3.units[1]), b3:blow(plain, b3.units[1]) + 1)
end)

test("board: the captains' orders: brace, rally, sally; and mending a wall", function()
  local b = board(ONE)
  b.phase = "orders"; b.points = 9
  local aldo = b.units[1]
  local band = b:newBand("host_axeman", 4, 1)
  band.stage = "foot"
  local bows = b:newBand("host_bowman", 4, 1)
  bows.champion = "Test"
  aldo.recruit = D.recruits.tam
  truthy(b:useAbility(aldo)); eq(aldo.blocks, 1, "braced: the first blow this round is turned aside")
  local h = aldo.health; b:hurt(aldo, b:blow(bows, aldo)); eq(aldo.health, h, "even a champion's")
  aldo.used = false; aldo.recruit = D.recruits.bram
  local p = b:pips(band)
  truthy(b:useAbility(aldo)); eq(p - b:pips(band), math.min(p, b:blow(aldo, band) + 1), "the sally strikes a pip harder")
  aldo.used = false; aldo.recruit = D.recruits.hesk
  aldo.health = aldo.max - 30
  local pa = b:pips(aldo)
  truthy(b:useAbility(aldo)); eq(b:pips(aldo), pa + D.abilities.rally.pips)
  b.walls[1].hp = 5
  truthy(b:repair(1)); eq(b.walls[1].hp, 5 + D.globals.board_repair)
  truthy(not b:repair(1), "once a round")
end)

test("board: foresight costs a band a round on its ladders, once a band (else a wave could never end)", function()
  local b = board(ONE)
  b.phase = "orders"; b.points = 9
  local u = b.units[1]
  u.recruit = D.recruits.dell
  local band = b:newBand("host_spearman", 4, u.wall)
  band.stage = "foot"
  local before = band.ladder or b:climbRounds(u.wall)
  truthy(b:useAbility(u)); eq(band.ladder, before + 1)
  u.used = false
  falsy(b:useAbility(u), "not twice on the same band")
end)

test("board: waves come from the host, and from wave 2 a champion may lead the strongest band", function()
  local b = board()
  b.G.board_champion_chance = 1
  b:startWave()
  for _, e in ipairs(b.enemies) do
    local listed = false
    for _, g in pairs(D.war_host) do for _, m in ipairs(g.members) do if m[1] == e.kind then listed = true end end end
    truthy(listed, e.kind .. " is not in the host")
    truthy(not e.champion, "no champion in the first wave")
  end
  b.enemies = {}; b.phase = "deploy"
  b:startWave()
  local led, biggest = nil, nil
  for _, e in ipairs(b.enemies) do
    if e.champion then led = e end
    if not biggest or e.max > biggest.max then biggest = e end
  end
  truthy(led == biggest, "the champion leads the strongest band")
end)

---------------------------------------------------------------------------
-- A run: the days between sieges (bible: Run structure)
---------------------------------------------------------------------------
local Run = require("src.run")
local function newRun(seed) return Run.new({ data = D, seed = seed or 5 }) end

test("run: a broken company's captain is carried off wounded; broken again before the wound heals, they die", function()
  local r = newRun(6)
  while r.phase == "camp" do r:endDay() end
  local b = Board.new(r:boardOptions())
  local tam; for _, u in ipairs(b.units) do if u.rid == "tam" then tam = u end end
  b:hurt(tam, b:pips(tam))
  truthy(tam.broken and tam.wounded and not tam.dead)
  b.phase = "won"
  r:afterSiege(b)
  local rt = r:recruitById("tam")
  truthy(rt, "Osric lives"); truthy(rt.wounded)
  near(rt.health, rt.max * D.globals.run_broken_survivors, 1e-9)
  while r.phase == "camp" do r:endDay() end
  local b2 = Board.new(r:boardOptions())
  local t2; for _, u in ipairs(b2.units) do if u.rid == "tam" then t2 = u end end
  truthy(t2.wounded, "the wound comes into the next siege")
  b2:hurt(t2, b2:pips(t2))
  truthy(t2.dead)
  b2.phase = "won"
  r:afterSiege(b2)
  eq(r:recruitById("tam"), nil, "Osric died of it")
end)

test("board: a company takes another as its second: their pips add up, both orders are its own, both captains share its fate", function()
  local b = board()
  local aldo, hesk
  for _, u in ipairs(b.units) do if u.rid == "aldo" then aldo = u elseif u.rid == "hesk" then hesk = u end end
  local pa, ph = b:pips(aldo), b:pips(hesk)
  truthy(b:takeSecond(aldo, hesk))
  eq(b:pips(aldo), pa + ph); eq(hesk.secondOf, aldo)
  truthy(not b:unitAt(2, 1, false), "the second's place is empty")
  falsy(b:takeSecond(aldo, b.units[2]), "one second to a company")
  b:startWave()
  b.points = 9
  aldo.health = aldo.max - 30
  local p = b:pips(aldo)
  truthy(b:useAbility(aldo, 2), "Ealhstan's rally is Garmund's company's second order")
  eq(b:pips(aldo), p + D.abilities.rally.pips)
  truthy(b:useAbility(aldo, 1), "and Garmund's shield wall its first")
  aldo.blocks = nil -- (the shields would turn this blow aside)
  b:hurt(aldo, b:pips(aldo))
  truthy(aldo.wounded and hesk.wounded, "both carried off")
  b:splitSeconds()
  truthy(hesk.broken)
end)

test("run: a recruit on a task is away for its days and comes home with its haul; companies at home rest", function()
  local r = newRun()
  r.arrival = 50
  local aldo, tam = r:recruitById("aldo"), r:recruitById("tam")
  tam.health = 40
  truthy(r:assign("aldo", "timber"))
  truthy(not r:assign("aldo", "quarry"), "already away")
  eq(#r:present(), #r.recruits - 1)
  local perDay = math.ceil(r:men(aldo) / D.tasks.timber.per_men)
  r:endDay()
  truthy(aldo.task, "still away after one of two days"); eq(r.res.wood, 0, "the haul comes home with them")
  near(tam.health, 40 + tam.max * D.globals.run_rest_heal, 1e-9)
  r:endDay()
  eq(aldo.task, nil); eq(r.res.wood, perDay * D.tasks.timber.days)
  eq(#r:present(), #r.recruits)
end)

test("run: the host comes on a day inside the window, seen run_warning_days before", function()
  for seed = 1, 12 do
    local r = newRun(seed)
    truthy(r.arrival >= r.window[1] and r.arrival <= r.window[2])
    local warnedOn
    while r.phase == "camp" do
      r:endDay()
      if r.warned and not warnedOn then warnedOn = r.day end
    end
    eq(r.arrival - warnedOn, D.globals.run_warning_days, "the warning comes exactly two days out")
    eq(r.day, r.arrival)
  end
end)

test("run: a task can find a recruit once; the warning calls everyone home with what they have so far", function()
  local r = newRun(3)
  r.arrival = 50
  truthy(r:assign("tam", "farms"))
  r:endDay(); r:endDay()
  truthy(r:recruitById("bram"), "Beorn came back with Osric")
  eq(r.res.stone, D.tasks.farms.gives.stone)
  local _, finds = r:taskHaul(r:recruitById("tam"), "farms")
  eq(finds, nil, "the farms have no one else to give")
  r:assign("tam", "farms"); r:endDay(); r:endDay()
  local n = 0
  for _, x in ipairs(r.recruits) do if x.rid == "bram" then n = n + 1 end end
  eq(n, 1, "a recruit joins only once")
  -- Away on a three-day task when the sentries see the host: home that morning, with one day's iron.
  r.arrival = r.day + 1 + D.globals.run_warning_days
  local aldo = r:recruitById("aldo")
  local iron = r.res.iron
  truthy(r:assign("aldo", "mine")); truthy(r:assign("hesk", "watchpost"))
  r:endDay()
  truthy(r.warned); eq(aldo.task, nil, "riders called Garmund home")
  eq(r.res.iron, iron + math.ceil(r:men(aldo) / D.tasks.mine.per_men), "one day's ore, nothing from the watchpost")
  truthy(not r:recruitById("sella"), "the watchpost search was cut short")
  truthy(not r:assign("aldo", "timber"), "no task that would not be back in time")
end)

test("run: rooms start as ruins; restoring one needs its folk and resources, and is remembered", function()
  local r = newRun()
  r.arrival = 50
  r.res = { wood = 100, stone = 100, iron = 100, pitch = 100 }
  truthy(not r:craft("oil_vats"), "the workshop is a ruin")
  local wood = r:restoreCost("workshop").wood -- the best Hands at home makes it cheaper
  truthy(r:restore("workshop")); eq(r.res.wood, 100 - wood)
  truthy(not r:restore("workshop"), "once")
  local n = #r.stock
  truthy(r:craft("oil_vats")); eq(#r.stock, n + 1)
  local ok, why = r:canRestore("forge")
  truthy(not ok and why:find("smith"), "the forge needs a smith")
  -- The old mine finds Hild the first time.
  truthy(r:assign("aldo", "mine")); for _ = 1, D.tasks.mine.days do r:endDay() end
  truthy(r:hasFolk("hild")); eq(r:finds("mine"), nil, "only once")
  truthy(r:restore("forge"))
  truthy(not r:craft("war_bows", "aldo"), "bows are for archers")
  truthy(r:craft("iron_spears", "aldo")); eq(r:recruitById("aldo").gear.weapon, "iron_spears")
  r.keep.health = 200
  truthy(r:craft("repair_keep")); eq(r.keep.health, 250)
  local before = r:warningDays()
  truthy(r:restore("watchtower")); eq(r:warningDays(), before + 1)
  local h = r:history()
  eq(h[1].room, "workshop"); eq(h[1].by, "You"); eq(h[2].room, "forge"); eq(h[2].by, "Hild")
end)

test("run: the barracks doubles rest, the drill yard banks drill, the infirmary saves wounded", function()
  local r = newRun(2)
  r.arrival = 50
  r.res = { wood = 100, stone = 100, iron = 100, pitch = 100 }
  r.folk = { "wenna", "corran" }
  local tam = r:recruitById("tam")
  tam.health = 20
  local slow = r:restOf(tam)
  truthy(r:restore("barracks")); near(r:restOf(tam), slow * 2, 1e-9)
  truthy(r:restore("drill_yard"))
  for _ = 1, 7 do r:endDay() end
  eq(tam.drill, D.globals.run_drill_max, "drill is banked up to the maximum")
  truthy(r:restore("infirmary"))
  r.phase = "siege"
  local b = Board.new(r:boardOptions())
  local u
  for _, x in ipairs(b.units) do if x.rid == "aldo" then u = x end end
  eq(u.drill, D.globals.run_drill_max)
  local e = b:newBand("host_axeman", 4, 1)
  local plain = Board.new(r:boardOptions()); for _, x in ipairs(plain.units) do x.drill = nil end
  local u2; for _, x in ipairs(plain.units) do if x.rid == "aldo" then u2 = x end end
  local e2 = plain:newBand("host_axeman", 4, 1)
  eq(b:blow(u, e), plain:blow(u2, e2) + 1, "drilled: an edge against every foe")
  local start = u.health
  u.health = start - 60
  b.phase = "won"
  r:afterSiege(b)
  near(r:recruitById("aldo").health, start - 60 + 60 * D.globals.run_infirmary_save, 1e-9)
  eq(r:recruitById("aldo").drill, nil, "drill is spent")
end)

test("run: the dead are remembered, and a lost fortress leaves a chronicle entry", function()
  local r = newRun(9)
  r.res = { wood = 100, stone = 100, iron = 0, pitch = 0 }
  truthy(r:restore("workshop")); truthy(r:restore("chapel"))
  while r.phase == "camp" do r:endDay() end
  r:recruitById("tam").wounded = true
  local b = Board.new(r:boardOptions())
  local tam; for _, u in ipairs(b.units) do if u.rid == "tam" then tam = u end end
  b:hurt(tam, tam.health + 1)
  b.phase = "lost"
  r:afterSiege(b)
  eq(r.phase, "lost")
  eq(r.fallen[1].name, "Osric")
  local c = r.chronicle
  truthy(c and not c.held); eq(#c.built, 2); eq(c.built[1].room, "The workshop"); eq(c.fallen[1].name, "Osric")
  local back = (loadstring or load)("return " .. U.serialize(c))()
  eq(back.built[2].room, "The hall of the fallen"); eq(back.siege, c.siege)
end)

test("run: gear gives a company an edge against every foe, and armour turns the host's edges aside", function()
  local r = newRun(8)
  r.phase = "siege"
  local plain = Board.new(r:boardOptions())
  r:recruitById("mirel").gear = { weapon = "war_bows", armour = "mail" }
  local geared = Board.new(r:boardOptions())
  local function mirel(b) for _, u in ipairs(b.units) do if u.rid == "mirel" then return u end end end
  local u1, u2 = mirel(plain), mirel(geared)
  local e1, e2 = plain:newBand("host_spearman", 5, 1), geared:newBand("host_spearman", 5, 1)
  eq(plain:blow(u1, e1), 2); eq(geared:blow(u2, e2), 2, "the spearmen are armoured")
  local a1, a2 = plain:newBand("host_axeman", 4, 1), geared:newBand("host_axeman", 4, 1)
  eq(plain:blow(u1, a1), 2); eq(geared:blow(u2, a2), 3, "the forged bows have an edge")
  plain.walls[1].hp, geared.walls[1].hp = 0, 0
  local h1, h2 = plain:newBand("war_hound", 2, 1), geared:newBand("war_hound", 2, 1)
  eq(plain:blow(h1, u1), 2, "through a breach the hounds have their edge")
  eq(geared:blow(h2, u2), 1, "mail turns it aside")
end)

test("run: a siege's losses carry over; the next siege is fiercer; three sieges win the run", function()
  local r = newRun(4)
  while r.phase == "camp" do r:endDay() end
  r:recruitById("tam").wounded = true
  local b = Board.new(r:boardOptions())
  local first = b:waveBudget(1)
  b.units[1].health = 30
  local tam
  for _, u in ipairs(b.units) do if u.rid == "tam" then tam = u end end
  b:hurt(tam, tam.health + 1)
  b.keep.health = 120
  b.phase = "won"
  r:afterSiege(b)
  eq(r.phase, "camp"); eq(r.siege, 2)
  eq(r:recruitById("aldo").health, 30); eq(r:recruitById("tam"), nil, "Osric fell")
  eq(r.keep.health, 120)
  truthy(r.arrival >= r.window[1] and r.window[1] > r.day - 1)
  while r.phase == "camp" do r:endDay() end
  local b2 = Board.new(r:boardOptions())
  near(b2:waveBudget(1), first * D.globals.run_siege_growth, 1e-9)
  b2.phase = "won"; r:afterSiege(b2)
  while r.phase == "camp" do r:endDay() end
  local b3 = Board.new(r:boardOptions())
  b3.phase = "won"; r:afterSiege(b3)
  eq(r.phase, "won")
end)

test("run: a run saved in the morning and loaded again plays on exactly as if it had never stopped", function()
  local function play(r, days)
    for _ = 1, days do
      if r.phase ~= "camp" then break end
      for _, rc in ipairs(r.recruits) do if not rc.task and rc.recruit.company then r:assign(rc.rid, "timber") end end
      for id in pairs(D.rooms) do if r:canRestore(id) then r:restore(id) end end
      r:endDay()
    end
  end
  local a = newRun(11)
  play(a, 4)
  a.threatMod[2] = 1.25 -- a sparse table keyed by siege
  local text = a:save()
  local b = assert(Run.load(text, D))
  eq(b.recruits[1].recruit, D.recruits[b.recruits[1].rid], "a recruit's sheet is joined up again")
  eq(b.threatMod[2], 1.25)
  eq(b:save(), text, "saving the loaded run gives the same save")
  play(a, 30); play(b, 30)
  eq(b:save(), a:save(), "both runs went the same way")
  local bad = Run.load("return { saveVersion = -1 }", D)
  eq(bad, nil, "an old save is refused")
end)

test("run: a working room can be upgraded once, for stone and pitch; each upgrade does what it says", function()
  local r = newRun(3)
  for res in pairs(r.res) do r.res[res] = 500 end
  falsy(r:canUpgrade("infirmary"), "not before it is restored")
  r.folk = { "wenna", "corran", "hild" }
  for _, id in ipairs({ "workshop", "forge", "barracks", "infirmary", "drill_yard", "watchtower" }) do
    r.rooms[id] = { day = 1, by = "test" }
  end
  local warn, rest = r:warningDays(), r:restOf({ max = 1000, health = 0 })
  local spears = r:recipeCost("iron_spears", r.recruits[1]).iron
  for _, id in ipairs({ "workshop", "forge", "barracks", "infirmary", "drill_yard", "watchtower" }) do
    truthy(r:upgrade(id), id); falsy(r:canUpgrade(id), id .. " only once")
  end
  eq(r:warningDays(), warn + 1, "the beacon line")
  near(r:restOf({ max = 1000, health = 0 }), rest * 1.5, 1e-6, "stoves in the barracks")
  truthy(r:recipeCost("iron_spears", r.recruits[1]).iron < spears, "the great bellows")
  r.keep.health = 100; truthy(r:craft("repair_keep")); eq(r.keep.health, 100 + D.recipes.repair_keep.makes.repair_keep * 2, "the stone yard")
  local rc = r.recruits[1]; rc.drill = 0; r:endDay(); eq(rc.drill, 2, "the sparring ring")
end)

test("run: the end of a campaign is told in a few sentences, kept in the chronicle", function()
  local r = newRun(8)
  r.fallen = { { name = "Garmund", siege = 1 }, { name = "Osric", siege = 2 } }
  r.phase = "won"
  local e = r:epitaph()
  truthy(e:find("The pass held for"), e); truthy(e:find("Garmund and Osric"), e)
  eq(r:chronicleEntry().epitaph, e)
  r.phase, r.fallen = "lost", {}
  truthy(r:epitaph():find("The keep fell on day %d+, in the first siege"), r:epitaph())
  truthy(r:epitaph():find("No name was cut into the stone"))
end)

test("board: the first siege of a campaign teaches its rules once each; later sieges do not", function()
  local r = newRun(9)
  while r.phase == "camp" do r:endDay() end
  local b = Board.new(r:boardOptions())
  local function tips()
    local n = 0
    for _, l in ipairs(b.log) do if tostring(l):find("Tip:") then n = n + 1 end end
    return n
  end
  eq(tips(), 1, "the vanguard, at once")
  b:startWave()
  if b.phase == "challenge" then b:answerChallenge(nil) end
  local after = tips()
  truthy(after >= 2, "orders, when the first round begins")
  b:endRound(); if b.phase == "orders" then b:endRound() end
  local seen = {}
  for _, l in ipairs(b.log) do if tostring(l):find("Tip:") then truthy(not seen[l], "each tip once"); seen[l] = true end end
  b.phase = "won"; r:afterSiege(b)
  while r.phase == "camp" do r:endDay() end
  local b2 = Board.new(r:boardOptions())
  for _, l in ipairs(b2.log) do falsy(tostring(l):find("Tip:"), "no tips in the second siege") end
end)

test("run: same seed and choices, same run", function()
  local function play(seed)
    local r = newRun(seed)
    r:assign("aldo", "timber"); r:assign("mirel", "pitch"); r:assign("tam", "mine")
    while r.phase == "camp" do r:endDay() end
    return ("%d|%d|%d|%d|%d"):format(r.day, r.res.wood, r.res.pitch, r.res.iron, r.arrival)
  end
  eq(play(11), play(11))
end)

test("fortress: ruins until restored; bump recruits for tasks, heaps to restore, the bed to end the day", function()
  local Game = require("src.game")
  local r = newRun(6)
  r.arrival = 50
  local g = Game.new({ data = D, mode = "fortress", seed = 6, run = r })
  local rooms = g.world.def.rooms
  local function heroes()
    local n, aldo = 0, nil
    for _, a in ipairs(g.world.actors) do if a.rid then n = n + 1; if a.rid == "aldo" then aldo = a end end end
    return n, aldo
  end
  local n, aldo = heroes()
  eq(n, #r.recruits, "everyone waits in the hall")
  eq(aldo.def.sprite, D.actors.infantry_company.sprite)
  local ws = rooms.workshop.site
  eq(g.world:terrainId(ws[1], ws[2]), "heap", "the storehouse is a ruin")
  -- Bump Garmund: a popup of tasks.
  truthy(g.mode.on_bump(g, aldo, aldo.x, aldo.y))
  local timber
  for _, o in ipairs(g.prompt.options) do if o.label == D.tasks.timber.name then timber = o end end
  truthy(timber and timber.fade and not timber.disabled)
  timber.act()
  local n2, gone = heroes()
  eq(n2, n - 1); eq(gone, nil, "Garmund has left the hall")
  -- The heap: restore the workshop once there is wood.
  truthy(g.mode.on_bump(g, nil, ws[1], ws[2]))
  truthy(g.prompt.options[1].disabled, "no wood yet")
  r.res.wood = 20
  g.mode.on_bump(g, nil, ws[1], ws[2])
  g.prompt.options[1].act()
  eq(g.world:terrainId(ws[1], ws[2]), "workbench", "the workshop is back")
  truthy(g.mode.on_bump(g, nil, ws[1], ws[2])); eq(g.prompt.title, D.rooms.workshop.name)
  -- The bed: two nights, and Garmund is back with wood and Leofgyth the herbwoman, who waits in the hall.
  local bx, by
  for y = 0, g.world.h - 1 do for x = 0, g.world.w - 1 do if g.world:terrainId(x, y) == "bed" then bx, by = x, y end end end
  for _ = 1, 2 do truthy(g.mode.on_bump(g, nil, bx, by)); g.prompt.options[1].act() end
  eq(r.day, 3); eq(select(1, heroes()), n); truthy(r:hasFolk("wenna"))
  local wenna; for _, a in ipairs(g.world.actors) do if a.folk == "wenna" then wenna = a end end
  truthy(wenna, "Leofgyth is in the fortress")
  truthy(g.mode.on_bump(g, wenna, wenna.x, wenna.y)); truthy(g.prompt.text:find("cellar"))
end)

test("fortress: when the fortress falls, you walk through the rooms you built while they burn", function()
  local Game = require("src.game")
  local r = newRun(7)
  r.res = { wood = 100, stone = 100, iron = 0, pitch = 0 }
  local g = Game.new({ data = D, mode = "fortress", seed = 7, run = r })
  r:restore("workshop"); r:restore("barracks")
  g.mode.applyRooms(g)
  r.phase = "lost"
  local p = g.mode.fall(g)
  eq(p.title, D.rooms.workshop.name)
  local fires = 0
  for _ in pairs(g.world.fire) do fires = fires + 1 end
  truthy(fires > 0, "the workshop burns")
  p = p.options[1].act(); eq(p.title, D.rooms.barracks.name)
  p = p.options[1].act(); eq(p.title, "The fortress has fallen")
  eq(p.options[1].act(), "newrun")
end)

-- The fortress in its pass: which tiles the leader can reach from their quarters. Closed doors open on a bump,
-- and the keep's stair leads to the cellar.
local function reachable(g)
  local w, def = g.world, g.world.def
  local seen, queue = {}, { { def.start[1], def.start[2] } }
  local function passable(x, y)
    local id = w:terrainId(x, y)
    return w:canEnter(g.player, x, y) or id == "door_closed"
  end
  seen[w:idx(def.start[1], def.start[2])] = true
  local head = 1
  while queue[head] do
    local x, y = queue[head][1], queue[head][2]; head = head + 1
    local nexts = {}
    for dy = -1, 1 do for dx = -1, 1 do nexts[#nexts + 1] = { x + dx, y + dy } end end
    for _, s in ipairs({ { def.stairs.down, def.stairs.down_to }, { def.stairs.up, def.stairs.up_to } }) do
      if math.max(math.abs(s[1][1] - x), math.abs(s[1][2] - y)) == 1 then nexts[#nexts + 1] = s[2] end
    end
    for _, sp in ipairs(def.keep_stair or {}) do -- each flight of the keep stair goes where it goes
      if math.max(math.abs(sp.at[1] - x), math.abs(sp.at[2] - y)) == 1 then nexts[#nexts + 1] = sp.arrive end
    end
    for _, n in ipairs(nexts) do
      local i = w:idx(n[1], n[2])
      if w:inBounds(n[1], n[2]) and not seen[i] and passable(n[1], n[2]) then seen[i] = true; queue[#queue + 1] = n end
    end
  end
  -- A tile is in reach if the leader can stand on it or next to it (to bump it).
  return function(x, y)
    for dy = -1, 1 do for dx = -1, 1 do if seen[w:idx(x + dx, y + dy)] and w:inBounds(x + dx, y + dy) then return true end end end
    return false
  end
end

local function fortressGame(seed, every)
  local Game = require("src.game")
  local r = newRun(seed)
  r.arrival = 50
  local g = Game.new({ data = D, mode = "fortress", seed = seed, run = r })
  if every then -- make every hiding place real, to test them all
    r.secrets = {}
    local i = 0
    for cid in pairs(g.world.def.secrets) do i = i + 1; r.secrets[cid] = { find = i == 1 and "eye_key" or "tally_slate" } end
    g.mode.applyRooms(g)
  end
  return g, r
end

test("the war table: five tabs hold every room, wall and keep chamber, never a hiding place; restore and upgrade from it", function()
  local g, r = fortressGame(8, true)
  local F = require("modes.fortress")
  r.res = { wood = 99, stone = 99, iron = 99, pitch = 99 }
  local rooms, walls, keep, seen = 0, 0, 0, {}
  for tab = 1, 5 do
    local p = F.warTable(g, { tab = tab })
    eq(p.layout, "wartable"); eq(p.tab, tab)
    eq(p.options[#p.options].kind, "close"); eq(p.options[#p.options].act, nil) -- the last option just steps back
    local footer = 0
    for _, o in ipairs(p.options) do
      local c = o.chamber
      if o.kind == "wall" then footer = footer + 1 end
      if o.kind == "chamber" and not seen[c.id] then
        seen[c.id] = true
        eq(c.tab, tab)
        if c.kind == "room" then rooms = rooms + 1 elseif c.kind == "wall" then walls = walls + 1
        elseif c.rect then keep = keep + 1 end
        for cid, sd in pairs(g.world.def.secrets) do -- no room or wall holds a hiding place's cache
          local q = c.rect
          truthy(not (q and c.kind ~= "place" and sd.cache[1] >= q[1] and sd.cache[1] <= q[3] and sd.cache[2] >= q[2] and sd.cache[2] <= q[4]),
            cid .. " is not on the table")
        end
      end
    end
    eq(footer, 6) -- the six walls along the foot, on every tab
  end
  eq(rooms, 8); eq(walls, 6); eq(keep, #g.world.def.keep_rooms)
  -- Choose the barracks (a ruin): the panel offers to restore it; the button restores it and keeps it chosen.
  local p = F.warTable(g, { tab = 2 })
  local i
  for k, o in ipairs(p.options) do if o.chamber and o.chamber.room == "barracks" and o.kind == "chamber" then i = k end end
  local q = p.options[i].act()
  eq(q.focus.id, "barracks"); eq(q.sel, i)
  local act
  for _, o in ipairs(q.options) do if o.kind == "action" then act = o end end
  eq(act.label, "Restore room"); truthy(act.fade, "restoring fades the screen")
  local again = act.act()
  truthy(r.rooms.barracks, "restored from the table")
  eq(again.layout, "wartable"); eq(again.focus.id, "barracks")
  -- Now restored, it offers its upgrade.
  local up
  for _, o in ipairs(again.options) do if o.kind == "action" then up = o end end
  eq(up.label, "Upgrade to level 2")
  local done = up.act()
  truthy(r.upgrades and r.upgrades.barracks, "upgraded from the table")
  for _, o in ipairs(done.options) do truthy(o.kind ~= "action", "nothing left to build in the barracks") end
  eq(done.detail.section, "FULLY UPGRADED")
  -- Short of stores: the button says so and does nothing.
  r.res = { wood = 0, stone = 0, iron = 0, pitch = 0 }
  local poor = F.warTable(g, { tab = 2, focus = "workshop" })
  for _, o in ipairs(poor.options) do if o.kind == "action" then truthy(o.disabled, "cannot restore without stores") end end
end)

test("fortress map: rooms, hall, bed and stairs in reach; every hiding place sealed until it is opened", function()
  local g, r = fortressGame(8, true)
  local def = g.world.def
  local near = reachable(g)
  for id, place in pairs(def.rooms) do
    truthy(near(place.site[1], place.site[2]), "room " .. id .. " in reach")
    if place.worker then truthy(near(place.worker[1], place.worker[2]), "worker spot of " .. id) end
    local zone = D.rooms[id].zone
    if zone then
      local z = def.zones[zone + 1]
      truthy(place.rect[2] >= z[2] and place.rect[4] <= z[3], ("room %s lies behind wall %d"):format(id, zone))
    end
  end
  for _, s in ipairs(def.hall) do truthy(near(s[1], s[2]), "hall spot") end
  for k, sp in ipairs(def.keep_stair) do
    truthy(near(sp.at[1], sp.at[2]), "the keep stair to " .. sp.name)
    eq(g.world:terrainId(sp.at[1], sp.at[2]), sp.go == "up" and "keep_stair" or "keep_stair_down")
    eq(g.world:terrainId(sp.at[1] + 1, sp.at[2]), sp.go == "up" and "keep_stair" or "keep_stair_down")
    -- bumping it goes straight there, with no popup
    local F = require("modes.fortress")
    eq(F.stairAt(g, sp.at[1] + 1, sp.at[2]), sp)
    F.takeStair(g, sp)()
    eq(g.player.x, sp.arrive[1]); eq(g.player.y, sp.arrive[2])
  end
  local tables, beds = 0, 0
  for y = 0, g.world.h - 1 do for x = 0, g.world.w - 1 do
    local id = g.world:terrainId(x, y)
    if id == "war_table" then tables = tables + 1; truthy(near(x, y), "the war table in reach") end
    if id == "bed" then beds = beds + 1; truthy(near(x, y), "the bed in reach") end
  end end
  eq(tables, 1); eq(beds, 1)
  truthy(near(def.crack[1], def.crack[2]), "the crack in the cellar")
  truthy(near(def.vault.door[1], def.vault.door[2]), "the black iron door")
  truthy(not near(def.vault.cache[1], def.vault.cache[2]), "the vault is shut")
  for cid, sd in pairs(def.secrets) do
    truthy(near(sd.tell[1], sd.tell[2]), cid .. ": its tell is in reach")
    truthy(not near(sd.cache[1], sd.cache[2]), cid .. ": sealed until opened")
  end
  for _, st in pairs(r.secrets) do st.opened = true end
  r.vault.opened = true
  g.mode.applyRooms(g)
  near = reachable(g)
  for cid, sd in pairs(def.secrets) do truthy(near(sd.cache[1], sd.cache[2]), cid .. ": open once opened") end
  truthy(near(def.vault.cache[1], def.vault.cache[2]), "the vault, once opened")
end)

test("fortress: each run deals out its hiding places the same way for the same seed, the key always among them", function()
  local function deal(seed)
    local _, r = fortressGame(seed)
    local ids, key = U.keys(r.secrets), nil
    table.sort(ids)
    for cid, st in pairs(r.secrets) do if st.find == "eye_key" then key = cid end end
    return table.concat(ids, ","), key, #ids
  end
  local a, ka, n = deal(3)
  eq(n, 5); truthy(ka, "the key is hidden somewhere")
  eq(select(1, deal(3)), a)
  local differ = false
  for seed = 4, 9 do if deal(seed) ~= a then differ = true end end
  truthy(differ, "other runs hide things elsewhere")
end)

test("fortress: open hiding places, take what they hold, unlock the vault, and take the stairs", function()
  local g, r = fortressGame(9, true)
  local def = g.world.def
  -- Loose stones: free.
  local loose = def.secrets.old_sally
  eq(g.world:terrainId(loose.tell[1], loose.tell[2]), "loose_stone")
  truthy(g.mode.on_bump(g, nil, loose.tell[1], loose.tell[2]))
  g.prompt.options[1].act()
  eq(r.day, 1); eq(g.world:terrainId(loose.tell[1], loose.tell[2]), "rubble")
  -- A bricked-up door: the rest of the day.
  local brick = def.secrets.house_cellar
  g.mode.on_bump(g, nil, brick.tell[1], brick.tell[2])
  eq(g.prompt.options[1].detail, "The rest of the day goes on it.")
  g.prompt.options[1].act()
  eq(r.day, 2); eq(g.world:terrainId(brick.tell[1], brick.tell[2]), "door_open")
  eq(g.world:terrainId(brick.opens[1][1], brick.opens[1][2]), "floor")
  -- The false bookcase looks like the others until you pull at it.
  local book = def.secrets.library_stair
  eq(D.terrain.false_bookcase.name, D.terrain.bookcase.name)
  g.mode.on_bump(g, nil, book.tell[1], book.tell[2]); g.prompt.options[1].act()
  eq(g.world:terrainId(book.tell[1], book.tell[2]), "floor")
  -- Take what a hiding place holds: the key, and stone.
  local keyAt, stoneAt
  for cid, st in pairs(r.secrets) do if st.find == "eye_key" then keyAt = def.secrets[cid] else stoneAt = stoneAt or def.secrets[cid] end end
  g.prompt = nil
  truthy(g.mode.on_bump(g, nil, def.vault.door[1], def.vault.door[2])); truthy(not g.prompt, "locked without the key")
  g.mode.on_bump(g, nil, keyAt.cache[1], keyAt.cache[2]); eq(g.prompt.title, D.finds.eye_key.name)
  truthy(r.hasKey); eq(g.world:terrainId(keyAt.cache[1], keyAt.cache[2]), "floor")
  local stone = r.res.stone
  g.mode.on_bump(g, nil, stoneAt.cache[1], stoneAt.cache[2])
  eq(r.res.stone, stone + D.finds.tally_slate.gives.stone)
  -- The vault.
  g.prompt = nil
  truthy(g.mode.on_bump(g, nil, def.vault.door[1], def.vault.door[2])); g.prompt.options[1].act()
  eq(g.world:terrainId(def.vault.door[1], def.vault.door[2]), "door_open")
  g.mode.on_bump(g, nil, def.vault.cache[1], def.vault.cache[2]); eq(g.prompt.title, D.finds.vault.name)
  eq(#r.found, 3); eq(r:chronicleEntry().secrets, 3)
  -- The stairs: a fade, then the cellar.
  g.mode.on_bump(g, nil, def.stairs.down[1], def.stairs.down[2])
  truthy(g.fade); g.fade(); g.fade = nil
  eq(g.player.x, def.stairs.down_to[1]); eq(g.mode.where(g, g.player.x, g.player.y), "The cellar")
end)

test("lost walls stay lost: the rooms behind them go with them, and the next siege starts deeper", function()
  local g, r = fortressGame(10)
  r.res = { wood = 100, stone = 100, iron = 0, pitch = 0 }
  truthy(r:restore("watchtower"))
  r:restore("chapel")
  local Board = require("src.board")
  local b = Board.new(r:boardOptions())
  b.deepest = 3 -- the host took the first and second walls
  r:afterSiege(b)
  eq(r.phase, "camp"); eq(r.lost, 2)
  truthy(not r:working("watchtower"), "the watchtower is lost with its wall")
  truthy(not r:canRestore("watchtower"))
  truthy(r:working("chapel"), "the hall of the fallen stands behind all six walls")
  g.mode.applyRooms(g)
  local ash = 0
  local z = g.world.def.zones[2]
  for y = z[2], z[3] do for x = 0, g.world.w - 1 do if g.world:terrainId(x, y) == "ash" then ash = ash + 1 end end end
  truthy(ash > 0, "ash on the ground behind the first wall")
  local def = g.world.def
  for x = def.gate[1], def.gate[2] do eq(g.world:terrainId(x, def.walls[3]), "gate", "the third wall's gate is barred") end
  local seen = reachable(g)
  local wt = def.rooms.watchtower.site
  truthy(not seen(wt[1], wt[2] + 1), "the ground behind the lost walls cannot be walked")
  local b2 = Board.new(r:boardOptions())
  eq(b2.lost, 2); truthy(b2.walls[1].lost and b2.walls[2].lost and not b2.walls[3].lost)
  for _, u in ipairs(b2.units) do truthy(u.wall >= 3, "no company stands on a lost wall") end
  truthy(b2:startWave())
  for _, e in ipairs(b2.enemies) do eq(e.wall, 3, "the host starts at the first wall still held") end
end)

test("holding a direction repeats walking and fighting; other bumps happen once", function()
  local g = newGame()
  g.world:setTerrain(3, 2, "door_locked")
  truthy(g:playerMove(1, 0, true), "walking into the locked door with the key held bumps it")
  eq(g.log[#g.log], "The door is locked.")
  settle(g)
  local log = #g.log
  truthy(not g:playerMove(1, 0, true), "holding on against it does not bump it again")
  eq(#g.log, log, "and says nothing")
  truthy(g:playerMove(1, 0), "a fresh press does")
  settle(g)
  g.world:setTerrain(2, 1, "wall")
  truthy(g:playerMove(0, -1, true), "the wall is something new: one bump"); settle(g)
  truthy(not g:playerMove(0, -1, true), "and no more while held")
  truthy(g:playerMove(0, 1, true), "but walks on open ground"); settle(g)
  eq(g.player.y, 3)
  g.world:setTerrain(2, 4, "door_closed")
  truthy(g:playerMove(0, 1, true), "and opens a closed door once"); settle(g)
  eq(g.world:terrainId(2, 4), "door_open")
  local h = g:spawn("bog_hound", 3, 3, { awake = true })
  truthy(g:playerMove(1, 0, true), "and keeps fighting")
end)

---------------------------------------------------------------------------
-- Beyond the fortress (src/expedition.lua, modes/expedition.lua)
---------------------------------------------------------------------------
local Exp = require("src.expedition")

-- A map def's rows as a grid of terrain ids, and the cells reachable from (x, y).
local function defGrid(def)
  local rows = {}
  for line in (def.rows .. "\n"):gmatch("([^\n]*)\n") do if #line > 0 then rows[#rows + 1] = line end end
  local g = { w = #rows[1], h = #rows }
  function g.at(x, y)
    if x < 0 or y < 0 or x >= g.w or y >= g.h then return nil end
    return def.legend[rows[y + 1]:sub(x + 1, x + 1)]
  end
  function g.reach(x, y)
    local seen, q, k = { [x .. "," .. y] = true }, { { x, y } }, 1
    while q[k] do
      local c = q[k]; k = k + 1
      for _, d in ipairs(U.DIRS) do
        local nx, ny = c[1] + d[1], c[2] + d[2]
        local id = g.at(nx, ny)
        if id and D.terrain[id].walkable and not seen[nx .. "," .. ny] then seen[nx .. "," .. ny] = true; q[#q + 1] = { nx, ny } end
      end
    end
    return seen
  end
  return g
end

test("beyond the gates: every screen joins all its ways out, and screens side by side agree on their edges", function()
  for _, road in ipairs({ "north", "south" }) do
    local f = Exp.DIRS[Exp.ROADS[road].forward]
    for seed = 1, 6 do
      local trip = { road = road, seed = seed * 7919, max = 0 }
      for side = -3, 3 do
        for fwd = 0, 7 do
          local sx, sy = side * math.abs(f[2]) + fwd * f[1], side * math.abs(f[1]) + fwd * f[2]
          local def = Exp.screen(trip, D.terrain, sx, sy)
          local g = defGrid(def)
          eq(g.w, Exp.W); eq(g.h, Exp.H)
          truthy(def.exits[Exp.ROADS[road].forward], "the road always goes on")
          local back = Exp.OPP[Exp.ROADS[road].forward]
          if fwd == 0 then eq(def.exits[back] ~= nil, sx == 0 and sy == 0, "only the gate's screen leads back") end
          local reach
          for d, at in pairs(def.exits) do
            local cells = Exp.gap(d, at)
            for _, c in ipairs(cells) do truthy(D.terrain[g.at(c[1], c[2])].walkable, "a gap is open ground") end
            reach = reach or g.reach(cells[1][1], cells[1][2])
            for _, c in ipairs(cells) do truthy(reach[c[1] .. "," .. c[2]], ("%s %d,%d: every way out joins the others"):format(road, sx, sy)) end
            -- The screen on the other side opens the same gap.
            local v = Exp.DIRS[d]
            eq(Exp.edge(trip, sx + v[1], sy + v[2], Exp.OPP[d]), at, "both sides of an edge agree")
          end
          for key in pairs(def.stash) do
            local x, y = key:match("(%d+),(%d+)"); x, y = tonumber(x), tonumber(y)
            local near = false
            for _, d in ipairs(U.DIRS) do if reach[(x + d[1]) .. "," .. (y + d[2])] then near = true end end
            truthy(near, "every stash can be reached")
          end
          for _, a in ipairs(def.actors) do truthy(reach[a[2] .. "," .. a[3]], "creatures stand where you can reach them") end
        end
      end
    end
  end
  -- The same trip makes the same screen; another trip makes another.
  local t1, t2 = { road = "south", seed = 11, max = 0 }, { road = "south", seed = 12, max = 0 }
  eq(Exp.screen(t1, D.terrain, 0, 2).rows, Exp.screen(t1, D.terrain, 0, 2).rows)
  truthy(Exp.screen(t1, D.terrain, 0, 2).rows ~= Exp.screen(t2, D.terrain, 0, 2).rows)
  -- With an end to the road, the last stretch leads no farther.
  local t3 = { road = "north", seed = 5, max = 3 }
  eq(Exp.edge(t3, 0, -3, "n"), nil); truthy(Exp.edge(t3, 0, -2, "n"))
end)

test("the delve: every floor joins its stairs, is the same each time it is made, and has a bottom only if set", function()
  for seed = 1, 4 do
    for depth = 1, 10 do
      local def = Exp.floor(seed * 104729, depth, D.terrain, 0)
      local g = defGrid(def)
      eq(g.at(def.up[1], def.up[2]), "stairs_up"); eq(g.at(def.down[1], def.down[2]), "stairs_down")
      local reach = g.reach(def.start[1], def.start[2])
      truthy(reach[def.down_from[1] .. "," .. def.down_from[2]], "the stair down can be reached from the stair up")
      eq(math.abs(def.down[1] - def.down_from[1]) + math.abs(def.down[2] - def.down_from[2]), 1)
      for _, a in ipairs(def.actors) do truthy(reach[a[2] .. "," .. a[3]]) end
      eq(def.rows, Exp.floor(seed * 104729, depth, D.terrain, 0).rows, "the same floor every time")
    end
  end
  local bottom = Exp.floor(3, 5, D.terrain, 5)
  eq(bottom.down, nil, "the deepest floor has no stair down")
end)

test("every tile the game draws is our own 16 px art: nothing comes from Mini Medieval", function()
  local TL = D.tiles
  local bad = {}
  local function own(t) return t.blank or (TL.sheets[t[1]] or ""):match("^art/") end
  local function walk(v, path, depth)
    if type(v) ~= "table" or depth > 6 then return end
    if type(v[1]) == "string" and TL.sheets[v[1]] then
      local shown = v.hd or v
      if not own(shown) then bad[#bad + 1] = path end
      if v.face and not own(v.face) and not (v.hd and v.hd.face ~= nil) and not v.hd then bad[#bad + 1] = path .. ".face" end
      return
    end
    for k, x in pairs(v) do if k ~= "sheets" then walk(x, path .. "." .. tostring(k), depth + 1) end end
  end
  for k, x in pairs(TL) do if k ~= "sheets" and k ~= "sprites" then walk(x, "tiles." .. k, 1) end end
  -- tiles.sprites is the 8 px look's figures: in the 16 px look a figure is drawn from tiles.people by its
  -- actor's tile, and falls back to its sprite only when it has none. So every actor needs its tile.
  -- In the fortress, recruits and folk stand as the "hero" actor with their own id as its tile.
  for id in pairs(D.recruits) do if not TL.people[id] then bad[#bad + 1] = "recruits." .. id .. " (no tile)" end end
  for id in pairs(D.folk) do if not TL.people[id] then bad[#bad + 1] = "folk." .. id .. " (no tile)" end end
  for id, a in pairs(D.actors) do
    if a.sprite and id ~= "hero" and not (a.tile and TL.people[a.tile]) then
      local t = TL.sprites[a.sprite]
      if t and not own(t.hd or t) then bad[#bad + 1] = "actors." .. id .. " (no tile; sprite " .. a.sprite .. ")" end
    end
  end
  for k, x in pairs(TL.sprites) do
    if type(x) == "table" and type(x[1]) == "string" and x.hd then walk(x, "tiles.sprites." .. k, 1) end
  end
  table.sort(bad)
  eq(#bad, 0, "still drawn from the pack: " .. table.concat(bad, ", ") .. ";")
end)

test("the new ground and things beyond the gates all have 16 px tiles", function()
  for _, id in ipairs({ "snow", "trail", "pine", "boulder", "tent", "campfire", "stash_wood", "stash_stone",
                        "stash_iron", "stash_pitch" }) do
    truthy(D.terrain[id], id); truthy(D.tiles.terrain[id] and D.tiles.terrain[id].hd, id .. " has a 16 px tile")
  end
end)

-- Put the player on the gap of side d of the current screen and walk out through it.
local function walkOut(g, d)
  local at = g.world.def.exits[d]
  truthy(at, "the screen opens " .. d)
  local c = Exp.gap(d, at)[1]
  g.world:moveActor(g.player, c[1], c[2])
  local v = Exp.DIRS[d]
  truthy(g.mode.on_bump(g, nil, c[1] + v[1], c[2] + v[2]), "walking off the edge goes on")
  truthy(g.fade); local f = g.fade; g.fade = nil; f()
end

-- Put a stash beside the player and take it.
local function takeStash(g, res, n)
  local p = g.player
  local x, y = p.x + 1, p.y
  if not g.world:inBounds(x, y) or x >= g.world.w - 1 then x = p.x - 1 end
  g.world:setTerrain(x, y, "stash_" .. res)
  g.world.def.stash[x .. "," .. y] = { res, n }
  truthy(g.mode.on_bump(g, nil, x, y)); eq(g.world:terrainId(x, y) ~= "stash_" .. res, true)
end

test("an expedition: each stretch crossed passes a watch; the haul reaches the stores when you walk home", function()
  local g, r = fortressGame(21)
  local E = require("modes.expedition")
  local home = { g.player.x, g.player.y }
  local fort = g.world
  E.leave(g, "south")
  eq(g.mode.id, "expedition"); eq(g.world.w, Exp.W); eq(g.trip.road, "south")
  eq(g.G.think_radius, D.globals.think_radius, "creatures think out here")
  takeStash(g, "wood", 5)
  eq(g.trip.carried.wood, 5); eq(r.res.wood, 0, "not in the stores yet")
  local w0 = r.watch
  walkOut(g, "s")
  eq(r.watch, w0 + 1); eq(g.trip.sy, 1)
  local screen1 = g.world
  walkOut(g, "n")
  eq(g.trip.sy, 0); eq(r.watch, w0 + 2)
  walkOut(g, "s"); eq(g.world, screen1, "a screen stays as you left it for the rest of the trip")
  walkOut(g, "n")
  walkOut(g, "n") -- back through the gate
  eq(g.mode.id, "fortress"); eq(g.world, fort); eq(g.player.x, home[1]); eq(g.player.y, home[2])
  eq(r.res.wood, 5); eq(g.trip, nil)
  eq(g.G.think_radius, g.mode.globals.think_radius)
  eq(r.day, 2, "five watches: a day and one more"); eq(r.watch, 1)
end)

test("falling out there: you wake at home the next morning with nothing you found", function()
  local g, r = fortressGame(22)
  local E = require("modes.expedition")
  local draughts = require("src.actor").countItem(g.player, "healing_draught")
  E.leave(g, "north")
  takeStash(g, "iron", 4)
  require("src.actor").addItem(g, g.player, "healing_draught", 2)
  require("src.actor").addItem(g, g.player, "greataxe", 1)
  g.player.equip.weapon = "greataxe"
  g.player.dead = true
  g:onPlayerDeath()
  truthy(g.fade); local f = g.fade; g.fade = nil; f()
  eq(g.mode.id, "fortress"); eq(r.res.iron, 0, "the haul is lost")
  eq(require("src.actor").countItem(g.player, "healing_draught"), draughts, "and so is what you picked up")
  eq(require("src.actor").countItem(g.player, "greataxe"), 0); eq(g.player.equip.weapon, "sword")
  truthy(not g.player.dead); eq(g.player.x, g.world.def.start[1]); eq(r.day, 2)
end)

test("the host comes while you are away: riders bring you home with what you carry", function()
  local g, r = fortressGame(23)
  local E = require("modes.expedition")
  r.arrival = 2
  E.leave(g, "south")
  takeStash(g, "stone", 3)
  r.watch = r.G.run_watches_per_day - 1
  walkOut(g, "s")
  eq(r.phase, "siege"); eq(g.mode.id, "fortress"); eq(r.res.stone, 3)
  truthy(g.prompt and g.prompt.title == "The host is at the walls")
end)

test("the host's advance: on the road north its soldiers go in bands, foragers by a camp, scouts elsewhere", function()
  local g = fortressGame(31)
  local E = require("modes.expedition")
  E.leave(g, "north")
  local bands, camps = 0, 0
  for k = 1, 8 do
    local w = E.screenWorld(g, 0, -k)
    if w.band then
      bands = bands + 1
      eq(w.band.kind, w.def.camp and "foragers" or "scouts")
      if w.def.camp then camps = camps + 1 end
      for _, a in ipairs(w.actors) do eq(a.band ~= nil, Exp.HOST[a.kind] == true, a.kind .. " in the band or not") end
      eq(E.bandLeft(w, w.band), w.band.n)
    end
  end
  truthy(bands > 0, "some stretches hold a band of the host")
  E.leave(g, "south") -- the south road: no bands
  for k = 1, 4 do eq(E.screenWorld(g, 0, k).band, nil) end
end)

test("breaking a band: scouts cost the host a day, foragers thin its waves; the dead carry spoils; caps hold", function()
  local g, r = fortressGame(32)
  local E = require("modes.expedition")
  local C = require("src.combat")
  local Actor = require("src.actor")
  E.leave(g, "north")
  local function band(kind, members)
    local b = { kind = kind, n = #members }
    local list = {}
    for i, id in ipairs(members) do
      local a = Actor.new(g, id, { awake = true })
      local x, y = g.player.x + i + 1, g.player.y
      for _, o in ipairs(g.world.actors) do if o ~= g.player and o.x == x and o.y == y then g.world:remove(o) end end
      g.world:setTerrain(x, y, "snow")
      g.world:add(a, x, y)
      a.band = b
      list[#list + 1] = a
    end
    g.world.band = b
    return list
  end
  local arrival, w1 = r.arrival, r.window[1]
  local scouts = band("scouts", { "host_spearman", "host_bowman" })
  C.kill(g, scouts[1], g.player)
  eq(r.arrival, arrival, "one still stands: nothing yet")
  eq(r.trip == nil, true)
  truthy((g.trip.carried.iron or 0) >= 1, "the spearman carried iron")
  C.kill(g, scouts[2], g.player)
  eq(r.arrival, arrival + 1, "the host loses a day"); eq(r.window[1], w1 + 1)
  truthy((g.trip.carried.wood or 0) >= 1, "the bowman carried arrows")
  -- The cap: two days a siege.
  for _ = 1, 2 do local s = band("scouts", { "war_hound" }); C.kill(g, s[1], g.player) end
  eq(r.arrival, arrival + r.G.run_band_delay_max, "no more than the cap")
  -- Foragers: the next siege's waves thin, told once on the war board.
  local f1 = band("foragers", { "host_axeman" }); C.kill(g, f1[1], g.player)
  eq(r.threatMod[r.siege], r.G.run_band_thin)
  local f2 = band("foragers", { "host_axeman" }); C.kill(g, f2[1], g.player)
  truthy(math.abs(r.threatMod[r.siege] - r.G.run_band_thin ^ 2) < 1e-9)
  eq(#r.siegeNotes[r.siege], 1, "one line on the board however many camps burn")
  -- A hound killed by something else carries nothing and breaks nothing for you to see; a kill not by you: no spoils.
  local before = g.trip.carried.iron
  local s = band("scouts", { "host_spearman" }); C.kill(g, s[1], nil)
  eq(g.trip.carried.iron, before, "no spoils from a body you did not make")
end)

test("the leader's experience: kept with the run through a save, and more orders on the war board", function()
  local g, r = fortressGame(33)
  eq(r:leaderOrders(), 0)
  g:gainXP(100000)
  truthy(r.hero and r.hero.level == g.player.level and g.player.level > 1, "the level is kept with the run")
  g:raiseAttribute("might")
  eq(r.hero.attr.might, g.player.attr.might)
  local want = math.min(r.G.leader_orders_max, math.floor((g.player.level - 1) / r.G.leader_orders_every))
  eq(r:leaderOrders(), want)
  local b = Board.new(r:boardOptions())
  b:beginRound()
  eq(b.points, r.G.board_order_points + want)
  -- Through a save: a new fortress game on the loaded run has the same leader.
  local loaded = assert(Run.load(r:save(), D))
  local g2 = Game.new({ data = D, mode = "fortress", seed = 33, run = loaded })
  eq(g2.player.level, g.player.level); eq(g2.player.attr.might, g.player.attr.might)
end)

-- The prologue (modes/prologue.lua), played through headlessly: each chapter's choices, in order.
local function pick(p, label)
  for _, o in ipairs(p.options) do if o.label == label then return o end end
  error("no option '" .. label .. "' in '" .. tostring(p.title) .. "'", 2)
end
local function choose(p, label) local o = pick(p, label); return o.act and o.act() end
local function takePrompt(g) local p = g.prompt; g.prompt = nil; return p end
local function runFade(g) truthy(g.fade, "a fade to the next chapter"); local f = g.fade; g.fade = nil; f() end
local function npc(g, id) for _, a in ipairs(g.world.actors) do if a.npc == id and not a.dead then return a end end end

-- Hunlaf's game (maps/tabletop.lua, modes/prologue.lua tableOptions) teaches the war board: as he sets it up, with
-- the vanguard bare, it nearly always falls; with the spears moved to the vanguard and the orders given, it holds.
test("the prologue: Hunlaf's game of siege teaches the vanguard and the orders", function()
  local P = require("modes.prologue")
  local g = Game.new({ data = D, mode = "prologue", seed = 41 })
  local function play(seed, fix, orders)
    local o = P.tableOptions(g)
    o.data, o.seed = D, seed
    local b = Board.new(o)
    if fix then truthy(b:move(b:unitAt(1, 3, false), 1, 1, false)) end
    for _ = 1, 400 do
      if b.phase == "deploy" then b:startWave()
      elseif b.phase == "event" then b:choose(1)
      elseif b.phase == "orders" then
        if orders then for _, u in ipairs(b.units) do if u.recruit.ability then b:useAbility(u) end end end
        if b.phase == "orders" then b:endRound() end
      else break end
    end
    return b.phase
  end
  eq(play(1), play(1), "the same game twice")
  local asSet, fixed = 0, 0
  for seed = 1, 20 do
    if play(seed) == "won" then asSet = asSet + 1 end
    if play(seed, true, true) == "won" then fixed = fixed + 1 end
  end
  truthy(asSet <= 6, "as Hunlaf sets it up, it falls (" .. asSet .. " of 20 held)")
  truthy(fixed >= 18, "with the vanguard held and the orders given, it holds (" .. fixed .. " of 20)")
  for id, r in pairs(D.recruits) do
    if r.toy then truthy(id:find("^toy_"), id .. ": a peg's id starts toy_"); falsy(r.story, id .. ": a peg has no story") end
  end
end)

-- The playtest bridge (src/playtest.lua): commands in as text, through the same handlers as the keyboard;
-- the state out as text an agent can play from.
test("playtest: commands become key presses, and the state reads as text", function()
  local PT = require("src.playtest")
  PT.queue = {}
  PT.push("s 3; e\nchoose 2;type Wiglaf; enter; key a; nonsense")
  local keys = {}
  for _, c in ipairs(PT.queue) do keys[#keys + 1] = c.kind == "key" and c.key or (c.kind .. ":" .. (c.text or "")) end
  eq(table.concat(keys, " ", 1, 8), "down down down right 2 type:Wiglaf return a")
  eq(PT.queue[9].kind, "note", "an unknown command answers with the list of commands")
  -- Run the queue through a pretend main.lua: one step a frame, and the state when it has all run.
  PT.queue, PT.on = {}, true
  PT.push("s 2; wait")
  local pressed, out = {}, nil
  local P = require("modes.prologue")
  P.pendingName = "Wiglaf"
  local g = Game.new({ data = D, mode = "prologue", seed = 41 })
  g.prompt = nil
  local ctx = { game = g, ui = {}, R = require("src.rules"), busy = function() return false end,
    key = function(k) pressed[#pressed + 1] = k end, text = function() end }
  local emit = PT.emit
  PT.emit = function(s) out = s end
  for _ = 1, 5 do PT.update(ctx) end
  PT.emit, PT.on = emit, false
  eq(table.concat(pressed, " "), "down down space")
  truthy(out and out:find("GOAL: Get up", 1, true), "the goal: the captain comes to slumped at a table")
  truthy(out:find("YOU: Wiglaf at x=2 y=6", 1, true), "where the captain sits")
  truthy(out:find("@", 1, true) and out:find("Eadwig", 1, true), "a map; Eadwig stands over him")
end)

test("playtest fixes: names, possessives, popups and the war board as text", function()
  local B = require("src.board")
  eq(B.tidy("The green bows's archer company breaks."), "The green bows' archer company breaks.")
  eq(B.tidy("a foothold on the the outer wall"), "a foothold on the outer wall")
  eq(B.tidy("Beorn's men"), "Beorn's men")
  local A = require("src.actor")
  eq(A.displayName({ name = "Garmund" }, true), "Garmund")
  eq(A.displayName({ name = "clan spearman" }, true), "The clan spearman")
  local PT = require("src.playtest")
  PT.queue, PT.on, PT.pending = {}, true, true
  PT.push("s 2; wait")
  local pressed, out = {}, nil
  local ctx = { ui = { overlay = "prompt", prompt = { p = { title = "T", text = "x", options = { { label = "a" } } } } },
    busy = function() return false end, key = function(k) pressed[#pressed + 1] = k end, text = function() end }
  local emit = PT.emit; PT.emit = function(t) out = t end
  for _ = 1, 4 do PT.update(ctx) end
  PT.emit, PT.on = emit, false
  eq(#pressed, 0, "no arrow or Space reaches a popup")
  truthy(out and out:find("A popup is open", 1, true))
  local b = B.new({ data = D, map = "tabletop" })
  local lines = {}
  PT.boardState(b, { bw = 1, bs = 1 }, function(l) lines[#lines + 1] = l end)
  local t = table.concat(lines, "\n")
  truthy(t:find("KEEP: ", 1, true) and t:find("WALL 1, Outer wall", 1, true) and t:find("vanguard", 1, true), t)
end)

test("playtest: --playtest-dir puts the bridge's files in any folder, and every answer is numbered", function()
  local PT = require("src.playtest")
  local dir = love.filesystem.getSaveDirectory() .. "/pt_dir_test"
  love.filesystem.createDirectory("pt_dir_test")
  local saved = { dir = PT.dir, on = PT.on, pending = PT.pending, seq = PT.seq, queue = PT.queue }
  PT.dir, PT.seq, PT.queue = dir, 0, {}
  local f = io.open(dir .. "/playtest_in.txt", "wb"); f:write("stale"); f:close()
  PT.start()
  eq(io.open(dir .. "/playtest_in.txt", "rb"), nil, "old commands are cleared at start")
  local r = io.open(dir .. "/playtest_ready.txt", "rb"); truthy(r, "a ready file"); truthy(r:read("*a"):find("READY " .. dir, 1, true)); r:close()
  f = io.open(dir .. "/playtest_in.txt", "wb"); f:write("wait"); f:close()
  local ctx = { busy = function() return false end, key = function() end, text = function() end,
    ui = {}, game = Game.new({ data = D, mode = "dungeon", seed = 3 }), R = require("src.rules") }
  local print0 = print; print = function() end
  for _ = 1, 4 do PT.update(ctx) end
  PT.emit("again")
  print = print0
  eq(io.open(dir .. "/playtest_in.txt", "rb"), nil, "commands are read and removed")
  local o = io.open(dir .. "/playtest_out.txt", "rb"); local out = o:read("*a"); o:close()
  eq(out, "SEQ 1\nagain", "the answer is in the folder, numbered")
  for _, n in ipairs({ "playtest_out.txt", "playtest_ready.txt" }) do os.remove(dir .. "/" .. n) end
  love.filesystem.remove("pt_dir_test")
  PT.dir, PT.on, PT.pending, PT.seq, PT.queue = saved.dir, saved.on, saved.pending, saved.seq, saved.queue
end)

test("the prologue: five chapters, each a choice, and what they hand the campaign", function()
  local P = require("modes.prologue")
  local C = require("src.combat")
  P.pendingName = "Wiglaf"
  local g = Game.new({ data = D, mode = "prologue", seed = 41 })
  eq(g.pro.name, "Wiglaf"); eq(g.pro.ch, 1)
  eq(g.prompt, nil, "no card of explanation: the inn opens in the dark")
  local function frames(n) for _ = 1, n do g.frame = g.frame + 1; g.mode.on_frame(g) end end
  -- I. The inn. A line in the dark, no interface, the captain slumped over the table (captain_slumped).
  eq(g.pro.open.stage, "dark", "the opening plays"); truthy(g.mode.hudHidden(g), "no interface")
  local c = g.mode.curtain(g); eq(c.dark, 1); truthy(c.line:find("bleeding on my floor", 1, true))
  eq(g.mode.figure(g, g.player), "captain_slumped")
  truthy(g.player.health < require("src.rules").maxHealth(g, g.player), "the blood is his")
  frames(145); truthy(g.mode.curtain(g).lineAlpha > 0.9, "the line comes up in the dark"); eq(g.mode.curtain(g).dark, 1)
  frames(290); eq(g.pro.open.stage, "slumped", "the inn fades in"); truthy(g.mode.hudHidden(g), "still no interface")
  local k = npc(g, "innkeeper")
  local spots = g.world.def.spots
  eq(k.x, spots.innkeeper_open[1]); eq(k.y, spots.innkeeper_open[2], "Eadwig stands over him")
  -- The first step stands him up; it doesn't move him. Eadwig goes back to his door.
  truthy(g.mode.on_move(g, 1, 0)); eq(g.player.x, g.world.def.start[1])
  falsy(g.mode.hudHidden(g), "the interface comes with him"); eq(g.mode.figure(g, g.player), nil)
  eq(g.pro.goal, "Leave the inn by the road south.")
  frames(400)
  eq(g.world:actorAt(spots.innkeeper[1], spots.innkeeper[2]), k, "Eadwig walks back to stand by the door")
  -- Any key cuts the dark short (a second game).
  local g2 = Game.new({ data = D, mode = "prologue", seed = 42 })
  truthy(g2.mode.on_key(g2, "return")); eq(g2.pro.open.stage, "slumped"); truthy(g2.mode.hudHidden(g2), "slumped still")
  -- Overheard: the two at the near table disagree about the fortress.
  g.world:moveActor(g.player, 13, 6)
  frames(600)
  local heard = table.concat(g.log, "\n")
  truthy(heard:find("six years", 1, true) and heard:find("Six months", 1, true), "they contradict each other")
  -- Cuthred carried the captain's shield, and asks about the ford.
  local cu = npc(g, "drunk")
  truthy(g.mode.on_bump(g, cu, cu.x, cu.y))
  local cp = takePrompt(g)
  truthy(cp.text:find("Captain Wiglaf", 1, true), "he knows the captain")
  local ford = choose(cp, "You've mistaken me")
  truthy(ford.text:find("the ford", 1, true), "where did you go?")
  choose(ford, "Say nothing"); eq(g.pro.f.cuthred, "silent"); truthy(npc(g, "drunk"), "he stays")
  truthy(g.pro.f.heardTell and g.log[#g.log]:find("front foot", 1, true), "silence gets you Garmund's tell")
  -- Hunlaf's game of siege: the war board in miniature.
  local h = npc(g, "hunlaf")
  truthy(g.mode.on_bump(g, h, h.x, h.y))
  eq(choose(takePrompt(g), "Take the walls"), "tabletop")
  truthy(g.mode.on_bump(g, nil, spots.game[1], spots.game[2]), "the board on the table opens it too"); takePrompt(g)
  P.afterTable(g, true); truthy(takePrompt(g).text:find("Keep it", 1, true)); eq(g.pro.f.board, "won")
  -- Eadwig: the logs are a scene, not a chore; then he won't take your money.
  truthy(g.mode.on_bump(g, k, k.x, k.y))
  local logs = choose(takePrompt(g), "I'll work it off")
  truthy(g.pro.f.agreed); eq(g.pro.f.worked, "wood")
  truthy(logs.text:find("one-handed", 1, true), "an hour with the axe, told")
  local keep = choose(logs, "Go on")
  truthy(keep.text:find("Keep it. You'll need it on the road.", 1, true), "he won't take it")
  choose(keep, "Go on")
  eq(g.pro.f.paid, "wood"); truthy(g.pro.f.kept); eq(g.player.gold, 9, "the nine pennies are still yours")
  -- Up the stair to the lodgings and back: each floor as it was left; nothing up there is needed.
  local down = g.world
  truthy(g.mode.on_bump(g, nil, 19, 2)); runFade(g)
  eq(g.world.def.floor, "up"); eq(g.player.x, 19); eq(g.player.y, 3)
  local hb = npc(g, "daughter"); truthy(hb and hb.name == "Hildeburh", "Eadwig's daughter, baking")
  truthy(g.mode.on_bump(g, hb, hb.x, hb.y)); truthy(g.pro.f.bread)
  truthy(g.mode.on_bump(g, nil, 19, 2)); runFade(g)
  eq(g.world, down, "the same taproom"); eq(npc(g, "innkeeper"), k)
  local ex = g.world.def.exit[1]
  g.world:moveActor(g.player, ex[1], ex[2]); g.mode.on_tick(g)
  local road = takePrompt(g)
  truthy(road.text:find("he wouldn't let you pay", 1, true))
  choose(road, "Walk on"); runFade(g)
  eq(g.pro.ch, 2); eq(g.pro.f.inn, "paid")
  -- The road south is walked, not skipped: the wood below the inn, then the crossroads, then the ambush.
  eq(g.pro.leg, "prologue_woods")
  local function walkTo(x, y) g.world:moveActor(g.player, x, y); g.mode.on_tick(g) end
  walkTo(13, 7); truthy(g.pro.f.tracks, "hoofprints read by walking over them")
  truthy(g.mode.on_bump(g, nil, 16, 10)); choose(takePrompt(g), "Add a stone"); truthy(g.pro.f.cairn)
  walkTo(13, 17); runFade(g)
  eq(g.pro.leg, "prologue_crossroads")
  walkTo(13, 4); walkTo(13, 5)
  truthy(table.concat(g.log, "\n"):find("You don't look at it", 1, true), "the gallows, seen in passing")
  truthy(g.mode.on_bump(g, nil, 11, 5)); truthy(g.pro.f.gallows, "the gallows")
  local mo = npc(g, "mother"); truthy(g.mode.on_bump(g, mo, mo.x, mo.y))
  choose(takePrompt(g), "Give the boy Hildeburh's bread"); truthy(g.pro.f.gaveBread, "Hildeburh's loaf, given away")
  walkTo(13, 14); truthy(table.concat(g.log, "\n"):find("horse screaming", 1, true), "you hear it first")
  walkTo(13, 17); runFade(g)
  eq(g.pro.leg, "prologue_road")
  -- II. The Graven road: the ambush. The thin ice takes anyone shoved onto it.
  local out = {}
  for _, a in ipairs(g.world.actors) do if a.outrider then out[#out + 1] = a end end
  eq(#out, 3)
  g.world:moveActor(g.player, 13, 7); g.mode.on_tick(g)
  choose(takePrompt(g), "Help her")
  truthy(g.pro.f.helped)
  local a = out[1]
  g.world:moveActor(a, 20, 11)
  eq(g.world:terrainId(20, 11), "ice")
  require("src.status").add(g, a, "stunned", 0.5)
  g.mode.on_tick(g)
  truthy(a.dead, "through the ice"); eq(g.world:terrainId(20, 11), "water")
  C.kill(g, out[2], g.player); C.kill(g, out[3], g.player)
  g.mode.on_tick(g)
  local why = choose(takePrompt(g), "Why me?")
  truthy(g.pro.f.rider)
  choose(why, "Take her north"); runFade(g)
  eq(g.pro.ch, 3); truthy(npc(g, "freawyn"), "Freawyn comes with you")
  -- The crossroads again, going north: NORTH can be cut back into the post.
  eq(g.pro.leg, "prologue_crossroads_north")
  truthy(g.mode.on_bump(g, nil, 15, 5)); choose(takePrompt(g), "Cut NORTH back into the post"); truthy(g.pro.f.carved)
  walkTo(13, 0); runFade(g)
  -- The north track: she talks as you walk (a winding trail); the stream, by the ice or the stones.
  eq(g.pro.leg, "prologue_track")
  local function walkPath(pts) -- step along straight lines, a tile a tick, answering "Nothing. I ran." if asked
    for k = 2, #pts do
      local x, y = g.player.x, g.player.y
      local tx, ty = pts[k][1], pts[k][2]
      while x ~= tx or y ~= ty do
        x = x + (tx > x and 1 or tx < x and -1 or 0); y = y + (ty > y and 1 or ty < y and -1 or 0)
        walkTo(x, y)
        if g.prompt and g.prompt.title == "Freawyn" and pick(g.prompt, "Nothing. I ran.") then choose(takePrompt(g), "Nothing. I ran.") end
        if g.prompt then return end
      end
    end
  end
  walkPath({ { 13, 16 }, { 13, 13 }, { 3, 13 }, { 3, 5 }, { 25, 5 }, { 25, 1 } })
  local heardT = table.concat(g.log, "\n")
  truthy(heardT:find("Because they'll stay", 1, true), "she talks as you walk")
  truthy(heardT:find("hoofprints below the inn", 1, true), "she remembers what you read")
  truthy(heardT:find("not yours. His", 1, true) or heardT:find("Not yours. His", 1, true), "all of it, on the way")
  eq(g.pro.f.crossed, "ice"); truthy(heardT:find("look down", 1, true))
  walkTo(25, 0); runFade(g)
  eq(g.pro.leg, "prologue_blizzard")
  walkPath({ { 13, 16 }, { 13, 14 }, { 25, 14 }, { 25, 9 } })
  choose(takePrompt(g), "Carry her"); eq(npc(g, "freawyn"), nil, "on your back")
  walkPath({ { 25, 9 }, { 4, 9 }, { 4, 3 }, { 13, 3 }, { 13, 1 } })
  truthy(table.concat(g.log, "\n"):find("Don't, though", 1, true), "what she says when carried")
  walkTo(13, 0); runFade(g)
  eq(g.pro.leg, "prologue_croft"); truthy(npc(g, "freawyn"), "on her feet again at the croft")
  takePrompt(g)
  -- III. The croft: wood, the hearth, the ford, and the night (slip away, this time).
  local woods = {}
  for y = 0, g.world.h - 1 do for x = 0, g.world.w - 1 do
    if g.world:terrainId(x, y) == "stash_wood" then woods[#woods + 1] = { x, y } end
  end end
  truthy(#woods >= 3)
  truthy(g.mode.on_bump(g, nil, 10, 5))
  local dry = takePrompt(g); eq(dry.title, "Nothing dry"); truthy(pick(dry, "Burn her bow"), "her bow is the one dry thing")
  choose(dry, "Find dead wood outside"); eq(g.pro.f.bowBurned, nil)
  for i = 1, 3 do g.mode.on_bump(g, nil, woods[i][1], woods[i][2]) end
  truthy(g.mode.on_bump(g, nil, 10, 5)); eq(g.world:terrainId(10, 5), "campfire")
  -- The ford is played on the war board, and it breaks however well it goes.
  eq(choose(choose(takePrompt(g), "The ford"), "I ran"), "ford"); eq(g.pro.f.fordSaid, "ran")
  local fb = Board.new(P.fordOptions(g))
  eq(#fb.units, 3, "your riders, Garmund's spears, Cuthred's file"); eq(fb.label, "The ford, eleven years ago")
  local function fbSaid(t) return table.concat(fb.log, "\n"):find(t, 1, true) end
  local named = {}; for _, u in ipairs(fb.units) do named[u.name] = true end
  truthy(named["Garmund, aged twenty"] and named["Cuthred's file"])
  fb:startWave()
  for _ = 1, 200 do
    if fb.phase == "lost" or fb.phase == "won" then break end
    if fb.phase == "event" then fb:choose(1) elseif fb.phase == "challenge" then fb:answerChallenge(nil)
    elseif fb.phase == "orders" then
      for _, u in ipairs(fb.units) do if fb.phase == "orders" then fb:useAbility(u, 1) end end
      if fb.phase == "orders" then fb:endRound() end
    else fb:startWave() end
  end
  eq(fb.phase, "lost", "the line breaks"); truthy(fb.round <= g.G.prologue_ford_rounds + 1)
  truthy(fbSaid("Show me, then") and fbSaid("first light"), "Freawyn tells it as you play it, after your answer")
  truthy(fbSaid("The fire cracks"), "and goes quiet before it breaks")
  truthy(table.concat(fb.log, "\n"):find("you run", 1, true))
  local p = P.afterFord(g)
  truthy(p.text:find("Not today", 1, true))
  g.pro.f.fordKilled = 0; eq(P.fordSaved(g), "Twenty")
  g.pro.f.fordKilled = 9; eq(P.fordSaved(g), "Sixty", "more held, more saved, up to sixty")
  g.pro.f.fordKilled = nil
  p = choose(p, "Go on")
  p = choose(p, "Slip away south while she sleeps")
  eq(g.pro.f.stayed, false)
  -- The hidden ending is one choice away: keep walking. (Here, go back.)
  local away = pick(p, "Keep walking"); truthy(away, "the road south goes on")
  local south = away.act()
  eq(pick(south, "The end").act(), "ran_south", "keep walking: the prologue ends, and the title remembers")
  g.pro.f.ran = nil
  p = choose(p, "Go back before she wakes")
  choose(p, "Go on"); runFade(g)
  eq(g.pro.ch, 4)
  -- IV. The camp: beat Garmund, spare him; the news.
  local gm = npc(g, "garmund")
  truthy(g.mode.on_bump(g, gm, gm.x, gm.y))
  -- The duel: read his honest tells and answer them, and see through the ford lines (always a lie).
  local Dd = D.duels
  local p4 = choose(takePrompt(g), "Fight him")
  eq(gm.faction, "neutral", "a duel in words and choices, not a brawl")
  local function answerTo(m) for k, mv in pairs(Dd.moves) do if mv.beats == m then return k end end end
  for _ = 1, 40 do
    if p4.title ~= "Garmund, the duel" then break end
    local said
    for m, lines in pairs(Dd.garmund.tells) do for _, l in ipairs(lines) do if p4.text:find(l, 1, true) then said = m end end end
    for _, f in ipairs(Dd.garmund.ford) do
      if p4.text:find(f.text, 1, true) then said = answerTo(answerTo(f.looks)) end -- the move he really makes
    end
    truthy(said, "every exchange gives something away: " .. p4.text)
    p4 = choose(p4, Dd.moves[answerTo(said)].text)
  end
  eq(p4.title, "Garmund yields", "a player who reads him wins")
  eq(g.pro.f.duel, "won")
  local spared = choose(p4, "Spare him")
  eq(g.pro.f.spared, true); eq(gm.faction, "neutral")
  local newsP = choose(spared, "Go on")
  choose(newsP, "Then it's mine to finish"); runFade(g); eq(g.pro.f.took, "finish")
  eq(g.pro.ch, 5)
  -- V. The gate: Ealhstan, the letter, and the crisis (burn it); then the outer wall.
  local eh = npc(g, "ealhstan")
  truthy(g.mode.on_bump(g, eh, eh.x, eh.y))
  local test = takePrompt(g); truthy(test.text:find("outer end", 1, true), "Ealhstan tests you")
  local letter = choose(choose(test, "The strongest spears"), "Turn to Freawyn"); truthy(g.pro.f.ealhstan)
  local rb = choose(letter, "Look at it")
  local burned = choose(rb, "Burn it")
  eq(choose(burned, "To the wall"), "prologue_siege")
  local res = P.results(g)
  eq(res.inn, "paid"); eq(res.helped, true); eq(res.stayed, false); eq(res.spared, true)
  eq(res.cuthred, "silent"); eq(res.board, "won"); eq(res.kept, true)
  eq(res.burned, true); eq(res.read, false)
  -- The outer wall: one wave, the four captains, held orders (the order burned); the campaign's map untouched.
  local r = Run.new({ data = D, seed = 41 })
  local o = P.boardOptions(g, r)
  eq(o.def.waves, 1); eq(#o.units, 5, "four and Cuthred, who came north"); eq(o.hesitant, true)
  truthy(r.def.waves > 1, "the campaign's own sieges keep their waves")
  local b = Board.new(o)
  eq(b.hesitant, true)
end)

test("the prologue's A+ moments off the main path: the pennies, the hand, the carrying, the bow", function()
  local P = require("modes.prologue")
  P.pendingName = "Wiglaf"
  local g = Game.new({ data = D, mode = "prologue", seed = 41 })
  P.go(g, 2); runFade(g); g.prompt = nil
  eq(g.pro.leg, "prologue_woods")
  P.nextLeg(g); runFade(g); g.prompt = nil
  eq(g.pro.leg, "prologue_crossroads")
  g.player.gold = 9
  local mo = npc(g, "mother"); truthy(g.mode.on_bump(g, mo, mo.x, mo.y))
  choose(takePrompt(g), "Give her Eadwig's nine pennies")
  truthy(g.pro.f.gavePennies); eq(g.player.gold, 0)
  P.nextLeg(g); runFade(g); g.prompt = nil
  local might = g.player.attr.might
  g.world:moveActor(g.player, 13, 7); g.mode.on_tick(g)
  choose(takePrompt(g), "Help her")
  truthy(g.player.attr.might < might, "the off hand"); eq(g.pro.handMight, might)
  g.pro.f.helped, g.pro.f.rider = true, true
  P.go(g, 3); runFade(g); g.prompt = nil
  eq(g.player.attr.might, might, "bound up again"); eq(g.pro.handMight, nil)
  eq(g.pro.leg, "prologue_crossroads_north")
  P.nextLeg(g); runFade(g); g.prompt = nil
  P.nextLeg(g); runFade(g); g.prompt = nil
  eq(g.pro.leg, "prologue_blizzard")
  g.pro.f.carried = true
  eq(g.mode.on_move(g, 0, -1), true, "a step spent shifting her")
  eq(g.mode.on_move(g, 0, -1), false, "a step taken")
  P.nextLeg(g); runFade(g); g.prompt = nil
  eq(g.pro.leg, "prologue_croft")
  truthy(g.mode.on_bump(g, nil, 10, 5))
  local fire = choose(takePrompt(g), "Burn her bow")
  truthy(g.pro.f.bowBurned); eq(g.world:terrainId(10, 5), "campfire"); truthy(fire, "then the fireside")
end)

test("the prologue's secrets: Hunlaf's sally port, the drover's grain, Cuthred at the gate, a lost duel", function()
  local P = require("modes.prologue")
  local Fortress = require("modes.fortress")
  -- Beat Hunlaf and he names the old sally port; a run that heard him always has it.
  P.pendingName = "Wiglaf"
  local g = Game.new({ data = D, mode = "prologue", seed = 41 })
  P.afterTable(g, true)
  truthy(g.prompt.text:find("sally port", 1, true))
  local r = Run.new({ data = D, seed = 77 }); r.prologue = { board = "won", heard = { grain = true } }
  local fg = { run = r, world = { def = require("maps.fortress") } }
  Fortress.dealSecrets(fg)
  truthy(r.secrets.old_sally, "the sally port is real")
  -- The drover's line, overheard, is a clue on day 1.
  local said
  fg.msg = function(_, m) said = m end
  Fortress.grainLine(fg)
  truthy(said and said:find("Six months", 1, true))
  -- Cuthred, sent home, walks north and asks again at the gate.
  g.pro.f.cuthred = "sent"
  P.go(g, 5); if g.fade then local f = g.fade; g.fade = nil; f() end
  local c; for _, a in ipairs(g.world.actors) do if a.npc == "cuthred_gate" then c = a end end
  truthy(c, "Cuthred at the gate")
  truthy(g.mode.on_bump(g, c, c.x, c.y))
  local q = g.prompt; g.prompt = nil
  truthy(q.text:find("Where did you go?", 1, true))
  truthy(pick(q, "I ran").act().text:find("So did I", 1, true))
  -- Cuthred, kept, stands on the outer wall; beside Garmund, the ford's bond makes both strike harder.
  local rb = Run.new({ data = D, seed = 41 })
  local ob = P.boardOptions(g, rb)
  truthy(ob.bonds and ob.bonds[1].b == "cuthred", "the ford's bond")
  local bb = Board.new(ob)
  local gu, cu2; for _, u in ipairs(bb.units) do if u.rid == "cuthred" then cu2 = u elseif u.name == "Garmund" then gu = u end end
  truthy(gu and cu2, "both on the board")
  bb:move(cu2, gu.wall, gu.slot + 1, gu.field or false)
  truthy(bb:bondMult(gu) > 1 and bb:bondMult(cu2) > 1, "side by side, both strike harder")
  bb:move(cu2, gu.wall + 1, 2, false)
  eq(bb:bondMult(gu), 1, "apart, nothing")
  -- A lost duel: half Garmund's men, a heavier wave.
  local r2 = Run.new({ data = D, seed = 41 })
  local won = P.boardOptions(g, r2).threat_mult
  g.pro.f.duel = "lost"
  truthy(P.boardOptions(g, Run.new({ data = D, seed = 41 })).threat_mult > won)
end)

test("Freawyn keeps roster 32 for her portrait, and nobody else has it", function()
  local TL = D.tiles
  eq(TL.rosterNamed.mirel, "32")
  for _, r in ipairs(TL.residents) do truthy(r ~= "resident32", "not a resident's face as well") end
  for id, num in pairs(TL.rosterNamed) do if id ~= "mirel" then truthy(num ~= "32", id .. " has another figure") end end
end)

test("the prologue's people wear their figures in the captain's style (art/people32), each on disk", function()
  local TL = D.tiles
  for id, file in pairs(TL.drawn32) do
    local t = TL.people[id] and TL.people[id].hd32
    truthy(t and t[1] == "p32_" .. file and t.layout == "roster", id .. " wears " .. file)
    truthy(t.classic, id .. " walks as the captain does")
    truthy(love.filesystem.getInfo("tools/atlas_src/people/eight/" .. file .. ".png"), file .. "'s sheet from SCYLD-Eight")
    truthy(love.filesystem.getInfo("art/people32/" .. file .. ".png"), file .. ".png on disk")
  end
  for _, id in ipairs({ "mirel", "aldo", "tam", "hesk", "cuthred", "eadwig", "hunlaf", "hildeburh" }) do
    truthy(TL.drawn32[id], id .. " has a cut figure")
  end
end)

test("the crowd: 32 people on disk, sorted into folk, the keep and the host; the fortress's folk each once", function()
  local TL, crowd = D.tiles, require("data.crowd")
  eq(#crowd, 32)
  for _, e in ipairs(crowd) do
    truthy(love.filesystem.getInfo(e.sprite), e.sprite)
    local t = TL.people["crowd_" .. e.id]
    truthy(t and t.hd32 and t.hd32.layout == "crowd", e.id .. " is a figure")
  end
  eq(#TL.crowd.Villagers, 12); eq(#TL.crowd.Keep, 10); eq(#TL.crowd.Host, 10); eq(#TL.crowd.children, 4)
  local seen = {}
  for _, key in ipairs(TL.fortressFolk) do truthy(not seen[key], key .. " once"); seen[key] = true end
  eq(#TL.fortressFolk, 22, "the keep's soldiers and the valley's folk, not the host")
end)

test("the inn's nameless wear the crowd", function()
  local Game = require("src.game")
  local g = Game.new({ data = D, mode = "prologue", seed = 41 })
  for _, id in ipairs({ "carter", "traveller", "drover", "opponent" }) do
    local a = npc(g, id)
    truthy(a and a.def.tile:match("^crowd_"), id .. " from the crowd")
  end
end)

test("carrying Freawyn through the blizzard, the captain wears the two of them, and only then", function()
  local P = require("modes.prologue")
  truthy(love.filesystem.getInfo("art/hero/captain_carry32.png"), "the carry sheet on disk")
  truthy(D.tiles.people.captain_carry and D.tiles.people.captain_carry.hd32.hero, "a four-way figure")
  local player, other = { is_player = true }, {}
  local g = { pro = { leg = "prologue_blizzard", f = { carried = true } } }
  eq(P.figure(g, player), "captain_carry")
  eq(P.figure(g, other), nil, "nobody else")
  g.pro.f.carried = false
  eq(P.figure(g, player), nil, "leaning on you, he is himself")
  g.pro.f.carried, g.pro.leg = true, "prologue_croft"
  eq(P.figure(g, player), nil, "set down at the croft")
end)

test("the roster pool: 73 people, each with a 32 px sheet and a painted portrait on disk", function()
  local pool = require("data.roster")
  eq(#pool, 73)
  local seen = {}
  for _, e in ipairs(pool) do
    truthy(not seen[e.id], e.id .. " once"); seen[e.id] = true
    truthy(love.filesystem.getInfo(e.sprite), e.sprite)
    truthy(love.filesystem.getInfo(e.portrait), e.portrait)
    truthy(D.tiles.rosterById[e.id] == e, e.id .. " indexed")
  end
  eq(D.tiles.rosterById["48"].name, "Eadburh", "the game's names win over the sheets'")
end)

test("the outer wall is earned: ending rounds only loses it, the vanguard and the orders hold it", function()
  local Run = require("src.run")
  local P = require("modes.prologue")
  local function play(b, smart)
    for _ = 1, 3000 do
      if b.phase == "won" or b.phase == "lost" then return b.phase == "won" end
      if b.phase == "deploy" then
        if smart then -- as the tip says: fighting companies at the ladders, archers further in
          local fw = b.lost + 1
          local ms, rs, want = {}, {}, {}
          for _, u in ipairs(b.units) do if Board.isRanged(b, u) then rs[#rs + 1] = u else ms[#ms + 1] = u end end
          table.sort(ms, function(x, y) return b:pips(x) > b:pips(y) end)
          for k = 1, b:ladderCount(fw) do want[#want + 1] = ms[k] end
          for _, u in ipairs(rs) do want[#want + 1] = u end
          for k = b:ladderCount(fw) + 1, #ms do want[#want + 1] = ms[k] end
          for slot = 1, b.walls[fw].size do
            local u = want[slot]
            if u and not (u.wall == fw and u.slot == slot and not u.field) then b:move(u, fw, slot, false) end
          end
        end
        b:startWave()
      elseif b.phase == "event" then b:choose(1)
      elseif b.phase == "challenge" then b:answerChallenge(nil)
      elseif b.phase == "orders" then
        if smart then
          local fw = b:frontWall(); local v = b:vanguard(fw)
          if v and b:pips(v) / b:maxPips(v) <= 0.4 then
            local n = b:unitAt(fw, 2, false)
            if n and not Board.isRanged(b, n) then b:move(n, fw, 1, false) end
          end
          for _, u in ipairs(b.units) do if b.phase == "orders" then b:useAbility(u, 1) end end
          if b.phase == "orders" then for wi = 1, #b.walls do b:repair(wi) end end
        end
        if b.phase == "orders" then b:endRound() end
      else return false end
    end
    return false
  end
  local G = U.copy(D.globals)
  local passive, attentive = 0, 0
  for seed = 1, 10 do
    local g = { G = G, pro = { f = {} } }
    if play(Board.new(P.boardOptions(g, Run.new({ data = D, seed = seed }))), false) then passive = passive + 1 end
    if play(Board.new(P.boardOptions(g, Run.new({ data = D, seed = seed }))), true) then attentive = attentive + 1 end
  end
  truthy(passive <= 3, "blind play mostly loses: " .. passive .. " of 10")
  truthy(attentive >= 9, "attentive play holds: " .. attentive .. " of 10")
end)

test("the deserter's flinch: with the order burned, double-tap away from an enemy springs you back two tiles", function()
  local g, r = fortressGame(42)
  local E = require("modes.expedition")
  E.leave(g, "north")
  local p = g.player
  local x, y = 20, 14
  for dy = -1, 3 do for dx = -3, 3 do g.world:setTerrain(x + dx, y + dy, "snow") end end
  g.world:moveActor(p, x, y)
  for _, o in ipairs(g.world.actors) do if o ~= p and math.abs(o.x - x) <= 3 and math.abs(o.y - y) <= 3 then g.world:remove(o) end end
  for dy = -1, 3 do for dx = -3, 3 do if g.world:inBounds(x + dx, y + dy) then g.world:setTerrain(x + dx, y + dy, "snow") end end end
  local foe = require("src.actor").new(g, "host_spearman", { awake = true })
  g.world:add(foe, x, y - 1)
  eq(g:canBackstep(0, 1), false, "not without the burned order")
  r.burned = true
  local e0 = p.energy
  truthy(g:canBackstep(0, 1))
  truthy(g:backstep(0, 1))
  eq(p.y, y + 2); eq(p.x, x); eq(p.energy, e0 - g.BACKSTEP_ENERGY)
  eq(g:canBackstep(1, 0), false, "only away from someone hostile close behind")
  eq(r:boardOptions().hesitant, true, "and the war board's orders must be held")
end)

test("Hrothmund's letter, read aloud: the campaign's first morning names one real hiding place; the name is kept", function()
  local r = Run.new({ data = D, seed = 43 })
  r.letter = true
  r.hero = { name = "Wiglaf" }
  local g = Game.new({ data = D, mode = "fortress", seed = 43, run = r })
  truthy(r.letterSecret and r.secrets[r.letterSecret], "the letter points at a hiding place this run made real")
  truthy(r.letterText:find("look for"), r.letterText)
  g:gainXP(1000)
  eq(r.hero.name, "Wiglaf", "the name survives the leader's experience being kept")
  eq(r:heroName(), "Wiglaf")
  local loaded = assert(Run.load(r:save(), D))
  eq(loaded.hero.name, "Wiglaf"); eq(loaded.letterSecret, r.letterSecret)
end)

test("the crack: a day's work opens it; floors below keep what happened on them; going down takes a watch", function()
  local g, r = fortressGame(24)
  local E = require("modes.expedition")
  local c = g.world.def.crack
  g.mode.on_bump(g, nil, c[1], c[2])
  eq(g.prompt.options[1].detail, "The rest of the day goes on it.")
  g.prompt.options[1].act(); g.prompt = nil
  truthy(r.crackOpen); eq(r.day, 2)
  g.mode.on_bump(g, nil, c[1], c[2]); eq(g.prompt.options[1].label, "Go down")
  g.prompt.options[1].act(); g.prompt = nil
  eq(g.mode.id, "expedition"); eq(g.trip.kind, "delve"); eq(g.trip.depth, 1)
  local floor1 = g.world
  local def = floor1.def
  -- Take a stash on floor 1 and kill whatever lives there.
  local key = next(def.stash); local sx, sy = key:match("(%d+),(%d+)"); sx, sy = tonumber(sx), tonumber(sy)
  E.on_bump(g, nil, sx, sy)
  local carried = g.trip.carried
  truthy(next(carried), "something carried")
  for _, a in ipairs(floor1.actors) do if not a.is_player then a.dead = true end end
  -- Down the stair: a watch.
  local w0 = r.watch
  g.world:moveActor(g.player, def.down_from[1], def.down_from[2])
  E.on_bump(g, nil, def.down[1], def.down[2]); local f = g.fade; g.fade = nil; f()
  eq(g.trip.depth, 2); eq(r.watch, w0 + 1)
  local d2 = g.world.def
  g.world:moveActor(g.player, d2.start[1], d2.start[2])
  E.on_bump(g, nil, d2.up[1], d2.up[2]); f = g.fade; g.fade = nil; f()
  eq(g.world, floor1, "the same floor, as you left it"); eq(r.watch, w0 + 1, "climbing is free")
  eq(floor1:terrainId(sx, sy), "gravel", "the stash stays taken")
  -- Up and out: the haul goes into the stores.
  g.world:moveActor(g.player, def.start[1], def.start[2])
  local res, n = next(carried)
  local before = r.res[res]
  E.on_bump(g, nil, def.up[1], def.up[2]); f = g.fade; g.fade = nil; f()
  eq(g.mode.id, "fortress"); eq(r.res[res], before + n)
  -- Next time down, floor 1 is the same world.
  E.delve(g); eq(g.world, floor1)
end)

test("smoke: 600 random steps beyond both gates and down the delve, through fights, deaths and days", function()
  local E = require("modes.expedition")
  for _, start in ipairs({ "north", "south", "delve" }) do
    local g, r = fortressGame(31)
    r.arrival = 40; r.crackOpen = true
    if start == "delve" then E.delve(g) else E.leave(g, start) end
    local rng = require("src.rng").new(5)
    for _ = 1, 600 do
      settle(g, 4000)
      if g.fade then local f = g.fade; g.fade = nil; f() end
      g.prompt = nil
      if g.mode.id ~= "expedition" then -- home again (walked, or carried): go straight back out
        if start == "delve" then E.delve(g) else E.leave(g, start) end
      end
      local p = g.player
      if g.trip and g.trip.kind == "delve" and rng:chance(0.05) and g.world.def.down then
        g.world:moveActor(p, g.world.def.down_from[1], g.world.def.down_from[2])
        g.mode.on_bump(g, nil, g.world.def.down[1], g.world.def.down[2])
      elseif g.trip and g.trip.kind == "road" and rng:chance(0.08) then -- off through a gap
        local ds = {}
        for d in pairs(g.world.def.exits) do ds[#ds + 1] = d end
        table.sort(ds)
        local d = ds[rng:int(1, #ds)]
        local c = Exp.gap(d, g.world.def.exits[d])[1]
        if g.world:isFree(p, c[1], c[2]) then
          g.world:moveActor(p, c[1], c[2])
          g.mode.on_bump(g, nil, c[1] + Exp.DIRS[d][1], c[2] + Exp.DIRS[d][2])
        end
      else
        local d = U.DIRS[rng:int(1, 4)]
        if g:canAct() then g:playerMove(d[1], d[2]) end
      end
      for _ = 1, 3 do g:tick() end
    end
    truthy(r.day >= 1)
  end
end)

test("smoke: 300 random player actions in the crypt, the arena and the siege", function()
  for _, mode in ipairs({ "dungeon", "arena", "siege" }) do
    local g = Game.new({ data = D, mode = mode, seed = 7 })
    local rng = require("src.rng").new(99)
    for _ = 1, 300 do
      settle(g, 4000)
      if g.state ~= "play" then break end
      local r = rng:int(1, 10)
      if r <= 7 then local d = U.DIRS[rng:int(1, 4)]; g:playerMove(d[1], d[2])
      elseif r == 8 then g:playerWait()
      elseif r == 9 then local d = U.DIRS[rng:int(1, 4)]; g:playerAction("fire_bolt", { dir = d })
      else g:useItem("healing_draught") end
      for _ = 1, 3 do g:tick() end
    end
  end
end)

test("every sound the war board asks for exists, and each sound is well formed", function()
  local function source(path)
    if love and love.filesystem and love.filesystem.read then return love.filesystem.read(path) end
    local root = (debug.getinfo(1, "S").source:match("^@(.*)tests[/\\]run%.lua$")) or ""
    local f = assert(io.open(root .. path, "r")); local t = f:read("*a"); f:close(); return t
  end
  local used = {}
  for _, path in ipairs({ "src/render/board.lua", "main.lua" }) do
    local text = source(path)
    for line in text:gmatch("[^\n]+") do -- every quoted name after cue(bt, ...), sfx(...) or ambience(...)
      for _, call in ipairs({ "cue%(bt,", "sfx%(", "ambience%(" }) do
        local rest = line:match(call .. "(.*)")
        if rest and not line:match("function") then
          for name in rest:gmatch('"([%w_]+)"') do used[name] = true end
        end
      end
    end
  end
  for _, name in ipairs({ "horn_start", "horn_won", "horn_victory", "horn_lost", "drum", "wind", "ui_pick", "ui_place", "ui_refuse", "fall", "crowd" }) do
    truthy(used[name], "the board never uses " .. name)
  end
  for _, name in ipairs({ "holler", "holler_down", "hey" }) do used[name] = true end
  for name in pairs(used) do truthy(D.sounds[name], "no sound called " .. name) end
  local WAVES = { square = true, saw = true, sine = true, noise = true }
  for name, def in pairs(D.sounds) do
    for _, v in ipairs(def.layers or { def }) do
      truthy(def.file or def.files or WAVES[v.wave], name .. ": wave " .. tostring(v.wave))
      truthy(def.file or def.files or (type(v.dur) == "number" and v.dur > 0 and type(v.freq) == "number"), name .. ": dur and freq")
    end
  end
end)

---------------------------------------------------------------------------
-- Recruits' stories (bible: Recruits and companies > Stories; data/stories.lua, src/story.lua)
---------------------------------------------------------------------------
-- Bring a story's waiting beat due now, whatever it waits on (the timing is tested on its own below).
local function bringDue(r, id)
  local st = r.stories[id]
  st.on, st.due = "morning", r.day
end
-- Play story id from its start, choosing path[k] at the k-th beat. Returns the run and the beats seen.
local function playStory(id, path, seed)
  local r = newRun(seed)
  r.res = { wood = 50, stone = 50, iron = 50, pitch = 50 }
  local seen = {}
  for k = 1, #path do
    local st = r.stories[id]
    if st.done then break end
    bringDue(r, id)
    eq(r:storyDue("morning"), id, "story " .. id .. " is due")
    seen[#seen + 1] = st.beat
    truthy(r:storyChoose(id, path[k]), ("%s: beat %s choice %d"):format(id, st.beat, path[k]))
  end
  return r, seen
end

test("stories: every story ends, down every path of choices", function()
  for id, s in pairs(D.stories) do
    local ends = 0
    local function walk(path)
      local r = playStory(id, path)
      local st = r.stories[id]
      if st.done then ends = ends + 1; truthy(#r.storyLog >= 1, id .. ": an ending goes into the chronicle"); return end
      truthy(#path < 12, id .. ": a story should end within 12 beats")
      local b = s.beats[st.beat]
      for i = 1, #b.choices do
        local waits = false -- "not yet" keeps the beat as it was: a loop by design, tested on its own
        for _, e in ipairs(b.choices[i].effects) do if e[1] == "wait" then waits = true end end
        if not waits then
          local p = { unpack(path) }; p[#p + 1] = i
          walk(p)
        end
      end
    end
    walk({})
    truthy(ends >= 2, id .. ": at least two endings")
  end
end)

test("stories: the cold anvil (Hild) takes legwork, has a deadline, and lets the forge make steel", function()
  local r = newRun(3)
  r.res = { wood = 99, stone = 99, iron = 99, pitch = 99 }
  local st = r.stories.cold_anvil
  truthy(st, "Hild's story is dealt in every run")
  for seed = 4, 8 do truthy(newRun(seed).stories.cold_anvil, "dealt with seed " .. seed) end
  -- It waits for Hild at a working forge.
  eq(r:storyDue("talk", "hild"), nil, "not before the forge works")
  r.folk[#r.folk + 1] = "hild"
  truthy(r:restore("forge"))
  eq(r:storyDue("talk", "hild"), "cold_anvil")
  eq(r:storyDue("morning"), nil, "a talk beat does not come in the morning")
  truthy(r:storyChoose("cold_anvil", 1))
  -- Then the well in the cave: Hild repeats her request meanwhile.
  truthy(r:storyHint("hild"):find("hammer under a star"), "Hild says what she wants")
  eq(r:storyDue("go", "square_well"), nil, "the wrong well")
  eq(r:storyDue("go", "cave_well"), "cold_anvil")
  truthy(r:storyChoose("cold_anvil", 1))
  eq(r:storyHint("hild"), nil, "no hint while the story waits on Hild herself")
  eq(r:storyDue("talk", "hild"), "cold_anvil")
  truthy(r:storyChoose("cold_anvil", 1))
  -- A crew must go to the pine wood.
  eq(st.on, "task"); eq(st.task, "timber")
  r:storyTaskHome("timber")
  r.day = r.day + 1
  eq(r:storyDue("morning"), "cold_anvil")
  truthy(r:storyChoose("cold_anvil", 1))
  -- Six days to get the charcoal to Hild. "Not yet" keeps the deadline.
  eq(st.beat, "steel"); eq(st.by, r.day + 6)
  local by = st.by
  truthy(r:storyChoose("cold_anvil", 3))
  eq(st.beat, "steel"); eq(st.by, by); eq(st.on, "talk")
  -- Steel stays out of reach until the story is done.
  local ok = r:craft("steel_pikes", "aldo")
  falsy(ok, "no steel yet")
  -- Past the deadline the charcoal spoils, and it is back to the pine wood.
  r.day = by + 1
  r:storyDeadlines()
  eq(st.beat, "spoiled")
  eq(r:storyDue("morning"), "cold_anvil")
  truthy(r:storyChoose("cold_anvil", 1))
  eq(st.beat, "charcoal"); eq(st.on, "task")
  r:storyTaskHome("timber"); r.day = r.day + 1
  truthy(r:storyChoose("cold_anvil", 1))
  -- Thirty iron, greyed out without it.
  r.res.iron = 10
  truthy(r:storyScene("cold_anvil").choices[1].disabled, "thirty iron needed")
  falsy(r:storyChoose("cold_anvil", 1))
  r.res.iron = 40
  truthy(r:storyChoose("cold_anvil", 1))
  eq(r.res.iron, 10); truthy(r.flags.steel); truthy(st.done)
  r.res.iron = 99
  truthy(r:craft("steel_pikes", "aldo"))
  eq(r:recruitById("aldo").gear.weapon, "steel_pikes")
  -- The other way: strip the watchtower, and it is lost for the rest of the run.
  local r2 = playStory("cold_anvil", { 1, 1, 1, 1, 2 })
  truthy(r2.flags.steel)
  r2.rooms.watchtower = nil
  falsy(r2:canRestore("watchtower"), "the watchtower cannot be rebuilt")
  r2.rooms.watchtower = { day = 1, by = "You" }
  falsy(r2:working("watchtower"), "nor work")
end)

test("equipment: cost per man, kinds, steel and the war board", function()
  local r = newRun(3)
  r.res = { wood = 999, stone = 999, iron = 999, pitch = 999 }
  r.folk[#r.folk + 1] = "hild"
  truthy(r:restore("forge"))
  local aldo, mirel = r:recruitById("aldo"), r:recruitById("mirel")
  -- Mail costs 1 iron for every 10 men, scaled by the best Hands at home.
  local men = r:menMax(aldo)
  eq(r:recipeCost("mail", aldo).iron, math.ceil(math.ceil(men / 10) * D.recipes.mail.cost.iron * r:handsMult() - 1e-9))
  truthy(r:recipeCost("mail", aldo).iron > r:recipeCost("mail", mirel).iron or r:menMax(mirel) >= men,
    "a bigger company costs more")
  -- Weapons fit their kind of company only.
  falsy(r:craft("war_bows", "aldo"), "bows are for archers")
  truthy(r:craft("war_bows", "mirel"))
  local iron = r.res.iron
  truthy(r:craft("mail", "aldo"))
  eq(iron - r.res.iron, r:recipeCost("mail", aldo).iron)
  -- Steel needs Hild's story.
  falsy(r:craft("plate", "aldo"))
  r.flags.steel = true
  truthy(r:craft("plate", "aldo"))
  eq(aldo.gear.armour, "plate", "plate replaces mail")
  -- On the war board: plate takes a pip off every blow and costs an order more to move.
  local b = Board.new({ data = D, seed = 3, units = { { rid = "aldo", health = aldo.health, max = aldo.max, gear = aldo.gear, wall = 1, slot = 1 } } })
  local u
  for _, x in ipairs(b.units) do if x.rid == "aldo" then u = x end end
  truthy(u, "Garmund is on the board")
  do
    b.phase = "orders"
    eq(b:moveCost(u), b.G.board_move_cost + 1)
    local champ = { side = "enemy", def = { health = 33, board = { edge = "ladders" } }, health = 99, champion = "X", stage = "wall" }
    eq(b:blow(champ, u), 1, "edge and champion both turned, never below 1")
  end
end)

test("duels: a champion's challenge, refused, won and lost", function()
  -- A board whose next wave has a champion.
  local function challenged(seed)
    for k = seed, seed + 200 do
      local b = board(nil, k)
      b.G = setmetatable({ board_champion_chance = 1 }, { __index = D.globals })
      b.wave = 1 -- the second wave can have a champion
      b:startWave()
      if b.phase == "challenge" then return b end
    end
  end
  local b = challenged(1)
  truthy(b, "a champion challenges")
  local band = b.challenge.band
  truthy(band.champion)
  -- He calls out one captain by name, one who fights hand to hand: the player does not pick.
  local called = b.challenge.called
  truthy(called, "he calls a captain out")
  eq(#b:duelists(), 1, "only the captain called can answer")
  eq(b:duelists()[1], called)
  falsy(R.rangedWeapon(b, called), "an archer is never called out")
  truthy(b:challengeText(D.duels.challenge):find((called.recruit.short or called.name:match("^%S+")), 1, true), "by name")
  -- With only archers on the walls, no one can meet him blade to blade: there is no challenge.
  do
    local b2
    for k = 1, 200 do
      b2 = board(nil, k)
      b2.G = setmetatable({ board_champion_chance = 1 }, { __index = D.globals })
      b2.wave = 1
      for _, u in ipairs(b2.units) do if not R.rangedWeapon(b2, u) then u.health = 0 end end
      eq(#b2:meleeCaptains(), 0)
      b2:startWave()
      local champ = false
      for _, e in ipairs(b2.enemies) do if e.champion then champ = true end end
      if champ then break end
    end
    falsy(b2.phase == "challenge", "no challenge without a fighter")
  end
  -- Refused: two more bands like his join the column, and the wave goes on.
  local n = #b.enemies
  truthy(b:answerChallenge(0))
  eq(#b.enemies, n + D.globals.duel_refused_bands)
  eq(b.phase, "orders")
  -- Won: the wave is over at once.
  b = challenged(7)
  truthy(b:answerChallenge(1))
  eq(b.phase, "duel")
  local d = b.duel
  for _ = 1, 50 do
    if b.phase ~= "duel" then break end
    local beat = { strike = "guard", guard = "feint", feint = "strike" }
    b:duelMove(beat[d.next]) -- always the move that beats his: he never cuts us
  end
  truthy(b.duelDone.won, "the duel is won")
  eq(d.hpA, d.maxA, "never cut")
  truthy(b.phase == "deploy" or b.phase == "event" or b.phase == "won", "the wave is over")
  eq(b:bandsLeft(), 0)
  -- Lost: the captain dies and the company breaks.
  b = challenged(13)
  local u = b:duelists()[1]
  truthy(b:answerChallenge(1))
  local lose = { strike = "feint", guard = "strike", feint = "guard" }
  for _ = 1, 50 do
    if b.phase ~= "duel" then break end
    b:duelMove(lose[b.duel.next])
  end
  falsy(b.duelDone.won)
  truthy(u.dead, "the captain is dead")
  falsy(b:unitAt(u.wall, u.slot, u.field) == u, "and off the wall")
  eq(b.phase, "orders", "the wave comes on")
  -- What he says gives his move away most of the time.
  local truthful, n2 = 0, 600
  for k = 1, n2 do
    local m = D.duels.order[k % 3 + 1]
    local line = Board.duelTell(b, m)
    for _, l in ipairs(D.duels.tells[m]) do if l == line then truthful = truthful + 1 end end
  end
  truthy(truthful / n2 > 0.45 and truthful / n2 < 0.65, ("tells true %.2f of the time"):format(truthful / n2))
end)

test("stories: the stranger at the gate", function()
  -- Turned away: he guides the host, and the next siege is harder, and says so.
  local r = playStory("stranger", { 2 })
  near(r.threatMod[1], 1.15, 1e-9)
  local o = r:boardOptions()
  near(o.threat_mult, D.globals.run_first_threat * 1.15, 1e-9)
  truthy(o.notes and #o.notes == 1, "the war board is told why")
  -- Kept: Brand joins, and the witness (Hrefna if she is here, else Freawyn) leaves for good.
  r = playStory("stranger", { 1, 1, 1, 2 })
  truthy(r:recruitById("dell"), "Brand joins")
  truthy(not r:recruitById("mirel"), "Freawyn, the witness, leaves")
  eq(r.gone[1].name, D.recruits.mirel.name)
  -- Sent back with a false count: the next siege is easier, Brand never joins, and the end comes after it.
  r = playStory("stranger", { 1, 1, 1, 1 })
  truthy(not r:recruitById("dell")); near(r.threatMod[1], 0.85, 1e-9)
  eq(r.stories.stranger.on, "after_siege")
  r:storyAfterSiege()
  eq(r:storyDue("morning"), "stranger", "the deserter's story comes the morning after the siege")
end)

test("stories: the thing in the mine is found in the delve, eats stone, and costs the mine", function()
  local r = newRun()
  falsy(r:storyDue("delve", 2), "not on the second level")
  eq(r:storyDue("delve", 3), "deep_knocking", "found on the third level")
  r = playStory("deep_knocking", { 1, 1 })
  local stone = r.res.stone
  r:endDay(); eq(r.res.stone, stone - 2, "Eormen eats 2 stone a day")
  r = playStory("deep_knocking", { 1, 1, 1 })
  truthy(not r:assign("aldo", "mine"), "nobody will work the mine while he is there")
  -- Break the seal: Eormen joins, alone; the mine is gone for good.
  r = playStory("deep_knocking", { 1, 1, 1, 1 })
  local ruk = r:recruitById("ruk")
  truthy(ruk and ruk.recruit.solitary, "Eormen joins, a solitary champion")
  local ok, why = r:canAssign("aldo", "mine")
  truthy(not ok and why:find("flooded"), "the mine is flooded")
  local stone2 = r.res.stone; r:endDay(); eq(r.res.stone, stone2 - 2, "he still eats stone")
  -- Keep the seal: the mine works again, and Eormen stays below.
  r = playStory("deep_knocking", { 1, 1, 1, 2 })
  truthy(not r:recruitById("ruk")); truthy(r:canAssign("aldo", "mine"))
end)

test("board: a solitary champion takes no second, moves slowly, and dies when broken", function()
  local r = playStory("deep_knocking", { 1, 1, 1, 1 })
  local b = Board.new(r:boardOptions())
  local ruk, aldo
  for _, u in ipairs(b.units) do if u.rid == "ruk" then ruk = u elseif u.rid == "aldo" then aldo = u end end
  truthy(ruk, "Eormen stands on the board")
  truthy(not b:canSecond(aldo, ruk), "nobody takes Eormen as a second")
  truthy(not b:canSecond(ruk, aldo), "Eormen takes no second")
  b.phase = "orders"
  eq(b:moveCost(ruk), 2 * D.globals.board_move_cost); eq(b:moveCost(aldo), D.globals.board_move_cost)
  b:hurt(ruk, b:pips(ruk))
  truthy(ruk.dead, "broken means dead")
end)

test("stories: Eadburh comes home with the farms crew, and the children cost a bed or a baker", function()
  local r = newRun()
  falsy(r:storyDue("morning"))
  r.arrival = 50
  truthy(r:assign("tam", "farms"))
  while r:recruitById("tam").task do r:endDay() end
  eq(r:storyDue("morning"), "hanna", "Eadburh comes the morning the farms crew is home")
  -- She brings no company: never on the walls, never sent on a task.
  r = playStory("hanna", { 1 })
  local h = r:recruitById("hanna")
  truthy(h and not h.recruit.company)
  truthy(not r:canAssign("hanna", "timber"), "no company to send")
  for _, u in ipairs(r:boardOptions().units) do truthy(u.rid ~= "hanna", "not on the war board") end
  r.res = { wood = 50, stone = 50, iron = 50, pitch = 50 }
  truthy(r:restore("bakehouse"), "she can restore the bakehouse")
  truthy(r:working("bakehouse"))
  -- Send the children south: she goes, and the oven goes cold.
  local south = playStory("hanna", { 1, 1, 1, 1 })
  truthy(not south:recruitById("hanna"))
  -- Keep them: one bed fewer.
  local kept = playStory("hanna", { 1, 1, 1, 2 })
  eq(kept:beds(), D.globals.run_keep_beds - 1); truthy(kept.flags.children)
end)

test("run: beds cap the recruits; a story's recruit waits for a free bed", function()
  local r = playStory("stranger", { 1, 1, 1 })
  r.bedMod = #r.recruits - r:beds() -- every bed taken
  local sc = r:storyScene("stranger")
  truthy(sc.choices[2].disabled, "no bed for Brand")
  truthy(not r:storyChoose("stranger", 2))
  truthy(r:sendAway("tam", "sent"))
  truthy(r:storyChoose("stranger", 2), "a bed is free once Osric has gone")
  truthy(r:recruitById("dell"))
end)

test("run: Arms sets a company's strength, Field its haul and days, Hands the cost of building", function()
  local r = newRun()
  r.recruits = {}
  local dell = r:addRecruit("dell")
  near(dell.max, D.actors.burned_company.health * D.globals.attr_arms[1], 1e-9)
  near(r:taskDays(dell, "mine"), D.tasks.mine.days - 1, 1e-9)
  r:addRecruit("bram")
  eq(r:restoreCost("barracks").wood, math.ceil(D.rooms.barracks.cost.wood * D.globals.attr_hands[3] - 1e-9))
end)


---------------------------------------------------------------------------
-- The Three Bells siege (src/bells; SCYLD-Siege-Handoff.zip START-HERE.md's list)
---------------------------------------------------------------------------
local BW = require("src.bells.rules")
local function bellsFoe(t, l, h) return { t = t, w = 1, l = l, h = h or BW.book[t][4], limit = 1 } end
local function kinds(frames) local k = {}; for _, f in ipairs(frames) do k[#k + 1] = f.kind end; return table.concat(k, " ") end
local function frameOf(frames, kind) for _, f in ipairs(frames) do if f.kind == kind then return f end end end

test("bells: the demo's own check: no orders, baseline loses six walls and six heroes; every unlock reaches dawn", function()
  local function through(s) while not s.outcome do s = BW.resolve(s) end; return s end
  local b = through(BW.new({}))
  eq(b.outcome, "Lost"); eq(b.front, 7); eq(#b.dead, 6)
  local won = through(BW.new({ sella = true, bram = true, firelit = true, stair = true, knocked = true, flood = true })).outcome
  truthy(won == "Dawn" or won == "The captain fell", won) -- (held to dawn, or Black Swerting killed: both are the defenders' win)
end)

test("bells: the walls shelter their defenders, the inner walls most (Erik, 2026-12-18)", function()
  for w = 2, 6 do truthy(BW.armour[w] >= BW.armour[w - 1]) end
  truthy(BW.armour[6] > BW.armour[1])
  local function hp(s) local n = 0; for _, a in ipairs(s.heroes) do n = n + math.max(0, a.h) end; return n end
  local keep = BW.armour
  BW.armour = { 0, 0, 0, 0, 0, 0 }; local bare = hp(BW.resolve(BW.new({})))
  BW.armour = { 1, 1, 1, 1, 1, 1 }; local sheltered = hp(BW.resolve(BW.new({})))
  BW.armour = keep
  truthy(sheltered > bare)
end)

test("bells: the captain's fall ends the siege, even when the last defender falls with him (Erik, 2026-12-18)", function()
  local s = BW.new({})
  local g = BW.at(s, 1, 3); g.h = 1; s.heroes = { g }
  s.foes = {}; s.foes[3] = bellsFoe("B", 3, 1)
  local ns = BW.resolve(s)
  eq(ns.outcome, "The captain fell"); eq(ns.front, 1); eq(#ns.dead, 1)
end)

-- The test roster's 32 abilities (data/bells_recruits.lua), each against the same hero with no ability.
local function rH(t, w, l, h) return { t = t, w = w, l = l, h = h or BW.book[t][4], limit = 1 } end
local function rS(heroes, foes, turn)
  local s = BW.new({ noReserve = true })
  s.heroes = heroes; s.foes = {}; for _, f in ipairs(foes) do s.foes[f.l] = f end
  s.turn = turn or 1; s.front = 1; s.rounds = 7
  return s
end
local function plain(t, fn) local k = BW.book[t].kind; BW.book[t].kind = "plain"; local a = fn(); BW.book[t].kind = k; return a end
local function heroAfter(t, s, key) local ns = BW.resolve(s); for _, u in ipairs(ns.heroes) do if u.t == (key or t) then return u, ns end end end
local function foeAfter(s, l) local ns = BW.resolve(s); return ns.foes[l] and ns.foes[l].h or 0, ns end

test("bells: a bow with no hero opposite shoots the nearest on the front wall, and the board draws it from the bow", function()
  local s = rS({ rH("o", 1, 3, 10) }, { bellsFoe("b", 5) })
  local ns, frames = BW.resolve(s)
  local hit
  for _, f in ipairs(frames) do if f.kind == "Volley" then for _, h in ipairs(f.hits or {}) do if h.from and h.from:match("/5/b$") then hit = h end end end end
  truthy(hit and hit.to:match("^1/3/o$"), "the bow in lane 5 shoots the hero in lane 3")
  truthy(ns.heroes[1].h < 10)
end)
test("recruits: Bram, Hanna, Hild, Asta, Old Rusk, Pell", function()
  local function bram() return heroAfter("x_bram", rS({ rH("x_bram", 1, 3) }, { bellsFoe("s", 4) })).h end
  truthy(bram() > plain("x_bram", bram))
  local s = rS({ rH("x_hanna", 2, 3), rH("o", 1, 4, 5), rH("g", 1, 3) }, {})
  truthy(heroAfter("o", s).h > plain("x_hanna", function() return heroAfter("o", rS({ rH("x_hanna", 2, 3), rH("o", 1, 4, 5), rH("g", 1, 3) }, {})).h end))
  local function hild() return heroAfter("x_hild", rS({ rH("x_hild", 1, 3) }, { bellsFoe("a", 3) })).h end
  truthy(hild() > plain("x_hild", hild))
  local function asta() local u, ns = heroAfter("x_asta", rS({ rH("o", 1, 3, 1), rH("g", 1, 5), rH("x_asta", 2, 3) }, { bellsFoe("a", 3) })); return u.w .. "/" .. u.l end
  eq(asta(), "1/3"); eq(plain("x_asta", asta), "2/3") -- into Osric's post as he falls
  local r = rH("x_rusk", 1, 3); s = rS({ r }, {}); falsy(BW.legal(s, r, 1, 4))
  local function rusk() return heroAfter("x_rusk", rS({ rH("x_rusk", 1, 3) }, { bellsFoe("a", 3) })).h end
  truthy(rusk() > plain("x_rusk", rusk))
  local pl = rH("x_pell", 1, 3); s = rS({ pl, rH("g", 1, 4) }, {}); truthy(BW.legal(s, pl, 3, 3))
  falsy(plain("x_pell", function() return BW.legal(s, pl, 3, 3) end))
end)

test("recruits: Aldhun, Sigeric, Leofwine, Aelfwyn, Heorstan, Ordgar, Wighard, Eadwine", function()
  local o = heroAfter("o", rS({ rH("x_05", 2, 3), rH("o", 1, 3, 1) }, { bellsFoe("a", 3) }))
  eq(o and o.h, 1)
  local function iven() return foeAfter(rS({ rH("x_08", 1, 3) }, { bellsFoe("t", 3) }), 3) end
  truthy(iven() < plain("x_08", iven))
  local t = rH("x_09", 1, 3); local s = rS({ t }, {}); local base = BW.power(s, t)
  t.stay = 2; eq(BW.power(s, t), base + 2); t.stay = 9; eq(BW.power(s, t), base + 3)
  local function eris() return foeAfter(rS({ rH("x_10", 1, 3) }, { bellsFoe("b", 3) }), 3) end
  truthy(eris() < plain("x_10", eris))
  local function barden() return heroAfter("o", rS({ rH("o", 1, 2), rH("x_11", 1, 6) }, { bellsFoe("s", 3) })).h end
  truthy(barden() > plain("x_11", barden))
  local function gray() return heroAfter("x_12", rS({ rH("x_12", 1, 3, 7) }, { bellsFoe("a", 3) })).h end
  truthy(gray() > plain("x_12", gray))
  local al = heroAfter("x_14", rS({ rH("x_14", 1, 3), rH("o", 1, 4, 1) }, { bellsFoe("a", 4) }))
  eq(al.bonus, 2)
  local function tavin() return heroAfter("x_16", rS({ rH("x_16", 1, 3) }, { bellsFoe("a", 3, 3) })).h end
  truthy(tavin() > plain("x_16", tavin))
end)

test("recruits: Helmstan, Grimbald, Ceolric, Saeward, Tidwulf, Wynflaed, Father Cynewald, Brother Cenhelm", function()
  local function hollis() return heroAfter("x_17", rS({ rH("x_17", 1, 3) }, { bellsFoe("b", 3) })).h end
  truthy(hollis() > plain("x_17", hollis))
  local j = rH("x_18", 1, 3); local s = rS({ j }, {}); local base = BW.power(s, j); j.h = j.h - 6; eq(BW.power(s, j), base + 2)
  local function lio() local f = bellsFoe("t", 3); f.hurt = 1; return foeAfter(rS({ rH("x_21", 1, 3) }, { f }), 3) end
  truthy(lio() < plain("x_21", lio))
  local function seth() return heroAfter("e", rS({ rH("x_23", 2, 3), rH("e", 2, 4, 3), rH("o", 1, 3, 1) }, { bellsFoe("a", 3) })).h end
  truthy(seth() > plain("x_23", seth))
  local function kit() local ns = BW.resolve(rS({ rH("x_25", 1, 3) }, { bellsFoe("t", 2), bellsFoe("t", 4) })); return (ns.foes[2] and ns.foes[2].h or 0) + (ns.foes[4] and ns.foes[4].h or 0) end
  truthy(kit() < plain("x_25", kit))
  local function ivory() return heroAfter("x_26", rS({ rH("x_26", 1, 3) }, { bellsFoe("a", 3) })).h end
  truthy(ivory() > plain("x_26", ivory))
  local function hearth() return heroAfter("e", rS({ rH("x_27", 2, 3), rH("e", 2, 4, 2), rH("o", 1, 3) }, {})).h end
  truthy(hearth() > plain("x_27", hearth))
  local fh = foeAfter(rS({ rH("x_28", 1, 3) }, { bellsFoe("t", 3) }), 3); eq(fh, BW.book.t[4])
  local function cairn() return heroAfter("x_28", rS({ rH("x_28", 1, 3) }, { bellsFoe("a", 3) })).h end
  truthy(cairn() > plain("x_28", cairn))
end)

test("recruits: Brother Eormund, Brynwulf, Eadgyth, Goldwine, Snell, Eoforhild, Leofrun, Heahmund, Wodric, Leodwyn", function()
  local function rime() return heroAfter("x_30", rS({ rH("x_30", 1, 3) }, { bellsFoe("B", 3) })).h end
  truthy(rime() > plain("x_30", rime)); eq(rime(), BW.book.x_30[4] - 3) -- Swerting's blow held to 3
  local _, ns = foeAfter(rS({ rH("x_31", 1, 3) }, { bellsFoe("t", 3) }), 3); eq(ns.foes[3].burn, 2)
  local function mara() return foeAfter(rS({ rH("x_32", 3, 3), rH("g", 1, 1) }, { bellsFoe("t", 3, 5) }), 3) end
  truthy(mara() < plain("x_32", mara))
  local p = rH("x_36", 1, 3); local s = rS({ p }, {}, 1); eq(BW.power(s, p), 6); s.turn = 2; eq(BW.power(s, p), 0)
  local function snell() return foeAfter(rS({ rH("o", 1, 3, 1), rH("g", 2, 5), rH("x_38", 3, 3) }, { bellsFoe("a", 3), bellsFoe("t", 5) }), 5) end
  truthy(snell() < plain("x_38", snell)) -- Garmund strikes harder as the host comes up to the Gatehouse
  local function hesta() return foeAfter(rS({ rH("x_43", 1, 3) }, { bellsFoe("r", 3) }), 3) end
  truthy(hesta() < plain("x_43", hesta))
  local function nera() return heroAfter("x_49", rS({ rH("x_49", 1, 3) }, { bellsFoe("a", 3) })).h end
  truthy(nera() > plain("x_49", nera))
  local function tomas() return foeAfter(rS({ rH("x_55", 1, 3, 1), rH("g", 1, 5) }, { bellsFoe("t", 3) }), 3) end
  truthy(tomas() < plain("x_55", tomas))
  local tr = rH("x_65", 1, 3); s = rS({ tr }, {}); eq(BW.power(s, tr), BW.book.x_65[3] + 3)
  local function taro() return heroAfter("x_65", rS({ rH("x_65", 1, 3) }, { bellsFoe("t", 3) })).h end
  truthy(taro() < plain("x_65", taro))
  o = rH("o", 1, 3); s = rS({ o, rH("x_67", 2, 3) }, {}); eq(BW.power(s, o), BW.book.o[3] + 1)
end)

test("bells: a wall that falls in the fighting spends the host's round; the defenders behind still strike", function()
  local s = rS({ rH("o", 1, 3, 1), rH("g", 2, 5) }, { bellsFoe("a", 3), bellsFoe("s", 5) })
  local g, ns = heroAfter("g", s)
  eq(ns.front, 2)
  eq(g.h, BW.book.g[4]) -- the spears came up to the Gatehouse and struck no one
  truthy(ns.foes[5].h < BW.book.s[4]) -- Garmund struck them as they came
end)

test("unsung: Hrothmund draws the blows beside him, will not fall once, never steps back", function()
  local s = rS({ rH("u_hrothmund", 1, 3), rH("o", 1, 4) }, { bellsFoe("a", 4) })
  local o, ns = heroAfter("o", s); eq(o.h, BW.book.o[4]) -- the axe beside struck Hrothmund, not Osric
  local hr = heroAfter("u_hrothmund", rS({ rH("u_hrothmund", 1, 3, 1) }, { bellsFoe("a", 3) }))
  eq(hr.h, 1); truthy(hr.unbent)
  local u = rH("u_hrothmund", 2, 3); s = rS({ u }, {}); falsy(BW.legal(s, u, 3, 3)); truthy(BW.legal(s, u, 1, 3))
  u.kills = 9; eq(BW.power(s, u), 7 + 4)
end)

test("unsung: Sorhwine executes the wounded foe in his lane; nothing heals him", function()
  local f = bellsFoe("t", 3, 5); local _, ns = foeAfter(rS({ rH("u_sorhwine", 1, 3) }, { f }), 3)
  falsy(ns.foes[3] and ns.foes[3].h > 0)
  local u, ns2 = heroAfter("u_sorhwine", rS({ rH("u_sorhwine", 2, 3, 5), rH("u_cuthwulf", 2, 4), rH("g", 1, 3) }, {}))
  eq(u.h, 5)
  local s = rS({ rH("u_sorhwine", 1, 3) }, {}); s.dead = { "o", "e" }; eq(BW.power(s, s.heroes[1]), 8)
end)

test("unsung: Dunnmaw fills two posts, strikes both foes, draws the flanks, will not move", function()
  local d = rH("u_dunnmaw", 1, 3); d.wide = true
  local s = rS({ d }, { bellsFoe("t", 3), bellsFoe("t", 4) })
  truthy(BW.at(s, 1, 4) == d); falsy(BW.legal(s, d, 1, 5))
  local ns = BW.resolve(s)
  truthy(ns.foes[3].h < BW.book.t[4]); truthy(ns.foes[4].h < BW.book.t[4])
  local d2 = rH("u_dunnmaw", 1, 4); d2.wide = true
  local o, ns3 = heroAfter("o", rS({ rH("o", 1, 2), d2 }, { bellsFoe("s", 6) }))
  eq(o.h, BW.book.o[4]) -- the spears at the far end flanked Dunnmaw
end)

test("unsung: Ulfkell's kin hold back in round one; his neighbours trust him once a leader falls", function()
  local u, ns = heroAfter("u_ulfkell", rS({ rH("u_ulfkell", 1, 3) }, { bellsFoe("a", 3) }))
  eq(u.h, BW.book.u_ulfkell[4])
  local o = rH("o", 1, 4); local uk = rH("u_ulfkell", 1, 3); local s = rS({ uk, o }, {})
  eq(BW.power(s, o), BW.book.o[3] - 1); uk.trusted = true; eq(BW.power(s, o), BW.book.o[3])
end)

test("unsung: Æsc's hawk takes the weakest foe from behind the wall, never in the last round", function()
  local function kills(turn, w) return BW.resolve(rS({ rH("u_aesc", w, 3), rH("g", 1, 1) }, { bellsFoe("t", 6, 3), bellsFoe("t", 5) }, turn)).kills end
  eq(kills(1, 2), 1); eq(kills(7, 2), 0); eq(kills(1, 1), 0)
end)

test("unsung: Wyrdwyn, hurt only by arrows and leaders, passed by, ringing her bell", function()
  local w, ns = heroAfter("u_wyrdwyn", rS({ rH("u_wyrdwyn", 1, 3), rH("g", 1, 5) }, { bellsFoe("a", 3) }))
  eq(w.h, BW.book.u_wyrdwyn[4])
  local g = heroAfter("g", rS({ rH("u_wyrdwyn", 1, 3), rH("g", 1, 5) }, { bellsFoe("r", 3) }))
  truthy(g.h < BW.book.g[4]) -- the axes passed her by and flanked Garmund
  local w2, ns2 = heroAfter("u_wyrdwyn", rS({ rH("u_wyrdwyn", 1, 3), rH("g", 2, 5) }, { bellsFoe("a", 4) }))
  eq(ns2.front, 2); eq(w2.w, 2) -- she cannot hold a wall alone: it falls, and she goes back with the line
end)

test("unsung: Cuthwulf's bees sting and blunt, his honey mends, the deep cold puts them to sleep", function()
  local function sting(winter) local s = rS({ rH("u_cuthwulf", 2, 3), rH("g", 1, 1) }, { bellsFoe("t", 3) }); s.winter = winter; return foeAfter(s, 3) end
  eq(sting(1), sting(4) - 1) -- (Garmund strikes it either way)
  local e = heroAfter("e", rS({ rH("u_cuthwulf", 2, 3), rH("e", 3, 3, 3), rH("g", 1, 1) }, {})); eq(e.h, 4)
end)

test("recruits: forty heroes, Siege Mode's reserve, a cap of 25", function()
  local n = 0; for _, v in ipairs(BW.form) do n = n + 1 end
  eq(n + #BW.recruits, 40); eq(BW.cap, 25)
  local kinds = {}
  for _, v in ipairs(BW.recruits) do falsy(kinds[v[7]]); kinds[v[7]] = true end -- every ability its own
  eq(#BW.new({}).reserve, 39); falsy(BW.new({ night = 1, dead = {}, hp = {} }).reserve) -- 32 recruits, 7 Unsung
  -- the Muster's cap shrinks with the walls: 25 posts, 19 behind the Outworks, 2 on the Last Wall alone
  local Mu = require("src.bells.muster")
  eq(Mu.capOf({ s = { front = 1 } }), 25); eq(Mu.capOf({ s = { front = 2 } }), 19); eq(Mu.capOf({ s = { front = 6 } }), 2)
  eq(Mu.capOf({ s = { front = 1, cap = 8 } }), 8)
end)

test("bells: moves and swaps, each hero once a round, posts only on the wall's span", function()
  local s = BW.new({})
  local g, c, o = BW.at(s, 1, 3), BW.at(s, 1, 4), BW.at(s, 1, 5)
  truthy(BW.move(s, g, 1, 1)); eq(BW.at(s, 1, 1), g); truthy(g.moved)
  falsy(BW.legal(s, g, 1, 2), "moved already")
  truthy(BW.move(s, o, 1, 4), "a swap"); eq(BW.at(s, 1, 4), o); eq(BW.at(s, 1, 5), c); truthy(c.moved)
  local e = BW.at(s, 2, 2)
  falsy(BW.legal(s, e, 6, 1), "off the last wall's span"); falsy(BW.legal(s, e, 4, 3), "two walls at once, without the stair")
end)

test("bells: a hero who retreats cannot go back; the west stair lifts it", function()
  local s = BW.new({})
  local g = BW.at(s, 1, 3)
  truthy(BW.move(s, g, 2, 4)); eq(g.limit, 2)
  s = BW.resolve(s)
  local g2; for _, u in ipairs(s.heroes) do if u.t == "g" then g2 = u end end
  if s.front == 1 then falsy(BW.legal(s, g2, 1, 3), "back to the wall left behind") end
  local t = BW.new({ stair = true })
  truthy(BW.move(t, BW.at(t, 1, 3), 6, 3)); t = BW.resolve(t)
  truthy(BW.move(t, BW.at(t, 6, 3), 1, 3), "with the stair, out to the last wall and back")
end)

test("bells: an empty wall falls at once and the host comes on to the next", function()
  local s = BW.new({})
  for _, u in ipairs(s.heroes) do if u.w == 1 then u.w = 3 end end
  local ns, frames = BW.resolve(s)
  eq(frames[1].kind, "fall"); eq(frames[1].info, 1); truthy(ns.front >= 2)
end)

test("bells: arrows first: the host's bows at the hero opposite, Hrefna down her lane from the wall behind", function()
  local s = BW.new({ sella = true })
  s.foes = { [3] = bellsFoe("b", 3), [4] = bellsFoe("t", 4) }
  local _, frames = BW.resolve(s)
  eq(frames[1].kind, "Volley")
  eq(frames[1].info["1/3/g"], -2, "a bow on Garmund: 3, less 1 with Cuthred beside him")
  eq(frames[1].info["1/4/t"], -2, "Hrefna on shields: half")
end)

test("bells: a foe with no one opposite strikes the nearest hero from the flank; Cuthred takes 1 off beside him", function()
  local s = BW.new({})
  s.foes = { [1] = bellsFoe("s", 1) }
  local _, frames = BW.resolve(s)
  local f = frameOf(frames, "Flank")
  truthy(f, "a flank: " .. kinds(frames))
  eq(f.info["1/3/g"], -1, "spears on Garmund: half, then 1 less beside Cuthred")
end)

test("bells: the surgeon heals the hero ahead; warm walls heal the reserves", function()
  local s = BW.new({})
  s.foes = {}; BW.at(s, 1, 3).h = 10
  local _, frames = BW.resolve(s)
  eq(frameOf(frames, "Recovery").info["1/3/g"], 3)
  local w = BW.new({ firelit = true })
  w.foes = {}; BW.at(w, 2, 2).h = 5
  local _, wf = BW.resolve(w)
  eq(frameOf(wf, "Recovery").info["2/2/e"], 2)
end)

test("bells: kill Black Swerting and the defenders win", function()
  local s = BW.new({})
  s.foes = { [3] = bellsFoe("B", 3, 1) }
  local ns = BW.resolve(s)
  eq(ns.outcome, "The captain fell")
end)

test("bells: two heroes can fall in the same blow, each with their last words", function()
  local s = BW.new({})
  BW.at(s, 1, 3).h, BW.at(s, 1, 5).h = 1, 1
  s.foes = { [3] = bellsFoe("a", 3), [5] = bellsFoe("a", 5) }
  local ns, frames = BW.resolve(s)
  eq(#ns.dead, 2)
  local deaths = 0; for _, f in ipairs(frames) do if f.kind == "death" then deaths = deaths + 1 end end
  eq(deaths, 2)
end)

test("bells: the unlocks: Hrefna and Beorn join, the flood hits every lane once, the pipes shift the host", function()
  local function has(s, t) for _, u in ipairs(s.heroes) do if u.t == t then return true end end end
  falsy(has(BW.new({}), "f")); falsy(has(BW.new({}), "m"))
  truthy(has(BW.new({ sella = true }), "f")); truthy(has(BW.new({ bram = true }), "m"))
  local s = BW.new({ flood = true })
  BW.toggleFlood(s); truthy(s.release); BW.toggleFlood(s); falsy(s.release); BW.toggleFlood(s)
  local ns, frames = BW.resolve(s)
  eq(frames[1].kind, "Flood"); falsy(ns.flood, "one use")
  for k, d in pairs(frames[1].info) do eq(d <= 0 and d >= -5, true, k) end
  local p = BW.new({ knocked = true })
  local before = {}; for l, v in pairs(p.foes) do before[v] = l end
  BW.knock(p); falsy(p.bell, "once")
  for v, l in pairs(before) do eq(v.l, l == 6 and 1 or l + 1) end
end)

test("bells in the campaign: the heroes are the recruits who are here; the rest sit it out", function()
  local r = newRun()
  local s = r:bellsState()
  local by = {}; for _, u in ipairs(s.heroes) do by[u.t] = u.rid end
  eq(by.g, "aldo"); eq(by.o, "tam"); eq(by.e, "hesk")
  falsy(by.f); falsy(by.m); falsy(by.d); falsy(by.k)
  eq(#s.heroes, 3, "Freawyn has no hero on this board yet")
  r:addRecruit("sella"); r:addRecruit("bram")
  local s2 = r:bellsState(); local by2 = {}; for _, u in ipairs(s2.heroes) do by2[u.t] = u.rid end
  eq(by2.f, "sella"); eq(by2.m, "bram")
  local ref = r:bellsState({ reference = true })
  local n = 0; for _, u in ipairs(ref.heroes) do if u.t == "d" or u.t == "k" then n = n + 1; falsy(u.rid) end end
  eq(n, 2, "the fixture seats the prototype's surgeon and Halvar")
end)

test("bells in the campaign: a later siege starts at the first wall still standing", function()
  local r = newRun()
  r:addRecruit("sella"); r:addRecruit("bram")
  r.lost = 2
  local s = r:bellsState()
  eq(s.front, 3)
  for _, u in ipairs(s.heroes) do truthy(u.w >= 3 and BW.valid(u.w, u.l), u.t .. " on a standing wall's span") end
  local seen = {}
  for _, u in ipairs(s.heroes) do local k = u.w .. "/" .. u.l; falsy(seen[k], "one hero a post"); seen[k] = true end
  for l, v in pairs(s.foes) do truthy(BW.valid(3, l)); eq(v.w, 3) end
end)

test("bells in the campaign: the result: the fallen die, only newly lost walls change the run, held or lost", function()
  local r = newRun()
  r.lost = 1
  local s = r:bellsState()
  for _, u in ipairs(s.heroes) do if u.rid == "aldo" then u.h = 0 end end
  s.front, s.outcome = 4, "Dawn"
  r:afterBells(s)
  falsy(r:recruitById("aldo")); truthy(r:recruitById("tam"))
  eq(#r.fallen, 1); eq(r.fallen[1].name, "Garmund")
  eq(r.lost, 3); eq(r.phase, "camp"); eq(r.siege, 2)
  local r2 = newRun()
  local s2 = r2:bellsState(); s2.front, s2.outcome = 1, "The captain fell"
  r2:afterBells(s2); eq(r2.lost, 0); eq(r2.phase, "camp", "the enemy leader dead: the defenders won")
  local r3 = newRun()
  local s3 = r3:bellsState(); s3.front, s3.outcome = 7, "Lost"
  r3:afterBells(s3); eq(r3.phase, "lost"); eq(r3.lost, 5)
end)

test("bells: a siege saved part-way comes back as it was; a broken one is dropped or mended", function()
  local r = newRun()
  r:addRecruit("sella")
  r.battle = r:bellsState({ flood = true, knocked = true })
  local s = r.battle
  BW.move(s, BW.at(s, 1, 3), 2, 4)
  s = BW.resolve(s); r.battle = s
  BW.toggleFlood(s); BW.at(s, 1, 5).h = 4
  local r2 = assert(Run.load(r:save(), D))
  local t = r2.battle
  truthy(t, "the siege is in the save"); eq(r2.battleVersion, Run.Bells.VERSION)
  eq(t.turn, s.turn); eq(t.front, s.front); eq(t.release, true); eq(t.bell, true)
  for i, u in ipairs(s.heroes) do
    local v = t.heroes[i]
    eq(v.t, u.t); eq(v.w, u.w); eq(v.l, u.l); eq(v.h, u.h); eq(v.limit, u.limit); eq(v.rid, u.rid)
  end
  for l, v in pairs(s.foes) do eq(t.foes[l].t, v.t); eq(t.foes[l].h, v.h) end
  eq(BW.resolve(t).front, BW.resolve(s).front, "it plays out the same")
  falsy(Run.migrateBattle({ heroes = { { t = "zz", w = 1, l = 1 } } }, { lost = 0 }), "nobody this game knows")
  local m = Run.migrateBattle({ heroes = { { t = "g", w = 1, l = 3 } } }, { lost = 0 })
  truthy(next(m.foes), "no host saved: this round's wave"); eq(m.heroes[1].h, BW.book.g[4]); eq(m.turn, 1)
  falsy(Run.migrateBattle(s, { lost = 0, battleVersion = 99 }), "from a newer game")
end)


test("bells scenes: a close-up for the first clash and for moments that matter, one a round, never twice running", function()
  local S = require("src.bells.scenes")
  local s = BW.new({})
  s.foes = { [3] = bellsFoe("s", 3), [5] = bellsFoe("s", 5) }
  local _, frames = BW.resolve(s)
  local clash = frameOf(frames, "Clash")
  local mem = {}
  local first = S.pick(mem, clash, 1)
  truthy(first and first.kind == "close", "the siege's first clash")
  falsy(S.pick(mem, clash, 1), "one a round")
  falsy(S.pick(mem, clash, 2), "an ordinary clash after a close-up: nothing")
  -- a hero cut down: always shown
  local k = BW.new({})
  BW.at(k, 1, 3).h = 1
  k.foes = { [3] = bellsFoe("a", 3) }
  local _, kf = BW.resolve(k)
  local sc = S.pick({ closeups = 3, round = 4, last = "close" }, frameOf(kf, "Clash"), 5)
  truthy(sc and sc.kind == "close" and sc.head:find("cut down Garmund", 1, true), sc and sc.head)
  for _, f in ipairs(frames) do if f.kind ~= "Clash" then falsy(S.pick({}, f, 1), f.kind .. ": no set piece") end end
end)

test("bells scenes: champions clash when a hero meets Sixfingers or Black Swerting, rarely, facing each other", function()
  local S = require("src.bells.scenes")
  local SB = require("src.bells.scenebook")
  local s = BW.new({})
  s.foes = { [3] = bellsFoe("H", 3) }
  local _, frames = BW.resolve(s)
  local mem = {}
  local sc = S.pick(mem, frameOf(frames, "Clash"), 1)
  truthy(sc and sc.kind == "champion", "the first meeting"); eq(sc.foe.t, "H"); eq(sc.hero.t, "g")
  falsy(S.pick(mem, frameOf(frames, "Clash"), 2), "the same two again, nobody down: not again")
  local k = BW.new({})
  k.foes = { [3] = bellsFoe("B", 3, 1) }
  local _, kf = BW.resolve(k)
  local ks = S.pick({}, frameOf(kf, "Clash"), 1)
  eq(ks.picture, "12-killing-blow"); truthy(ks.line:find("cuts down Black Swerting", 1, true))
  -- every hero on the left looks right, every enemy on the right looks left
  for t in pairs(S.HEROES) do eq((SB.LOOKS_RIGHT[t] or false) ~= SB.flip(t, true), true, t .. " looks toward the champion") end
  for t, b in pairs(BW.book) do
    if not S.HEROES[t] then eq((SB.LOOKS_RIGHT[t] or false) ~= SB.flip(t, false), false, t .. " looks toward the hero") end
  end
end)

test("bells scenes: the board says only what it cannot show: the campaign's lines for the siege, as it opens", function()
  local S = require("src.bells.scenes")
  local s = BW.new({})
  falsy(S.storyNote(s, nil), "no lines: nothing")
  falsy(S.storyNote(s, {}), "no lines: nothing")
  eq(S.storyNote(s, { "The host comes hungry, and fewer." }).text, "The host comes hungry, and fewer.")
  s.turn = 2; falsy(S.storyNote(s, { "x" }), "once, as it opens")
end)

out(("%d passed, %d failed"):format(passed, failed))
return failed == 0, table.concat(lines, "\n")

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

test("board: shield wall halves the damage a company takes", function()
  local b1, b2 = board(nil, 9), board(nil, 9)
  local e1, e2 = b1:newBand("bog_hound", 3, 1), b2:newBand("bog_hound", 3, 1)
  b2.shielded = { [1] = true }
  local w = R.weapon(b1, e1)
  near(b2:strikeDamage(e2, b2.units[1], w), b1:strikeDamage(e1, b1.units[1], w) * 0.5, 1e-9)
end)

test("board: a unit strikes in proportion to its health", function()
  local b1, b2 = board(nil, 4), board(nil, 4)
  local u1, u2 = b1.units[1], b2.units[1]
  u2.health = u2.health / 2
  local e1, e2 = b1:newBand("bog_hound", 3, 1), b2:newBand("bog_hound", 3, 1)
  near(b2:strikeDamage(u2, e2, R.weapon(b2, u2)), b1:strikeDamage(u1, e1, R.weapon(b1, u1)) / 2, 1e-9)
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

test("board: bands arrive at the foot, where spearmen cannot reach them and they cannot strike", function()
  local b = board(ONE)
  b.G.board_climb_chance = 0
  b.phase = "orders"; b.points = 3
  local band = b:newBand("bog_hound", 3, 1)
  band.stage = "foot"
  b:endRound()
  near(band.health, band.max, 1e-9, "the band at the foot was not hit")
  near(b.units[1].health, b.units[1].max, 1e-9, "the spearmen were not hit")
  b.G.board_climb_chance = 1
  b:endRound()
  eq(band.stage, "wall", "with a certain climb the band wins a foothold")
end)

test("board: ladder poles halve the climb chance; fittings come from stock, only before a wave", function()
  local b = board(ONE)
  local base = b:climbChance(1)
  truthy(b:cycleFitting(1)); eq(b.walls[1].fitting.id, "ladder_poles")
  near(b:climbChance(1), base * D.fittings.ladder_poles.climb_mult, 1e-9)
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
  near(band.health, band.max - D.fittings.oil_vats.damage, 1e-9)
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

test("board: the wall covers its defenders from below; a champion strikes harder", function()
  local b1, b2 = board(FIELD, 5), board(FIELD, 5)
  local e1, e2 = b1:newBand("host_spearman", 5, 2), b2:newBand("host_spearman", 5, 2)
  local w = R.weapon(b1, e1)
  local onWall = b1:strikeDamage(e1, b1.units[1], w)
  local inField = b2:strikeDamage(e2, { side = "ally", field = true, wall = 2, def = b2.units[1].def, status = {}, buffs = {} }, w)
  near(onWall, inField * D.globals.board_wall_cover, 1e-9, "the same blow, with and without the wall")
  local b3, b4 = board(FIELD, 6), board(FIELD, 6)
  local plain, led = b3:newBand("host_axeman", 4, 2), b4:newBand("host_axeman", 4, 2)
  led.champion = "Test"
  near(b4:strikeDamage(led, nil, R.weapon(b4, led)), b3:strikeDamage(plain, nil, R.weapon(b3, plain)) * (1 + D.globals.board_champion_bonus), 1e-9)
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
  truthy(r:recruitById("bram"), "Bram came back with Tam")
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
  truthy(r.warned); eq(aldo.task, nil, "riders called Aldo home")
  eq(r.res.iron, iron + math.ceil(r:men(aldo) / D.tasks.mine.per_men), "one day's ore, nothing from the watchpost")
  truthy(not r:recruitById("sella"), "the watchpost search was cut short")
  truthy(not r:assign("aldo", "timber"), "no task that would not be back in time")
end)

test("run: rooms start as ruins; restoring one needs its folk and resources, and is remembered", function()
  local r = newRun()
  r.arrival = 50
  r.res = { wood = 100, stone = 100, iron = 100, pitch = 100 }
  truthy(not r:craft("oil_vats"), "the workshop is a ruin")
  truthy(r:restore("workshop")); eq(r.res.wood, 100 - D.rooms.workshop.cost.wood)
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
  eq(h[1].room, "workshop"); eq(h[1].by, "You"); eq(h[2].room, "forge"); eq(h[2].by, "Hild Ambry")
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
  local e = b:newBand("host_spearman", 5, 1)
  local plain = Board.new(r:boardOptions()); for _, x in ipairs(plain.units) do x.drill = nil end
  local u2; for _, x in ipairs(plain.units) do if x.rid == "aldo" then u2 = x end end
  local e2 = plain:newBand("host_spearman", 5, 1)
  near(b:strikeDamage(u, e, R.weapon(b, u)),
       plain:strikeDamage(u2, e2, R.weapon(plain, u2)) * (1 + D.globals.run_drill_bonus * D.globals.run_drill_max), 1e-9)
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
  local b = Board.new(r:boardOptions())
  local tam; for _, u in ipairs(b.units) do if u.rid == "tam" then tam = u end end
  b:hurt(tam, tam.health + 1)
  b.phase = "lost"
  r:afterSiege(b)
  eq(r.phase, "lost")
  eq(r.fallen[1].name, "Tam Brennick")
  local c = r.chronicle
  truthy(c and not c.held); eq(#c.built, 2); eq(c.built[1].room, "The workshop"); eq(c.fallen[1].name, "Tam Brennick")
  local back = load("return " .. U.serialize(c))()
  eq(back.built[2].room, "The hall of the fallen"); eq(back.siege, c.siege)
end)

test("run: gear changes how hard a company strikes and how much it takes on the board", function()
  local r = newRun(8)
  r.phase = "siege"
  local plain = Board.new(r:boardOptions())
  r:recruitById("aldo").gear = { weapon = "iron_spears", armour = "mail" }
  local geared = Board.new(r:boardOptions())
  local u1, u2 = plain.units[1], geared.units[1]
  local e1, e2 = plain:newBand("host_spearman", 5, 1), geared:newBand("host_spearman", 5, 1)
  near(geared:strikeDamage(u2, e2, R.weapon(geared, u2)), plain:strikeDamage(u1, e1, R.weapon(plain, u1)) * 1.25, 1e-9)
  e1.stage, e2.stage = "wall", "wall"
  near(geared:strikeDamage(e2, u2, R.weapon(geared, e2)), plain:strikeDamage(e1, u1, R.weapon(plain, e1)) * 0.8, 1e-9)
end)

test("run: a siege's losses carry over; the next siege is fiercer; three sieges win the run", function()
  local r = newRun(4)
  while r.phase == "camp" do r:endDay() end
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
  eq(r:recruitById("aldo").health, 30); eq(r:recruitById("tam"), nil, "Tam fell")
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
  -- Bump Aldo: a popup of tasks.
  truthy(g.mode.on_bump(g, aldo, aldo.x, aldo.y))
  local timber
  for _, o in ipairs(g.prompt.options) do if o.label == D.tasks.timber.name then timber = o end end
  truthy(timber and timber.fade and not timber.disabled)
  timber.act()
  local n2, gone = heroes()
  eq(n2, n - 1); eq(gone, nil, "Aldo has left the hall")
  -- The heap: restore the workshop once there is wood.
  truthy(g.mode.on_bump(g, nil, ws[1], ws[2]))
  truthy(g.prompt.options[1].disabled, "no wood yet")
  r.res.wood = 20
  g.mode.on_bump(g, nil, ws[1], ws[2])
  g.prompt.options[1].act()
  eq(g.world:terrainId(ws[1], ws[2]), "workbench", "the workshop is back")
  truthy(g.mode.on_bump(g, nil, ws[1], ws[2])); eq(g.prompt.title, D.rooms.workshop.name)
  -- The bed: two nights, and Aldo is back with wood and Wenna the herbwoman, who waits in the hall.
  local bx, by
  for y = 0, g.world.h - 1 do for x = 0, g.world.w - 1 do if g.world:terrainId(x, y) == "bed" then bx, by = x, y end end end
  for _ = 1, 2 do truthy(g.mode.on_bump(g, nil, bx, by)); g.prompt.options[1].act() end
  eq(r.day, 3); eq(select(1, heroes()), n); truthy(r:hasFolk("wenna"))
  local wenna; for _, a in ipairs(g.world.actors) do if a.folk == "wenna" then wenna = a end end
  truthy(wenna, "Wenna is in the fortress")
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

out(("%d passed, %d failed"):format(passed, failed))
return failed == 0, table.concat(lines, "\n")

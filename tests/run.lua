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

out("Tickbound engine tests")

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

test("smoke: 300 random player actions in the crypt, then the arena", function()
  for _, mode in ipairs({ "dungeon", "arena" }) do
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

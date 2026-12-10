-- AI brains (bible: AI brains). Contract: each call performs exactly one Action or passes
-- (budget set to 0). A brain never changes position, health or statuses directly.
local U = require("src.util")
local R = require("src.rules")
local S = require("src.status")
local P = require("src.perception")
local A = require("src.actions")
local Path = require("src.path")

local B = {}

local function act(game, a, id, ctx) return (A.perform(game, a, id, ctx)) end

local function stepToward(game, a, tx, ty)
  if a.path_wait > 0 then return false end
  local recompute = not a.path or #a.path == 0 or a.path_age >= game.G.path_recompute_every
    or not a.path_goal or U.manhattan(a.path_goal[1], a.path_goal[2], tx, ty) > 1
  if recompute then
    a.path = Path.find(game, a, tx, ty)
    a.path_goal = { tx, ty }
    a.path_age = 0
    if not a.path then a.path_wait = game.G.path_retry_ticks; return false end
  end
  local nxt = a.path[1]
  if not nxt then return false end
  local dx, dy = nxt[1] - a.x, nxt[2] - a.y
  if math.abs(dx) + math.abs(dy) ~= 1 then a.path = nil; return false end
  local ok = A.tryMove(game, a, dx, dy)
  if ok then
    if a.x == nxt[1] and a.y == nxt[2] then table.remove(a.path, 1) end
    a.path_age = a.path_age + 1
  else
    a.path = nil
  end
  return ok
end

local function stepAway(game, a, from)
  local best, bestD = nil, U.manhattan(a.x, a.y, from.x, from.y)
  for _, d in ipairs(U.DIRS) do
    local x, y = a.x + d[1], a.y + d[2]
    if game.world:isFree(a, x, y) and not R.hazardStatus(game.world:terrain(x, y)) then
      local dd = U.manhattan(x, y, from.x, from.y)
      if dd > bestD then best, bestD = d, dd end
    end
  end
  if not best then return false end
  return act(game, a, "step", { tx = a.x + best[1], ty = a.y + best[2] })
end

local function adjacent(a, t) return U.manhattan(a.x, a.y, t.x, t.y) == 1 end

local function melee(game, a, t)
  local dx, dy = U.cardinalToward(a.x, a.y, t.x, t.y)
  return act(game, a, "attack", { tx = t.x, ty = t.y, dir = { dx, dy } })
end

local function tryPowers(game, a, t)
  if a.power_timer > 0 or #a.def.powers == 0 then return false end
  local list = {}
  for _, p in ipairs(a.def.powers) do list[#list + 1] = p end
  game.rng:shuffle(list)
  for _, id in ipairs(list) do
    local def = game.D.actions[id]
    local inRange = def.shape == "self" or def.shape == "burst"
      or U.dist(a.x, a.y, t.x, t.y) <= (type(def.range) == "number" and def.range or 1)
    local useful = not (def.shape == "burst" and U.chebyshev(a.x, a.y, t.x, t.y) > def.radius)
    if inRange and useful and P.canSee(game, a, t)
       and (def.shape ~= "bolt" or game.world:los(a.x, a.y, t.x, t.y)) then
      if A.perform(game, a, id, { target = t, tx = t.x, ty = t.y }) then
        a.power_timer = game.rng:int(a.def.power_delay[1], a.def.power_delay[2])
        return true
      end
    end
  end
  return false
end

local function idle(game, a)
  if a.awareness == "searching" and a.last_known then
    if a.x == a.last_known.x and a.y == a.last_known.y then
      a.last_known = nil
      return false
    end
    return stepToward(game, a, a.last_known.x, a.last_known.y)
  end
  return false
end

-- The order from the bible: flee, power, back off, shoot, melee, approach, pass.
function B.brain_normal(game, a)
  local t = P.update(game, a)
  if not t then return idle(game, a) end
  local G = game.G
  local frac = a.health / R.maxHealth(game, a)
  if a.def.flee_at > 0 and frac < a.def.flee_at then
    if a.awareness ~= "fleeing" then
      a.awareness = "fleeing"
      if game.world:isVisible(a.x, a.y) then game:emit("text", { actor = a, text = "Flees", ramp = "stone" }) end
    end
    if game.rng:chance(G.flee_scream_chance) then P.noise(game, a.x, a.y, 5, a) end
    if stepAway(game, a, t) then return true end
  elseif a.awareness == "fleeing" and frac > a.def.flee_at + G.flee_recover_margin then
    a.awareness = "alert"
  end
  if tryPowers(game, a, t) then return true end
  local rw = R.rangedWeapon(game, a)
  local d = U.manhattan(a.x, a.y, t.x, t.y)
  if rw then
    if d < a.def.back_off and stepAway(game, a, t) then return true end
    if U.dist(a.x, a.y, t.x, t.y) <= rw.reach and game.world:los(a.x, a.y, t.x, t.y) and d > 1 then
      return act(game, a, "shoot", { target = t })
    end
  end
  if adjacent(a, t) then return melee(game, a, t) end
  if a.def.move_speed > 0 then return stepToward(game, a, t.x, t.y) end
  return false
end

-- Straight toward the target by the larger axis; no pathfinding.
function B.brain_stupid(game, a)
  local t = P.update(game, a)
  if not t then return idle(game, a) end
  if adjacent(a, t) then return melee(game, a, t) end
  local dx, dy = U.cardinalToward(a.x, a.y, t.x, t.y)
  return A.tryMove(game, a, dx, dy)
end

function B.brain_random(game, a)
  local t = P.update(game, a)
  if t and adjacent(a, t) then return melee(game, a, t) end
  local d = U.DIRS[game.rng:int(1, 4)]
  return A.tryMove(game, a, d[1], d[2])
end

function B.brain_static(game, a)
  local t = P.update(game, a)
  if not t then return false end
  if tryPowers(game, a, t) then return true end
  if adjacent(a, t) then return melee(game, a, t) end
  return false
end

-- Ally: stays within 2 tiles of the player, fights the player's target.
function B.brain_follower(game, a)
  local player = game.player
  if player.dead then return false end
  local t = P.update(game, a)
  if t and adjacent(a, t) then return melee(game, a, t) end
  local dp = U.manhattan(a.x, a.y, player.x, player.y)
  if t and U.manhattan(t.x, t.y, player.x, player.y) <= 4 and dp <= 4 then
    return stepToward(game, a, t.x, t.y)
  end
  if dp > 2 then return stepToward(game, a, player.x, player.y) end
  return false
end

-- The nearest hostile that a can see within range, in actor order (deterministic).
local function nearestHostile(game, a, range, needLos)
  local best, bestD
  for _, o in ipairs(game.world.actors) do
    if not o.dead and R.hostile(a, o) then
      local d = U.dist(a.x, a.y, o.x, o.y)
      if d <= range and (not bestD or d < bestD) and P.canSee(game, a, o)
         and (not needLos or game.world:los(a.x, a.y, o.x, o.y)) then
        best, bestD = o, d
      end
    end
  end
  return best
end

local function adjacentHostile(game, a)
  for _, d in ipairs(U.DIRS) do
    local o = game.world:actorAt(a.x + d[1], a.y + d[2])
    if o and R.hostile(a, o) then return o end
  end
end

-- Siege company: holds its tile. Fights what is next to it, else shoots the nearest enemy in range.
function B.brain_hold(game, a)
  local t = adjacentHostile(game, a)
  if t then return melee(game, a, t) end
  local rw = R.rangedWeapon(game, a)
  if rw then
    t = nearestHostile(game, a, rw.reach, true)
    if t then return act(game, a, "shoot", { target = t }) end
  end
  return false
end

-- Siege attacker: fights what is next to it, shoots if it can, else marches on the goal the mode
-- set (game.siege_goal). Bumping a defender on the way attacks it (bible: bump table).
function B.brain_assault(game, a)
  local t = adjacentHostile(game, a)
  if t then return melee(game, a, t) end
  local seen = nearestHostile(game, a, P.sight(a), false)
  if seen and tryPowers(game, a, seen) then return true end
  local rw = R.rangedWeapon(game, a)
  if rw then
    t = nearestHostile(game, a, rw.reach, true)
    if t and U.manhattan(a.x, a.y, t.x, t.y) > 1 then return act(game, a, "shoot", { target = t }) end
  end
  local goal = game.siege_goal
  if goal and a.def.move_speed > 0 then return stepToward(game, a, goal.x, goal.y) end
  return false
end

function B.none() return false end

-- Called by the game loop. Enforces the contract: no action means the budget goes to 0.
function B.think(game, a)
  local id = a.brain or a.def.brain -- a mode may give an actor another brain when it spawns it
  local fn = B[id]
  if not fn then error("Unknown brain '" .. tostring(id) .. "' on " .. a.kind, 0) end
  local before = a.budget
  local acted = fn(game, a)
  if not acted or a.budget == before then a.budget = 0 end
end

return B

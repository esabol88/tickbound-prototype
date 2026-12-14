-- The action executor and effect primitives (bible: Actions), plus the bump table (bible: Movement).
local U = require("src.util")
local R = require("src.rules")
local S = require("src.status")
local C = require("src.combat")
local P = require("src.perception")
local Actor = require("src.actor")

local A = {}
local prim = {}
A.primitives = prim

---------------------------------------------------------------------------
-- Shapes: each returns a list of { x, y, actor } targets, or nil if the action cannot reach.
---------------------------------------------------------------------------
local function tileTarget(game, x, y) return { x = x, y = y, actor = game.world:actorAt(x, y) } end

local function rangeOf(game, actor, def)
  if def.range == "weapon" then
    local w = R.rangedWeapon(game, actor) or R.weapon(game, actor)
    return w.reach
  end
  return def.range
end

-- Walk a line from the actor toward a tile or along a direction; stop at the first actor or wall.
local function boltPath(game, actor, ctx, range)
  local world = game.world
  local ex, ey
  if ctx.target then ex, ey = ctx.target.x, ctx.target.y
  elseif ctx.dir then ex, ey = actor.x + ctx.dir[1] * range, actor.y + ctx.dir[2] * range
  elseif ctx.tx then ex, ey = ctx.tx, ctx.ty
  else return nil end
  local path = {}
  for _, p in ipairs(U.line(actor.x, actor.y, ex, ey)) do
    local x, y = p[1], p[2]
    if U.dist(actor.x, actor.y, x, y) > range + 0.5 then break end
    if world:blocksSight(x, y) or not world:terrain(x, y).flyable then break end
    path[#path + 1] = { x, y }
    if world:actorAt(x, y) then break end
  end
  return path
end

local SHAPES = {}

SHAPES.self = function(game, actor) return { tileTarget(game, actor.x, actor.y) } end

SHAPES.adjacent = function(game, actor, def, ctx)
  local x, y = ctx.tx, ctx.ty
  if not x and ctx.dir then x, y = actor.x + ctx.dir[1], actor.y + ctx.dir[2] end
  if not x or U.manhattan(actor.x, actor.y, x, y) ~= 1 then return nil end
  return { tileTarget(game, x, y) }
end

SHAPES.bolt = function(game, actor, def, ctx)
  local path = boltPath(game, actor, ctx, rangeOf(game, actor, def))
  if not path or #path == 0 then return nil end
  ctx.path = path
  local last = path[#path]
  return { tileTarget(game, last[1], last[2]) }
end

SHAPES.line = function(game, actor, def, ctx)
  local range = rangeOf(game, actor, def)
  local out = {}
  local world = game.world
  local ex, ey
  if ctx.dir then ex, ey = actor.x + ctx.dir[1] * range, actor.y + ctx.dir[2] * range else ex, ey = ctx.tx, ctx.ty end
  for _, p in ipairs(U.line(actor.x, actor.y, ex, ey)) do
    if world:blocksSight(p[1], p[2]) then break end
    out[#out + 1] = tileTarget(game, p[1], p[2])
  end
  ctx.path = out
  return #out > 0 and out or nil
end

local function square(game, cx, cy, r, skip)
  local out = {}
  for y = cy - r, cy + r do
    for x = cx - r, cx + r do
      if game.world:inBounds(x, y) and not (skip and x == skip.x and y == skip.y) then
        out[#out + 1] = tileTarget(game, x, y)
      end
    end
  end
  return out
end

SHAPES.burst = function(game, actor, def) return square(game, actor.x, actor.y, def.radius, actor) end

SHAPES.area = function(game, actor, def, ctx)
  if not ctx.tx or U.dist(actor.x, actor.y, ctx.tx, ctx.ty) > rangeOf(game, actor, def) then return nil end
  if actor.is_player and not game.world:isVisible(ctx.tx, ctx.ty) then return nil end
  return square(game, ctx.tx, ctx.ty, def.radius)
end

SHAPES.actor = function(game, actor, def, ctx)
  local t = ctx.target
  if not t or t.dead or U.dist(actor.x, actor.y, t.x, t.y) > rangeOf(game, actor, def) then return nil end
  if not P.canSee(game, actor, t) then return nil end
  return { { x = t.x, y = t.y, actor = t } }
end

---------------------------------------------------------------------------
-- The executor. Resolution order is the bible's, steps 1 to 7.
---------------------------------------------------------------------------
function A.perform(game, actor, id, ctx)
  ctx = ctx or {}
  local def = game.D.actions[id]
  assert(def, "unknown action " .. tostring(id))
  if actor.dead then return false, "dead" end

  -- 1 Check
  if (actor.cooldowns[id] or 0) > 0 or (actor.cooldowns.__global or 0) > 0 then return false, "cooldown" end
  if def.energy > 0 then
    if actor.energy < def.energy then return false, "energy" end
    if S.level(actor, "negated") > 0 or S.level(actor, "stunned") > 0.5 then return false, "negated" end
  end
  local shape = SHAPES[def.shape]
  local targets = shape(game, actor, def, ctx)
  if not targets then return false, "target" end

  -- 2 Pay energy
  actor.energy = actor.energy - def.energy

  -- 3 Effects
  local res = { time = nil, extra = 0, cancel = false }
  local e = { game = game, actor = actor, def = def, ctx = ctx, res = res }
  for _, t in ipairs(targets) do
    for _, eff in ipairs(def.effects) do
      A.runEffect(e, eff, t)
      if res.cancel then break end
    end
    if res.cancel then break end
  end

  -- 4 Time
  local cost
  if res.cancel then
    cost = 0
    actor.energy = actor.energy + def.energy
  elseif def.time == "step" then
    cost = res.time or R.stepCost(game, actor, actor.x, actor.y)
  elseif def.time == "weapon" then
    cost = (res.time or 12) * R.timeMult(game, actor)
  else
    cost = def.time * R.timeMult(game, actor)
  end
  cost = math.ceil(cost + res.extra)
  game:chargeTime(actor, cost)
  if res.cancel then return false, "cancelled" end

  -- 5 Noise
  if def.noise > 0 then
    local n = def.noise * game.world:terrain(actor.x, actor.y).noise_mult
    if actor.is_player and actor.sneaking then n = n * game.G.sneak_noise end
    P.noise(game, actor.x, actor.y, n, actor)
  end

  -- 6 Cooldowns
  if def.cooldown > 0 then actor.cooldowns[id] = def.cooldown end
  if def.global_cooldown > 0 then actor.cooldowns.__global = def.global_cooldown end

  -- 7 Animation lock
  if actor.is_player then game.block = math.max(game.block, def.block_ticks) end

  if def.energy > 0 and not actor.is_player and game.world:isVisible(actor.x, actor.y) then
    game:msg(("{c1}%s{white} uses {c2}%s{white}."):format(Actor.displayName(actor, true), def.name))
    game:emit("sound", { name = "cast", x = actor.x, y = actor.y })
  end
  return true
end

function A.runEffect(e, eff, t)
  local f = prim[eff[1]]
  if not f then error("Unknown effect primitive '" .. tostring(eff[1]) .. "' in action " .. e.def.id, 0) end
  f(e, eff, t)
end

local function face(actor, dx, dy)
  local d = U.dirIndex(U.sign(dx), 0) or U.dirIndex(0, U.sign(dy))
  if dx ~= 0 and dy ~= 0 then d = U.dirIndex(U.cardinalToward(0, 0, dx, dy)) end
  if d then actor.facing = d end
  if dx < 0 then actor.face_left = true elseif dx > 0 then actor.face_left = false end
end
A.face = face

---------------------------------------------------------------------------
-- Movement primitives
---------------------------------------------------------------------------
prim.step = function(e, eff, t)
  local game, a = e.game, e.actor
  if not game.world:isFree(a, t.x, t.y) then e.res.cancel = true; return end
  e.res.time = R.stepCost(game, a, t.x, t.y)
  face(a, t.x - a.x, t.y - a.y)
  a.fx, a.fy = a.x, a.y
  game.world:moveActor(a, t.x, t.y)
  a.move_fraction = 0
  if a.is_player then
    game:emit("sound", { name = "step", x = a.x, y = a.y, volume = 0.3 })
    game:pickUp(a)
  end
end

prim.nudge = function(e, eff, t)
  local a, G = e.actor, e.game.G
  a.ox, a.oy = (t.x - a.x) * G.bump_nudge, (t.y - a.y) * G.bump_nudge
  if a.is_player then e.game:emit("sound", { name = "bump", x = a.x, y = a.y }) end
end

prim.open_door = function(e, eff, t)
  local game, a = e.game, e.actor
  local tr = game.world:terrain(t.x, t.y)
  if tr.door == "closed" then
    game.world:setTerrain(t.x, t.y, "door_open")
  elseif tr.door == "locked" and Actor.countItem(a, "iron_key") > 0 then
    game.world:setTerrain(t.x, t.y, "door_open")
    if a.is_player then game:msg("You unlock the door with the {c1}iron key{white}.") end
  else
    e.res.cancel = true
    return
  end
  game:emit("sound", { name = "door", x = t.x, y = t.y })
end

prim.swap = function(e, eff, t)
  local game, a = e.game, e.actor
  local o = t.actor
  if not o or o.is_player then e.res.cancel = true; return end
  local ax, ay = a.x, a.y
  game.world:remove(o)
  a.fx, a.fy = a.x, a.y
  game.world:moveActor(a, t.x, t.y)
  game.world:add(o, ax, ay)
  o.fx, o.fy, o.dx, o.dy = t.x, t.y, t.x, t.y
  o.move_fraction = 0
  a.move_fraction = 0
  face(a, t.x - ax, t.y - ay)
  e.res.time = R.stepCost(game, a, t.x, t.y)
end

prim.talk = function(e, eff, t)
  local o = t.actor
  if not o then e.res.cancel = true; return end
  local line = o.def.talk or "...has nothing to say."
  e.game:msg(("{c1}%s{white}: %s"):format(Actor.displayName(o, true), line))
end

---------------------------------------------------------------------------
-- Combat primitives
---------------------------------------------------------------------------
local WIDE = { -- extra tiles for a wide swing, relative to the attack direction (bible: Combat > Wide swings)
  [1] = { { -1, 0 }, { -1, -1 }, { 1, -1 }, { 1, 0 } },
  [2] = { { 0, -1 }, { 1, -1 }, { 1, 1 }, { 0, 1 } },
  [3] = { { 1, 0 }, { 1, 1 }, { -1, 1 }, { -1, 0 } },
  [4] = { { 0, 1 }, { -1, 1 }, { -1, -1 }, { 0, -1 } },
}

prim.weapon_attack = function(e, eff, t)
  local game, a = e.game, e.actor
  local target = t.actor
  local ranged = e.def.shape == "bolt"
  local w = ranged and (R.rangedWeapon(game, a) or R.weapon(game, a)) or R.weapon(game, a)
  e.res.time = w.time
  if ranged then game:emit("projectile", { from = { a.x, a.y }, path = e.ctx.path, ramp = "moss" }) end
  if not target or target == a then return end
  local dx, dy = U.cardinalToward(a.x, a.y, target.x, target.y)
  face(a, dx, dy)
  if not ranged then
    a.ox, a.oy = dx * game.G.attack_lean, dy * game.G.attack_lean
    game:emit("swing", { actor = a, dx = dx, dy = dy })
  end
  local targets = { target }
  if w.wide and not ranged then
    for _, off in ipairs(WIDE[U.dirIndex(dx, dy)]) do
      local o = game.world:actorAt(a.x + off[1], a.y + off[2])
      if o and o ~= a and R.hostile(a, o) then targets[#targets + 1] = o end
    end
  end
  for i, o in ipairs(targets) do
    local frac = i == 1 and 1 or 1 / (2 + (#targets - 1) - 1)
    local r = C.hit(game, a, o, w, { dir = { dx, dy }, frac = frac })
    if i == 1 then e.res.extra = e.res.extra + (r.extra_time or 0) end
  end
  if a.is_player and a.equip.weapon and w.wear > 0 then game:wearWeapon(a, w) end
end

prim.damage = function(e, eff, t)
  local o = t.actor
  if not o or o == e.actor then return end
  local a = e.actor
  local dx, dy = U.cardinalToward(a.x, a.y, o.x, o.y)
  C.hit(e.game, a, o, {
    phys = eff.phys or 0, mag = eff.mag or 0, variance = eff.variance or 0, crit = eff.crit or 0,
    statuses = eff.statuses, scale_stat = eff.scale_stat, category = "spell", verb = eff.verb or "hit",
  }, { dir = (dx ~= 0 or dy ~= 0) and { dx, dy } or nil })
end

prim.apply_status = function(e, eff, t)
  local o = t.actor
  if o and (o ~= e.actor or e.def.shape == "self") then S.add(e.game, o, eff.status, eff.amount) end
end

prim.cure = function(e, eff, t)
  if not t.actor then return end
  for _, s in ipairs(eff.statuses) do S.cure(e.game, t.actor, s) end
end

prim.heal = function(e, eff, t)
  local o = t.actor
  if not o then return end
  local maxh = R.maxHealth(e.game, o)
  local h = eff.amount or (eff.fraction or 0) * maxh
  o.health = math.min(maxh, o.health + h)
  e.game:emit("sound", { name = "heal", x = o.x, y = o.y })
end

prim.restore = function(e, eff, t)
  local game, o = e.game, t.actor
  if not o then return end
  if eff.what == "poise" then
    local m = R.maxPoise(game, o)
    o.poise = math.min(m, o.poise + (eff.amount or (eff.fraction or 0) * m))
  elseif eff.what == "energy" then
    local m = R.maxEnergy(game, o)
    o.energy = math.min(m, o.energy + (eff.amount or (eff.fraction or 0) * m))
  elseif eff.what == "food" and o.food then
    local amt = eff.amount == "item" and (e.ctx.item and game.D.items[e.ctx.item].food or 0) or eff.amount
    o.food = math.min(game.G.food_max, o.food + amt)
    game:msg(("You eat. Food {c2}%d{white}."):format(math.floor(o.food)))
  end
end

local function pushAlong(game, o, dx, dy, dist)
  local moved = 0
  for _ = 1, dist do
    local nx, ny = o.x + dx, o.y + dy
    if not game.world:isFree(o, nx, ny) then break end
    game.world:moveActor(o, nx, ny)
    moved = moved + 1
  end
  if moved > 0 then o.warp = true; o.move_fraction = 0 end
  return moved
end

prim.push = function(e, eff, t)
  local o = t.actor
  if not o or o == e.actor or not C.canBeMoved(o) then return end
  local dx, dy = U.cardinalToward(e.actor.x, e.actor.y, o.x, o.y)
  pushAlong(e.game, o, dx, dy, eff.distance or 1)
  if not R.hostile(o, e.actor) and e.def.violent then o.grudge[e.actor.uid] = true end
end

prim.pull = function(e, eff, t)
  local o = t.actor
  if not o or o == e.actor or not C.canBeMoved(o) then return end
  local dx, dy = U.cardinalToward(o.x, o.y, e.actor.x, e.actor.y)
  pushAlong(e.game, o, dx, dy, eff.distance or 1)
end

prim.teleport = function(e, eff, t)
  local game, a = e.game, e.actor
  local r = eff.radius or 5
  for _ = 1, 30 do
    local x = a.x + game.rng:int(-r, r)
    local y = a.y + game.rng:int(-r, r)
    if game.world:isFree(a, x, y) then
      game.world:moveActor(a, x, y)
      a.warp = true
      a.move_fraction = 0
      return
    end
  end
  e.res.cancel = true
end

prim.swap_places = prim.swap

prim.summon = function(e, eff, t)
  local game, a = e.game, e.actor
  local placed = 0
  for r = 1, 3 do
    for y = a.y - r, a.y + r do
      for x = a.x - r, a.x + r do
        if placed < eff.count and game.world:isFree({ def = game.D.actors[eff.actor] }, x, y) then
          local s = game:spawn(eff.actor, x, y, { awake = true })
          s.budget = game.G.summon_budget
          s.faction = a.faction
          s.awareness = "alert"
          s.target = a.target
          s.brain = a.brain -- a summon follows its summoner's orders (for example a siege brain)
          placed = placed + 1
        end
      end
    end
  end
  if placed == 0 then e.res.cancel = true end
end

prim.projectile = function(e, eff, t)
  local game = e.game
  game:emit("projectile", { from = { e.actor.x, e.actor.y }, path = e.ctx.path, ramp = "ember" })
  game:emit("sound", { name = "fire", x = t.x, y = t.y })
  for _, sub in ipairs(eff.on_hit) do A.runEffect(e, sub, t) end
end

prim.alter_terrain = function(e, eff, t)
  local game = e.game
  local r = eff.radius or 0
  for y = t.y - r, t.y + r do
    for x = t.x - r, t.x + r do
      if game.world:inBounds(x, y) then
        local tr = game.world:terrain(x, y)
        local ok = not eff.only_flammable or tr.flammable > 0
        if ok and game.rng:chance(eff.chance or 1) then game.world:setTerrain(x, y, eff.to) end
      end
    end
  end
end

prim.light = function(e, eff, t)
  table.insert(e.game.world.tempLights, { x = t.x, y = t.y, r = eff.radius or 4, ticks = eff.ticks or 200 })
  e.game.world.dirty = true
end

prim.buff = function(e, eff, t)
  if t.actor then t.actor.buffs[eff.flag] = eff.ticks or 100 end
end

prim.make_noise = function(e, eff, t)
  P.noise(e.game, t.x, t.y, eff.radius or 5, e.actor)
end

prim.fx = function(e, eff, t)
  local game = e.game
  if eff.text and t.actor then game:emit("text", { actor = t.actor, text = eff.text, ramp = "arcane" }) end
  if eff.particle then game:emit("burst", { x = t.x, y = t.y, particle = eff.particle }) end
  if eff.shake and game.world:isVisible(t.x, t.y) then game:emit("shake", { power = eff.shake, ticks = 8 }) end
end

---------------------------------------------------------------------------
-- The bump table (bible: Movement > Bump to act). The player and creatures share it.
---------------------------------------------------------------------------
-- Holding a direction repeats a move only when the move is walking or fighting: a step onto open ground,
-- opening a closed door (once; then you walk through), or an attack on something hostile. Bumping anything
-- else (a locked door, a wall, a person, the things a mode handles) needs a fresh key press, so a held key
-- does not repeat it.
function A.repeatsWhenHeld(game, a, dx, dy)
  local tx, ty = a.x + dx, a.y + dy
  local world = game.world
  local other = world:actorAt(tx, ty)
  if other then return R.hostile(a, other) end
  if world:terrain(tx, ty).door == "closed" then return true end
  return world:canEnter(a, tx, ty)
end

function A.tryMove(game, a, dx, dy)
  local L = S.level(a, "stunned")
  if L > 0 and game.rng:chance(L) then
    local d = U.DIRS[game.rng:int(1, 4)]
    dx, dy = d[1], d[2]
  end
  local tx, ty = a.x + dx, a.y + dy
  face(a, dx, dy) -- whatever happens (a step, a bump, a word), turn toward it first
  local world = game.world
  local ctx = { tx = tx, ty = ty, dir = { dx, dy } }
  local other = world:actorAt(tx, ty)
  -- A mode may handle the player's bumps itself (the fortress: talking to recruits, the smith, the bed).
  if a.is_player and game.mode.on_bump and game.mode.on_bump(game, other, tx, ty) then return true end
  if other then
    if R.hostile(a, other) then return A.perform(game, a, "attack", ctx) end
    if other.is_player then return false end -- a creature never swaps with the player
    if not R.hostile(other, a) and other.faction ~= "neutral" and C.canBeMoved(other) then
      return A.perform(game, a, "swap", ctx)
    end
    if a.is_player then return A.perform(game, a, "talk", ctx) end
    return false
  end
  local tr = world:terrain(tx, ty)
  if tr.door == "closed" and (a.is_player or a.def.flags.opens_doors) then
    return A.perform(game, a, "open_door", ctx)
  end
  if tr.door == "locked" then
    if Actor.countItem(a, "iron_key") > 0 then return A.perform(game, a, "open_door", ctx) end
    if a.is_player then
      game:msg("The door is locked.")
      return A.perform(game, a, "noisy_bump", ctx)
    end
    return false
  end
  if not world:canEnter(a, tx, ty) then
    if a.is_player then return A.perform(game, a, "nudge", ctx) end
    return false
  end
  return A.perform(game, a, "step", ctx)
end

return A

-- The game: owns the world, the clock and the tick loop (bible: Time model).
-- No LOVE calls here, so the whole simulation runs headless in tests.
local U = require("src.util")
local RNG = require("src.rng")
local Data = require("src.data")
local R = require("src.rules")
local S = require("src.status")
local P = require("src.perception")
local A = require("src.actions")
local B = require("src.brains")
local Actor = require("src.actor")
local World = require("src.world")

local Game = {}
Game.__index = Game

function Game.new(opts)
  opts = opts or {}
  local g = setmetatable({}, Game)
  g.D = opts.data or Data.load()
  g.G = U.copy(g.D.globals)
  g.mode = require("modes." .. (opts.mode or "dungeon"))
  for k, v in pairs(g.mode.globals or {}) do
    if not g.G.tunable[k] then error(("Mode %s may not change global '%s'"):format(g.mode.id, k), 0) end
    g.G[k] = v
  end
  g.rng = RNG.new(opts.seed or 20261210)
  g.seed = opts.seed or 20261210
  g.statusOrder = U.keys(g.D.statuses)
  g.next_uid = 0
  g.log, g.events = {}, {}
  g.tick_count, g.frame = 0, 0
  g.running, g.overtime, g.block = 0, 0, 0
  g.player_actions = 0
  g.extra_next = 0
  g.state = "play"
  g.score = 0
  g.tutorials = {}
  g.player = Actor.newPlayer(g)
  g.run = opts.run -- the campaign this game belongs to (modes/fortress.lua), if any
  g:loadMap(g.mode.map)
  if g.mode.on_start then g.mode.on_start(g) end
  g:msg("{c1}" .. g.world.def.name .. "{white}. " .. (g.mode.intro or "Arrows move, bump to attack. F1 for help."))
  return g
end

function Game:newId() self.next_uid = self.next_uid + 1; return self.next_uid end

function Game:loadMap(id)
  local def = require("maps." .. id)
  self.mapId = id
  self.world = World.new(self, def)
  self.world:add(self.player, def.start[1], def.start[2])
  self.shrine = { def.start[1], def.start[2] }
  for _, p in ipairs(def.actors) do self:spawn(p[1], p[2], p[3]) end
  for _, it in ipairs(def.items) do self.world:addItem(it[2], it[3], it[1]) end
  self.world:refresh(self.player)
end

-- A world made from a map def with its creatures and things in place, the player not yet in it. The
-- fortress keeps its world while the leader is away; expeditions and the delve make theirs this way
-- (modes/expedition.lua).
function Game:makeWorld(def)
  local keep = self.world
  local w = World.new(self, def)
  self.world = w
  for _, p in ipairs(def.actors) do self:spawn(p[1], p[2], p[3]) end
  for _, it in ipairs(def.items) do w:addItem(it[2], it[3], it[1]) end
  self.world = keep
  return w
end

-- Move the player into another world at (x, y), or the nearest free cell if someone stands there.
function Game:enterWorld(w, x, y)
  local p = self.player
  if self.world then self.world:remove(p) end
  self.world = w
  if not w:isFree(p, x, y) then
    local best
    for r = 1, 4 do
      for yy = y - r, y + r do
        for xx = x - r, x + r do
          if not best and w:isFree(p, xx, yy) then best = { xx, yy } end
        end
      end
      if best then break end
    end
    if best then x, y = best[1], best[2] end
  end
  w:add(p, x, y)
  p.move_fraction, p.warp, p.ox, p.oy = 1, false, 0, 0
  self.running, self.overtime, self.block = 0, 0, 0
  w:refresh(p)
end

function Game:spawn(kind, x, y, opts)
  local a = Actor.new(self, kind, opts)
  self.world:add(a, x, y)
  return a
end

---------------------------------------------------------------------------
-- Messages and events (the renderer drains events; tests ignore them)
---------------------------------------------------------------------------
function Game:msg(text)
  self.log[#self.log + 1] = text
  if #self.log > 200 then table.remove(self.log, 1) end
end

function Game:emit(kind, data)
  data.kind = kind
  self.events[#self.events + 1] = data
  if #self.events > 500 then table.remove(self.events, 1) end
end

function Game:tutorial(id)
  if self.tutorials[id] then return end
  self.tutorials[id] = true
  local text = {
    poise = "Your {c2}poise{white} broke. Poise soaks whole hits; it regrows only when no enemy is next to you.",
    engaged = "{c2}Engaged{white}: an enemy is next to you, so your poise will not regrow.",
  }
  if text[id] then self:msg(text[id]) end
end

---------------------------------------------------------------------------
-- Time (bible: Time model > The tick loop)
---------------------------------------------------------------------------
function Game:chargeTime(actor, cost)
  if actor.is_player then
    cost = cost + self.extra_next
    self.extra_next = 0
    self.running = self.running + cost
    for _, a in ipairs(self.world.actors) do
      if not a.is_player and not a.dead then a.budget = a.budget + cost end
    end
    if cost > 0 then self:afterPlayerAction() end
  else
    actor.budget = actor.budget - cost
  end
end

-- The deserter's flinch (modes/prologue.lua: the order burned, so run.burned). Double-tap a direction away from an
-- enemy (main.lua watches for it) and you spring two tiles back in the time of one step, for some energy. The
-- old habit of a man who ran once: it only comes when someone hostile is close behind you.
Game.BACKSTEP_ENERGY = 10
function Game:canBackstep(dx, dy)
  local p, w = self.player, self.world
  if not (self.run and self.run.burned) then return false end
  if p.energy < Game.BACKSTEP_ENERGY then return false, "too tired" end
  local near = false
  for k = 1, 2 do
    local o = w:actorAt(p.x - dx * k, p.y - dy * k)
    if o and not o.dead and R.hostile(p, o) then near = true end
  end
  if not near then return false end
  if not (w:isFree(p, p.x + dx, p.y + dy) and w:isFree(p, p.x + 2 * dx, p.y + 2 * dy)) then return false, "no room" end
  return true
end
function Game:backstep(dx, dy)
  if not self:canBackstep(dx, dy) then return false end
  local p, w = self.player, self.world
  p.energy = p.energy - Game.BACKSTEP_ENERGY
  w:moveActor(p, p.x + 2 * dx, p.y + 2 * dy)
  p.warp, p.move_fraction = true, 0
  w.dirty = true
  w:refresh(p)
  if not self.tutorials.backstep then
    self.tutorials.backstep = true
    self:msg("Old habit: you spring back out of reach. (Double-tap away from an enemy.)")
  end
  self:chargeTime(p, math.ceil(8 / (p.def.move_speed or 1)))
  return true
end
local function inThinkRange(game, a)
  return a.def.flags.always_process
    or U.chebyshev(a.x, a.y, game.player.x, game.player.y) <= game.G.think_radius
end

-- Is any creature still owed a decision?
function Game:anyPending()
  for _, a in ipairs(self.world.actors) do
    if not a.is_player and not a.dead and a.budget > 0 and inThinkRange(self, a) then return true end
  end
  return false
end

function Game:canAct()
  local p = self.player
  return self.state == "play" and not p.dead and self.running == 0 and self.block == 0
    and p.move_fraction == 1 and not p.warp and (p.cooldowns.__global or 0) == 0 and not self:anyPending()
end

-- One fixed tick: 1/40 s.
function Game:tick()
  self.frame = self.frame + 1
  self:updateVisuals()
  -- A mode's clock that runs whether or not anyone acts (the prologue's opening: a line in the dark, a fade in).
  if self.mode.on_frame then self.mode.on_frame(self) end
  if self.block > 0 then self.block = self.block - 1 end
  if self.state ~= "play" then return end

  local busy = self.running > 0
  if not busy and self:anyPending() then
    self.overtime = self.overtime + 1
    busy = true
    if self.overtime > self.G.safety_valve_ticks then
      for _, a in ipairs(self.world.actors) do if not a.is_player then a.budget = -1 end end
      self.overtime = 0
      busy = false
    end
  elseif not busy then
    self.overtime = 0
  end

  if busy then
    if self.running > 0 then self.running = self.running - 1 end
    self.tick_count = self.tick_count + 1
    self:worldTick()
    self:decide()
    if self.mode.on_tick then self.mode.on_tick(self) end
  end
  self.world:refresh(self.player)
end

-- Per-tick systems: statuses, regeneration, food, cooldowns, timers, fire.
function Game:worldTick()
  local G = self.G
  local actors = {}
  for _, a in ipairs(self.world.actors) do actors[#actors + 1] = a end
  local w = self.world
  for _, a in ipairs(actors) do
    if self.world ~= w then return end -- the map was reset mid-tick
    if not a.dead then
      S.tick(self, a)
      for k, v in pairs(a.cooldowns) do a.cooldowns[k] = v > 1 and v - 1 or nil end
      for k, v in pairs(a.buffs) do a.buffs[k] = v > 1 and v - 1 or nil end
      a.since_hurt = a.since_hurt + 1
      if a.power_timer > 0 then a.power_timer = a.power_timer - 1 end
      if a.path_wait > 0 then a.path_wait = a.path_wait - 1 end
      if a.awareness == "searching" then
        a.search = a.search - 1
        if a.search <= 0 then a.awareness = "unaware"; a.last_known = nil end
      end
      if a.awareness == "asleep" then
        a.sleep = a.sleep - 1
        if a.sleep <= 0 then P.wake(self, a) end
      end
      if a.is_player then self:playerRegen(a) else
        a.energy = math.min(R.maxEnergy(self, a), a.energy + G.creature_energy_regen * R.maxEnergy(self, a))
      end
    end
  end
  self.world:tickFire(self.rng)
end

function Game:isEngaged(a)
  for _, d in ipairs(U.DIRS) do
    local o = self.world:actorAt(a.x + d[1], a.y + d[2])
    if o and R.hostile(o, a) and o.awareness ~= "asleep" then return true end
  end
  return false
end

function Game:hostileInSight(a)
  for _, o in ipairs(self.world.actors) do
    if not o.dead and R.hostile(o, a) and o.awareness ~= "asleep" and self.world:isVisible(o.x, o.y) then
      return true
    end
  end
  return false
end

-- Bible: Resources.
function Game:playerRegen(p)
  local G = self.G
  local engaged = self:isEngaged(p)
  if engaged and not p.was_engaged then self:tutorial("engaged") end
  p.was_engaged = engaged
  p.engaged = engaged
  p.food = math.max(0, p.food - 1 / G.food_drain_ticks)
  local starving = p.food <= 0
  local mp = R.maxPoise(self, p)
  if p.since_hurt >= G.poise_delay and not engaged and not starving and p.poise < mp then
    p.poise = math.min(mp, p.poise + G.poise_regen * mp)
  end
  local mh = R.maxHealth(self, p)
  if p.since_hurt >= G.health_delay and not engaged and not starving and p.health < mh
     and S.level(p, "poisoned") == 0 and not self:hostileInSight(p) then
    local gain = math.min(mh - p.health, G.health_regen * mh)
    p.health = p.health + gain
    p.food = math.max(0, p.food - gain * G.health_regen_food_cost)
  end
end

-- Each creature with budget gets at most one decision per tick.
function Game:decide()
  local list = {}
  for _, a in ipairs(self.world.actors) do list[#list + 1] = a end
  local w = self.world
  for _, a in ipairs(list) do
    if self.world ~= w or self.state ~= "play" then return end -- the map was reset mid-tick
    if not a.is_player and not a.dead and a.budget > 0 then
      if not inThinkRange(self, a) then
        a.budget = 0
      elseif a.move_fraction == 1 and not a.warp then
        if a.awareness == "asleep" then
          A.perform(self, a, "wait")
          if self.rng:chance(self.G.sleep_wake_per_wait) then P.wake(self, a) end
        else
          B.think(self, a)
        end
      end
    end
  end
end

-- The picture follows the logic (bible: Movement > Logic and picture). Never changes logic.
function Game:updateVisuals()
  local G = self.G
  for _, a in ipairs(self.world.actors) do
    if a.warp then
      a.dx = U.lerp(a.dx, a.x, 0.5)
      a.dy = U.lerp(a.dy, a.y, 0.5)
      if math.abs(a.dx - a.x) < 0.01 and math.abs(a.dy - a.y) < 0.01 then
        a.dx, a.dy, a.warp, a.move_fraction = a.x, a.y, false, 1
      end
    elseif a.move_fraction < 1 then
      local sp = math.max(1, R.stepSpeed(self, a, a.x, a.y))
      a.move_fraction = math.min(1, a.move_fraction + sp / G.step_units)
      a.dx = U.lerp(a.fx, a.x, a.move_fraction)
      a.dy = U.lerp(a.fy, a.y, a.move_fraction)
    else
      a.dx, a.dy = a.x, a.y
    end
    a.ox, a.oy = a.ox * G.offset_decay, a.oy * G.offset_decay
    if a.recoil > 0 then a.recoil = a.recoil - 1 end
    if a.flash > 0 then a.flash = a.flash - 1 end
  end
end

---------------------------------------------------------------------------
-- Player commands (called by input when canAct() is true)
---------------------------------------------------------------------------
-- held: the move comes from a held key, not a fresh press. Walking and fighting repeat while the key is
-- held (A.repeatsWhenHeld). Any other bump (a door, a person, a wall) happens once: walking into it with
-- the key held acts on it, and holding on against the same thing does nothing more.
function Game:playerMove(dx, dy, held)
  if not self:canAct() then return false end
  -- A mode may take a step for itself (the prologue: the first step stands the slumped captain up).
  if self.mode.on_move and self.mode.on_move(self, dx, dy) then return true end
  local p = self.player
  if A.repeatsWhenHeld(self, p, dx, dy) then
    self.heldBump = nil
  else
    local key = (p.x + dx) .. ":" .. (p.y + dy)
    if held and self.heldBump == key then return false end
    self.heldBump = key
  end
  return A.tryMove(self, p, dx, dy)
end

function Game:playerAction(id, ctx)
  if not self:canAct() then return false end
  local ok, why = A.perform(self, self.player, id, ctx or {})
  if not ok then
    local reasons = { energy = "Not enough energy.", cooldown = "Not ready yet.", target = "No target there.",
                      negated = "You cannot use powers right now.", cancelled = "Nothing happens." }
    self:msg(reasons[why] or "You cannot do that.")
  end
  return ok
end

function Game:playerWait() return self:playerAction("wait") end

-- A mode's own command (for example the siege's "fall back"). Free: it takes no time.
function Game:modeCommand(name)
  local fn = self.mode.commands and self.mode.commands[name]
  if not fn or self.state ~= "play" then return false end
  return fn(self)
end

function Game:useItem(id)
  local p = self.player
  if not self:canAct() or Actor.countItem(p, id) == 0 then return false end
  local def = self.D.items[id]
  if not def.use then return false end
  Actor.removeItem(p, id, 1)
  local ok = A.perform(self, p, def.use, { item = id })
  if ok then self:msg(("You use the {c1}%s{white}."):format(def.name)) end
  return ok
end

-- Equipping is free while the inventory is open; closing it adds 24 ticks to the next action.
function Game:equip(id)
  local p = self.player
  local def = self.D.items[id]
  local slot = def.kind == "weapon" and "weapon" or def.slot
  if not slot or Actor.countItem(p, id) == 0 then return false end
  if p.equip[slot] == id then p.equip[slot] = nil else p.equip[slot] = id end
  p.poise = math.min(p.poise, R.maxPoise(self, p))
  self.gear_changed = true
  return true
end

function Game:closeInventory()
  if self.gear_changed then
    self.extra_next = self.extra_next + self.G.inventory_close_extra
    self:msg("You adjust your pack. Your next action takes longer.")
    self.gear_changed = false
  end
end

function Game:pickUp(a)
  local items = self.world:takeItems(a.x, a.y)
  if not items then return end
  for _, it in ipairs(items) do
    Actor.addItem(self, a, it.id, it.n)
    self:msg(("You pick up the {c1}%s{white}."):format(self.D.items[it.id].name))
  end
  self:emit("sound", { name = "pickup", x = a.x, y = a.y })
end

function Game:wearWeapon(a, w)
  -- Durability is tracked per item type in this prototype.
  a.wear = a.wear or {}
  a.wear[w.id] = (a.wear[w.id] or w.durability) - w.wear
end

function Game:afterPlayerAction()
  local G, p = self.G, self.player
  self.player_actions = self.player_actions + 1
  if p.health < R.maxHealth(self, p) * G.low_health_fraction and self.player_actions % G.low_health_every == 0 then
    self:emit("text", { actor = p, text = "Low health!", ramp = "blood" })
    self:emit("sound", { name = "low_health", x = p.x, y = p.y })
  end
  if p.food <= 0 and self.player_actions % G.starving_every == 0 then
    self:emit("text", { actor = p, text = "Starving!", ramp = "blood" })
  end
end

function Game:gainXP(n)
  local p = self.player
  p.xp = p.xp + n
  while p.xp >= R.xpToNext(self, p.level) do
    p.xp = p.xp - R.xpToNext(self, p.level)
    p.level = p.level + 1
    p.points = p.points + self.G.points_per_level
    self:msg(("{c2}Level %d!{white} Press C to spend %d attribute points."):format(p.level, p.points))
    self:emit("sound", { name = "level_up", x = p.x, y = p.y })
    -- In a campaign the leader's experience counts on the walls (src/run.lua leaderOrders): say so when it grows.
    if self.run then
      local before = self.run:leaderOrders()
      self.run:keepHero(p)
      local now = self.run:leaderOrders()
      if now > before then
        self:msg(("{c2}At the sieges you will give %d more order%s each round.{white}"):format(now, now == 1 and "" or "s"))
      end
    end
  end
  if self.run then self.run:keepHero(p) end
end

function Game:raiseAttribute(name)
  local p = self.player
  if p.points <= 0 or not p.attr[name] then return false end
  local oldMax = R.maxHealth(self, p)
  p.attr[name] = p.attr[name] + 1
  p.points = p.points - 1
  p.health = p.health + (R.maxHealth(self, p) - oldMax)
  if self.run then self.run:keepHero(p) end
  return true
end

function Game:onKill(a, killer)
  if self.mode.on_kill then self.mode.on_kill(self, a, killer) end
  if self.locked_target == a then self.locked_target = nil end
  if self.mode.check_victory and self.mode.check_victory(self) and self.state == "play" then
    self.state = "won"
    self:msg("{c2}Victory.{white} Press R to play again.")
  end
end

function Game:onPlayerDeath()
  if self.mode.on_death then self.mode.on_death(self) else self.state = "dead" end
end

-- The default death rule (bible: Resources > Death).
function Game:respawnAtShrine()
  local p = self.player
  p.dead = false
  p.gold = 0
  p.status, p.fresh, p.buffs, p.cooldowns = {}, {}, {}, {}
  p.health = R.maxHealth(self, p)
  p.poise = R.maxPoise(self, p)
  p.since_hurt = 100000
  p.move_fraction, p.warp = 1, false
  self.running, self.overtime, self.block = 0, 0, 0
  self:loadMap(self.mapId)
  self:msg("You wake at the {c1}shrine{white}. Your gold is gone, and the crypt has stirred again.")
end

-- A short hash of the simulation state, for determinism tests.
function Game:stateHash()
  local parts = { self.tick_count, self.rng.calls }
  for _, a in ipairs(self.world.actors) do
    parts[#parts + 1] = string.format("%s:%d,%d:%.3f:%.3f:%d", a.kind, a.x, a.y, a.health, a.poise, a.budget)
  end
  return table.concat(parts, "|")
end

return Game

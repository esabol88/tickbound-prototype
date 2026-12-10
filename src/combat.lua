-- The combat pipeline (bible: Combat resolution). Every hit from any source runs C.hit.
local U = require("src.util")
local R = require("src.rules")
local S = require("src.status")

local C = {}

local function third(verb)
  local first, rest = verb:match("^(%S+)(.*)$")
  if first:sub(-1) == "h" or first:sub(-1) == "s" then return first .. "es" .. rest end
  return first .. "s" .. rest
end

local function name(a, cap) return require("src.actor").displayName(a, cap) end

-- Wake a target and point it at whoever hurt it.
local function provoke(game, target, source)
  if target.is_player or not source or source == target then return end
  if target.awareness == "asleep" or target.awareness == "unaware" or target.awareness == "searching" then
    target.awareness = "alert"
    target.sleep = 0
  end
  if not R.hostile(target, source) then target.grudge[source.uid] = true end
  target.target = source
end

-- Poise takes the whole hit while above 0; nothing spills into health (bible: Resources > Poise).
function C.applyDamage(game, target, amount, source, opts)
  opts = opts or {}
  if target.dead or amount <= 0 then return 0 end
  target.since_hurt = 0
  if source then target.last_hit_by = source; target.last_hit_tick = game.tick_count end
  if not opts.bypass_poise and target.poise > 0 then
    target.poise = target.poise - amount
    if target.poise <= 0 then
      target.poise = 0
      if game.world:isVisible(target.x, target.y) then
        game:emit("text", { actor = target, text = "Poise broken!", ramp = "sea" })
        game:emit("sound", { name = "poise_break", x = target.x, y = target.y })
        if target.is_player then
          game:emit("shake", { power = 3, ticks = 10 })
          game:emit("split", { ticks = 8 })
          game:tutorial("poise")
        end
      end
    end
  else
    target.health = target.health - amount
    if target.health <= 0 then C.kill(game, target, source) end
  end
  provoke(game, target, source)
  return amount
end

function C.kill(game, a, killer)
  if a.dead then return end
  a.dead = true
  a.health = 0
  local world = game.world
  world:remove(a)
  if world:isVisible(a.x, a.y) then
    game:msg(("{c1}%s{white} %s."):format(name(a, true), a.is_player and "die" or "dies"))
    game:emit("sound", { name = "death", x = a.x, y = a.y })
  end
  if a.is_player then
    game:onPlayerDeath()
    return
  end
  if a.def.corpse then
    world.corpses[#world.corpses + 1] = { x = a.x, y = a.y, sprite = a.def.corpse, ramp = a.def.ramp }
  end
  for _, d in ipairs(a.def.drops or {}) do world:addItem(a.x, a.y, d) end
  if killer and (killer.is_player or killer.faction == "ally") then game:gainXP(a.def.xp) end
  game:onKill(a, killer)
end

-- Step 1: dodge.
function C.isDodged(game, attacker, target, opts)
  local G = game.G
  if opts.always_hits then return false end
  if target.awareness == "asleep" or target.awareness == "unaware" or S.level(target, "vulnerable") > 0 then
    return false
  end
  local d = R.dodge(game, target)
  if not target.is_player and attacker and attacker.is_player then
    d = d * (1 - G.finesse_dodge_cut * R.frac(G, attacker.attr.finesse))
  end
  if attacker and (S.level(attacker, "blind") > 0 or (target.buffs.invisible or 0) > 0) then d = d * 2 end
  if S.level(target, "torpid") > 0 or S.level(target, "grappled") > 0 then d = d * 0.5 end
  return game.rng:float() < U.clamp(d, 0, 1)
end

-- Step 2: the average of two uniform rolls between dmg x (1 - variance) and dmg.
function C.roll(game, dmg, variance)
  if dmg <= 0 then return 0 end
  local lo = math.ceil(dmg * (1 - variance))
  local hi = math.max(lo, math.floor(dmg))
  return math.ceil((game.rng:int(lo, hi) + game.rng:int(lo, hi)) / 2)
end

-- A shield blocks hits from the front or the sides, not from directly behind.
function C.fromFrontOrSide(target, attacker)
  local dx, dy = U.cardinalToward(target.x, target.y, attacker.x, attacker.y)
  local dir = U.dirIndex(dx, dy)
  local behind = ((target.facing + 1) % 4) + 1
  return dir ~= behind
end

function C.canBeMoved(a) return not a.dead and (a.def.move_speed or 1) > 0 end

-- w: { phys, mag, variance, crit, statuses, category ("melee" | "ranged" | "spell"), scale_stat, verb }
-- opts: { dir = {dx, dy}, frac = damage fraction, always_hits }
function C.hit(game, attacker, target, w, opts)
  opts = opts or {}
  local G = game.G
  local world = game.world
  local seen = world:isVisible(target.x, target.y) or (attacker and world:isVisible(attacker.x, attacker.y))
  local verb = w.verb or "hit"

  -- 1 Dodge
  if C.isDodged(game, attacker, target, opts) then
    if seen then
      game:msg(("{c1}%s{white} %s {c1}%s{white}."):format(name(attacker, true),
        attacker.is_player and "miss" or "misses", name(target)))
      game:emit("text", { actor = target, text = "Dodged!", ramp = "stone" })
      game:emit("sound", { name = "miss", x = target.x, y = target.y })
    end
    provoke(game, target, attacker)
    return { dodged = true, dealt = 0, extra_time = 0 }
  end

  -- 2 Roll, 3 Scale
  local p = C.roll(game, w.phys or 0, w.variance or 0)
  local m = C.roll(game, w.mag or 0, w.variance or 0)
  if attacker then
    if w.scale_stat then
      local c = R.curve(G, R.stat(attacker, w.scale_stat))
      p, m = p * c, m * c
    else
      p = p * R.curve(G, R.stat(attacker, w.category == "ranged" and "ranged" or "melee"))
      m = m * R.curve(G, R.stat(attacker, "magic"))
    end
  end
  if attacker then
    local s = R.companyStrength(game, attacker)
    p, m = p * s, m * s
  end
  p, m = p * (opts.frac or 1), m * (opts.frac or 1)
  local attemptedP, attemptedM = p, m

  -- 4 Armour
  local pd, md = R.defence(game, target)
  local function cut(x, def)
    if def >= 100 then return 0 end
    return x * (1 - G.armour_max_cut * math.min(def, G.armour_max_def) / G.armour_max_def)
  end
  p, m = cut(p, pd), cut(m, md)
  if seen and not target.is_player then
    if (attemptedP > 0 and pd >= 100) and (attemptedM > 0 and md >= 100) then
      game:emit("text", { actor = target, text = "Totally invulnerable", ramp = "blood" })
    elseif attemptedP > 0 and pd >= 100 then
      game:emit("text", { actor = target, text = "Immune to physical damage", ramp = "blood" })
    elseif attemptedP > 0 and pd >= 50 and not target.warned_phys then
      target.warned_phys = true
      game:emit("text", { actor = target, text = "Resists physical damage", ramp = "blood" })
    elseif attemptedM > 0 and md >= 50 and not target.warned_mag then
      target.warned_mag = true
      game:emit("text", { actor = target, text = "Resists magical damage", ramp = "blood" })
    end
  end

  -- 5 Block
  local blocked = false
  local sh = R.shield(game, target)
  if sh and attacker and C.fromFrontOrSide(target, attacker) and game.rng:float() < sh.block then
    local before = p + m
    p, m = p * (1 - sh.reduction), m * (1 - sh.reduction)
    target.energy = math.max(0, target.energy - G.shield_energy_per_damage * (before - (p + m)))
    blocked = true
    if seen then game:emit("text", { actor = target, text = "Blocked", ramp = "stone" }) end
  end

  -- 6 Surprise, 7 Critical
  local mult = 1
  if target.awareness == "asleep" then mult = G.asleep_mult
  elseif target.awareness == "unaware" then mult = G.unaware_mult end
  if S.level(target, "vulnerable") > 0 then mult = mult * G.vulnerable_mult end
  local crit = false
  if attacker then
    local cc = (w.crit or 0) + G.crit_luck * R.frac(G, R.stat(attacker, "luck"))
    if game.rng:float() < cc then crit = true; mult = mult * G.crit_mult end
  end
  local total = math.ceil((p + m) * mult)

  -- 8 Apply (poise before health)
  local toPoise = target.poise > 0
  local dealt = C.applyDamage(game, target, total, attacker, {})

  if seen then
    local who = attacker and name(attacker, true) or "Something"
    local v = (attacker and attacker.is_player) and verb or third(verb)
    game:msg(("{c1}%s{white} %s {c1}%s{white} for {c2}%d{white}%s%s."):format(who, v, name(target), total,
      crit and " {c2}(critical){white}" or "", toPoise and " (poise)" or ""))
    game:emit("text", { actor = target, text = tostring(total) .. (crit and "!" or ""), ramp = toPoise and "sea" or "blood" })
    game:emit("sound", { name = "hit", x = target.x, y = target.y })
    if target.is_player and total > 0 then game:emit("shake", { power = crit and 3 or 1.5, ticks = 6 }) end
  end
  target.recoil = G.recoil_ticks
  target.flash = 2

  -- 9 Statuses
  if not blocked and not target.dead then
    for _, sname in ipairs(U.keys(w.statuses or {})) do S.add(game, target, sname, w.statuses[sname]) end
  end

  -- 10 Energy for the attacker
  if attacker and dealt > 0 and not attacker.dead then
    local gain = math.min(G.energy_hit_cap, math.ceil(G.energy_from_damage * dealt))
    attacker.energy = math.min(R.maxEnergy(game, attacker), attacker.energy + gain)
  end

  -- 11 Pushback by Might difference
  local extra = 0
  if attacker and opts.dir and C.canBeMoved(target) then
    local am, tm = R.stat(attacker, "might"), R.stat(target, "might")
    if am > tm and game.rng:float() < math.min(1, (am - tm) / G.push_might_range) then
      local nx, ny = target.x + opts.dir[1], target.y + opts.dir[2]
      if world:isFree(target, nx, ny) then
        world:moveActor(target, nx, ny)
        target.warp = true
        target.move_fraction = 0
        extra = G.push_extra_time
        if seen then game:emit("text", { actor = target, text = "Pushed", ramp = "stone" }) end
      end
    end
  end

  return { dealt = dealt, total = total, crit = crit, blocked = blocked, extra_time = extra }
end

return C

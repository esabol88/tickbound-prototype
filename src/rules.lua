-- Every formula in the design bible that is not a whole system lives here.
-- Law 3: players and creatures share these formulas; only the stat source differs.
local U = require("src.util")

local R = {}

---------------------------------------------------------------------------
-- The stat curve (bible: Actors > The stat curve)
---------------------------------------------------------------------------
function R.frac(G, s) return math.min(s, G.stat_soft_cap) / G.stat_soft_cap end

function R.curve(G, s)
  return 1 + math.min(s, G.stat_soft_cap) / G.stat_soft_cap + math.max(0, s - G.stat_soft_cap) / G.stat_over_divisor
end

-- The stat behind a role. Players read attributes; creatures read might, magic and luck.
local PLAYER_ROLE = { melee = "might", ranged = "finesse", magic = "wits", might = "might", finesse = "finesse",
                      endurance = "endurance", wits = "wits", presence = "presence", luck = "luck" }
function R.stat(a, role)
  if a.attr then return a.attr[PLAYER_ROLE[role] or role] or 0 end
  local d = a.def
  if role == "magic" or role == "wits" then return d.magic or 0 end
  if role == "luck" then return d.luck or 0 end
  return d.might or 0 -- melee, ranged, might, finesse, endurance
end

---------------------------------------------------------------------------
-- Gear
---------------------------------------------------------------------------
function R.equipped(game, a, slot)
  if not a.equip then return nil end
  local id = a.equip[slot]
  return id and game.D.items[id] or nil
end

function R.weapon(game, a)
  return R.equipped(game, a, "weapon") or (a.def.melee and game.D.items[a.def.melee]) or game.D.items.fists
end

function R.rangedWeapon(game, a)
  return a.def.ranged and game.D.items[a.def.ranged] or nil
end

function R.shield(game, a) return R.equipped(game, a, "shield") end

local function gearSum(game, a, field)
  local total = 0
  if a.equip then
    for _, id in pairs(a.equip) do total = total + (game.D.items[id][field] or 0) end
  end
  return total
end

-- Physical, magical and status defence.
function R.defence(game, a)
  if a.equip then
    return gearSum(game, a, "phys_def"), gearSum(game, a, "mag_def"), gearSum(game, a, "status_def")
  end
  return a.def.phys_def or 0, a.def.mag_def or 0, a.def.status_def or 0
end

---------------------------------------------------------------------------
-- Resources (bible: Resources)
---------------------------------------------------------------------------
function R.maxHealth(game, a)
  local G = game.G
  local base = a.attr and (G.health_base + G.health_per_endurance * a.attr.endurance) or a.def.health
  return base * (1 - G.rot_max_health_cut * (a.status.rot or 0))
end

function R.maxPoise(game, a)
  if a.attr then return game.G.poise_base + gearSum(game, a, "poise") end
  return a.def.poise or 0
end

-- Bible: Recruits and companies. A company hits as hard as the men it has left:
-- 1 at full strength, company_min_strength with one man left. Anything else: 1.
function R.companyStrength(game, a)
  if not a.def.men then return 1 end
  local G = game.G
  local f = U.clamp(a.health / R.maxHealth(game, a), 0, 1)
  return G.company_min_strength + (1 - G.company_min_strength) * f
end

function R.maxEnergy(game, a)
  local G = game.G
  if a.attr then return G.energy_base + G.energy_per_wits * a.attr.wits end
  return a.def.energy or 50
end

function R.dodge(game, a)
  local G = game.G
  if a.attr then return G.dodge_base + G.dodge_finesse * R.frac(G, a.attr.finesse) end
  return a.def.dodge or 0
end

function R.capacity(game, a)
  local G = game.G
  return G.capacity_base + G.capacity_endurance * R.frac(G, a.attr and a.attr.endurance or 0)
end

function R.weight(game, a)
  if not a.inventory then return 0 end
  local w = 0
  for _, slot in ipairs(a.inventory) do w = w + game.D.items[slot.id].weight * slot.n end
  return w
end

-- Bible: Resources > Burden. 0.8 empty, 1.0 at capacity, weight / capacity above it.
function R.burdenMult(game, a)
  if not a.is_player then return 1 end
  local G = game.G
  local w = math.max(0, R.weight(game, a) - G.burden_free)
  local c = R.capacity(game, a)
  if w <= c then return G.burden_min_mult + (1 - G.burden_min_mult) * w / c end
  return w / c
end

---------------------------------------------------------------------------
-- Time and speed (bible: Time model, Movement)
---------------------------------------------------------------------------
local function lvl(a, s) return (a.status[s] or 0) > 0 end

function R.statusSpeedMult(a)
  local m = 1
  if lvl(a, "torpid") then m = m / 1.5 end
  if lvl(a, "grappled") then m = m * 0.5 end
  if (a.buffs.enraged or 0) > 0 then m = m * 1.5 end
  if (a.buffs.fast or 0) > 0 then m = m * 2 end
  return m
end

function R.stepSpeed(game, a, x, y)
  local sp = a.def.move_speed or 1
  if not a.flying then sp = sp * game.world:terrain(x, y).move_mult end
  sp = sp * R.statusSpeedMult(a)
  if a.is_player then
    if a.sneaking then sp = sp * game.G.sneak_speed end
    sp = sp / R.burdenMult(game, a)
  end
  return sp
end

function R.stepCost(game, a, x, y)
  local sp = R.stepSpeed(game, a, x, y)
  if sp <= 0 then return math.huge end
  return math.ceil(game.G.step_units / sp)
end

-- Multiplier for every non-step action.
function R.timeMult(game, a)
  local m = 1
  if lvl(a, "torpid") then m = m * 1.5 end
  if (a.buffs.fast or 0) > 0 then m = m * 0.5 end
  if (a.buffs.enraged or 0) > 0 then m = m / 1.5 end
  if a.is_player then
    m = m * R.burdenMult(game, a)
  else
    local ms = a.def.move_speed or 1
    if ms > 0 then m = m / ms end -- creatures that never move (speed 0) act at normal pace
  end
  return m
end

---------------------------------------------------------------------------
-- Status resistance (bible: Status effects > Rules for every status)
---------------------------------------------------------------------------
function R.statusResist(game, a, status)
  local G = game.G
  if a.attr then
    local _, _, sd = R.defence(game, a)
    local r = math.min(G.status_res_armour_cap, sd / 100) + G.status_res_endurance * R.frac(G, a.attr.endurance)
    return math.min(G.status_res_cap, r)
  end
  return (a.def.resist and a.def.resist[status]) or 0
end

---------------------------------------------------------------------------
-- Factions (bible: Actors > Factions)
---------------------------------------------------------------------------
local HOSTILE = {
  player   = { enemy = true, chaos = true },
  ally     = { enemy = true, chaos = true },
  villager = { chaos = true },
  neutral  = {},
  enemy    = { player = true, ally = true, chaos = true },
  chaos    = { player = true, ally = true, villager = true, neutral = true, enemy = true, chaos = true },
}

function R.faction(a)
  if not a.is_player and (a.status.madness or 0) > 0.5 then return "chaos" end
  return a.faction
end

function R.hostile(a, b)
  if a == b or a.dead or b.dead then return false end
  if a.grudge and a.grudge[b.uid] then return true end
  return HOSTILE[R.faction(a)][R.faction(b)] == true
end

---------------------------------------------------------------------------
-- Terrain hazards (used by pathfinding): any tile whose on_enter adds a status.
---------------------------------------------------------------------------
function R.hazardStatus(terrain)
  for _, op in ipairs(terrain.on_enter) do
    if op[1] == "add" then return op[2] end
  end
  return nil
end

---------------------------------------------------------------------------
-- Balance budgets (bible: Content recipes > Balance budgets)
---------------------------------------------------------------------------
function R.threat(game, def)
  local G, D = game.G, game.D
  local ehp = def.health / ((1 - G.armour_max_cut * math.min(def.phys_def, G.armour_max_def) / G.armour_max_def)
                            * (1 - def.dodge))
  local w = D.items[def.melee or def.ranged or "fists"]
  local speed = def.move_speed > 0 and def.move_speed or 1
  local dpt = 0.75 * (w.phys + w.mag) * R.curve(G, def.might) * speed / w.time
  local delay = (def.power_delay[1] + def.power_delay[2]) / 2
  if delay > 0 then
    for _, p in ipairs(def.powers) do
      dpt = dpt + R.actionDamage(game, D.actions[p], def.magic) / delay
    end
  end
  local threat = math.sqrt(100 * ehp * dpt)
  return threat, U.round(threat / 10)
end

-- Expected damage of one use of an action, with its damage scaled at the given stat.
function R.actionDamage(game, def, stat)
  local total = 0
  local function walk(effects)
    for _, e in ipairs(effects) do
      if e[1] == "damage" then
        total = total + ((e.phys or 0) + (e.mag or 0)) * (1 - (e.variance or 0) / 2) * R.curve(game.G, stat)
      elseif e[1] == "projectile" then
        walk(e.on_hit)
      end
    end
  end
  walk(def.effects)
  return total
end

local function round5(x) return 5 * U.round(x / 5) end

-- Spell energy = expected damage at stat 8 + 10 x status amounts + 5 per extra target,
-- with healing and restoring counted like damage (health 130, poise 40, energy 90).
function R.spellBudget(game, def)
  local G = game.G
  local total = 0
  local function walk(effects)
    for _, e in ipairs(effects) do
      local kind = e[1]
      if kind == "damage" then
        total = total + ((e.phys or 0) + (e.mag or 0)) * (1 - (e.variance or 0) / 2) * R.curve(G, 8)
      elseif kind == "apply_status" then
        total = total + 10 * e.amount
      elseif kind == "heal" then
        total = total + (e.amount or (e.fraction or 0) * 130)
      elseif kind == "restore" and e.what ~= "food" then
        local base = e.what == "poise" and G.poise_base or 90
        total = total + (type(e.amount) == "number" and e.amount or (e.fraction or 0) * base)
      elseif kind == "summon" then
        local t = R.threat(game, game.D.actors[e.actor])
        total = total + t * e.count / 2
      elseif kind == "projectile" then
        walk(e.on_hit)
      end
    end
  end
  walk(def.effects)
  if def.shape == "burst" then total = total + 5 * ((2 * def.radius + 1) ^ 2 - 2) end
  if def.shape == "area" then total = total + 5 * ((2 * def.radius + 1) ^ 2 - 1) end
  return round5(total)
end

-- Weapons: 1000 x expected damage per tick + 50 per status. Armour: 20 per defence point + 5 per poise.
-- Shields: 400 x block x reduction + 5 per poise.
function R.itemValue(game, it)
  if it.natural then return 0 end
  if it.kind == "weapon" then
    local n = 0
    for _ in pairs(it.statuses) do n = n + 1 end
    return round5(1000 * (it.phys + it.mag) * (1 - it.variance / 2) / it.time + 50 * n)
  elseif it.kind == "armour" then
    return round5(20 * ((it.phys_def or 0) + (it.mag_def or 0)) + 5 * (it.poise or 0))
  elseif it.kind == "shield" then
    return round5(400 * it.block * it.reduction + 5 * (it.poise or 0))
  end
  return nil
end

function R.xpToNext(game, level)
  return math.floor(game.G.xp_base * game.G.xp_growth ^ (level - 1))
end

return R

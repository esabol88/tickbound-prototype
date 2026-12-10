-- Status meters (bible: Status effects). Each is 0..1, rises from hits and terrain, drains per tick.
local R = require("src.rules")

local S = {}

function S.level(a, name) return a.status[name] or 0 end

local function announce(game, a, name, on)
  if not game.world:isVisible(a.x, a.y) then return end
  local sdef = game.D.statuses[name]
  if on then
    game:emit("text", { actor = a, text = sdef.name .. "!", ramp = sdef.ramp })
  else
    game:emit("sound", { name = "status_end", x = a.x, y = a.y })
  end
end

-- Add with resistance: new = min(1, old + amount x (1 - resistance)).
function S.add(game, a, name, amount)
  if amount <= 0 or a.dead then return end
  if name == "aflame" and S.level(a, "oily") > 0 then amount = amount * 2 end
  local res = R.statusResist(game, a, name)
  local old = S.level(a, name)
  local v = math.min(1, old + amount * (1 - res))
  if name == "aflame" then v = math.min(v, 1 - S.level(a, "wet")) end
  if v > old then
    a.status[name] = v
    a.fresh[name] = true -- no drain in the tick it was raised
    if old == 0 then announce(game, a, name, true) end
    if name == "aflame" or name == "rot" then game.world.dirty = true end
  end
end

function S.set(game, a, name, v)
  local old = S.level(a, name)
  if v == old then return end
  a.status[name] = v > 0 and v or nil
  if v > old then a.fresh[name] = true end
  if name == "aflame" then game.world.dirty = true end
end

function S.cure(game, a, name)
  if S.level(a, name) > 0 then
    a.status[name] = nil
    announce(game, a, name, false)
  end
end

-- One tick of terrain sources, effects and drain for one actor.
function S.tick(game, a)
  local G, world = game.G, game.world
  local C = require("src.combat")

  if not a.flying then
    for _, op in ipairs(world:terrain(a.x, a.y).on_enter) do
      if op[1] == "set" then S.set(game, a, op[2], op[3]) else S.add(game, a, op[2], op[3]) end
    end
  end

  local maxh = R.maxHealth(game, a)
  local L = S.level(a, "bleeding")
  if L > 0 then C.applyDamage(game, a, G.bleed_per_tick * maxh * L, nil, { bypass_poise = true, quiet = true }) end
  L = S.level(a, "poisoned")
  if L > 0 and not a.dead then C.applyDamage(game, a, G.poison_per_tick * maxh * L, nil, { bypass_poise = true, quiet = true }) end
  L = S.level(a, "aflame")
  if L > 0 and not a.dead then
    C.applyDamage(game, a, G.aflame_per_tick * maxh * L, nil, { quiet = true })
    local tr = world:terrain(a.x, a.y)
    if tr.flammable > 0 and game.rng:chance(G.aflame_ignite_tile) then world:setTerrain(a.x, a.y, "fire") end
  end
  if a.dead then return end

  -- Rot lowers max health; clamp current health to it.
  local newMax = R.maxHealth(game, a)
  if a.health > newMax then a.health = newMax end

  for _, name in ipairs(game.statusOrder) do
    local v = a.status[name]
    if v and v > 0 then
      if a.fresh[name] then
        a.fresh[name] = nil
      else
        local d = game.D.statuses[name].decay * (a.def.flags.boss and G.boss_decay_mult or 1)
        v = v - d
        if v <= 0 then
          a.status[name] = nil
          announce(game, a, name, false)
          if name == "aflame" then world.dirty = true end
        else
          a.status[name] = v
        end
      end
    end
  end
end

return S

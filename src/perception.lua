-- Senses and awareness (bible: Perception). Creatures notice the player through the same
-- rules the player uses to see them: symmetric view, light and noise.
local U = require("src.util")
local R = require("src.rules")
local S = require("src.status")

local P = {}

function P.sight(a)
  if S.level(a, "blind") > 0 then return 1 end
  return a.def.sight
end

function P.hearing(a)
  if S.level(a, "deaf") > 0 then return 0 end
  return a.def.hearing
end

-- Can a see b?
function P.canSee(game, a, b)
  local world, G = game.world, game.G
  local d = U.dist(a.x, a.y, b.x, b.y)
  if d > P.sight(a) then return false end
  if b.is_player then
    -- Symmetric: a sees the player exactly when the player's view reaches a's tile.
    if not world:isInView(a.x, a.y) then return false end
  elseif a.is_player then
    return world:isVisible(b.x, b.y)
  else
    if not world:los(a.x, a.y, b.x, b.y) then return false end
  end
  if (b.buffs.invisible or 0) > 0 and d > 1.5 then return false end
  return world:lightAt(b.x, b.y) >= G.dark_light_level or a.def.flags.infravision or d <= 1.5
end

function P.wake(game, a)
  if a.awareness ~= "asleep" then return end
  a.awareness = "unaware"
  a.sleep = 0
  if game.world:isVisible(a.x, a.y) then
    game:msg(("{c1}%s{white} wakes."):format(require("src.actor").displayName(a, true)))
    game:emit("sound", { name = "wake", x = a.x, y = a.y })
  end
end

function P.alert(game, a, target)
  local was = a.awareness
  a.awareness = "alert"
  a.target = target
  a.last_known = { x = target.x, y = target.y }
  if was ~= "alert" and was ~= "fleeing" and game.world:isVisible(a.x, a.y) then
    game:emit("text", { actor = a, text = "!", ramp = "gold" })
  end
end

-- A noise of the given radius at (x, y), made by source (may be nil).
function P.noise(game, x, y, radius, source)
  local G = game.G
  if radius <= 0 then return end
  if source and source.is_player then game:emit("ring", { x = x, y = y, radius = radius }) end
  for _, a in ipairs(game.world.actors) do
    if a ~= source and not a.is_player and not a.dead then
      local d = U.dist(a.x, a.y, x, y)
      if d <= radius and d <= P.hearing(a) then
        if a.awareness == "asleep" then
          if d <= 1.5 or game.rng:chance(G.wake_chance_per_noise) then P.wake(game, a) end
        elseif (a.awareness == "unaware" or a.awareness == "searching") and source and R.hostile(a, source) then
          a.awareness = "searching"
          a.last_known = { x = x, y = y }
          a.search = G.search_ticks
        end
      end
    end
  end
end

-- Target choice (bible: AI brains > Target choice).
function P.chooseTarget(game, a)
  local G = game.G
  local lh = a.last_hit_by
  if lh and not lh.dead and game.tick_count - a.last_hit_tick <= G.hurt_memory_ticks and R.hostile(a, lh)
     and P.canSee(game, a, lh) then
    return lh
  end
  if a.faction == "ally" and game.locked_target and not game.locked_target.dead
     and P.canSee(game, a, game.locked_target) then
    return game.locked_target
  end
  local best, bestD
  for _, o in ipairs(game.world.actors) do
    if not o.dead and R.hostile(a, o) and P.canSee(game, a, o) then
      local d = U.manhattan(a.x, a.y, o.x, o.y)
      if not best or d < bestD then best, bestD = o, d end
    end
  end
  return best
end

-- Update awareness before a decision. Returns the current target, or nil.
function P.update(game, a)
  if a.awareness == "asleep" then return nil end
  local t = P.chooseTarget(game, a)
  if t then
    if a.awareness ~= "fleeing" then P.alert(game, a, t) end
    a.target = t
    a.last_known = { x = t.x, y = t.y }
    return t
  end
  if a.awareness == "alert" then
    a.awareness = "searching"
    a.search = game.G.search_ticks
  end
  a.target = nil
  return nil
end

return P

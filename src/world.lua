-- The tile grid: terrain, occupancy, items, corpses, light, field of view and memory.
-- Coordinates are 0-based (x, y), origin top left, y down (bible: World space).
local U = require("src.util")
local FOV = require("src.fov")

local World = {}
World.__index = World

function World.new(game, mapdef)
  local w = setmetatable({ game = game, def = mapdef }, World)
  local rows = {}
  for line in (mapdef.rows .. "\n"):gmatch("([^\n]*)\n") do
    if #line > 0 then rows[#rows + 1] = line end
  end
  w.h = #rows
  w.w = #rows[1]
  w.t, w.seen, w.vis, w.inview, w.light, w.items, w.occ = {}, {}, {}, {}, {}, {}, {}
  w.fire, w.burnTo = {}, {}
  w.actors, w.corpses, w.tempLights = {}, {}, {}
  for y = 0, w.h - 1 do
    local row = rows[y + 1]
    if #row ~= w.w then error(("Map %s: row %d has %d characters, expected %d"):format(mapdef.name, y, #row, w.w), 0) end
    for x = 0, w.w - 1 do
      local ch = row:sub(x + 1, x + 1)
      local id = mapdef.legend[ch]
      if not id then error(("Map %s: unknown character '%s' at %d,%d"):format(mapdef.name, ch, x, y), 0) end
      w.t[w:idx(x, y)] = id
      if id == "fire" then w.fire[w:idx(x, y)] = true; w.burnTo[w:idx(x, y)] = game.D.terrain.fire.burns_into end
    end
  end
  w.dirty = true
  return w
end

function World:idx(x, y) return y * self.w + x + 1 end
function World:inBounds(x, y) return x >= 0 and y >= 0 and x < self.w and y < self.h end

function World:terrainId(x, y)
  if not self:inBounds(x, y) then return "wall" end
  return self.t[self:idx(x, y)]
end

function World:terrain(x, y) return self.game.D.terrain[self:terrainId(x, y)] end

function World:setTerrain(x, y, id)
  local i = self:idx(x, y)
  local old = self.t[i]
  if id == "fire" then
    self.fire[i] = true
    self.burnTo[i] = self.game.D.terrain[old].burns_into
  else
    self.fire[i] = nil
    self.burnTo[i] = nil
  end
  self.t[i] = id
  self.dirty = true
  -- what the map first had here, for a painted room (src/render.lua paintedTerrain) to know a cell was changed
  self.original = self.original or {}
  if self.original[i] == nil then self.original[i] = old end
end

function World:blocksSight(x, y)
  if not self:inBounds(x, y) then return true end
  return self:terrain(x, y).blocks_sight
end

function World:canEnter(a, x, y)
  if not self:inBounds(x, y) then return false end
  local tr = self:terrain(x, y)
  if a.flying then return tr.flyable end
  return tr.walkable
end

function World:actorAt(x, y)
  if not self:inBounds(x, y) then return nil end
  return self.occ[self:idx(x, y)]
end

function World:isFree(a, x, y) return self:canEnter(a, x, y) and self:actorAt(x, y) == nil end

function World:add(a, x, y)
  a.x, a.y, a.dx, a.dy, a.fx, a.fy = x, y, x, y, x, y
  self.occ[self:idx(x, y)] = a
  self.actors[#self.actors + 1] = a
  self.dirty = true
end

function World:moveActor(a, x, y)
  local i = self:idx(a.x, a.y)
  if self.occ[i] == a then self.occ[i] = nil end
  a.x, a.y = x, y
  self.occ[self:idx(x, y)] = a
  if a.is_player or a.def.light then self.dirty = true end
end

function World:remove(a)
  local i = self:idx(a.x, a.y)
  if self.occ[i] == a then self.occ[i] = nil end
  for k = #self.actors, 1, -1 do
    if self.actors[k] == a then table.remove(self.actors, k) end
  end
  self.dirty = true
end

function World:itemsAt(x, y) return self.items[self:idx(x, y)] end

function World:addItem(x, y, id, n)
  local i = self:idx(x, y)
  self.items[i] = self.items[i] or {}
  table.insert(self.items[i], { id = id, n = n or 1 })
end

function World:takeItems(x, y)
  local i = self:idx(x, y)
  local list = self.items[i]
  self.items[i] = nil
  return list
end

function World:lightAt(x, y)
  if not self:inBounds(x, y) then return 0 end
  return self.light[self:idx(x, y)] or 0
end

-- Line of sight between two tiles, ignoring the end tiles themselves.
function World:los(x0, y0, x1, y1)
  local pts = U.line(x0, y0, x1, y1)
  for k = 1, #pts - 1 do
    if self:blocksSight(pts[k][1], pts[k][2]) then return false end
  end
  return true
end

---------------------------------------------------------------------------
-- Light (bible: Perception > Sight)
---------------------------------------------------------------------------
function World:lightSources()
  local G = self.game.G
  local src = {}
  for y = 0, self.h - 1 do
    for x = 0, self.w - 1 do
      local l = self:terrain(x, y).light
      if l > 0 then src[#src + 1] = { x, y, l } end
    end
  end
  for _, t in ipairs(self.tempLights) do src[#src + 1] = { t.x, t.y, t.r } end
  for _, a in ipairs(self.actors) do
    if not a.dead then
      if a.is_player and a.lamp then src[#src + 1] = { a.x, a.y, G.lamp_radius } end
      if a.def.light then src[#src + 1] = { a.x, a.y, a.def.light } end
      if (a.status.aflame or 0) > 0 then src[#src + 1] = { a.x, a.y, 2 } end
    end
  end
  return src
end

function World:computeLight()
  self.light = {}
  local amb = self.def.ambient_light or 0 -- outdoor maps: daylight on every tile
  if amb > 0 then
    for i = 1, self.w * self.h do self.light[i] = amb end
  end
  local blocks = function(x, y) return self:blocksSight(x, y) end
  for _, s in ipairs(self:lightSources()) do
    local sx, sy, r = s[1], s[2], s[3]
    FOV.compute(sx, sy, r, blocks, function(x, y)
      if not self:inBounds(x, y) then return end
      local d = U.dist(x, y, sx, sy)
      local l = d <= r / 2 and 1 or U.clamp((r - d) / (r / 2), 0, 1)
      local i = self:idx(x, y)
      if l > (self.light[i] or 0) then self.light[i] = l end
    end)
  end
end

-- The player's view: inview ignores light (used by creatures, symmetric), vis needs light.
function World:computeView(player)
  local G = self.game.G
  self.vis, self.inview = {}, {}
  local radius = (player.status.blind or 0) > 0 and 1 or G.player_sight
  FOV.compute(player.x, player.y, radius, function(x, y) return self:blocksSight(x, y) end, function(x, y)
    if not self:inBounds(x, y) then return end
    local i = self:idx(x, y)
    self.inview[i] = true
    if self:lightAt(x, y) >= G.dark_light_level or U.chebyshev(x, y, player.x, player.y) <= 1 then
      self.vis[i] = true
      self.seen[i] = true
    end
  end)
  -- A stair arch (data/terrain.lua arch_above) is drawn on the wall course above its steps: when the steps are
  -- in sight, so is that stretch of wall, even where a corner hides it.
  local seenNow = {}
  for i in pairs(self.vis) do seenNow[#seenNow + 1] = i end
  for _, i in ipairs(seenNow) do
    local x, y = (i - 1) % self.w, math.floor((i - 1) / self.w)
    if y > 0 and self:terrain(x, y).arch_above then
      local j = self:idx(x, y - 1)
      self.vis[j], self.seen[j], self.inview[j] = true, true, true
    end
  end
  -- An open screen beyond the gates (src/expedition.lua): out under the sky, the whole of it is in sight. So is
  -- a room drawn as one picture (def.baked: the Golden Hart): a small, lit place, all of it there to see.
  if self.def.open or self.def.baked then
    for i = 1, self.w * self.h do self.vis[i], self.seen[i], self.inview[i] = true, true, true end
  end
end

function World:isVisible(x, y) return self:inBounds(x, y) and self.vis[self:idx(x, y)] == true end
function World:isSeen(x, y) return self:inBounds(x, y) and self.seen[self:idx(x, y)] == true end
function World:isInView(x, y) return self:inBounds(x, y) and self.inview[self:idx(x, y)] == true end

function World:refresh(player)
  if not self.dirty then return end
  self:computeLight()
  self:computeView(player)
  self.dirty = false
end

---------------------------------------------------------------------------
-- Fire (bible: World space > Terrain, flammable / burns_into)
---------------------------------------------------------------------------
function World:tickFire(rng)
  local G = self.game.G
  local burning = {}
  for i in pairs(self.fire) do burning[#burning + 1] = i end
  table.sort(burning) -- deterministic order
  for _, i in ipairs(burning) do
    local x, y = (i - 1) % self.w, math.floor((i - 1) / self.w)
    for _, d in ipairs(U.DIRS) do
      local nx, ny = x + d[1], y + d[2]
      if self:inBounds(nx, ny) and not self.fire[self:idx(nx, ny)] then
        local f = self:terrain(nx, ny).flammable
        if f > 0 and rng:chance(f * G.fire_spread) then self:setTerrain(nx, ny, "fire") end
      end
    end
    if rng:chance(G.fire_burnout) then self:setTerrain(x, y, self.burnTo[i] or "ash") end
  end
  for k = #self.tempLights, 1, -1 do
    local t = self.tempLights[k]
    t.ticks = t.ticks - 1
    if t.ticks <= 0 then table.remove(self.tempLights, k); self.dirty = true end
  end
end

function World:countFaction(f)
  local n = 0
  for _, a in ipairs(self.actors) do
    if not a.dead and a.faction == f then n = n + 1 end
  end
  return n
end

return World

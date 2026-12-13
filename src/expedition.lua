-- Beyond the fortress (bible: Exploration): expeditions out of the north and south gates, and the delve below
-- the cellar. No LOVE calls, so the tests run it headless; modes/expedition.lua plays it.
--
-- An expedition is a grid of screens, each Exp.W x Exp.H tiles of woods, bigger than the view and walled by
-- trees, so you find your way through them as through the fortress. Screen (0, 0) lies just outside the gate; the road leads away from the fortress ("forward": north for
-- the north gate, south for the south gate) and sometimes branches sideways. Each screen is generated the first
-- time you enter it on a trip and kept until you go home; the next trip finds the land changed. Crossing from one
-- screen to the next passes time (G.trip_screen_watches). How far a screen is from the gate sets its danger and
-- its finds. G.trip_screens_max ends the road; 0 means it never ends.
--
-- The delve is a stack of cave floors under the cellar, each made from the run's seed and its depth, and kept for
-- the whole run: what you kill stays dead, what you take stays taken. Going down a floor passes time
-- (G.delve_floor_watches); climbing back is free. G.delve_floors_max gives it a bottom; 0 means it has none.
--
-- What you find, you carry; it reaches the stores only if you come home on your feet. A screen's or floor's map
-- is a def like maps/*.lua (rows, legend, start, actors, items), plus: exits
-- (which edges lead on), stash ({ ["x,y"] = { res, n } }) and, in the north, scout (a tent holding the host's
-- marching orders).
local Exp = {}

-- The host's own (bible: Exploration > The host's advance): on the road north they go about in bands.
Exp.HOST = { host_spearman = true, host_axeman = true, host_bowman = true, war_hound = true }

Exp.W, Exp.H = 40, 30 -- a screen: about three views across and nearly three down; the camera follows you
Exp.DELVE_W, Exp.DELVE_H = 40, 26

local DIRS = { n = { 0, -1 }, e = { 1, 0 }, s = { 0, 1 }, w = { -1, 0 } }
local OPP = { n = "s", s = "n", e = "w", w = "e" }
local ORDER = { "n", "e", "s", "w" }
Exp.DIRS, Exp.OPP = DIRS, OPP

-- A deterministic hash of whole numbers, exact in doubles (no bit operations, so LuaJIT and Lua 5.4 agree).
local function hash(...)
  local h = 1234567
  for i = 1, select("#", ...) do
    local n = math.floor(select(i, ...)) % 2147483647
    h = (h * 48271 + n + 1) % 2147483647
    h = (h * 16807) % 2147483647
  end
  return h
end
Exp.hash = hash

-- A small generator of its own (Park-Miller, as src/rng.lua), so making a map never moves the game's generator.
local function gen(seed)
  local s = seed % 2147483646 + 1
  local r = {}
  function r.float() s = (s * 16807) % 2147483647; return (s - 1) / 2147483646 end
  function r.int(a, b) return a + math.floor(r.float() * (b - a + 1)) end
  function r.chance(p) return r.float() < p end
  function r.pick(t) return t[r.int(1, #t)] end
  function r.weighted(t) -- t = { { value, weight }, ... }
    local sum = 0
    for _, e in ipairs(t) do sum = sum + e[2] end
    local x = r.float() * sum
    for _, e in ipairs(t) do x = x - e[2]; if x < 0 then return e[1] end end
    return t[#t][1]
  end
  return r
end
Exp.gen = gen

---------------------------------------------------------------------------
-- The two roads
---------------------------------------------------------------------------
-- creatures: { kind, cost, from = first distance it appears }. Each screen spends a budget that grows with
-- distance (budget[1] + distance * budget[2]) on creatures it can afford, at most max_creatures of them.
-- stashes: what the land leaves lying about, by weight; stash_n = { least, most, more per stretch out }. A day
-- out (four stretches) brings home about what one company brings from a day's task (data/tasks.lua).
Exp.ROADS = {
  north = {
    name = "The road north", forward = "n", ground = "snow", alt = "snow", path = "trail", forest = "forest_snow",
    obstacles = { { "boulder", 5 }, { "pine", 2 } }, density = 0.035,
    creatures = { { "bog_hound", 3, 0 }, { "host_bowman", 3, 1 }, { "host_spearman", 3, 1 },
                  { "war_hound", 4, 2 }, { "host_axeman", 4, 2 }, { "stone_sentry", 8, 6 } },
    budget = { 3, 3.5 }, max_creatures = 10,
    stashes = { { "iron", 4 }, { "pitch", 3 }, { "stone", 2 } }, stash_n = { 2, 3, 0.6 },
    camps_from = 2, scout_from = 3,
  },
  south = {
    name = "The lowland road", forward = "s", ground = "grass", alt = "weeds", path = "trail", forest = "forest",
    obstacles = { { "pine", 5 }, { "boulder", 2 } }, density = 0.03, ponds = 2,
    creatures = { { "marsh_rat", 1, 0 }, { "bog_hound", 3, 1 }, { "marsh_spitter", 3, 2 }, { "cultist", 5, 5 } },
    budget = { 2, 2 }, max_creatures = 10,
    stashes = { { "wood", 6 }, { "stone", 3 } }, stash_n = { 2, 4, 0.5 },
    ruins_chance = 0.3,
  },
}

-- How far a screen is from the gate: steps forward, and every two steps sideways.
function Exp.distance(road, sx, sy)
  local f = DIRS[Exp.ROADS[road].forward]
  return math.max(0, sx * f[1] + sy * f[2]) + math.floor(math.abs(sx * f[2] + sy * f[1]) / 2)
end

-- Is the edge of screen (sx, sy) on side d open, and where along the edge? Both screens that share an edge
-- agree, because both ask about the same edge. The forward edge is always open (until the road ends); the
-- backward edge is open except on the first row, where only the gate's screen leads back (to the fortress);
-- side edges are open by chance.
function Exp.edge(trip, sx, sy, d)
  local road = Exp.ROADS[trip.road]
  local f, b = road.forward, OPP[road.forward]
  local far = trip.max and trip.max > 0 and Exp.distance(trip.road, sx, sy) >= trip.max
  local open
  -- The edge, named by its lower-left screen and an axis, so both sides hash the same thing.
  local ax, ay, axis = sx, sy, (d == "n" or d == "s") and 1 or 2
  if d == "n" then ay = sy - 1 elseif d == "w" then ax = sx - 1 end
  local h = hash(trip.seed, ax, ay, axis)
  local row = (sx * DIRS[f][1] + sy * DIRS[f][2]) == 0 -- the first row of screens, along the fortress's face
  if d == f then open = not far
  elseif d == b then open = not row or (sx == 0 and sy == 0)
  else
    -- Leaving sideways from the last screen would lead past the end of the road.
    local nx, ny = sx + DIRS[d][1], sy + DIRS[d][2]
    open = h % 100 < 45 and not (trip.max and trip.max > 0 and Exp.distance(trip.road, nx, ny) > trip.max)
  end
  if not open then return nil end
  local span = axis == 1 and (Exp.W - 5) or (Exp.H - 5)
  return 2 + math.floor(h / 100) % (span - 1) -- where the 2-tile gap starts along the edge
end

-- The cells of an edge's gap, and the cell just inside it.
local function gap(d, at)
  local W, H = Exp.W, Exp.H
  if d == "n" then return { { at, 0 }, { at + 1, 0 } }, { at, 1 } end
  if d == "s" then return { { at, H - 1 }, { at + 1, H - 1 } }, { at, H - 2 } end
  if d == "w" then return { { 0, at }, { 0, at + 1 } }, { 1, at } end
  return { { W - 1, at }, { W - 1, at + 1 } }, { W - 2, at }
end
Exp.gap = gap

---------------------------------------------------------------------------
-- Building a map
---------------------------------------------------------------------------
local Grid = {}
Grid.__index = Grid
local function newGrid(w, h, fill)
  local g = setmetatable({ w = w, h = h, t = {}, keep = {} }, Grid)
  for i = 1, w * h do g.t[i] = fill end
  return g
end
function Grid:i(x, y) return y * self.w + x + 1 end
function Grid:inside(x, y) return x >= 0 and y >= 0 and x < self.w and y < self.h end
function Grid:get(x, y) return self:inside(x, y) and self.t[self:i(x, y)] or nil end
function Grid:set(x, y, id) if self:inside(x, y) then self.t[self:i(x, y)] = id end end

-- Cells reachable from (x, y) over walkable ground. terrain: data/terrain.lua.
function Grid:reach(terrain, x, y)
  local seen, q = { [self:i(x, y)] = true }, { { x, y } }
  local k = 1
  while q[k] do
    local c = q[k]; k = k + 1
    for _, d in ipairs(ORDER) do
      local nx, ny = c[1] + DIRS[d][1], c[2] + DIRS[d][2]
      local id = self:get(nx, ny)
      if id and terrain[id].walkable and not seen[self:i(nx, ny)] then
        seen[self:i(nx, ny)] = true
        q[#q + 1] = { nx, ny }
      end
    end
  end
  return seen, q
end

-- The map def: rows of characters and a legend made for them.
function Grid:def(fields)
  local chars, legend, n = {}, {}, 0
  local pool = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
  local rows = {}
  for y = 0, self.h - 1 do
    local line = {}
    for x = 0, self.w - 1 do
      local id = self:get(x, y)
      if not chars[id] then n = n + 1; chars[id] = pool:sub(n, n); legend[chars[id]] = id end
      line[#line + 1] = chars[id]
    end
    rows[#rows + 1] = table.concat(line)
  end
  local def = { rows = table.concat(rows, "\n"), legend = legend, actors = {}, items = {}, stash = {} }
  for k, v in pairs(fields) do def[k] = v end
  return def
end

-- Spend a danger budget on creatures that may appear this far out.
local function creatures(r, list, budget, maxN, dist)
  local out = {}
  local guard = 0
  while budget > 0 and #out < maxN and guard < 50 do
    guard = guard + 1
    local can = {}
    for _, c in ipairs(list) do if c[3] <= dist and c[2] <= budget then can[#can + 1] = c end end
    if #can == 0 then break end
    local c = r.pick(can)
    out[#out + 1] = c[1]
    budget = budget - c[2]
  end
  return out
end

-- Free walkable cells reachable from the entry, at least `away` steps (Chebyshev) from it.
local function openCells(g, terrain, reach, from, away, taken)
  local out = {}
  for y = 1, g.h - 2 do
    for x = 1, g.w - 2 do
      local i = g:i(x, y)
      if reach[i] and not taken[i] and terrain[g.t[i]].walkable
        and math.max(math.abs(x - from[1]), math.abs(y - from[2])) >= away then
        out[#out + 1] = { x, y }
      end
    end
  end
  return out
end

local function cap(s) return (s:gsub("^%l", string.upper)) end

-- A winding walk from a to b, mostly toward b, now and then sideways. Returns its cells; changes nothing.
local function walk(g, r, a, b, wander)
  local x, y, out, guard = a[1], a[2], {}, 0
  while (x ~= b[1] or y ~= b[2]) and guard < 600 do
    guard = guard + 1
    out[#out + 1] = { x, y }
    local dx, dy = b[1] - x, b[2] - y
    local alongX = math.abs(dx) > math.abs(dy)
    if r.chance(wander) then alongX = not alongX end
    if alongX and dx ~= 0 then x = x + (dx > 0 and 1 or -1)
    elseif dy ~= 0 then y = y + (dy > 0 and 1 or -1)
    else x = x + (dx > 0 and 1 or -1) end
    x = math.max(2, math.min(g.w - 3, x)); y = math.max(2, math.min(g.h - 3, y))
  end
  out[#out + 1] = { x, y }
  return out
end

-- One screen of a trip. trip = { road, seed, max }; terrain = data/terrain.lua. Returns a map def.
-- A screen is laid out like the fortress, with trees for walls: clearings for rooms, joined by winding paths,
-- some of them doubling back, and nooks that lead nowhere but may hold something. The trail runs from the way
-- in toward the road on, but it fades in the clearings and here and there along the way.
function Exp.screen(trip, terrain, sx, sy)
  local road = Exp.ROADS[trip.road]
  local W, H = Exp.W, Exp.H
  local dist = Exp.distance(trip.road, sx, sy)
  local r = gen(hash(trip.seed, sx, sy, 7))
  local WALL = road.forest
  local g = newGrid(W, H, WALL)
  local function walkable(x, y) local id = g:get(x, y); return id and terrain[id].walkable end
  -- Clearings: rough ovals, kept apart.
  local nodes = {}
  local want, tries = r.int(9, 12), 0
  while #nodes < want and tries < 400 do
    tries = tries + 1
    local rx, ry = r.int(2, 4), r.int(2, 3)
    local cx, cy = r.int(rx + 3, W - rx - 4), r.int(ry + 3, H - ry - 4)
    local ok = true
    for _, n in ipairs(nodes) do
      if math.abs(cx - n.x) < rx + n.rx + 3 and math.abs(cy - n.y) < ry + n.ry + 3 then ok = false; break end
    end
    if ok then nodes[#nodes + 1] = { x = cx, y = cy, rx = rx, ry = ry, clearing = true } end
  end
  for _, n in ipairs(nodes) do
    for y = n.y - n.ry - 1, n.y + n.ry + 1 do
      for x = n.x - n.rx - 1, n.x + n.rx + 1 do
        local e = ((x - n.x) / (n.rx + 0.5)) ^ 2 + ((y - n.y) / (n.ry + 0.5)) ^ 2
        if e <= 1 + r.float() * 0.35 and x > 1 and y > 1 and x < W - 2 and y < H - 2 then g:set(x, y, road.ground) end
      end
    end
  end
  -- The ways out: a gap in the trees, and a short path in to a node of its own.
  local exits, inner, exitNode = {}, {}, {}
  local function keepAs(x, y, id) g:set(x, y, id); g.keep[g:i(x, y)] = true end
  for _, d in ipairs(ORDER) do
    local at = Exp.edge(trip, sx, sy, d)
    if at then
      local cells, inside = gap(d, at)
      exits[d], inner[d] = at, inside
      local v = DIRS[OPP[d]] -- inward
      for k, c in ipairs(cells) do
        for step = 0, 2 do keepAs(c[1] + v[1] * step, c[2] + v[2] * step, road.path) end
      end
      local n = { x = cells[1][1] + v[1] * 3, y = cells[1][2] + v[2] * 3, exit = d }
      keepAs(n.x, n.y, road.path)
      nodes[#nodes + 1] = n
      exitNode[d] = n
    end
  end
  -- Join the nodes: the shortest web that reaches them all, and a few more paths so some ways loop round.
  local function far(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 end
  local links, inTree = {}, { [1] = true }
  local linked = {}
  local function link(i, j)
    local key = math.min(i, j) .. ":" .. math.max(i, j)
    if linked[key] then return end
    linked[key] = true
    links[#links + 1] = { i, j }
  end
  for _ = 2, #nodes do
    local best, bi, bj = math.huge
    for i in pairs(inTree) do
      for j = 1, #nodes do
        if not inTree[j] then
          local f = far(nodes[i], nodes[j])
          if f < best then best, bi, bj = f, i, j end
        end
      end
    end
    inTree[bj] = true
    link(bi, bj)
  end
  for i, n in ipairs(nodes) do
    if n.clearing and r.chance(0.3) then
      local order = {}
      for j = 1, #nodes do if j ~= i then order[#order + 1] = j end end
      table.sort(order, function(a, b) return far(n, nodes[a]) < far(n, nodes[b]) end)
      if order[2] then link(i, order[2]) end
    end
  end
  -- The trail follows the links from the way in to the road on.
  local entryNode = exitNode[OPP[road.forward]] or exitNode[road.forward]
  local goalNode = exitNode[road.forward]
  local onTrail = {}
  if entryNode and goalNode and entryNode ~= goalNode then
    local adj = {}
    for k, l in ipairs(links) do
      adj[l[1]] = adj[l[1]] or {}; adj[l[2]] = adj[l[2]] or {}
      table.insert(adj[l[1]], { l[2], k }); table.insert(adj[l[2]], { l[1], k })
    end
    local idx = {}
    for i, n in ipairs(nodes) do idx[n] = i end
    local from, q, k = { [idx[entryNode]] = false }, { idx[entryNode] }, 1
    while q[k] do
      local i = q[k]; k = k + 1
      for _, e in ipairs(adj[i] or {}) do
        if from[e[1]] == nil then from[e[1]] = { i, e[2] }; q[#q + 1] = e[1] end
      end
    end
    local i = idx[goalNode]
    while from[i] do onTrail[from[i][2]] = true; i = from[i][1] end
  end
  for k, l in ipairs(links) do
    local a, b = nodes[l[1]], nodes[l[2]]
    local wide = r.chance(0.35)
    for _, c in ipairs(walk(g, r, { a.x, a.y }, { b.x, b.y }, 0.3)) do
      local was = g:get(c[1], c[2])
      local id = road.ground
      if onTrail[k] and (was == WALL or was == road.path) and r.chance(0.85) then id = road.path end
      if was == road.path then id = road.path end
      keepAs(c[1], c[2], id)
      if wide and g:get(c[1] + 1, c[2]) == WALL and c[1] + 1 < W - 2 then g:set(c[1] + 1, c[2], road.ground) end
    end
  end
  -- Nooks: a short winding way into the trees from a clearing, ending in a pocket.
  local nooks = {}
  for _ = 1, r.int(2, 4) do
    local cl = {}
    for _, n in ipairs(nodes) do if n.clearing then cl[#cl + 1] = n end end
    if #cl == 0 then break end
    local n = r.pick(cl)
    local d = DIRS[r.pick(ORDER)]
    local len = r.int(5, 9)
    local tx = math.max(3, math.min(W - 4, n.x + d[1] * (n.rx + len) + r.int(-2, 2)))
    local ty = math.max(3, math.min(H - 4, n.y + d[2] * (n.ry + len) + r.int(-2, 2)))
    local wasOpen = g:get(tx, ty) ~= WALL
    for _, c in ipairs(walk(g, r, { n.x, n.y }, { tx, ty }, 0.4)) do
      if g:get(c[1], c[2]) == WALL then keepAs(c[1], c[2], road.ground) end
    end
    if not wasOpen and g:get(tx, ty) == road.ground then -- a pocket of its own, off every way through
      local through = 0
      for _, d in ipairs(ORDER) do if g:get(tx + DIRS[d][1], ty + DIRS[d][2]) ~= WALL then through = through + 1 end end
      if through == 1 then g.keep[g:i(tx, ty)] = nil; nooks[#nooks + 1] = { tx, ty } end
    end
  end
  -- Soften the woods' edge: lone trees standing out come down, narrow bays fill in.
  local copy = {}
  for i = 1, #g.t do copy[i] = g.t[i] end
  for y = 2, H - 3 do
    for x = 2, W - 3 do
      local i = g:i(x, y)
      if not g.keep[i] then
        local walls = 0
        for dy = -1, 1 do for dx = -1, 1 do
          if (dx ~= 0 or dy ~= 0) and copy[g:i(x + dx, y + dy)] == WALL then walls = walls + 1 end
        end end
        if copy[i] == WALL and walls <= 2 then g.t[i] = road.ground
        elseif copy[i] ~= WALL and walls >= 7 then g.t[i] = WALL end
      end
    end
  end
  -- The ground's own look: patches of the second ground in the open.
  for _ = 1, r.int(4, 8) do
    local n = r.pick(nodes)
    local cx, cy, rad = n.x + r.int(-2, 2), n.y + r.int(-2, 2), r.int(1, 2)
    for y = cy - rad, cy + rad do
      for x = cx - rad, cx + rad do
        if g:get(x, y) == road.ground and (x - cx) ^ 2 + (y - cy) ^ 2 <= rad * rad + 1 then g:set(x, y, road.alt) end
      end
    end
  end
  -- Ponds and old ruins in the lowland woods; lone trees and stones in the open.
  local clearings = {}
  for _, n in ipairs(nodes) do if n.clearing then clearings[#clearings + 1] = n end end
  if road.ponds and #clearings > 0 then
    for _ = 1, r.int(0, road.ponds) do
      local n = r.pick(clearings)
      local cx, cy = n.x + r.int(-1, 1), n.y + r.int(-1, 1)
      for y = cy - 1, cy + 1 do
        for x = cx - 2, cx + 2 do
          local i = g:i(x, y)
          if not g.keep[i] and walkable(x, y) and r.chance(0.8) then g:set(x, y, "water") end
        end
      end
    end
  end
  if road.ruins_chance and #clearings > 0 and r.chance(road.ruins_chance) then
    local n = r.pick(clearings)
    local rx, ry = n.x - 2, n.y - 2
    for y = ry, ry + 4 do
      for x = rx, rx + 4 do
        local i = g:i(x, y)
        if g:inside(x, y) and not g.keep[i] and g.t[i] ~= WALL then
          local edge = y == ry or y == ry + 4 or x == rx or x == rx + 4
          if edge then g:set(x, y, r.chance(0.55) and "wall" or "rubble") else g:set(x, y, "rubble") end
        end
      end
    end
  end
  for y = 2, H - 3 do
    for x = 2, W - 3 do
      local i = g:i(x, y)
      if not g.keep[i] and walkable(x, y) and g.t[i] ~= "water" and r.chance(road.density) then
        g.t[i] = r.weighted(road.obstacles)
      end
    end
  end
  local entry = inner[OPP[road.forward]] or inner[road.forward]
  local reach = g:reach(terrain, entry[1], entry[2])
  local taken = {}
  local stash, fields = {}, {}
  -- The host's camps in the northern woods: a fire in a clearing, tents round it; one may hold their orders.
  if road.camps_from and dist >= road.camps_from and r.chance(0.7) then
    local spots = {}
    for _, n in ipairs(clearings) do
      for y = n.y - n.ry, n.y + n.ry do
        for x = n.x - n.rx, n.x + n.rx do
          local open = true
          for dy = -1, 1 do for dx = -1, 1 do if not walkable(x + dx, y + dy) then open = false end end end
          if open and not g.keep[g:i(x, y)] and reach[g:i(x, y)]
            and math.max(math.abs(x - entry[1]), math.abs(y - entry[2])) >= 8 then spots[#spots + 1] = { x, y } end
        end
      end
    end
    if #spots > 0 then
      local c = r.pick(spots)
      g:set(c[1], c[2], "campfire"); taken[g:i(c[1], c[2])] = true
      fields.camp = { c[1], c[2] } -- the host's foragers keep to it (placed below)
      for _, d in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 } }) do
        local tx, ty = c[1] + d[1], c[2] + d[2]
        if walkable(tx, ty) and not g.keep[g:i(tx, ty)] and r.chance(0.6) then
          g:set(tx, ty, "tent"); taken[g:i(tx, ty)] = true
          if not fields.scout and dist >= road.scout_from and r.chance(0.4) then fields.scout = { tx, ty } end
        end
      end
    end
  end
  -- Things to carry home: in the nooks first, then off the paths at the woods' edge.
  reach = g:reach(terrain, entry[1], entry[2])
  local nStash = dist == 0 and r.int(0, 1) or r.weighted({ { 0, 1 }, { 1, 3 }, { 2, 1 } })
  local pockets = {}
  for _, c in ipairs(nooks) do if reach[g:i(c[1], c[2])] then pockets[#pockets + 1] = c end end
  for _ = 1, nStash do
    local c
    if #pockets > 0 then c = table.remove(pockets, r.int(1, #pockets))
    else
      local cand = {}
      for y = 2, H - 3 do
        for x = 2, W - 3 do
          local i = g:i(x, y)
          if not g.keep[i] and not taken[i] and walkable(x, y) then
            local byTrees, byWay = false, false
            for _, d in ipairs(ORDER) do
              local nx, ny = x + DIRS[d][1], y + DIRS[d][2]
              if g:get(nx, ny) == WALL then byTrees = true end
              if reach[g:i(nx, ny)] and walkable(nx, ny) then byWay = true end
            end
            if byTrees and byWay then cand[#cand + 1] = { x, y } end
          end
        end
      end
      if #cand == 0 then break end
      c = r.pick(cand)
    end
    local res = r.weighted(road.stashes)
    local n = r.int(road.stash_n[1], road.stash_n[2]) + math.floor(dist * road.stash_n[3])
    g:set(c[1], c[2], "stash_" .. res); taken[g:i(c[1], c[2])] = true
    stash[c[1] .. "," .. c[2]] = { res, n }
    reach = g:reach(terrain, entry[1], entry[2])
  end
  -- A stash walled in by what was placed after it goes back to bare ground; ground nobody can reach grows over.
  for key in pairs(stash) do
    local x, y = key:match("(%d+),(%d+)"); x, y = tonumber(x), tonumber(y)
    local near = false
    for _, d in ipairs(ORDER) do if reach[g:i(x + DIRS[d][1], y + DIRS[d][2])] then near = true end end
    if not near then stash[key] = nil; g:set(x, y, road.ground) end
  end
  reach = g:reach(terrain, entry[1], entry[2])
  for y = 1, H - 2 do
    for x = 1, W - 2 do
      local i = g:i(x, y)
      if walkable(x, y) and not reach[i] then g.t[i] = WALL end
    end
  end
  local def = g:def({
    name = ("%s, %s"):format(road.name, dist == 0 and "outside the gate" or (dist == 1 and "one stretch out"
      or ("%d stretches out"):format(dist))),
    ambient_light = 1, exits = exits, ground = road.ground, stash = stash, scout = fields.scout, camp = fields.camp,
    road = trip.road, sx = sx, sy = sy, distance = dist,
    start = entry,
  })
  local spots = openCells(g, terrain, reach, entry, 8, taken)
  local kinds = creatures(r, road.creatures, road.budget[1] + dist * road.budget[2], road.max_creatures, dist)
  -- The host's soldiers by a camp are its foragers, and keep near the fire (modes/expedition.lua makes them a band).
  local camp = fields.camp
  for _, kind in ipairs(kinds) do
    if #spots == 0 then break end
    local k
    if camp and Exp.HOST[kind] then
      table.sort(spots, function(a, b)
        local da = math.max(math.abs(a[1] - camp[1]), math.abs(a[2] - camp[2]))
        local db = math.max(math.abs(b[1] - camp[1]), math.abs(b[2] - camp[2]))
        if da ~= db then return da < db end
        return a[2] * 1000 + a[1] < b[2] * 1000 + b[1]
      end)
      k = r.int(1, math.min(6, #spots))
    else
      k = r.int(1, #spots)
    end
    def.actors[#def.actors + 1] = { kind, spots[k][1], spots[k][2] }
    table.remove(spots, k)
  end
  for _ = 1, 2 do
    if #spots > 0 and r.chance(0.12 + dist * 0.02) then
      local c = #pockets > 0 and table.remove(pockets, r.int(1, #pockets)) or r.pick(spots)
      def.items[#def.items + 1] = { "healing_draught", c[1], c[2] }
    end
  end
  return def
end

-- Where the player stands on entering a screen through side d (nil: from the fortress, at the back gap).
function Exp.arrival(def, trip, d)
  local road = Exp.ROADS[trip.road]
  d = d or OPP[road.forward]
  local at = def.exits[d]
  if not at then return def.start[1], def.start[2] end
  local cells = gap(d, at)
  return cells[1][1], cells[1][2]
end

---------------------------------------------------------------------------
-- The delve
---------------------------------------------------------------------------
Exp.DELVE = {
  creatures = { { "marsh_rat", 1, 1 }, { "marsh_spitter", 3, 1 }, { "bog_hound", 3, 2 }, { "cultist", 5, 3 },
                { "stone_sentry", 8, 4 } },
  budget = { 4, 3 }, max_creatures = 14,
  stashes = { { "iron", 5 }, { "pitch", 2 }, { "stone", 2 } }, stash_n = { 2, 4, 1 },
}

-- Floor `depth` of the delve under the run with this seed. max: the deepest floor (0: no bottom).
function Exp.floor(seed, depth, terrain, max)
  local W, H = Exp.DELVE_W, Exp.DELVE_H
  local D = Exp.DELVE
  local g, r
  local attempt = 0
  repeat -- caves that leave too little open ground are made again from the next seed
    attempt = attempt + 1
    r = gen(hash(seed, depth, 31, attempt))
    g = newGrid(W, H, "rock")
    for y = 1, H - 2 do
      for x = 1, W - 2 do if not r.chance(0.46) then g:set(x, y, "gravel") end end
    end
    for _ = 1, 4 do -- smooth: a cell becomes rock when most of its neighbours are
      local nt = {}
      for y = 0, H - 1 do
        for x = 0, W - 1 do
          local n = 0
          for yy = y - 1, y + 1 do
            for xx = x - 1, x + 1 do if (g:get(xx, yy) or "rock") == "rock" then n = n + 1 end end
          end
          local edge = x == 0 or y == 0 or x == W - 1 or y == H - 1
          nt[g:i(x, y)] = (edge or n >= 5) and "rock" or "gravel"
        end
      end
      g.t = nt
    end
    -- Keep only the largest open region.
    local best, bestN = nil, 0
    local done = {}
    for y = 1, H - 2 do
      for x = 1, W - 2 do
        local i = g:i(x, y)
        if g.t[i] ~= "rock" and not done[i] then
          local seen, list = g:reach(terrain, x, y)
          for k in pairs(seen) do done[k] = true end
          if #list > bestN then best, bestN = seen, #list end
        end
      end
    end
    for i = 1, W * H do if not (best and best[i]) then g.t[i] = "rock" end end
  until bestN >= W * H * 0.3 or attempt >= 20
  -- What lies on the floor: rubble and pools near the top, webs deeper down, the old works below that.
  for i = 1, W * H do
    if g.t[i] == "gravel" and r.chance(0.18) then g.t[i] = "rubble" end
  end
  local function open(x, y) return g:get(x, y) ~= nil and g:get(x, y) ~= "rock" end
  for _ = 1, r.int(1, 3) do
    local x, y = r.int(3, W - 4), r.int(3, H - 4)
    if open(x, y) then
      for yy = y - 1, y + 1 do for xx = x - 2, x + 2 do if open(xx, yy) and r.chance(0.7) then g:set(xx, yy, depth >= 3 and "swamp" or "water") end end end
    end
  end
  if depth >= 2 then
    for i = 1, W * H do if g.t[i] == "gravel" and r.chance(0.03 + 0.01 * math.min(depth, 6)) then g.t[i] = "web" end end
  end
  if depth >= 3 then -- the old works: a cut-stone chamber, walled, with a gap for a door
    for _ = 1, r.int(1, 2) do
      local rw, rh = r.int(5, 8), r.int(4, 6)
      local rx, ry = r.int(2, W - rw - 3), r.int(2, H - rh - 3)
      for y = ry, ry + rh do
        for x = rx, rx + rw do
          local edge = x == rx or y == ry or x == rx + rw or y == ry + rh
          g:set(x, y, edge and "wall" or "floor")
        end
      end
      local doors = { { rx + math.floor(rw / 2), ry }, { rx + math.floor(rw / 2), ry + rh }, { rx, ry + math.floor(rh / 2) },
                      { rx + rw, ry + math.floor(rh / 2) } }
      for _, dc in ipairs(doors) do
        g:set(dc[1], dc[2], "floor")
        -- Dig out from the door until open cave is met, so the chamber always joins the cave.
        local ox, oy = dc[1] - (rx + rw / 2), dc[2] - (ry + rh / 2)
        local sx_, sy_ = (math.abs(ox) > math.abs(oy)) and (ox > 0 and 1 or -1) or 0, (math.abs(oy) >= math.abs(ox)) and (oy > 0 and 1 or -1) or 0
        local x, y = dc[1] + sx_, dc[2] + sy_
        local n = 0
        while g:get(x, y) == "rock" and x > 0 and y > 0 and x < W - 1 and y < H - 1 and n < 12 do
          g:set(x, y, "gravel"); x, y = x + sx_, y + sy_; n = n + 1
        end
      end
    end
  end
  -- Everything open must still join up: keep the largest region again (the chambers and pools may cut some off).
  local function largest()
    local best, bestN, done = nil, 0, {}
    for y = 1, H - 2 do
      for x = 1, W - 2 do
        local i = g:i(x, y)
        if terrain[g.t[i]].walkable and not done[i] then
          local seen, list = g:reach(terrain, x, y)
          for k in pairs(seen) do done[k] = true end
          if #list > bestN then best, bestN = seen, #list end
        end
      end
    end
    return best
  end
  local main = largest()
  for i = 1, W * H do
    if not main[i] and terrain[g.t[i]].walkable then g.t[i] = "rock" end
  end
  -- The stair up where you arrive; the stair down as far from it as the cave allows.
  local cells = {}
  for y = 1, H - 2 do for x = 1, W - 2 do if main[g:i(x, y)] then cells[#cells + 1] = { x, y } end end end
  local up = r.pick(cells)
  local function bfs(from)
    local dist, q, k = { [g:i(from[1], from[2])] = 0 }, { from }, 1
    while q[k] do
      local c = q[k]; k = k + 1
      for _, d in ipairs(ORDER) do
        local nx, ny = c[1] + DIRS[d][1], c[2] + DIRS[d][2]
        local id = g:get(nx, ny)
        if id and terrain[id].walkable and not dist[g:i(nx, ny)] then
          dist[g:i(nx, ny)] = dist[g:i(c[1], c[2])] + 1
          q[#q + 1] = { nx, ny }
        end
      end
    end
    return dist, q
  end
  -- The stair stands in a wall-side cell next to open ground; the arrival cell is that open neighbour.
  local function stairAt(c)
    for _, d in ipairs(ORDER) do
      local nx, ny = c[1] + DIRS[d][1], c[2] + DIRS[d][2]
      if g:get(nx, ny) == "rock" and nx > 0 and ny > 0 and nx < W - 1 and ny < H - 1 then return { nx, ny } end
    end
  end
  local upCell = stairAt(up)
  local tries = 0
  while not upCell and tries < 200 do up = r.pick(cells); upCell = stairAt(up); tries = tries + 1 end
  g:set(upCell[1], upCell[2], "stairs_up")
  local dist, order = bfs(up)
  local downCell, downFrom
  local bottom = max and max > 0 and depth >= max
  if not bottom then
    for k = #order, 1, -1 do
      local c = stairAt(order[k])
      if c and not (c[1] == upCell[1] and c[2] == upCell[2]) then downCell, downFrom = c, order[k]; break end
    end
    g:set(downCell[1], downCell[2], "stairs_down")
  end
  local def = g:def({
    name = ("Below the fortress, level %d"):format(depth), ambient_light = 0, depth = depth, ground = "gravel",
    start = up, up = upCell, down = downCell, down_from = downFrom,
  })
  -- Stashes against the cave walls, creatures well away from the stair up, and a draught or two.
  local taken = { [g:i(up[1], up[2])] = true }
  local reach = g:reach(terrain, up[1], up[2])
  local wallSide = {}
  for y = 1, H - 2 do
    for x = 1, W - 2 do
      local i = g:i(x, y)
      if g.t[i] == "rock" then
        for _, d in ipairs(ORDER) do
          if reach[g:i(x + DIRS[d][1], y + DIRS[d][2])] then wallSide[#wallSide + 1] = { x, y }; break end
        end
      end
    end
  end
  for _ = 1, r.int(2, 3) + (bottom and 2 or 0) do
    if #wallSide == 0 then break end
    local k = r.int(1, #wallSide)
    local c = wallSide[k]; table.remove(wallSide, k)
    local res = r.weighted(D.stashes)
    local n = r.int(D.stash_n[1], D.stash_n[2]) + math.floor(depth * D.stash_n[3])
    g:set(c[1], c[2], "stash_" .. res)
    def.stash[c[1] .. "," .. c[2]] = { res, n }
  end
  local drawn = g:def({})
  def.rows, def.legend = drawn.rows, drawn.legend
  local spots = openCells(g, terrain, reach, up, 6, taken)
  local kinds = creatures(r, D.creatures, D.budget[1] + depth * D.budget[2], D.max_creatures, depth)
  for _, kind in ipairs(kinds) do
    if #spots == 0 then break end
    local k = r.int(1, #spots)
    def.actors[#def.actors + 1] = { kind, spots[k][1], spots[k][2] }
    table.remove(spots, k)
  end
  for _ = 1, r.int(0, 2) do
    if #spots == 0 then break end
    local k = r.int(1, #spots)
    def.items[#def.items + 1] = { "healing_draught", spots[k][1], spots[k][2] }
    table.remove(spots, k)
  end
  if depth % 3 == 0 and #spots > 0 then -- now and then, a weapon someone carried down and never back
    local k = r.int(1, #spots)
    def.items[#def.items + 1] = { "greataxe", spots[k][1], spots[k][2] }
  end
  return def
end

Exp.cap = cap
return Exp

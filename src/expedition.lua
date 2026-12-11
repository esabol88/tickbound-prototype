-- Beyond the fortress (bible: Exploration): expeditions out of the north and south gates, and the delve below
-- the cellar. No LOVE calls, so the tests run it headless; modes/expedition.lua plays it.
--
-- An expedition is a grid of single screens, Exp.W x Exp.H tiles, the size of the view, so the camera never
-- moves. Screen (0, 0) lies just outside the gate; the road leads away from the fortress ("forward": north for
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
-- is a def like maps/*.lua (rows, legend, start, actors, items), plus: fixed (the camera stays put), exits
-- (which edges lead on), stash ({ ["x,y"] = { res, n } }) and, in the north, scout (a tent holding the host's
-- marching orders).
local Exp = {}

Exp.W, Exp.H = 14, 11 -- a screen: the view at the game's zoom (src/render.lua VIEW_W x VIEW_H)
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
    name = "The road north", forward = "n", ground = "snow", alt = "snow", path = "trail", edge = "rock",
    obstacles = { { "boulder", 4 }, { "pine", 3 } }, density = 0.15,
    creatures = { { "bog_hound", 3, 0 }, { "host_bowman", 3, 1 }, { "host_spearman", 3, 1 },
                  { "war_hound", 4, 2 }, { "host_axeman", 4, 2 }, { "stone_sentry", 8, 6 } },
    budget = { 2, 2.5 }, max_creatures = 7,
    stashes = { { "iron", 4 }, { "pitch", 3 }, { "stone", 2 } }, stash_n = { 2, 3, 0.6 },
    camps_from = 2, scout_from = 3,
  },
  south = {
    name = "The lowland road", forward = "s", ground = "grass", alt = "weeds", path = "trail", edge = "pine",
    obstacles = { { "pine", 6 }, { "boulder", 2 }, { "water", 1 } }, density = 0.14,
    creatures = { { "marsh_rat", 1, 0 }, { "bog_hound", 3, 1 }, { "marsh_spitter", 3, 2 }, { "cultist", 5, 5 } },
    budget = { 1, 1.5 }, max_creatures = 7,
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

-- Walk from a to b one step at a time, mostly toward b, now and then sideways, marking the path to keep.
local function carve(g, r, a, b, path)
  local x, y = a[1], a[2]
  local guard = 0
  while (x ~= b[1] or y ~= b[2]) and guard < 400 do
    guard = guard + 1
    g:set(x, y, path); g.keep[g:i(x, y)] = true
    local dx, dy = b[1] - x, b[2] - y
    local alongX = math.abs(dx) > math.abs(dy)
    if r.chance(0.3) then alongX = not alongX end
    if alongX and dx ~= 0 then x = x + (dx > 0 and 1 or -1)
    elseif dy ~= 0 then y = y + (dy > 0 and 1 or -1)
    else x = x + (dx > 0 and 1 or -1) end
    x = math.max(1, math.min(g.w - 2, x)); y = math.max(1, math.min(g.h - 2, y))
  end
  g:set(x, y, path); g.keep[g:i(x, y)] = true
end

-- A rough round patch of one terrain, never over kept cells.
local function blob(g, r, id, cx, cy, rad)
  for y = cy - rad, cy + rad do
    for x = cx - rad, cx + rad do
      if x > 0 and y > 0 and x < g.w - 1 and y < g.h - 1 and not g.keep[g:i(x, y)] then
        local d = (x - cx) ^ 2 + (y - cy) ^ 2
        if d <= rad * rad + (r.chance(0.5) and 1 or 0) then g:set(x, y, id) end
      end
    end
  end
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

-- One screen of a trip. trip = { road, seed, max }; terrain = data/terrain.lua. Returns a map def.
function Exp.screen(trip, terrain, sx, sy)
  local road = Exp.ROADS[trip.road]
  local W, H = Exp.W, Exp.H
  local dist = Exp.distance(trip.road, sx, sy)
  local r = gen(hash(trip.seed, sx, sy, 7))
  local g = newGrid(W, H, road.ground)
  -- Ground: patches of the second ground, then the border.
  for _ = 1, r.int(2, 4) do blob(g, r, road.alt, r.int(1, W - 2), r.int(1, H - 2), r.int(1, 2)) end
  for x = 0, W - 1 do g:set(x, 0, road.edge); g:set(x, H - 1, road.edge) end
  for y = 0, H - 1 do g:set(0, y, road.edge); g:set(W - 1, y, road.edge) end
  -- The ways out, and paths from each to a meeting place in the middle.
  local exits, inner = {}, {}
  local hub = { r.int(4, W - 5), r.int(3, H - 4) }
  for _, d in ipairs(ORDER) do
    local at = Exp.edge(trip, sx, sy, d)
    if at then
      local cells, inside = gap(d, at)
      exits[d] = at
      inner[d] = inside
      for _, c in ipairs(cells) do g:set(c[1], c[2], road.path); g.keep[g:i(c[1], c[2])] = true end
      carve(g, r, inside, hub, road.path)
      -- The gap is two wide: carve the second lane a step in too.
      local c2 = cells[2]
      local in2 = { c2[1] + (inside[1] - cells[1][1]), c2[2] + (inside[2] - cells[1][2]) }
      g:set(in2[1], in2[2], road.path); g.keep[g:i(in2[1], in2[2])] = true
    end
  end
  -- Ruins by the lowland road: a broken square of wall with rubble inside.
  if road.ruins_chance and r.chance(road.ruins_chance) then
    local rx, ry = r.int(2, W - 7), r.int(2, H - 6)
    for y = ry, ry + 3 do
      for x = rx, rx + 4 do
        if not g.keep[g:i(x, y)] then
          local edge = y == ry or y == ry + 3 or x == rx or x == rx + 4
          if edge then g:set(x, y, r.chance(0.6) and "wall" or "rubble") else g:set(x, y, "rubble") end
        end
      end
    end
  end
  -- Obstacles scattered and in clumps, never on the paths.
  for _ = 1, r.int(2, 3) do
    blob(g, r, r.weighted(road.obstacles), r.int(2, W - 3), r.int(2, H - 3), r.int(1, 2))
  end
  for y = 1, H - 2 do
    for x = 1, W - 2 do
      local i = g:i(x, y)
      if not g.keep[i] and r.chance(road.density) then g.t[i] = r.weighted(road.obstacles) end
    end
  end
  -- Keep the cells beside every gap clear, so a way in is never a dead end.
  for d, c in pairs(inner) do
    for _, dd in ipairs(ORDER) do
      local x, y = c[1] + DIRS[dd][1], c[2] + DIRS[dd][2]
      if x > 0 and y > 0 and x < W - 1 and y < H - 1 and not terrain[g:get(x, y)].walkable then g:set(x, y, road.path) end
    end
  end
  local entry = inner[OPP[road.forward]] or inner[road.forward] or hub
  local reach = g:reach(terrain, hub[1], hub[2])
  local taken = {}
  local stash, fields = {}, {}
  -- The host's camps on the north road: a tent or two and a fire; one may hold their marching orders.
  if road.camps_from and dist >= road.camps_from and r.chance(0.6) then
    local spots = openCells(g, terrain, reach, entry, 3, taken)
    if #spots > 0 then
      local c = r.pick(spots)
      local fx, fy = c[1], c[2]
      if not g.keep[g:i(fx, fy)] then
        g:set(fx, fy, "campfire"); taken[g:i(fx, fy)] = true
        for _, d in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 } }) do
          local tx, ty = fx + d[1], fy + d[2]
          if tx > 0 and ty > 0 and tx < W - 1 and ty < H - 1 and not g.keep[g:i(tx, ty)] and r.chance(0.7) then
            g:set(tx, ty, "tent"); taken[g:i(tx, ty)] = true
            if not fields.scout and dist >= road.scout_from and r.chance(0.35) then fields.scout = { tx, ty } end
          end
        end
      end
    end
  end
  -- Things to carry home: on cells off the paths, beside ground you can reach.
  local nStash = dist == 0 and r.int(0, 1) or r.weighted({ { 0, 1 }, { 1, 3 }, { 2, 1 } })
  for _ = 1, nStash do
    reach = g:reach(terrain, hub[1], hub[2]) -- again: the camp and the last stash stand in the way now
    local cand = {}
    for y = 1, H - 2 do
      for x = 1, W - 2 do
        local i = g:i(x, y)
        if not g.keep[i] and not taken[i] then
          for _, d in ipairs(ORDER) do
            local ni = g:i(x + DIRS[d][1], y + DIRS[d][2])
            if reach[ni] and terrain[g.t[ni]].walkable then cand[#cand + 1] = { x, y }; break end
          end
        end
      end
    end
    if #cand == 0 then break end
    local c = r.pick(cand)
    local res = r.weighted(road.stashes)
    local n = r.int(road.stash_n[1], road.stash_n[2]) + math.floor(dist * road.stash_n[3])
    g:set(c[1], c[2], "stash_" .. res); taken[g:i(c[1], c[2])] = true
    stash[c[1] .. "," .. c[2]] = { res, n }
  end
  -- Ground you can reach now that everything stands where it will; creatures go there, away from the way in.
  -- A stash walled in by the ones placed after it goes back to bare ground.
  reach = g:reach(terrain, hub[1], hub[2])
  for key in pairs(stash) do
    local x, y = key:match("(%d+),(%d+)"); x, y = tonumber(x), tonumber(y)
    local near = false
    for _, d in ipairs(ORDER) do if reach[g:i(x + DIRS[d][1], y + DIRS[d][2])] then near = true end end
    if not near then stash[key] = nil; g:set(x, y, road.ground) end
  end
  local def = g:def({
    name = ("%s, %s"):format(road.name, dist == 0 and "outside the gate" or (dist == 1 and "one stretch out"
      or ("%d stretches out"):format(dist))),
    fixed = true, open = true, ambient_light = 1, exits = exits, ground = road.ground, stash = stash, scout = fields.scout,
    road = trip.road, sx = sx, sy = sy, distance = dist,
    start = entry,
  })
  local spots = openCells(g, terrain, reach, entry, 4, taken)
  local kinds = creatures(r, road.creatures, road.budget[1] + dist * road.budget[2], road.max_creatures, dist)
  for _, kind in ipairs(kinds) do
    if #spots == 0 then break end
    local k = r.int(1, #spots)
    def.actors[#def.actors + 1] = { kind, spots[k][1], spots[k][2] }
    table.remove(spots, k)
  end
  if #spots > 0 and r.chance(0.15 + dist * 0.02) then
    local c = r.pick(spots)
    def.items[#def.items + 1] = { "healing_draught", c[1], c[2] }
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

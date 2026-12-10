-- A* over cardinal steps (bible: AI brains > Pathfinding).
local R = require("src.rules")

local Path = {}

local function push(heap, node)
  heap[#heap + 1] = node
  local i = #heap
  while i > 1 do
    local p = math.floor(i / 2)
    if heap[p].f <= heap[i].f then break end
    heap[p], heap[i] = heap[i], heap[p]
    i = p
  end
end

local function pop(heap)
  local top = heap[1]
  local last = table.remove(heap)
  if #heap > 0 then
    heap[1] = last
    local i = 1
    while true do
      local l, r, s = 2 * i, 2 * i + 1, i
      if l <= #heap and heap[l].f < heap[s].f then s = l end
      if r <= #heap and heap[r].f < heap[s].f then s = r end
      if s == i then break end
      heap[s], heap[i] = heap[i], heap[s]
      i = s
    end
  end
  return top
end

-- Returns a list of {x, y} steps from a (exclusive) to (tx, ty) (inclusive), or nil.
function Path.find(game, a, tx, ty)
  local world, G = game.world, game.G
  local DIRS = require("src.util").DIRS
  local function key(x, y) return y * world.w + x end
  local function h(x, y) return (math.abs(x - tx) + math.abs(y - ty)) * G.step_units end

  local function passable(x, y)
    if not world:canEnter(a, x, y) then
      local tr = world:terrain(x, y)
      return tr.door == "closed" and a.def.flags.opens_doors -- creatures open doors only when flagged
    end
    local hz = R.hazardStatus(world:terrain(x, y))
    if hz and not a.flying and (a.def.resist and a.def.resist[hz] or 0) < 1 then return false end
    return true
  end

  local startK = key(a.x, a.y)
  local open = {}
  local g = { [startK] = 0 }
  local came = {}
  push(open, { x = a.x, y = a.y, f = h(a.x, a.y) })
  local expanded = 0
  while #open > 0 do
    local n = pop(open)
    if n.x == tx and n.y == ty then
      local steps = {}
      local k = key(n.x, n.y)
      while k ~= startK do
        local x, y = k % world.w, math.floor(k / world.w)
        table.insert(steps, 1, { x, y })
        k = came[k]
      end
      return steps
    end
    expanded = expanded + 1
    if expanded > G.path_max_nodes then return nil end
    local nk = key(n.x, n.y)
    for _, d in ipairs(DIRS) do
      local x, y = n.x + d[1], n.y + d[2]
      if world:inBounds(x, y) and (passable(x, y) or (x == tx and y == ty)) then
        local cost = R.stepCost(game, a, x, y)
        if cost == math.huge then cost = 1000 end
        local occ = world:actorAt(x, y)
        if occ and occ ~= a and not (x == tx and y == ty) then cost = cost + G.occupied_path_cost end
        local k = key(x, y)
        local ng = g[nk] + cost
        if g[k] == nil or ng < g[k] then
          g[k] = ng
          came[k] = nk
          push(open, { x = x, y = y, f = ng + h(x, y) })
        end
      end
    end
  end
  return nil
end

return Path

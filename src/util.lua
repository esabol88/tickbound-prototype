-- Small helpers shared by every module. No game rules here.
local U = {}

U.DIRS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } -- 1 north, 2 east, 3 south, 4 west
U.unpack = unpack or table.unpack

function U.clamp(x, a, b)
  if x < a then return a elseif x > b then return b end
  return x
end

function U.lerp(a, b, t) return a + (b - a) * t end

function U.sign(x)
  if x > 0 then return 1 elseif x < 0 then return -1 end
  return 0
end

function U.round(x) return math.floor(x + 0.5) end

function U.manhattan(ax, ay, bx, by) return math.abs(ax - bx) + math.abs(ay - by) end
function U.chebyshev(ax, ay, bx, by) return math.max(math.abs(ax - bx), math.abs(ay - by)) end
function U.dist(ax, ay, bx, by)
  local dx, dy = ax - bx, ay - by
  return math.sqrt(dx * dx + dy * dy)
end

function U.dirIndex(dx, dy)
  for i, d in ipairs(U.DIRS) do
    if d[1] == dx and d[2] == dy then return i end
  end
end

-- The cardinal direction from (ax, ay) toward (bx, by), by the larger axis.
function U.cardinalToward(ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  if math.abs(dx) >= math.abs(dy) then return U.sign(dx), 0 end
  return 0, U.sign(dy)
end

function U.copy(t)
  if type(t) ~= "table" then return t end
  local r = {}
  for k, v in pairs(t) do r[k] = U.copy(v) end
  return r
end

function U.keys(t)
  local r = {}
  for k in pairs(t) do r[#r + 1] = k end
  table.sort(r, function(a, b) return tostring(a) < tostring(b) end)
  return r
end

-- Bresenham line from (x0, y0) to (x1, y1), excluding the start.
function U.line(x0, y0, x1, y1)
  local pts = {}
  local dx, dy = math.abs(x1 - x0), -math.abs(y1 - y0)
  local sx, sy = x0 < x1 and 1 or -1, y0 < y1 and 1 or -1
  local err = dx + dy
  local x, y = x0, y0
  while not (x == x1 and y == y1) do
    local e2 = 2 * err
    if e2 >= dy then err = err + dy; x = x + sx end
    if e2 <= dx then err = err + dx; y = y + sy end
    pts[#pts + 1] = { x, y }
  end
  return pts
end

function U.hexToRGB(hex)
  local r = tonumber(hex:sub(2, 3), 16) / 255
  local g = tonumber(hex:sub(4, 5), 16) / 255
  local b = tonumber(hex:sub(6, 7), 16) / 255
  return { r, g, b }
end

-- Lua source for a plain table of strings, numbers, booleans and tables (for saving: main.lua).
function U.serialize(v, indent)
  indent = indent or ""
  local t = type(v)
  if t == "string" then return ("%q"):format(v)
  elseif t == "number" or t == "boolean" then return tostring(v)
  elseif t ~= "table" then return "nil" end
  local inner = indent .. "  "
  local parts = {}
  for i = 1, #v do parts[#parts + 1] = inner .. U.serialize(v[i], inner) end
  local keys = {}
  for k in pairs(v) do if type(k) == "string" then keys[#keys + 1] = k end end
  table.sort(keys)
  for _, k in ipairs(keys) do parts[#parts + 1] = ("%s[%q] = %s"):format(inner, k, U.serialize(v[k], inner)) end
  if #parts == 0 then return "{}" end
  return "{\n" .. table.concat(parts, ",\n") .. "\n" .. indent .. "}"
end

function U.capitalise(s) return (s:gsub("^%l", string.upper)) end

return U

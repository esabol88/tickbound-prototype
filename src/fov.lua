-- Symmetric shadowcasting (after Albert Ford's description of the algorithm).
-- If A can see B, B can see A. Used for the player's view and for light.
local FOV = {}

local function roundUp(n) return math.floor(n + 0.5) end
local function roundDown(n) return math.ceil(n - 0.5) end

-- blocks(x, y) -> true if the tile stops sight. mark(x, y) is called for each tile seen.
function FOV.compute(ox, oy, radius, blocks, mark)
  mark(ox, oy)
  local r2 = radius * radius + radius
  for q = 1, 4 do
    local function tr(depth, col)
      if q == 1 then return ox + col, oy - depth
      elseif q == 2 then return ox + depth, oy + col
      elseif q == 3 then return ox + col, oy + depth
      else return ox - depth, oy + col end
    end
    local function scan(depth, startSlope, endSlope)
      if depth > radius then return end
      local prevWall = nil
      for col = roundUp(depth * startSlope), roundDown(depth * endSlope) do
        local x, y = tr(depth, col)
        local wall = blocks(x, y)
        local symmetric = col >= depth * startSlope and col <= depth * endSlope
        if depth * depth + col * col <= r2 and (wall or symmetric) then mark(x, y) end
        if prevWall == true and not wall then startSlope = (2 * col - 1) / (2 * depth) end
        if prevWall == false and wall then scan(depth + 1, startSlope, (2 * col - 1) / (2 * depth)) end
        prevWall = wall
      end
      if prevWall == false then scan(depth + 1, startSlope, endSlope) end
    end
    scan(1, -1, 1)
  end
end

return FOV

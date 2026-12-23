-- Trial (barracks only): furniture taller than a tile, drawn from its own PNG, standing on the tile's floor line
-- and rising into the tile north of it. A piece is used only when its file exists: until then nothing changes.
local Tall = {}
local ROOM = "barracks"
local FILES = { bunk = "art/trial/barracks/bunk.png" }
local images = {}
local function image(id)
  local path = FILES[id]
  if not path then return nil end
  if images[id] == nil then
    images[id] = false
    if love.filesystem.getInfo(path) then
      images[id] = love.graphics.newImage(path)
      images[id]:setFilter("nearest", "nearest")
    end
  end
  return images[id] or nil
end
function Tall.at(W, x, y)
  local room = W.def.rooms and W.def.rooms[ROOM]
  if not room then return nil end
  local r = room.rect
  if x < r[1] or x > r[3] or y < r[2] or y > r[4] then return nil end
  return image(W:terrain(x, y).id)
end
return Tall

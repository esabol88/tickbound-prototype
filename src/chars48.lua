-- The ten 04G characters (art/chars48, art/chars48/manifest.json): 48 x 48 movement cells anchored at (24, 47),
-- 96 x 64 combat cells anchored at (48, 63). Drawn with nearest filtering, never mirrored, never victory poses.
-- Pictures only: nothing here reads or changes the simulation.
local C = {}
C.on = os.getenv("SCYLD_CHARS48") ~= "0"

C.names = { "Spear-Watch", "Captain", "Beorn", "Osric", "Clan-Sword-Guard", "Wenna", "Hrefna", "Brand", "Halvar", "Garmund" }
local NAMED = {}
for _, n in ipairs(C.names) do NAMED[n] = true end
function C.has(name) return C.on and NAMED[name] == true end

-- who is who in each part of the game (art-direction/incoming/04G-roster/roles.csv)
C.recruit = { aldo = "Garmund", tam = "Osric", bram = "Beorn", sella = "Hrefna", dell = "Brand" }
C.keeper = { garm = "Garmund", osric = "Osric", wenna = "Wenna", hal = "Halvar", archer = "Hrefna", axe = "Beorn" }
C.book = { g = "Garmund", o = "Osric", f = "Hrefna", d = "Wenna", k = "Halvar", m = "Beorn" } -- data/bells.lua

local SIDE4 = { down = 0, right = 1, up = 2, left = 3 }
local SIDE2 = { right = 0, left = 1 }
C.facing = { [1] = "up", [2] = "right", [3] = "down", [4] = "left" } -- an actor's facing code

-- the manifest's timing (sequences are cell columns)
C.act = {
  attack = { fps = 12, seq = { 0, 1, 2, 3, 3, 4, 5, 6, 6, 7, 8, 9 }, wide = true },
  collapse = { fps = 12, seq = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }, wide = true, hold = true },
  rise = { fps = 12, seq = { 0, 1, 2, 2, 3, 4, 5, 5, 5, 5, 5, 5, 6, 6, 7, 8, 9 }, wide = true },
  hit = { fps = 12, seq = { 1, 2, 2, 3, 4, 5, 5, 6, 7 } },
  brace = { fps = 6, seq = { 0, 0, 1, 2, 3, 4, 4, 4, 4, 5, 6, 7 }, upto = 9, hold = true }, -- held at frame 4
}
C.kneel = 4 -- collapse's held kneel

local images, quads = {}, {}
local function image(action, name)
  local path = "art/chars48/" .. action .. "/" .. name .. ".png"
  local im = images[path]
  if not im then
    im = love.graphics.newImage(path)
    im:setFilter("nearest", "nearest")
    images[path] = im
  end
  return im
end
local function quad(im, col, row, w, h)
  local key = w .. ":" .. col .. ":" .. row
  local iw, ih = im:getDimensions()
  key = key .. ":" .. iw .. "x" .. ih
  if not quads[key] then quads[key] = love.graphics.newQuad(col * w, row * h, w, h, iw, ih) end
  return quads[key]
end

-- One cell with the character's anchor (the ground under the soles) at (x, y), z screen pixels to an art pixel.
function C.cell(name, action, col, row, x, y, z)
  local wide = C.act[action] and C.act[action].wide
  local w, h, ax, ay = 48, 48, 24, 47
  if wide then w, h, ax, ay = 96, 64, 48, 63 end
  local im = image(action, name)
  love.graphics.draw(im, quad(im, col, row, w, h), x, y, 0, z, z, ax, ay)
end

-- walking or standing, four ways. phase: strides through the eight-frame cycle (0..1), nil to stand.
function C.walk(name, side, phase, x, y, z)
  local col = phase and 1 + math.floor(phase * 8) % 8 or 0
  C.cell(name, "directions", col, SIDE4[side] or 0, x, y, z)
end
-- the front idle with its blink (art/chars48/front, row 0)
function C.idle(name, time, x, y, z) C.cell(name, "front", math.floor(time * 8) % 16, 0, x, y, z) end

function C.seconds(action)
  local a = C.act[action]
  return (a.upto or #a.seq) / a.fps
end
-- an action at age seconds. side: a four-way name; the 96 x 64 sheets have right and left only.
-- Returns false once a one-shot is over (hold actions keep their last frame).
function C.play(name, action, age, side, x, y, z)
  local a = C.act[action]
  local n = a.upto or #a.seq
  local i = math.floor(math.max(0, age) * a.fps) + 1
  if i > n then
    if not a.hold then return false end
    i = n
  end
  local row = a.wide and (SIDE2[side] or 0) or (SIDE4[side] or 0)
  C.cell(name, action, a.seq[i], row, x, y, z)
  return true
end

-- the integer scale that keeps a 44 px figure as tall as the 29 px one it replaces drawn at z
function C.scale(z) return math.max(1, math.floor(z * 29 / 44 + 0.5)) end

return C

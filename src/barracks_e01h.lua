-- The painted barracks (art/e01h, art-direction/sprints/E01h-barracks/START-HERE.md). ChatGPT's art, placed as
-- its handoff says. The keep's canvas is one pixel to a world pixel, so this room is drawn after the canvas, at
-- the window's own resolution: the paintings keep their detail and the 04G figures stand at three quarters.
-- Nothing here is saved. SCYLD_E01H=0, or a missing file, leaves the old room and its old collision.
local B = {}
local L = love.graphics
local DIR = "art/e01h/"
local X0, Y0, W, H_ = 10, 77, 416, 288 -- the plate's top-left cell and size in world pixels
local ROOM = { 11, 80, 21, 84 }        -- interior cells (maps/fortress.lua rooms.barracks)
local HEART = { 15, 79 }               -- the chimney breast: the hall is opened here once the room is repaired
-- which light falls on each stack (the handoff's viewer): west lamp, east lamp, stove, window
local ZONE = { 1, 3, 4, 2, 1, 4, 4, 2 }
-- defender to stack and memorial hook (tags: data/home.lua roster). Ordered to fit the painted weapons as far
-- as they go: Osric the sword, Beorn the axe. Derived from r.dead, so it can change without touching saves.
B.order = { "o", "m", "c", "f", "g", "e", "k", "d" }

local ok, P, Fin
local H

function B.setup(home)
  H = home
  if os.getenv("SCYLD_E01H") == "0" or not love.filesystem.getInfo(DIR .. "wall/base.png") then return end
  ok, P = pcall(require, "art.e01h.placement")
  if not ok then return end
  local f = love.filesystem.load(DIR .. "finishes.lua")
  Fin = f and f()
  ok = Fin ~= nil
end

function B.on() return ok and true or false end
function B.restored()
  return ok and H.r.done.barracks and H.g.run:working("barracks") and true or false
end

-- Called by H.refresh once rooms are applied: the eight stacks block their cells, the old bunks are floor, and
-- the barracks itself is bumped at the chimney instead of the middle of the aisle.
function B.refresh(w, obj, job)
  if not B.restored() then return end
  local blocked = {}
  for _, s in ipairs(P.stacks) do for _, c in ipairs(s.cells) do blocked[w:idx(c[1], c[2])] = true end end
  for y = ROOM[2], ROOM[4] do
    for x = ROOM[1], ROOM[3] do
      local id = w:terrainId(x, y)
      if blocked[w:idx(x, y)] then w:setTerrain(x, y, "bunk")
      elseif id == "bunk" then w:setTerrain(x, y, "floor") end
    end
  end
  for i, o in pairs(H.objects) do if o.key == "barracks" then H.objects[i] = nil end end
  obj(HEART[1], HEART[2], "barracks", job[3])
  H.objects[w:idx(HEART[1], HEART[2])].fromSouth = true -- not from the yard behind the wall
end

-- pictures: loaded when first drawn, dropped when a frame goes by without them ------------------------------
local cache, used = {}, {}
local function image(path)
  local im = cache[path]
  if not im then
    im = L.newImage(DIR .. path)
    im:setFilter("linear", "linear")
    cache[path] = im
  end
  used[path] = true
  return im
end
local function sweep()
  for k, im in pairs(cache) do if not used[k] then im:release(); cache[k] = nil end end
  used = {}
end
B.cache = cache

-- the finishes on show: fitted projects in a ready room, and the one being tried in the restoration screen
local IDS = { "bunkCurtains", "barracksGlass", "watchFlag", "lockersW", "lockersE", "barracksRug", "stove" }
local function design()
  local d = {}
  for _, id in ipairs(IDS) do
    local p = H.R.projects[id]
    local v = H.edit and H.edit.p == p and H.edit.i or H.r.design[id]
    if v and H.R.ready(p) then d[id] = v end
  end
  return d
end

local function part(path, name)
  local at = P.parts[name]
  L.draw(image(path), at[1] / 2, at[2] / 2, 0, 0.5, 0.5)
end

local function fallenStacks()
  local out = {}
  for i, tag in ipairs(B.order) do out[i] = H.r.dead[tag] and true or false end
  return out
end

local function room(view, d, lit, fallen)
  L.draw(image("wall/base.png"), 0, 0, 0, 0.5, 0.5)
  local evening = lit.evening
  for _, n in ipairs({ "west", "east" }) do
    local name = n .. (evening and "Lit" or "Cold")
    part("wall/" .. name .. ".png", name)
    if evening then part("wall/" .. n .. "Pool.png", n .. "Pool") end
  end
  for _, k in ipairs({ { "stove", "hearth", true }, { "barracksGlass", "glass", evening } }) do
    local path, pool = Fin.fixture(d, k[1], k[3])
    if path then
      part(path, k[2] .. (k[3] and "Lit" or "Cold"))
      if pool then part(pool, k[2] .. "Pool") end
    end
  end
  local tier = H.halls.tier("barracks")
  if tier >= 2 then part("wall/blades.png", "blades") end
  local flag = Fin.fixture(d, "watchFlag", false)
  if flag then part(flag, "standard") end
  if tier >= 3 then part("wall/armour.png", "armour") end
  part("wall/rail.png", "rail"); part("wall/hooks.png", "hooks")
  for i = 1, 8 do if fallen[i] then part("wall/loss" .. i .. ".png", "loss" .. i) end end
  local rug = Fin.fixture(d, "barracksRug", false)
  if rug then L.draw(image(rug), 38, 162, 0, 0.5, 0.5) end
  if d.stove then
    local im = image("wall/fire.png")
    B.fireQuad = B.fireQuad or L.newQuad(0, 0, 56, 48, im:getDimensions())
    if not view.calm then
      B.fireQuad:setViewport(math.floor(love.timer.getTime() * 10) % 16 * 56, 0, 56, 48, im:getDimensions())
      L.draw(im, B.fireQuad, 153.5, 56.5, 0, 0.5, 0.5)
    end
  end
end

-- Cells the captain has not seen stay dark; remembered ones are dimmed. The two rows of painted wall above the
-- room follow the wall cell under them.
local function fog(w, top, night)
  for j = math.floor(top / 32), H_ / 32 - 1 do
    for i = 0, W / 32 - 1 do
      local x, y = X0 + i, math.max(79, Y0 + j)
      if not w:isSeen(x, y) then L.setColor(night[1], night[2], night[3], 1); L.rectangle("fill", i * 32, j * 32, 32, 32)
      elseif not w:isVisible(x, y) then L.setColor(0.02, 0.02, 0.07, 0.55); L.rectangle("fill", i * 32, j * 32, 32, 32) end
    end
  end
  L.setColor(1, 1, 1)
end

function B.draw(view, ui)
  if not ok or not view.game or view.game ~= H.g then return end
  local w, p = H.g.world, H.g.player
  local X, Y = view:toScreen(X0, Y0)
  local seen = false
  for y = 79, 85 do for x = X0, X0 + 12 do if w:isSeen(x, y) then seen = true end end end
  if not seen or X > view.VIEW_PX_W or X + W < 0 or Y > view.VIEW_PX_H or Y + H_ < 0 then sweep() return end

  -- inside, the tall north wall covers the yard behind it; outside, it is cut at the wall's own row
  local inside = p.x >= ROOM[1] and p.x <= ROOM[3] + 1 and p.y >= ROOM[2] and p.y <= ROOM[4]
  local top = inside and 0 or 64
  local s = view.scale
  L.push("all"); L.origin(); L.setShader(); L.setColor(1, 1, 1)
  local x0, y0 = math.max(0, X), math.max(0, Y + top)
  local x1, y1 = math.min(view.VIEW_PX_W, X + W), math.min(view.VIEW_PX_H, Y + H_)
  if x1 <= x0 or y1 <= y0 then L.pop() return end
  L.setScissor(view.ox + x0 * s, view.oy + y0 * s, (x1 - x0) * s, (y1 - y0) * s)
  L.translate(view.ox, view.oy); L.scale(s)
  L.push(); L.translate(X, Y)

  local restored = B.restored()
  local d, fallen, lit = {}, {}, {}
  if restored then
    d, fallen = design(), fallenStacks()
    local evening = H.r.period >= 3 -- dusk and night: the lamps and the window's light
    lit = { evening, evening, d.stove and true or false, evening and d.barracksGlass and true or false, evening = evening }
    room(view, d, lit, fallen)
  else
    L.draw(image("wall/ruin.png"), 0, 0, 0, 0.5, 0.5)
  end
  fog(w, top, view.NIGHT)
  L.pop()

  -- what the game keeps over the room: clue glint, crews at work, a find's flourish (canvas coordinates)
  H.R.over(view, ROOM)

  local list = {}
  for _, a in ipairs(w.actors) do
    if (not a.dead or a.is_player) and (a.is_player or w:isVisible(a.x, a.y)) then
      local px, py = view:toScreen(a.dx + a.ox, a.dy + a.oy)
      list[#list + 1] = { foot = py + 32, x = px + 16, a = a }
    end
  end
  if restored then
    for i, st in ipairs(P.stacks) do
      local bx, by = X + st.x, Y + st.y
      if w:isSeen(st.cells[1][1], st.cells[1][2]) then
        L.setColor(1, 1, 1); L.draw(image("shadow_world.png"), bx - 30, by - 64)
        local path = Fin.bunk(d, i, lit[ZONE[i]], fallen[i])
        list[#list + 1] = { foot = by, x = bx, path = path, bed = true, dim = not w:isVisible(st.cells[1][1], st.cells[1][2]) }
      end
    end
  end
  table.sort(list, function(a, b) if a.foot ~= b.foot then return a.foot < b.foot end return a.x < b.x end)
  view.figScale = 0.75
  for _, o in ipairs(list) do
    if o.bed then
      -- a stack thins while somebody stands behind it, so the captain is never lost among the bunks
      local alpha = 1
      for _, q in ipairs(list) do
        if q.a and q.foot < o.foot and q.foot > o.foot - 60 and math.abs(q.x - o.x) < 34 then alpha = 0.5 end
      end
      local k = o.dim and 0.45 or 1
      L.setShader(); L.setColor(k, k, k * (o.dim and 1.15 or 1), alpha)
      L.draw(image(o.path), o.x - 30, o.foot - 64, 0, 0.25, 0.25)
    else
      view:drawActor(o.a)
      L.setShader()
    end
  end
  view.figScale = nil
  L.setColor(1, 1, 1)
  if ui and ui.walk then view:drawWalk(ui.walk) end
  L.pop()
  sweep()
end

return B

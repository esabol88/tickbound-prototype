-- The halls in the keep, drawn by tier (art round 8, art/keep8): each hall's furnishings for its tier (the
-- ruin, I, II or III, with their own warm light) over the painted room, and its heart, the thing you bump.
-- Drawn in the restorations' layer (src/renew.lua R.draw), under people and before the light pass. The pack's
-- bare room shells are not drawn: the keep's painted rooms (art round 5) are the shells. Halls the pack lays
-- out as new rooms (bathhouse, mews, gatehouse) have no room in the keep yet and draw only their heart.
return function(H)
  local okp, K8 = pcall(require, "art.keep8.keep8")
  if not okp then return end
  local M = K8.configure()
  local HALLS = M.layout.halls
  local Hl = H.halls
  local L = love.graphics
  local FRAMES = M.frames
  local cellQ
  local function seen(w, x0, y0, sw, sh)
    for j = 0, sh - 1, 2 do for i = 0, sw - 1, 2 do
      if w:inBounds(x0 + i, y0 + j) and (w:isSeen(x0 + i, y0 + j)) then return true end
    end end
    return false
  end
  local function state(id)
    local t = Hl.tier(id)
    if Hl.lost(id) then return "lost" end
    return t == 0 and "ruin" or ("t" .. t)
  end
  -- a heart's states (ruin, t1-t3, lost: first cell, count, fps), stored in the manifest as a JSON string
  local STATES = {}
  local function states(id)
    if STATES[id] then return STATES[id] end
    local raw = FRAMES[id].states; local t = {}
    if type(raw) == "table" then t = raw
    elseif type(raw) == "string" then
      for name, body in raw:gmatch('"(%w+)"%s*:%s*(%b{})') do
        t[name] = { first = tonumber(body:match('"first"%s*:%s*(%d+)')), count = tonumber(body:match('"count"%s*:%s*(%d+)')) or 1,
          fps = tonumber(body:match('"fps"%s*:%s*([%d%.]+)')) or 0, mode = body:match('"mode"%s*:%s*"(%w+)"') }
      end
    end
    STATES[id] = t; return t
  end
  local function heart(id, st, x, y)
    local q = states(id)[st] or states(id).ruin
    if not q or not q.first then return end
    local i = q.first
    if q.mode == "loop" and q.count > 1 then i = i + math.floor(H.time * q.fps) % q.count end
    K8.draw(id, i, x, y)
  end
  function H.halls8(view)
    local w = H.g.world
    L.setShader(); L.setColor(1, 1, 1)
    for _, h in ipairs(Hl.D) do
      local a = HALLS[h.id]
      if a and not a.newRoom then
        local st = state(h.id)
        local frame = a[st] or (st == "lost" and a.ruin)
        if frame and seen(w, a.origin[1], a.origin[2], a.size[1], a.size[2]) then
          local x, y = view:toScreen(a.origin[1], a.origin[2])
          if x < 660 and y < 420 and x + a.size[1] * 32 > -20 and y + a.size[2] * 32 > -20 then
            -- cell by cell, only where the keep has been seen (the dark stays dark)
            local img, q = K8.cell(frame, 0); local u, v = q:getViewport()
            cellQ = cellQ or L.newQuad(0, 0, 32, 32, 32, 32)
            for j = 0, a.size[2] - 1 do for i = 0, a.size[1] - 1 do
              local tx, ty = a.origin[1] + i, a.origin[2] + j
              if w:inBounds(tx, ty) and w:isSeen(tx, ty) then
                local lit = w:isVisible(tx, ty); L.setColor(lit and 1 or 0.42, lit and 1 or 0.44, lit and 1 or 0.55) -- (remembered: dim)
                cellQ:setViewport(u + i * 32, v + j * 32, 32, 32, img:getDimensions())
                L.draw(img, cellQ, x + i * 32, y + j * 32)
              end
            end end
          end
        end
      end
    end
    L.setColor(1, 1, 1)
    -- the hearts
    for _, o in pairs(H.objects) do
      local a = o.key == "hall" and HALLS[o.hall]
      if a and FRAMES[a.heart] and w:isVisible(o.x, o.y) then
        local x, y = view:toScreen(o.x, o.y)
        local st = state(o.hall)
        heart(a.heart, st, x - 16, y - 32)
        if st ~= "lost" and not Hl.problem(o.hall) and Hl.tier(o.hall) < 3 and FRAMES.heart_ready then -- (ready to commission)
          local m, b = L.getBlendMode(); L.setBlendMode("add", "alphamultiply")
          K8.draw("heart_ready", H.time, x - 32, y - 48); L.setBlendMode(m, b)
        end
      end
    end
  end
end

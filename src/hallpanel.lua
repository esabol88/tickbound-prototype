-- The hall panel in art round 8 (art/keep8ui hallpanel_*, as in Desktop/preview_hud.png): what opens when you
-- bump a hall's heart. The keeper's medallion, the state ribbon, the effect now and next, the cost (silver,
-- nights, crew), a picture of the next tier (art/keep8), Commission and Leave. The options stay those of
-- src/halls.lua Hl.open, so keys and the checks work as before.
return function(H)
  local U = require("src.ui8")
  local K8 = require("art.keep8.keep8")
  local Hl = H.halls
  local UI = U.ui.configure()
  local F = UI.frames
  local AT = UI.layout.hud.hallpanel_frame
  local TIERWORD = { [0] = "Ruin", "Cleared", "Restored", "Master" }
  local HALLART = K8.configure().layout.halls
  local L = love.graphics

  local function state(id)
    local t = Hl.tier(id)
    if Hl.lost(id) then return 4, "Lost with the wall" end
    if t >= 3 then return 5, "Fully restored" end
    local b = Hl.building(id)
    if b then return 2, "Ready on day " .. b.day end
    local why = Hl.problem(id)
    if not why then return 0, "Ready to commission" end
    if why:find("silver") then return 1, "Short of silver" end
    if why:find("crew") then return 2, "The crew is busy" end
    return 3, "Not yet"
  end
  local function keeper(h)
    if not h.keeper then return nil, 2, "No keeper" end
    local name = h.keeper
    for _, p in ipairs(H.D.people) do if p[1] == h.keeper then name = p[2] end end
    local t = H.D.roster and H.D.roster[h.keeper]
    local dead = t and H.r.dead[t]
    return "art/keep5/people/" .. h.keeper .. "/portrait.png", dead and 1 or 0, name
  end

  function H.hallPanel(t, text, rect, button)
    local id = t.hall; local h = Hl.D[id]; local n = Hl.tier(id)
    local x0, y0 = AT[1], AT[2]
    local S = U.S
    local cx, cy = U.mouse(H.render)
    local gold, white, teal, grey = "ffcc82", "f2eee4", "8bdfbf", "b9bdcc"
    local commission, leave
    for i, o in ipairs(t.options) do
      if o[1] == "Leave" then leave = i elseif o[2] then commission = i end
    end
    local st, stText = state(id)
    local path, med, kname = keeper(h)
    local show = math.min(3, n + 1) -- the picture: the next tier, or the master hall
    U.art(function()
      U.ui.draw("hallpanel_frame", 0, x0, y0)
      local sk = F.hallpanel_frame.sockets
      if path then U.portrait(path, x0 + sk.medallion[1] + 18, y0 + sk.medallion[2] + 18, 204) end
      U.ui.draw("medallion", path and med or 2, x0 + sk.medallion[1], y0 + sk.medallion[2])
      U.ui.draw("hallpanel_state", st, x0 + sk.state[1], y0 + sk.state[2])
      -- the cost
      if n < 3 then
        U.ui.draw("hallpanel_cost", 0, x0 + sk.cost[1], y0 + sk.cost[2])
        local cs = F.hallpanel_cost.sockets
        U.ui.draw("icon48", U.icon.silver, x0 + sk.cost[1] + cs.silver[1], y0 + sk.cost[2] + cs.silver[2])
        U.ui.draw("icon48", U.icon.nights, x0 + sk.cost[1] + cs.nights[1], y0 + sk.cost[2] + cs.nights[2] - 6)
        U.ui.draw("icon48", U.icon.crew, x0 + sk.cost[1] + cs.crew[1], y0 + sk.cost[2] + cs.crew[2])
      end
      -- the next tier's picture
      local p = sk.preview
      U.ui.draw("hallpanel_preview_frame", 0, x0 + p[1], y0 + p[2])
      local art = HALLART[id] or (id == "chapel" and HALLART.belltower)
      if art and art["t" .. show] then
        local pb = F.hallpanel_preview_frame.portraitBox
        local spec = K8.spec(art["t" .. show]); local w, hh = spec.size[1], spec.size[2]
        local k = math.min(pb[3] / w, pb[4] / hh)
        local ox, oy = x0 + p[1] + pb[1] + (pb[3] - w * k) / 2, y0 + p[2] + pb[2] + (pb[4] - hh * k) / 2
        L.setScissor() -- (the picture is scaled to fit its window)
        K8.draw(art.bare, 0, ox, oy, k, k); K8.draw(art["t" .. show], 0, ox, oy, k, k)
      end
      -- buttons
      local c = sk.commission
      if n < 3 then U.ui.panel("button_primary", x0 + c[1], y0 + c[2], c[3], c[4], commission and (U.inside(cx, cy, c, x0, y0) and 1 or 0) or 3) end
      local lv = sk.leave
      U.ui.panel("button", x0 + lv[1], y0 + lv[2], lv[3], lv[4], U.inside(cx, cy, lv, x0, y0) and 1 or 0)
    end)
    local TB = F.hallpanel_frame.textBox; local sk = F.hallpanel_frame.sockets
    U.boxText(text, h.name, TB.title, x0, y0, 30, gold, "left")
    U.boxText(text, stText, { sk.state[1] + 60, sk.state[2] + 3, 288, 48 }, x0, y0, 17, gold)
    U.boxText(text, kname, TB.keeper, x0, y0, 24, gold)
    local now = TB.effectNow; local nx = TB.effectNext
    U.boxText(text, Hl.lost(id) and "LOST" or TIERWORD[n]:upper(), { now[1], now[2], now[3], 24 }, x0, y0, 15, teal, "left")
    U.boxText(text, n == 0 and "A ruin." or h.tiers[n].text, { now[1], now[2] + 24, now[3], now[4] }, x0, y0, 15, white, "left", true)
    if n < 3 then
      local tt = h.tiers[n + 1]; local cost, nights = Hl.price(h, n + 1)
      U.boxText(text, TIERWORD[n + 1]:upper(), { nx[1], nx[2], nx[3], 24 }, x0, y0, 15, gold, "left")
      U.boxText(text, tt.text, { nx[1], nx[2] + 24, nx[3], nx[4] }, x0, y0, 15, white, "left", true)
      local cb = F.hallpanel_cost.textBox; local c0 = sk.cost
      U.boxText(text, tostring(cost), cb[1], x0 + c0[1], y0 + c0[2], 16, white)
      U.boxText(text, tt.job and "a period" or (nights .. (nights == 1 and " night" or " nights")), cb[2], x0 + c0[1], y0 + c0[2], 16, white)
      U.boxText(text, tt.job and "no crew" or "1 crew", cb[3], x0 + c0[1], y0 + c0[2], 16, white)
      U.boxText(text, tt.job and "Repair" or "Commission", sk.commission, x0, y0, 21, commission and "2a1a08" or grey)
      if not commission and t.options[1] and not t.options[1][2] and t.options[1][1] ~= "Leave" then
        U.boxText(text, t.options[1][1], { 324, 410, 560, 40 }, x0, y0, 14, grey, "left")
      end
    else
      U.boxText(text, "Every tier is built.", { nx[1], nx[2], nx[3], nx[4] }, x0, y0, 17, white, "left", true)
    end
    U.boxText(text, "NEXT", F.hallpanel_preview_frame.textBox, x0 + sk.preview[1], y0 + sk.preview[2], 13, white)
    U.boxText(text, "Leave", sk.leave, x0, y0, 21, white)
    -- click areas
    local function area(b, fn) button("", (x0 + b[1]) * S, (y0 + b[2]) * S, b[3] * S, b[4] * S, fn, false, true) end
    if commission then area(sk.commission, function() H.choose(commission) end) end
    area(sk.leave, function() H.choose(leave) end)
  end
end

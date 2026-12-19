-- The keep map (Desktop/SCYLD-Keep-Design-Draft.md "The keep map"; Desktop/SCYLD-Art-Request-8-The-Keep-Reborn.md
-- section 7): the hub screen, a cut-away of the whole fortress with every hall in its tier, painted (art round 8,
-- art/keepmap and art/keep8ui, drawn at 2/3 on the keep's 1280 x 720 overlay). M (or K) opens and closes it;
-- arrows move between halls; Enter commissions the selected hall's next tier. Commissioning from here is a convenience: walking in and bumping the heart stays the main way.
return function(H)
  local M = {}
  local Hl = H.halls
  -- art request 7.2: hall boxes inside the painting (x, y, w, h)
  M.BOX = require("art.keepmap.keepmap").configure().layout.halls -- (local to the painting, which sits at 0, 72)
  -- left to right, then top to bottom: the order the arrows walk
  M.ORDER = { "gatehouse", "beacon", "battlements", "drill", "barracks", "square", "bathhouse", "infirmary", "joinery",
    "chapel", "forge", "garden", "library", "hall", "cellar", "mews", "warroom", "quarters", "kitchen", "tower" }
  function M.open(id) H.keepmap = { sel = id or M.ORDER[1] } end
  function M.close() H.keepmap = nil end
  local function step(d)
    local m = H.keepmap; local i = 1
    for k, id in ipairs(M.ORDER) do if id == m.sel then i = k end end
    m.sel = M.ORDER[(i - 1 + d) % #M.ORDER + 1]
  end
  function M.commission()
    local id = H.keepmap.sel
    if Hl.problem(id) then return end
    M.close(); Hl.commission(id)
  end
  function M.key(k)
    if k == "k" or k == "m" or k == "escape" then M.close()
    elseif k == "right" or k == "d" or k == "down" or k == "s" then step(1)
    elseif k == "left" or k == "a" or k == "up" or k == "w" then step(-1)
    elseif k == "return" or k == "space" then M.commission() end
  end

  -- Drawn with art round 8 (src/ui8.lua): the winter map's painting, its top bar, side panel and legend.
  local U = require("src.ui8")
  local A = U.map.spec
  local LOSTART = { gatehouse = true, beacon = true, battlements = true, drill = true }
  local TIERWORD = { [0] = "Ruin", "Cleared", "Restored", "Master" }
  M.opened = nil
  local function standingX(n) -- the bar's notches stand at the rank thresholds
    local xs, vs = { 546, 696, 846, 996, 1146 }, { 0 }
    for i = 2, #Hl.D.ranks do vs[#vs + 1] = Hl.D.ranks[i][1] end
    vs[#vs + 1] = 60
    for i = 1, #vs - 1 do
      if n <= vs[i + 1] then return xs[i] + (xs[i + 1] - xs[i]) * (n - vs[i]) / (vs[i + 1] - vs[i]) end
    end
    return xs[#xs]
  end
  local function keeperOf(h)
    if not h.keeper then return nil, 2 end
    local t = H.D.roster and H.D.roster[h.keeper]
    local dead = t and H.r.dead[t]
    return "art/keep5/people/" .. h.keeper .. "/portrait.png", dead and 1 or 0
  end
  function M.draw(panel, text, rect, button)
    local s = H.r; local m = H.keepmap; local S = U.S
    local gold, white, grey, teal, red = "ffcc82", "f2eee4", "b9bdcc", "8bdfbf", "e0705a"
    m.opened = m.opened or H.time
    local cx, cy = U.mouse(H.render)
    local L = love.graphics
    local hover
    for id, b in pairs(M.BOX) do if U.inside(cx, cy, b, 0, 72) then hover = id end end
    local n = Hl.standing(); local k, name = Hl.rank(n)
    local tiers = {}
    for _, h in ipairs(Hl.D) do
      local id = h.id
      tiers[id] = (Hl.lost(id) and LOSTART[id]) and "lost" or Hl.tier(id)
    end
    local held = #s.history
    U.art(function()
      L.setColor(0.02, 0.03, 0.07, 1); L.rectangle("fill", 0, 0, 1920, 1080); L.setColor(1, 1, 1)
      U.map.paint(0, 72, H.time, { rank = k, fallen = math.min(6, (s.front or 1) - 1), front = s.front, halls = tiers,
        host = held < 3 and 1 or held < 7 and 2 or 3, selected = m.sel, hover = hover ~= m.sel and hover or nil,
        openAge = H.time - m.opened })
      -- halls being built
      for _, h in ipairs(Hl.D) do
        if Hl.building(h.id) then local b = M.BOX[h.id]; U.map.draw("map_build", H.time, b[1] + b[3] / 2 - 24, 72 + b[2] + b[4] / 2 - 24) end
      end
      -- the top bar
      U.map.draw("map_topbar", 0, 0, 0)
      U.ui.draw("rank_crest_small", k - 1, 0, 0)
      U.ui.panel("bar_track", 546, 24, 600, 24)
      local fx = standingX(n)
      if fx > 570 then U.ui.panel("bar_fill_gold", 546, 24, fx - 546, 24) end
      for i, x in ipairs({ 687, 837, 987 }) do U.ui.draw("standing_bar_notch", k > i and 1 or 0, x, 18) end
      U.ui.draw("icon48", U.icon.silver, 1617, 12)
      -- the side panel
      U.map.draw("map_side", 0, 1440, 72)
      local h = Hl.D[m.sel]; local path, med = keeperOf(h)
      if path then U.portrait(path, 1440 + 138, 72 + 126, 204) end
      U.ui.draw("medallion", path and med or 2, 1440 + 120, 72 + 108)
      local t = Hl.tier(m.sel); local lost = Hl.lost(m.sel)
      U.ui.draw("tier_track", 0, 1440 + 90, 72 + 363)
      for i = 0, 3 do
        local pip = lost and 3 or i <= t and (i == 3 and 4 or 1) or i == t + 1 and 2 or 0
        U.ui.draw("tier_pip", pip, 1440 + 90 + i * 90, 72 + 366)
      end
      U.ui.panel("inset", 1440 + 33, 72 + 666, 414, 57)
      local why = Hl.problem(m.sel)
      local over = U.inside(cx, cy, { 27, 753, 426, 66 }, 1440, 72)
      if t < 3 then U.ui.panel("button_primary", 1440 + 27, 72 + 753, 426, 66, why and 3 or over and 1 or 0) end
      U.ui.panel("button", 1440 + 27, 72 + 831, 426, 66, U.inside(cx, cy, { 27, 831, 426, 66 }, 1440, 72) and 1 or 0)
      -- the legend
      U.map.draw("map_legend", 0, 0, 1008)
      for i, ic in ipairs({ "healing", "war", "people", "effect_silver", "knowledge", "crews" }) do
        local sk = A("map_legend").sockets.effects[i]; U.ui.draw("icon48", U.icon[ic], sk[1], 1008 + sk[2])
      end
      local keys = A("map_legend").sockets.keys
      U.ui.panel("key_chip", keys[1][1], 1008 + keys[1][2], 48, 48, 0)
      U.ui.panel("key_chip_wide", keys[2][1], 1008 + keys[2][2], 120, 48, 0)
      for i, g in ipairs({ 2, 0, 1, 3 }) do local kk = keys[2 + i]; U.ui.panel("key_chip", kk[1], 1008 + kk[2], 48, 48, 0); U.ui.draw("key_glyph", g, kk[1] + 6, 1008 + kk[2] + 3) end
    end)
    -- text, in overlay space
    local TB = A("map_topbar").textBox
    U.boxText(text, name, TB.rank, 0, 0, 26, gold, "left")
    U.boxText(text, tostring(s.silver), TB.silver, 0, 0, 20, white, "left")
    U.boxText(text, "Day " .. s.day .. "   ·   standing " .. n .. (Hl.D.ranks[k + 1] and (" of " .. Hl.D.ranks[k + 1][1]) or ""), { 1170, 12, 430, 48 }, 0, 0, 17, white, "center")
    local SB = A("map_side").textBox; local h = Hl.D[m.sel]; local t = Hl.tier(m.sel)
    U.boxText(text, h.name, SB.title, 1440, 72, 26, gold)
    local now = Hl.lost(m.sel) and "Lost with wall " .. (h.zone or "") or (t == 0 and "A ruin." or h.tiers[t].text)
    U.boxText(text, (Hl.lost(m.sel) and "LOST" or TIERWORD[t]:upper()), { SB.effectNow[1], SB.effectNow[2], SB.effectNow[3], 24 }, 1440, 72, 15, teal)
    U.boxText(text, now, { SB.effectNow[1], SB.effectNow[2] + 27, SB.effectNow[3], SB.effectNow[4] }, 1440, 72, 15, white, "center", true)
    local why = Hl.problem(m.sel)
    if t < 3 then
      local nx = h.tiers[t + 1]; local cost, nights = Hl.price(h, t + 1)
      U.boxText(text, "NEXT TIER", { SB.effectNext[1], SB.effectNext[2], SB.effectNext[3], 24 }, 1440, 72, 15, gold)
      U.boxText(text, nx.text, { SB.effectNext[1], SB.effectNext[2] + 27, SB.effectNext[3], SB.effectNext[4] }, 1440, 72, 15, white, "center", true)
      U.boxText(text, why or (cost .. " silver   ·   " .. (nx.job and "a period's work" or (nights .. (nights == 1 and " night" or " nights")))), SB.price, 1440, 72, why and 14 or 17, why and red or white)
      U.boxText(text, nx.job and "Repair" or "Commission", SB.commission, 1440, 72, 20, why and grey or "2a1a08")
    else
      local keeper = h.keeper and select(2, keeperOf(h)) ~= 1
      U.boxText(text, "Fully restored", SB.price, 1440, 72, 17, white)
      U.boxText(text, "KEEPER", { SB.effectNext[1], SB.effectNext[2], SB.effectNext[3], 24 }, 1440, 72, 15, gold)
      local kn = "none"; for _, pp in ipairs(H.D.people) do if pp[1] == h.keeper then kn = pp[2] end end
      U.boxText(text, kn, { SB.effectNext[1], SB.effectNext[2] + 27, SB.effectNext[3], 40 }, 1440, 72, 17, white)
    end
    U.boxText(text, "Leave", SB.leave, 1440, 72, 20, white)
    local LB = A("map_legend").textBox
    for i, w in ipairs({ "Heal", "War", "Folk", "Coin", "Lore", "Crew" }) do U.boxText(text, w, LB.effects[i], 0, 1008, 15, white, "left") end
    local keys = A("map_legend").sockets.keys
    U.boxText(text, "M", keys[1], 0, 1008, 16, white); U.boxText(text, "Enter", keys[2], 0, 1008, 16, white)
    U.boxText(text, "Close", LB.close, 0, 1008, 16, white, "left"); U.boxText(text, "Commission", LB.commission, 0, 1008, 16, white, "left"); U.boxText(text, "Move", LB.move, 0, 1008, 16, white, "left")
    -- click areas, in overlay space
    for id, b in pairs(M.BOX) do
      button("", b[1] * S, (72 + b[2]) * S, b[3] * S, b[4] * S, function() if m.sel == id then M.commission() else m.sel = id end end, false, true)
    end
    button("", (1440 + 27) * S, (72 + 753) * S, 426 * S, 66 * S, M.commission, false, true)
    button("", (1440 + 27) * S, (72 + 831) * S, 426 * S, 66 * S, M.close, false, true)
  end
  H.keepmapView = M
  return M
end

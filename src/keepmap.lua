-- The keep map (Desktop/SCYLD-Keep-Design-Draft.md "The keep map"; Desktop/SCYLD-Art-Request-8-The-Keep-Reborn.md
-- section 7): the hub screen, a cut-away of the whole fortress with every hall in its tier. A stand-in drawn in
-- plain boxes on the request's layout (1920 x 1080, drawn here at 2/3 on the keep's 1280 x 720 overlay) until
-- art/keepmap arrives. K opens and closes it; arrows move between halls; Enter commissions the selected hall's
-- next tier. Commissioning from here is a convenience: walking in and bumping the heart stays the main way.
return function(H)
  local M = {}
  local Hl = H.halls
  local S = 2 / 3
  local PX, PY = 0, 72 -- the painting's origin on the 1920 x 1080 layout
  -- art request 7.2: hall boxes inside the painting (x, y, w, h)
  M.BOX = {
    gatehouse = { 20, 400, 120, 320 }, beacon = { 150, 250, 90, 110 },
    battlements = { 330, 300, 140, 300 }, drill = { 470, 480, 110, 120 },
    square = { 640, 500, 200, 100 }, barracks = { 640, 380, 120, 120 },
    infirmary = { 760, 380, 120, 120 }, chapel = { 880, 240, 100, 260 },
    joinery = { 840, 500, 80, 100 }, forge = { 920, 500, 80, 100 },
    bathhouse = { 640, 600, 200, 110 }, cellar = { 1000, 600, 300, 200 },
    hall = { 1000, 470, 240, 130 }, kitchen = { 1240, 470, 120, 130 },
    library = { 1000, 350, 140, 120 }, warroom = { 1140, 350, 140, 120 },
    quarters = { 1280, 350, 80, 120 }, tower = { 1360, 230, 70, 570 },
    garden = { 1000, 260, 140, 90 }, mews = { 1140, 250, 140, 100 },
  }
  -- left to right, then top to bottom: the order the arrows walk
  M.ORDER = { "gatehouse", "beacon", "battlements", "drill", "barracks", "square", "bathhouse", "infirmary", "joinery",
    "chapel", "forge", "garden", "library", "hall", "cellar", "mews", "warroom", "quarters", "kitchen", "tower" }
  local TIERCOL = { [0] = "262a3a", "33405e", "6a5a36", "b48a3a" }
  local function box(id)
    local b = M.BOX[id]
    return (PX + b[1]) * S, (PY + b[2]) * S, b[3] * S, b[4] * S
  end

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
    if k == "k" or k == "escape" then M.close()
    elseif k == "right" or k == "d" or k == "down" or k == "s" then step(1)
    elseif k == "left" or k == "a" or k == "up" or k == "w" then step(-1)
    elseif k == "return" or k == "space" then M.commission() end
  end

  function M.draw(panel, text, rect, button)
    local s = H.r; local m = H.keepmap
    local gold, white, grey, mint, red = "ffcc82", "f2eee4", "9aa0b4", "8bdfbf", "e0705a"
    rect(0, 0, 1280, 720, "05060c", .92)
    -- the top bar: rank, standing toward the next rank, silver
    local n = Hl.standing(); local k, name = Hl.rank(n)
    panel(8, 4, 1264, 40)
    text(name, 24, 13, 20, gold, 220)
    local bx, bw = 250, 400
    rect(bx, 18, bw, 12, "1b1e2b", 1)
    rect(bx, 18, bw * math.min(1, n / 60), 12, gold, .85)
    for i = 2, #Hl.D.ranks do local t = Hl.D.ranks[i][1]; rect(bx + bw * t / 60 - 1, 14, 2, 20, i <= k and gold or grey, 1) end
    local nxt = Hl.D.ranks[k + 1]
    text("Standing " .. n .. (nxt and ("   ·   " .. nxt[2] .. " at " .. nxt[1]) or "   ·   the highest rank"), bx + bw + 16, 14, 16, grey, 340)
    text(s.silver .. " silver", 1040, 13, 18, white, 216, "right")
    -- the painting: night sky, rock under the ground line, the walls, the halls
    local x0, y0, w0, h0 = PX * S, PY * S, 1440 * S, 936 * S
    rect(x0, y0, w0, h0, "0b1020", 1)
    rect(x0, (PY + 600) * S, w0, (936 - 600) * S, "15131a", 1)
    text("The pass", 8, (PY + 180) * S, 13, red, 90)
    for i = 1, 6 do
      local wx = (PX + 40 + (i - 1) * 100) * S
      local fallen = i < (s.front or 1)
      rect(wx, (PY + 360) * S, 60 * S, 240 * S, fallen and "3a1714" or "4a4d5c", 1)
      if i == (s.front or 1) then rect(wx, (PY + 352) * S, 60 * S, 6 * S, "ffb45a", .9) end
      text(fallen and "fallen" or tostring(i), wx, (PY + 610) * S, 12, fallen and red or grey, 60 * S, "center")
    end
    for _, id in ipairs(M.ORDER) do
      local x, y, w, h = box(id)
      local t = Hl.tier(id); local lost = Hl.lost(id)
      rect(x, y, w, h, lost and "3a1714" or TIERCOL[t], lost and .9 or 1)
      local b = Hl.building(id)
      if b then rect(x, y, w, h, mint, 1, true) end
      if m.sel == id then rect(x - 2, y - 2, w + 4, h + 4, gold, 1, true) end
      local h0d = Hl.D[id]
      text(h0d.name:gsub("^The ", ""):gsub(" and .*", ""), x + 3, y + 3, 11, t >= 2 and "1a1408" or white, w - 6)
      text(lost and "lost" or (t == 0 and "ruin" or ({ "I", "II", "III" })[t]), x + 3, y + h - 16, 11, lost and red or (t >= 2 and "1a1408" or grey), w - 6)
      button("", x, y, w, h, function() if m.sel == id then M.commission() else m.sel = id end end, false, true)
    end
    -- the side panel: the selected hall
    local sx = 1440 * S + 6
    panel(sx, y0, 1280 - sx - 8, h0)
    local id = m.sel; local h = Hl.D[id]
    text(h.name, sx + 16, y0 + 14, 22, gold, 1280 - sx - 40)
    text(Hl.text(id), sx + 16, y0 + 52, 14, white, 1280 - sx - 40)
    local why = Hl.problem(id)
    if why then text(why, sx + 16, y0 + h0 - 104, 14, red, 1280 - sx - 40)
    else
      local t = h.tiers[Hl.tier(id) + 1]
      local cost = Hl.price(h, Hl.tier(id) + 1)
      button((t.job and "Repair" or "Commission") .. "   /   " .. cost .. " silver", sx + 16, y0 + h0 - 104, 1280 - sx - 48, 40, M.commission, true)
    end
    button("Close   K", sx + 16, y0 + h0 - 56, 1280 - sx - 48, 40, M.close, false)
    -- the legend strip
    panel(8, 676, 1264, 40)
    local x = 24
    for _, v in ipairs({ { TIERCOL[0], "Ruin" }, { TIERCOL[1], "Tier I" }, { TIERCOL[2], "Tier II" }, { TIERCOL[3], "Tier III" }, { "3a1714", "Lost" } }) do
      rect(x, 690, 14, 14, v[1], 1); text(v[2], x + 20, 687, 14, grey, 80); x = x + 100
    end
    rect(x, 690, 14, 14, mint, 1, true); text("Being built", x + 20, 687, 14, grey, 100)
    text("K   close     ·     Enter   commission     ·     Arrows   move between halls", 640, 687, 14, grey, 620, "right")
  end
  H.keepmapView = M
  return M
end

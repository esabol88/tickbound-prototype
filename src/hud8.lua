-- The keep's HUD in art round 8 (art/keep8ui hud_*, as in Desktop/preview_hud.png): the day and place, the
-- winter's ten sieges, the purse with the healing pips and the keep's rank, the buttons along the bottom and
-- the hint strip. H.hud8(text, button, hint) draws it all; houseview keeps the old panels when the pack is
-- missing.
return function(H)
  local U = require("src.ui8")
  local UI = U.ui.configure()
  local F, HUD, IC = UI.frames, UI.layout.hud, U.icon
  local L = love.graphics
  local gold, white, mint, grey = "ffcc82", "f2eee4", "8bdfbf", "b9bdcc"

  -- one node per siege: future, next, held, lost (walls fell), tonight, last
  local function node(i)
    local r = H.r; local h = r.history[i]
    if h then return (h:match("(%d+) walls? lost") == "0") and 2 or 3 end
    if i == #r.history + 1 then return H.tonight() and 4 or 1 end
    if i == #H.D.dates then return 5 end
    return 0
  end
  local BUTTONS = {
    { "Restore", "R", "decoration", function() H.R.open() end },
    { "Map", "M", "map", function() H.keepmapView.open() end },
    { "Ledger", "L", "ledger", function() H.R.openLedger() end },
    { "Time", "T", "time", function() H.use({ key = "wait" }) end },
    { "Help", "F1", "help", function() H.help() end },
  }

  function H.hud8(text, button, hint)
    local r, D, S = H.r, H.D, U.S
    local cx, cy = U.mouse(H.render)
    local pl, sg, pu = HUD.hud_place, HUD.hud_siege, HUD.hud_purse
    local W = 210 -- (wider than the pack's 180, so the words fit at this size; the frame is nine-sliced)
    local bx = {}; for i = 1, #BUTTONS do bx[i] = 1902 - (#BUTTONS - i + 1) * W - (#BUTTONS - i) * 12 end
    local by = HUD.hud_buttons[1][2]
    local rec = H.halls.recovery(); local base = H.halls.D.heal.base
    local k = H.halls.rank()
    U.art(function()
      U.ui.draw("hud_place", 0, pl[1], pl[2])
      local sd = F.hud_place.sockets.sundial; U.ui.draw("sundial", 0, pl[1] + sd[1], pl[2] + sd[2])
      U.ui.draw("hud_siege", 0, sg[1], sg[2])
      for i, sk in ipairs(F.hud_siege.sockets) do
        local n = node(i)
        if n == 4 then U.ui.draw("hud_node_tonight", H.time, sg[1] + sk[1], sg[2] + sk[2])
        else U.ui.draw("hud_node", n, sg[1] + sk[1], sg[2] + sk[2]) end
      end
      U.ui.draw("hud_purse", 0, pu[1], pu[2])
      local ps = F.hud_purse.sockets
      U.ui.draw("icon48", IC.silver, pu[1] + ps.silver[1], pu[2] + ps.silver[2])
      for i, sk in ipairs(ps.recovery) do
        local pip = i <= base and 0 or i <= rec and 1 or 2
        if i == #ps.recovery and rec >= #ps.recovery then pip = 3 end
        U.ui.draw("recovery_pip", pip, pu[1] + sk[1], pu[2] + sk[2])
      end
      L.push(); L.translate(pu[1] + ps.standing[1], pu[2] + ps.standing[2]); L.scale(48 / 72)
      U.ui.draw("rank_crest_small", k - 1, 0, 0); L.pop()
      for i, b in ipairs(BUTTONS) do
        local x = bx[i]; local over = U.inside(cx, cy, { x, by, W, 66 })
        U.ui.panel("hud_buttons", x, by, W, 66, over and 1 or 0)
        U.ui.draw("icon48", IC[b[3]], x + 9, by + 9)
        U.ui.panel("key_chip", x + W - 57, by + 9, 48, 48, 0)
      end
      if hint then U.ui.panel("hud_hint", 18, 1008, 760, 54) end
    end)
    local TB = F.hud_place.textBox
    U.boxText(text, "Day " .. r.day .. " of " .. H.lastDay() .. "  ·  " .. D.hours[r.period], { TB.day[1], TB.day[2], TB.day[3] + 24, TB.day[4] }, pl[1], pl[2], 16, gold, "left")
    U.boxText(text, H.place(H.g.player.x, H.g.player.y), TB.place, pl[1], pl[2], 15, white, "left")
    U.boxText(text, H.banner(), F.hud_siege.textBox, sg[1], sg[2], 14, H.tonight() and gold or white)
    U.boxText(text, tostring(r.silver), F.hud_purse.textBox, pu[1], pu[2], 20, white, "left")
    for i, b in ipairs(BUTTONS) do
      local x = bx[i]
      U.boxText(text, b[1], { 57, 12, W - 117, 42 }, x, by, 15, white)
      U.boxText(text, b[2], { W - 57, 9, 48, 42 }, x, by, #b[2] > 1 and 12 or 14, white)
      button("", x * S, by * S, W * S, 66 * S, b[4], false, true)
    end
    if hint then U.boxText(text, hint[1], { 30, 6, 730, 42 }, 18, 1008, 16, hint[2] or mint, "left") end
  end
end

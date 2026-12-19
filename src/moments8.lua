-- Moments in art round 8 (art/keep8ui, as in Desktop/preview_moments.png): the joining card, when a stranger
-- asks for a bunk, and the rank banner, when the keep rises a rank (shown over the dawn for a few seconds).
return function(H)
  local U = require("src.ui8")
  local UI = U.ui.configure()
  local F = UI.frames
  local L = love.graphics
  local gold, white, teal, grey = "ffcc82", "f2eee4", "8bdfbf", "b9bdcc"
  local images = {}
  local function image(path)
    if images[path] == nil then
      images[path] = love.filesystem.getInfo(path) and L.newImage(path) or false
      if images[path] then images[path]:setFilter("linear", "linear") end
    end
    return images[path]
  end
  -- a portrait filling a square window, cropped from its top
  local function portrait(path, x, y, size)
    local img = path and image(path); if not img then return end
    local w, h = img:getDimensions(); local k = size / math.min(w, h)
    L.setScissor(); local sx, sy, sw, sh
    L.stencil(function() L.rectangle("fill", x, y, size, size) end, "replace", 1); L.setStencilTest("greater", 0)
    L.draw(img, x + (size - w * k) / 2, y, 0, k, k); L.setStencilTest()
  end

  -- t.joiner = { name, line, body, portrait, seal (0 keep, 1 exploring, 2 unsung), free }
  local CX, CY = 408, 190
  function H.joinCard(t, text, rect, button)
    local j = t.joiner; local S = U.S
    local cx, cy = U.mouse(H.render)
    local TB = F.join_card.textBox; local SK = F.join_card.sockets
    local opts = t.options or {}
    local yes, later
    for i, o in ipairs(opts) do if o[2] then yes = i else later = later or i end end
    U.art(function()
      L.setColor(0.01, 0.02, 0.06, 0.72); L.rectangle("fill", 0, 0, 1920, 1080); L.setColor(1, 1, 1)
      local age = H.time - (t.opened8 or H.time); t.opened8 = t.opened8 or H.time
      if age < 10 / 12 then U.add(function() U.ui.draw("join_glow", age, CX + 552 - 240, CY + 324 - 240) end) end
      U.ui.draw("join_card", 0, CX, CY)
      portrait(j.portrait, CX + 66, CY + 96, 336)
      U.ui.draw("join_seal", j.seal or 1, CX + SK.seal[1], CY + SK.seal[2])
      U.ui.draw("join_bunk", j.free and 0 or 1, CX + SK.bunk[1], CY + SK.bunk[2])
      local by = CY + 648 + 18
      if yes then U.ui.panel("button_primary", CX + 120, by, 480, 66, U.inside(cx, cy, { CX + 120, by, 480, 66 }) and 1 or 0) end
      if later then
        local lx = yes and CX + 624 or CX + 312
        U.ui.panel("button", lx, by, 360, 66, U.inside(cx, cy, { lx, by, 360, 66 }) and 1 or 0)
      end
    end)
    U.boxText(text, j.name, TB.name, CX, CY, 34, gold)
    U.boxText(text, j.line or "", { TB.story[1], TB.story[2] - 12, TB.story[3], 60 }, CX, CY, 16, teal, "left", true)
    U.boxText(text, j.body or "", { TB.story[1], TB.story[2] + 78, TB.story[3], TB.story[4] }, CX, CY, 15, white, "left", true)
    U.boxText(text, j.bunk or "", TB.bunk, CX, CY, 16, j.free and white or grey, "left")
    local by = CY + 648 + 18
    if yes then
      U.boxText(text, opts[yes][1], { 120, 0, 480, 66 }, CX, by, 20, "2a1a08")
      button("", (CX + 120) * S, by * S, 480 * S, 66 * S, function() H.choose(yes) end, false, true)
    end
    if later then
      local lx = yes and 624 or 312
      U.boxText(text, opts[later][1], { lx, 0, 360, 66 }, CX, by, 20, white)
      button("", (CX + lx) * S, by * S, 360 * S, 66 * S, function() H.choose(later) end, false, true)
    end
  end

  -- the rank banner: H.rankMoment = { k = 2..4, name }, drawn over everything for a few seconds
  local LONG = 4.2
  function H.rankDraw(text)
    local m = H.rankMoment
    m.t0 = m.t0 or H.time
    local age = H.time - m.t0
    if age > LONG then H.rankMoment = nil; return end
    local a = math.min(1, age / 0.35, (LONG - age) / 0.6)
    local bx, by = 660, 40
    U.art(function()
      L.setColor(1, 1, 1, a * 0.85); U.ui.draw("rank_veil", 0, 0, 0)
      L.setColor(1, 1, 1, a * 0.7); U.add(function() U.ui.draw("rank_rays", age, bx + 300 - 600, by + 270 - 600) end)
      L.setColor(1, 1, 1, a); U.ui.draw("rank_banner", age, bx, by)
      if age > 0.6 then
        U.ui.draw("rank_crest_large", m.k - 1, bx + 120, by + 90)
        U.ui.draw("heraldry_charge", 0, bx + 120 + 120, by + 90 + 132) -- the stag, in the shield
        U.add(function() U.ui.draw("rank_crest_shimmer", age, bx + 120, by + 90) end)
      end
    end)
    if age > 0.6 then
      local TB = F.rank_banner.textBox
      U.boxText(text, m.name, TB, bx, by, 26, gold)
      U.boxText(text, "The keep has risen", { 0, 870, 600, 48 }, bx, by, 20, gold)
    end
    L.setColor(1, 1, 1)
  end
end

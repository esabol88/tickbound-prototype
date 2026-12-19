-- The halls (data/halls.lua, src/halls.lua): tiers from old repairs and great works, hearts to bump, the hall
-- panel, commissions and crews, effects on the siege, lost halls, standing and ranks, saves.
-- Run with lovec . --halls, or as part of lovec . --survey.
return function(H, shot, log)
  local Hl = H.halls; local D = Hl.D
  local function fresh() H.new(false); H.choose(1); H.toast = nil end
  local function sleep() H.dialog = nil; H.use({ key = "bed" }); H.choose(1); H.dialog = nil end

  -- 1. Twenty halls, three tiers each, every heart findable.
  fresh()
  local r = H.r; local w = H.g.world
  assert(#D == 20, #D .. " halls")
  for _, h in ipairs(D) do
    assert(#h.tiers == 3, h.id)
    assert(h.heart or h.job, h.id .. " has no heart")
    if h.heart then assert(Hl.spots[h.id], h.id .. ": no free tile for its heart") end
  end
  assert(Hl.standing() == 0 and Hl.rank() == 1, "a fresh keep is a ruin: " .. Hl.standing())
  log("Twenty halls, each with a heart")

  -- 2. Bump a heart: the hall panel.
  local sp = Hl.spots.library
  local o = H.objects[w:idx(sp[1], sp[2])]
  assert(o and o.key == "hall" and o.hall == "library")
  H.use(o); assert(H.dialog and H.dialog.hall == "library"); shot("hallPanel")
  assert(H.dialog.body:find("A ruin") and H.dialog.body:find("25 silver"), H.dialog.body)

  -- 2b. Decorations (the small purchases) wait for their hall's tier I; restyling is free.
  local R = H.R; local king = R.projects.king
  assert(R.hallOf(king) == "hall" and not R.offered(king), "a ruined hall offers no decorations")
  r.halls.hall = 1; assert(R.offered(king)); r.halls.hall = nil
  assert(R.hallOf(R.projects.hearth) and not R.projects.hearth.great and R.projects.hearth.wood == 0, "small purchases carry no materials")
  log("Decorations wait for their hall's tier I")

  -- 3. Commission tier I: silver, a crew, finished at dawn.
  r.silver = 100
  H.choose(1)
  assert(r.silver == 75 and r.hbuild and r.hbuild.hall == "library", "commissioned")
  H.dialog = nil
  assert(Hl.problem("warroom"):find("crew is busy"), "one crew")
  local day = r.hbuild.day
  while r.day < day do sleep() end
  assert(Hl.tier("library") == 1 and not r.hbuild, "finished at dawn")
  log("A heart opens the hall; tier I commissioned and finished at dawn")

  -- 3b. The keep map (K): every hall in its box; arrows, Enter, a click, close.
  local KM = H.keepmapView
  for _, h in ipairs(D) do assert(KM.BOX[h.id], "no box for " .. h.id) end
  assert(#KM.ORDER == #D)
  love.keypressed("k"); assert(H.keepmap and H.keepmap.sel == KM.ORDER[1])
  love.keypressed("right"); assert(H.keepmap.sel == KM.ORDER[2]); love.keypressed("left"); love.keypressed("left")
  assert(H.keepmap.sel == KM.ORDER[#KM.ORDER])
  H.keepmap.sel = "library"; shot("keepMap") -- (the frame draws the map and lays out its click areas)
  local x, y, bw, bh = (KM.BOX.warroom[1]) * 2 / 3, (72 + KM.BOX.warroom[2]) * 2 / 3, 10, 10
  local v = H.render; love.mousepressed(v.ox + (x + bw) * v.scale / 2, v.oy + (y + bh) * v.scale / 2, 1)
  assert(H.keepmap and H.keepmap.sel == "warroom", "a click selects a hall: " .. tostring(H.keepmap and H.keepmap.sel))
  r.silver = 100; local before = r.silver
  love.keypressed("return"); assert(not H.keepmap and r.hbuild and r.hbuild.hall == "warroom" and r.silver == before - 20, "commissioned from the map")
  H.dialog = nil; while r.hbuild do sleep() end
  love.keypressed("k"); love.keypressed("escape"); assert(not H.keepmap)
  log("The keep map: boxes, arrows, a click, commission, close")

  -- 4. Tiers that are old repairs and great works.
  assert(Hl.tier("kitchen") == 0); r.done.range = r.day; assert(Hl.tier("kitchen") == 1)
  H.refresh(); H.use(H.objects[w:idx(18, 105)]); assert(H.dialog and H.dialog.hall == "kitchen", "the range opens the kitchen")
  H.dialog = nil
  r.done.infirmary = r.day; r.silver = 500
  local cost = Hl.price(D.infirmary, 2)
  assert(cost == 70 + 6 * 4 + 8 * 1, "a great work's timber and stone folded into silver: " .. cost)
  assert(Hl.commission("infirmary")); H.dialog = nil
  assert(r.build and r.build.key == "apothecary", "the apothecary goes to the restoration crew")
  while r.build do sleep() end
  assert(Hl.tier("infirmary") == 2)
  log("Repairs and great works count as tiers; a great work's tier goes to the crew")

  -- 5. Effects reach the siege.
  r.fed = nil
  local f = H.forces(); assert(f.recovery == 3, "2, +1 for the apothecary: " .. f.recovery)
  r.halls.chapel = 2; r.done.chapel = 1; r.halls.mews = 3; r.halls.battlements = 3
  f = H.forces(); assert(f.toll and f.hawks == 1 and f.archerbane and f.firelit, "toll, hawks, firing step, fire")
  f.night = 3 -- (the hawks never empty a wave: siege 1 opens with a single company)
  local s = require("src.bells.rules").new(f)
  local n = 0; for _ in pairs(s.foes) do n = n + 1 end
  local plain = require("src.bells.rules").new({ night = f.night, front = 1, dead = {}, hp = {} })
  local m = 0; for _ in pairs(plain.foes) do m = m + 1 end
  assert(n == m - 1, "the hawks take a company from the first wave: " .. n .. " vs " .. m)
  r.halls.hall = 2; assert(Hl.has("silverSiege") == 5 and Hl.siegeSilver() == 5 + (Hl.rankGift("purse") and 10 or 0))
  log("Healing, the toll, the hawks, the firing step and the hall's silver reach the siege")

  -- 6. A hall behind a fallen wall gives nothing.
  r.done.drill_yard = 1; assert(Hl.has("drill") == 1)
  r.front = 6; assert(Hl.lost("drill") and Hl.has("drill") == 0 and Hl.problem("drill"):find("Lost"))
  r.front = 1
  log("Lost halls give nothing")

  -- 7. Standing and ranks.
  for _, h in ipairs(D) do if not h.tiers[1].job then r.halls[h.id] = math.max(r.halls[h.id] or 0, 1) end end
  r.halls.hall = 3; r.halls.square = 3
  local before = r.rankSeen
  local note = Hl.dawn()
  assert(Hl.standing() >= 12 and Hl.rank() >= 2 and note:find("Holdfast"), Hl.standing() .. " " .. note)
  assert(r.rankSeen > before)
  assert(note:find("10 more silver") and Hl.rankGift("purse") and not Hl.rankGift("heal"), "the Holdfast's gift")
  assert(Hl.siegeSilver() == Hl.has("silverSiege") + 10)
  assert(Hl.standingLine():find("Stronghold at 26"), Hl.standingLine())
  -- the Stronghold's crew and the Seat's healing
  for _, h in ipairs(D) do if not h.tiers[1].job then r.halls[h.id] = 3 end end
  for _, h in ipairs(D) do for _, t in ipairs(h.tiers) do if t.job then r.done[t.job] = 1 end; if t.great then r.design[t.great] = 1 end end end
  assert(Hl.rank() == 4 and Hl.rankGift("crew") and Hl.rankGift("heal"), Hl.standing())
  r.fed = nil; assert(Hl.recovery() == 6, "capped at 6: " .. Hl.recovery())
  r.hbuild = { hall = "x", tier = 1, day = 99 }; r.build = { key = "y", day = 99 }; r.build2 = nil
  assert(not H.R.busy(), "the lodge and the Stronghold's masons: three crews"); r.build2 = { key = "z", day = 99 }; assert(H.R.busy())
  r.hbuild = nil; r.build = nil; r.build2 = nil
  note = Hl.dawn(); assert(note:find("Seat of the North"), note); assert(H.rankMoment and H.rankMoment.k == 4); H.rankMoment.t0 = H.time - 2; shot("rankUp"); H.rankMoment = nil; local dd = H.dialog; H.dialog = nil; H.toast = "The keep is a Seat of the North now."; H.untilTime = H.time + 5; shot("hud"); H.dialog = dd
  log("Standing " .. Hl.standing() .. " makes the keep a " .. select(2, Hl.rank()))

  -- 7a. The halls drawn by tier in the keep (art round 8, src/halls8.lua).
  do
    local keepT = r.halls; r.halls = {}
    for _, h in ipairs(Hl.D) do r.halls[h.id] = 0 end
    H.dialog = nil; H.refresh(); H.jump(19, 108); shot("kitchen0")
    for _, h in ipairs(Hl.D) do r.halls[h.id] = 3 end
    H.refresh(); H.jump(19, 108); shot("kitchen3")
    H.jump(34, 99); shot("hall3")
    r.halls.library = 1; r.silver = 999; H.refresh()
    local sp = Hl.spots.library; assert(sp, "the library has a heart"); H.jump(sp[1] + 2, sp[2] + 3); shot("heart")
    r.halls = keepT; H.refresh()
  end
  log("The halls draw by tier")

  -- 7b. The new sieges' cards (art round 8).
  for n, card in pairs({ [6] = "wolf", [7] = "stair", [8] = "return", [9] = "brokenice" }) do
    local hist = r.history; r.history = {}; for i = 1, n - 1 do r.history[i] = "held" end
    r.await = "The horns."; H.brief(); assert(H.dialog.picture == "card_" .. card, tostring(H.dialog.picture))
    if n == 7 then shot("card7") end
    H.dialog = nil; r.await = nil; r.history = hist
  end
  log("Sieges 6-9 have their cards")

  -- 8. Saves keep the halls.
  H.save(); local kept = r.halls.mews; local lib = Hl.tier("library")
  H.new(true); assert(H.r.halls.mews == kept and H.halls.tier("library") == lib, "saved halls")
  log("Halls are saved")
  H.new(false) -- (the survey's winter route starts from a fresh keep)
end

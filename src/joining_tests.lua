-- Recruits who join (src/joining.lua): the winter's eight, the keep's milestones, bunks, strangers in the rooms,
-- the siege, saves. Part of lovec . --halls (and so of --survey).
return function(H, shot, log)
  local J = H.joining; local Hl = H.halls
  H.new(false); H.choose(1); H.toast = nil
  local r = H.r

  -- 1. Eight a winter: two hall milestones, two of the keep's people, four strangers; nobody twice.
  assert(#r.recruits == 8, #r.recruits)
  local seen, kinds = {}, { hall = 0, rank = 0, explore = 0 }
  for _, v in ipairs(r.recruits) do
    assert(not seen[v.id], "twice: " .. v.id); seen[v.id] = true
    kinds[v.why] = kinds[v.why] + 1
    assert(J.name(v.id) ~= v.id, "a recruit with no entry: " .. v.id)
  end
  assert(kinds.hall == 2 and kinds.rank == 2 and kinds.explore == 4)
  for i = 1, 30 do local l = J.pick(); assert(#l == 8) end
  assert(#r.joined == 0 and #H.joined() == 0)
  log("Eight recruits a winter: two by halls, two of the keep's people, four strangers")

  -- 2. A hall milestone with no bunk: they wait. With a bunk: they join at dawn.
  local v
  for _, u in ipairs(r.recruits) do if u.why == "hall" then v = u end end
  r.halls[v.hall] = v.tier; for t = 1, v.tier do local tt = Hl.D[v.hall].tiers[t]; if tt.job then r.done[tt.job] = 1 end; if tt.great then r.design[tt.great] = 1 end end
  if v.hall == "forge" then r.done.forge = 1 end
  assert(Hl.tier(v.hall) >= v.tier, v.hall .. " " .. Hl.tier(v.hall))
  r.done.barracks = 1; assert(J.free() == Hl.bunks() and Hl.bunks() >= 2, "bunks with the barracks: " .. J.free())
  -- every bunk taken by others (outsiders not in this winter's eight): they wait
  local others = {}
  for _, b in ipairs(require("data.bells_recruits")) do
    local mine = false; for _, u in ipairs(r.recruits) do if u.id == b[1] then mine = true end end
    if b[1]:match("^x_%d") and not mine and #others < J.free() then others[#others + 1] = b[1] end
  end
  for _, t in ipairs(others) do r.joined[#r.joined + 1] = t end
  assert(J.free() == 0)
  local note = J.dawn()
  assert(not J.has(v.id) and note:find("waits at the gate"), note)
  r.joined = {}
  note = J.dawn(); assert(J.has(v.id) and note:find("Joins the keep"), note)
  log("A hall milestone: waits for a bunk, then joins")

  -- 3. The keep's people take up arms at a rank, needing no bunk.
  local k
  for _, u in ipairs(r.recruits) do if u.why == "rank" and u.rank == 2 then k = u end end
  for _, h in ipairs(Hl.D) do if not h.tiers[1].job then r.halls[h.id] = math.max(r.halls[h.id] or 0, 1) end end
  r.halls.hall = 3; r.halls.square = 3
  assert(Hl.rank() >= 2)
  local bunks = J.free(); note = J.dawn()
  assert(J.has(k.id) and note:find("Joins the walls"), note)
  assert(J.free() >= bunks - 1, "the keep's people need no bunk (one other recruit may join at the same dawn)")
  log("At the second rank " .. J.name(k.id) .. " joins the walls")

  -- 4. Strangers: met in a room after enough sieges held; bump, give a bunk.
  local st
  for _, u in ipairs(r.recruits) do if u.why == "explore" and u.after == 1 then st = u end end
  J.SPOTS[st.spot].need = nil; J.SPOTS[st.spot].zone = nil
  r.design.stove = 1; r.halls.barracks = 3; assert(Hl.tier("barracks") == 3 and J.free() > 0, "the master barracks add bunks")
  H.refresh(); for _, o in pairs(H.objects) do assert(o.key ~= "joiner", "a stranger before any siege") end
  r.held = 1; H.refresh()
  local o; for _, x in pairs(H.objects) do if x.key == "joiner" and x.recruit == st.id then o = x end end
  assert(o, "the stranger waits in " .. J.SPOTS[st.spot][3])
  H.use(o); shot("stranger"); assert(H.dialog and H.dialog.options[1][1] == "Give them a bunk")
  H.choose(1); H.dialog = nil; assert(J.has(st.id))
  for _, x in pairs(H.objects) do assert(x.recruit ~= st.id, "gone once joined") end
  log("A stranger in " .. J.SPOTS[st.spot][3] .. " joins")

  -- 5. Joined recruits go to the siege, and their wounds carry; the dead free their bunk.
  local f = H.forces(); assert(#f.joined == #r.joined)
  local s = require("src.bells.rules").new(f)
  local found = 0
  for _, u in ipairs(s.heroes) do for _, t in ipairs(r.joined) do if u.t == t then found = found + 1 end end end
  assert(found == #r.joined, "joined on the walls: " .. found .. " of " .. #r.joined)
  free = J.free(); r.dead[v.id] = true; assert(J.free() == free + 1)
  r.dead[v.id] = nil
  log(found .. " joined recruits on the walls")

  -- 6. Saved.
  H.save(); local n = #r.joined; local first = r.recruits[1].id
  H.new(true); assert(#H.r.joined == n and H.r.recruits[1].id == first)
  log("Recruits are saved")
  H.new(false)
end

-- Recruits who join during the winter (Desktop/SCYLD-Keep-Design-Draft.md, "Recruits who join"; Erik 2026-12-19:
-- they join both because of the keep and by exploring). Each run picks 8 of the 32 siege recruits
-- (data/bells_recruits.lua):
--   two hall milestones, drawn from five (a hall reaching a tier brings someone who suits it);
--   two of the keep's own people, who take up arms when the keep reaches its second and third ranks;
--   four strangers met in the keep's rooms, one after each of sieges 1, 3, 5 and 7 held.
-- Outsiders need a bunk (the barracks and the chapel's bell loft, src/halls.lua bunks); the keep's people have
-- their own beds. Joined recruits go to the siege (r.joined, src/bells/rules.lua places them).
return function(H)
  local J = {}
  local Hl = H.halls
  local book = require("data.bells_recruits")
  local NAME = {}
  for _, b in ipairs(book) do NAME[b[1]] = b[2] end
  local function r() return H.r end

  J.HALLS = {
    { hall = "barracks", tier = 2, pool = { "x_11", "x_12", "x_17", "x_30" },
      line = "Word of dry bunks travels down the valley. A soldier walks up the road to claim one." },
    { hall = "chapel", tier = 2, pool = { "x_27", "x_28", "x_23" },
      line = "The bell carries to the far farms. Someone comes up to answer it." },
    { hall = "hall", tier = 2, pool = { "x_67", "x_05", "x_36" },
      line = "The great hall has light and music again. A traveller stops for the night and stays." },
    { hall = "battlements", tier = 2, pool = { "x_32", "x_10", "x_25" },
      line = "From the road the walls look manned. A fighter who was passing turns in at the gate." },
    { hall = "forge", tier = 3, pool = { "x_31", "x_65" },
      line = "The master forge rings all day. A smith's son who can fight follows the sound." },
  }
  J.RANKS = { 2, 3 }
  J.KEEP = { "x_hild", "x_bram", "x_asta", "x_rusk", "x_pell", "x_hanna" }
  J.KEEPLINE = {
    x_hild = "Hild hangs up her apron and takes her hammer to the walls.",
    x_bram = "Bram leaves the joinery to his apprentice. He will build barricades where they are needed.",
    x_asta = "Asta leaves the wagon in the square. She will fight from the second wall.",
    x_rusk = "Old Rusk plants his staff on the walls and says he will not move from there.",
    x_pell = "Pell says the lift can run itself. He will ride it to whichever wall needs him.",
    x_hanna = "Hanna brings a pot to the walls. Nobody argues with her.",
  }
  -- Where strangers wait: a tile near each, inside a room that must be open and behind a standing wall.
  J.SPOTS = {
    { 83, 93, "the cellar" }, { 19, 99, "the library" }, { 163, 100, "the roof" }, { 125, 100, "the war room" },
    { 143, 100, "the drying loft" }, { 34, 70, "the drill yard", need = "drill_yard", zone = 5 },
    { 27, 83, "the chapel", need = "chapel" }, { 52, 84, "the joinery", need = "workshop" },
  }
  J.STRANGERS = {
    "When the walls are stood up, so am I. Give me a post.",
    "I came up the salt stair. I would rather fight here than freeze down there.",
    "They burned my village last winter. Let me pay them back from your walls.",
    "I heard the keep was holding. I want to be inside it when it does.",
  }

  local function shuffle(t, rnd)
    for i = #t, 2, -1 do local j = rnd(i); t[i], t[j] = t[j], t[i] end
    return t
  end
  -- The winter's eight, chosen once per campaign and saved.
  function J.pick(rnd)
    rnd = rnd or love.math.random
    local used, list = {}, {}
    local halls = {}
    for i = 1, #J.HALLS do halls[i] = i end
    shuffle(halls, rnd)
    for k = 1, 2 do
      local slot = J.HALLS[halls[k]]
      local id = slot.pool[rnd(#slot.pool)]
      used[id] = true
      list[#list + 1] = { id = id, why = "hall", hall = slot.hall, tier = slot.tier, slot = halls[k] }
    end
    local keep = shuffle({ unpack(J.KEEP) }, rnd)
    for k, rank in ipairs(J.RANKS) do
      used[keep[k]] = true
      list[#list + 1] = { id = keep[k], why = "rank", rank = rank }
    end
    local rest = {}
    for _, b in ipairs(book) do if b[1]:match("^x_%d") and not used[b[1]] then rest[#rest + 1] = b[1] end end
    shuffle(rest, rnd)
    local spots = {}
    for i = 1, #J.SPOTS do spots[i] = i end
    shuffle(spots, rnd)
    for k = 1, 4 do
      list[#list + 1] = { id = rest[k], why = "explore", spot = spots[k], after = 2 * k - 1, line = k }
    end
    return list
  end

  function J.init()
    local s = r()
    s.joined = s.joined or {}
    s.recruits = s.recruits or J.pick()
  end
  function J.has(id) for _, t in ipairs(r().joined) do if t == id then return true end end end
  function J.name(id) return NAME[id] or id end
  -- Bunks in use: outsiders who joined and are alive.
  function J.free()
    local s = r(); local used = 0
    for _, t in ipairs(s.joined) do if not s.dead[t] and not J.KEEPLINE[t] then used = used + 1 end end
    return Hl.bunks() - used
  end
  local function join(v)
    local s = r()
    s.joined[#s.joined + 1] = v.id
    s.hp[v.id] = nil
  end
  local function ready(v)
    local s = r()
    if v.why == "hall" then return Hl.tier(v.hall) >= v.tier and not Hl.lost(v.hall) end
    if v.why == "rank" then return Hl.rank() >= v.rank end
  end

  -- At dawn: the keep's milestones bring people (if there is a bunk for an outsider).
  function J.dawn()
    local s = r(); local note = ""
    s.waitSeen = s.waitSeen or {}
    for _, v in ipairs(s.recruits) do
      if v.why ~= "explore" and not J.has(v.id) and not s.dead[v.id] and ready(v) then
        if v.why == "rank" then
          join(v); note = note .. "\nJoins the walls   /   " .. J.name(v.id) .. "\n" .. J.KEEPLINE[v.id]
        elseif J.free() > 0 then
          join(v); note = note .. "\nJoins the keep   /   " .. J.name(v.id) .. "\n" .. J.HALLS[v.slot].line
        elseif not s.waitSeen[v.id] then
          s.waitSeen[v.id] = true
          note = note .. "\n" .. J.name(v.id) .. " waits at the gate. Every bunk is taken: the barracks decide how many can join."
        end
      end
    end
    return note
  end

  -- Strangers in the keep's rooms, after enough sieges held.
  local function spotOpen(sp)
    local s = r()
    return (not sp.need or s.done[sp.need]) and not (sp.zone and (s.front or 1) > sp.zone)
  end
  function J.waiting()
    local s = r(); local list = {}
    for _, v in ipairs(s.recruits) do
      if v.why == "explore" and not J.has(v.id) and not s.dead[v.id] and (s.held or 0) >= v.after and spotOpen(J.SPOTS[v.spot]) then
        list[#list + 1] = v
      end
    end
    return list
  end
  function J.decorate(obj)
    local g = H.g; local w = g.world; local p = g.player
    for _, v in ipairs(J.waiting()) do
      local sp = J.SPOTS[v.spot]
      for _, d in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 } }) do
        local x, y = sp[1] + d[1], sp[2] + d[2]
        local t = w:terrain(x, y)
        if t and w:isFree(p, x, y) and not H.objects[w:idx(x, y)] and t.door == "none" then
          local a = g:spawn("hero", x, y)
          a.def = require("src.util").copy(a.def)
          local tile = "resident" .. v.id:sub(3)
          a.def.tile = g.D.tiles.people and g.D.tiles.people[tile] and tile or a.def.tile
          a.name = J.name(v.id); a.resident = true
          obj(x, y, "joiner", J.name(v.id))
          H.objects[w:idx(x, y)].recruit = v.id
          break
        end
      end
    end
  end
  function J.open(id)
    local v
    for _, u in ipairs(r().recruits) do if u.id == id then v = u end end
    if not v then return end
    local b
    for _, e in ipairs(book) do if e[1] == id then b = e end end
    local body = "“" .. J.STRANGERS[v.line] .. "”\n\n" .. b[2] .. "   ·   " .. b[3] .. " attack   ·   " .. b[4] .. " health\n" .. b[5]
    -- the joining card (art round 8, src/moments8.lua) shows the same words
    local card = { name = b[2], line = "“" .. J.STRANGERS[v.line] .. "”", portrait = b[8] and b[8][1], seal = 1,
      body = b[3] .. " attack   ·   " .. b[4] .. " health\n" .. b[5] }
    if J.free() <= 0 then
      H.say(b[2], body .. "\n\nEvery bunk is taken. The barracks decide how many can join.", { { "Later" } })
      card.bunk = "Every bunk is taken. The barracks decide how many can join."; H.dialog.joiner = card
      return
    end
    H.say(b[2], body, { { "Give them a bunk", function()
      join(v); H.refresh(); H.save()
      H.say(b[2], b[2] .. " joins the keep, and will stand on the walls at the next siege.")
    end }, { "Later" } })
    card.free = true; card.bunk = "A bunk is ready in the barracks."; H.dialog.joiner = card
  end
  function J.list() return r().joined end
  H.joined = J.list
  H.joining = J
  return J
end

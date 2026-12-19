-- The text version of Scyld (tools/textplay): the real game, run with no window, played by typed commands.
-- play.py loads love_stub.lua, then this file, then calls T.boot() and T.command(line), printing what each returns.
-- Everything the game does is the game's own Lua; this file only reads the state out as text and turns commands
-- into the calls the game's keys and clicks make.
local T = {}
local H, B, R, War, W, Mu, P, D
local DT = 1 / 30
local solo -- Siege Mode on its own (not the campaign): { after = result }

local function step(n) -- let the game run n frames, as its own love.update does
  for _ = 1, n or 1 do LOVE_ADVANCE(DT); if love.update then love.update(DT) end end
end
local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function name(t) return W.book[t] and W.book[t][1] or t end
local HEROES = { g = true, o = true, e = true, f = true, c = true, d = true, k = true, m = true }

-- the hero a typed name means: "garmund", "garm", "wenna" ...
local function heroByName(s, list)
  s = trim(s):lower()
  if s == "" then return nil end
  for _, u in ipairs(list) do if name(u.t):lower() == s then return u end end
  for _, u in ipairs(list) do if name(u.t):lower():sub(1, #s) == s then return u end end
end

---------------------------------------------------------------------------------------------------------------
-- Boot
---------------------------------------------------------------------------------------------------------------
function T.boot(fresh)
  local K = require("src.keepgame")
  K.start(fresh and { "--fresh" } or {}, function() end)
  H = package.loaded["src.home"]
  B = require("src.below_view")
  R = require("src.renew")
  War = require("src.bells.host")
  W = require("src.bells.rules")
  P = require("data.renew")
  D = H.D
  step(2)
  return T.look()
end

---------------------------------------------------------------------------------------------------------------
-- Reading the keep
---------------------------------------------------------------------------------------------------------------
local DIRS = { { 0, -1, "north" }, { 1, 0, "east" }, { 0, 1, "south" }, { -1, 0, "west" } }
local function where(dx, dy)
  if dx == 0 and dy == 0 then return "here" end
  local ns = dy < 0 and (-dy .. " north") or dy > 0 and (dy .. " south") or nil
  local ew = dx > 0 and (dx .. " east") or dx < 0 and (-dx .. " west") or nil
  return (ns and ew) and (ns .. ", " .. ew) or ns or ew
end

local function nearbyObjects(radius)
  local p = H.g.player; local w = H.g.world
  local seen, list = {}, {}
  for _, o in pairs(H.objects) do
    local d = math.abs(o.x - p.x) + math.abs(o.y - p.y)
    local key = (o.label or o.key) .. "@" .. o.x .. "," .. o.y
    if d <= radius and w:isSeen(o.x, o.y) and not seen[o.label or o.key] then
      list[#list + 1] = { o = o, d = d }
    end
  end
  table.sort(list, function(a, b) return a.d < b.d end)
  local out = {}
  for _, v in ipairs(list) do
    local lab = v.o.label or v.o.key
    if not seen[lab] then seen[lab] = true; out[#out + 1] = v.o end
  end
  return out
end

local function grid(radiusX, radiusY)
  local g = H.g; local w = g.world; local p = g.player
  local legend, marks, n = {}, {}, 0
  local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
  for _, o in ipairs(nearbyObjects(radiusX + radiusY)) do
    if math.abs(o.x - p.x) <= radiusX and math.abs(o.y - p.y) <= radiusY and n < #letters then
      n = n + 1; local c = letters:sub(n, n)
      marks[o.x * 1000 + o.y] = c; legend[#legend + 1] = c .. " " .. (o.label or o.key)
    end
  end
  local rows = {}
  for y = p.y - radiusY, p.y + radiusY do
    local row = {}
    for x = p.x - radiusX, p.x + radiusX do
      local c
      if x == p.x and y == p.y then c = "@"
      elseif not w:inBounds(x, y) or not w:isSeen(x, y) then c = " "
      elseif marks[x * 1000 + y] then c = marks[x * 1000 + y]
      elseif w:actorAt(x, y) then c = "p"
      else
        local tr = w:terrain(x, y)
        if tr.door == "closed" then c = "+"
        elseif tr.door == "open" then c = "'"
        elseif tr.door == "locked" or tr.name:find("door") then c = "="
        elseif tr.walkable then c = "."
        else c = "#" end
      end
      row[#row + 1] = c
    end
    rows[#rows + 1] = table.concat(row)
  end
  return table.concat(rows, "\n"), legend
end

local function header()
  local r = H.r; local p = H.g.player
  local out = {}
  out[#out + 1] = ("Day %d of %d, %s. %s (x %d, y %d)."):format(r.day, H.lastDay(), D.hours[r.period], H.place(p.x, p.y), p.x, p.y)
  out[#out + 1] = ("%d silver, %d timber, %d stone. %s."):format(r.silver, r.wood, r.stone, (H.banner():gsub("%s+/%s+", ". "):gsub("Space%s+Orders", "Type wait for the watch menu")))
  if r.build then
    local b = H.R.projects[r.build.key]
    out[#out + 1] = "Being built: " .. b.name .. ", ready day " .. r.build.day .. (r.build2 and ("; " .. H.R.projects[r.build2.key].name .. ", ready day " .. r.build2.day) or "") .. "."
  end
  if r.pending then out[#out + 1] = "Bram is making the " .. D.jobs[r.pending][3] .. " by dawn." end
  if H.toast and (H.untilTime or 0) > H.time then out[#out + 1] = "News: " .. H.toast end
  local hint = H.market.hint and H.market.hint()
  if hint then out[#out + 1] = "Market: " .. hint end
  return table.concat(out, "\n")
end

local function dialogText(d)
  local out = { "== " .. d.title .. " ==", trim(d.body) }
  if d.options and #d.options > 0 then
    out[#out + 1] = "Choose:"
    for i, o in ipairs(d.options) do out[#out + 1] = "  " .. i .. ". " .. o[1] end
  end
  return table.concat(out, "\n")
end

local function restorePanel()
  local e = H.edit; local p = e.p; local r = H.r
  local out = { "== Restore ==" }
  for i, v in ipairs(e.list) do
    local mark = v == p and ">" or " "
    local state = r.design[v.id] and (" [fitted, style " .. r.design[v.id] .. "]") or ""
    out[#out + 1] = ("%s %d. %s: %s%s%s"):format(mark, i, v.name, R.costText(v), v.great and " (great work)" or "", state)
  end
  out[#out + 1] = ""
  out[#out + 1] = "Selected: " .. p.name .. ", style " .. e.i .. " of 3."
  if p.great and p.effect then out[#out + 1] = "Great work. " .. p.effect end
  if p.note then out[#out + 1] = p.note end
  if e.message then out[#out + 1] = "Refused: " .. e.message end
  out[#out + 1] = "Commands: pick <number>, style <1-3>, buy, close."
  return table.concat(out, "\n")
end

local function ledgerText(region)
  local regs = P.regions
  local out = {}
  local found, done, n, owed = R.totals()
  out[#out + 1] = ("== The ledger ==  %d of %d found, %d restored. %d silver would finish everything found."):format(found, n, done, owed)
  if not region then
    for _, g in ipairs(regs) do
      local f, d = 0, 0
      for _, p in ipairs(g.projects) do if H.r.found[p.id] then f = f + 1 end; if H.r.design[p.id] then d = d + 1 end end
      out[#out + 1] = ("  %-20s %-17s %2d of %2d found, %2d restored"):format(g.id, g.name, f, #g.projects, d)
    end
    out[#out + 1] = "Type: ledger <region id> for one place, e.g. ledger barracks."
  else
    local g = regs[region] or (function() for _, v in ipairs(regs) do if v.name:lower():find(region:lower(), 1, true) then return v end end end)()
    if not g then return "No place called " .. region .. ". Type ledger for the list." end
    out[#out + 1] = g.name .. " (" .. g.wing .. ")"
    for _, p in ipairs(g.projects) do
      local st
      if H.r.design[p.id] then st = "restored, style " .. H.r.design[p.id]
      elseif not H.r.found[p.id] then st = "not yet found. " .. (R.hint(p) or "")
      elseif R.lost(p) then st = "lost with the wall"
      elseif not R.ready(p) then st = "found; " .. (R.hint(p) or "not ready")
      else st = "found, " .. R.costText(p) end
      out[#out + 1] = ("  %s%s: %s"):format(H.r.found[p.id] and p.name or "?", p.great and " *" or "", st)
    end
    out[#out + 1] = "* a great work."
  end
  return table.concat(out, "\n")
end

local function planText()
  local r = H.r; local p = H.g.player
  local out = { "== The plan: repairs ==" }
  for _, k in ipairs(D.order) do
    local t = D.jobs[k]
    local st = r.done[k] and "done" or (r.pending == k and "Bram is making it by dawn") or
      (H.g.world:isSeen(t[1], t[2]) and "not done" or "not done, not yet seen")
    out[#out + 1] = ("  %-12s %s at x %d, y %d (%s): %s. Costs %d timber, %d stone.%s"):format(k, t[3], t[1], t[2], where(t[1] - p.x, t[2] - p.y), st, t[4], t[5],
      r.done[k] and "" or (" " .. (t[6] or "")))
  end
  out[#out + 1] = "Lift landings: " .. (function() local a = {}; for i, v in ipairs(D.lift) do a[#a + 1] = i .. " " .. v[3] end; return table.concat(a, ", ") end)()
  out[#out + 1] = "Type travel <job> (for example travel range) to walk there by known ways, then use it."
  return table.concat(out, "\n")
end

---------------------------------------------------------------------------------------------------------------
-- Reading a siege
---------------------------------------------------------------------------------------------------------------
local function unitText(s, u)
  return ("%s %d/%d HP, attack %d%s%s"):format(name(u.t), u.h, W.book[u.t][4], W.power(s, u), u.moved and ", moved" or "",
    s.promise == u.t and ", promised" or "")
end

local function forecast(s)
  local pred = W.resolve(s, true)
  local out, dead = {}, {}
  local before = {}
  for _, u in ipairs(s.heroes) do before[u.t] = u.h end
  for _, u in ipairs(pred.heroes) do if u.h <= 0 and (before[u.t] or 0) > 0 then dead[#dead + 1] = name(u.t) end end
  out[#out + 1] = "Forecast if you end the turn now: " .. (#dead > 0 and ("will fall: " .. table.concat(dead, ", ")) or "no defender falls")
    .. (pred.front > s.front and ("; walls lost: " .. (pred.front - s.front)) or "") .. "; enemies broken: " .. (pred.kills - s.kills)
    .. (pred.outcome and ("; the siege ends: " .. pred.outcome) or "") .. "."
  return table.concat(out, "\n")
end

local function boardText(z)
  local s = z.s
  local out = {}
  local rounds = s.rounds or #W.wavesOf(s)
  out[#out + 1] = ("== Siege%s: round %d of %d. Hold until dawn%s. ==")
    :format(s.night and (" " .. s.night) or "", s.turn, rounds, rounds == 7 and " or kill Black Swerting" or "")
  out[#out + 1] = "Front: wall " .. math.min(6, s.front) .. ", " .. W.walls[math.min(6, s.front)] .. ". Walls lost: " .. (s.front - 1) .. ". Enemies broken: " .. s.kills .. "."
  local foes = {}
  for l = 1, 6 do local v = s.foes[l]; if v and v.h > 0 then foes[#foes + 1] = "lane " .. l .. ": " .. unitText(s, v) end end
  out[#out + 1] = "The host at the front wall: " .. (#foes > 0 and table.concat(foes, "; ") or "none")
  for w = s.front, 6 do
    local sp = W.span[w]
    local list = {}
    for _, u in ipairs(s.heroes) do if u.h > 0 and u.w == w then list[#list + 1] = "lane " .. u.l .. ": " .. unitText(s, u) end end
    table.sort(list)
    out[#out + 1] = ("Wall %d, %s (lanes %d-%d): %s"):format(w, W.walls[w], sp[1], sp[2], #list > 0 and table.concat(list, "; ") or "nobody")
  end
  local fallen = {}
  for _, u in ipairs(s.heroes) do if u.h <= 0 then fallen[#fallen + 1] = name(u.t) end end
  if #fallen > 0 then out[#out + 1] = "Fallen: " .. table.concat(fallen, ", ") end
  local extra = {}
  if s.flood then extra[#extra + 1] = s.release and "flood primed (type flood to cancel)" or "flood ready (type flood: every enemy loses " .. (s.keep and 3 or 5) .. " HP)" end
  if s.bell then extra[#extra + 1] = "pipes ready (type pipes: shift the host one lane right)" end
  if W.canCut(s) then extra[#extra + 1] = s.cut and "tunnel primed: the wave is buried and the front wall given up (type tunnel to cancel)" or "tunnel ready (type tunnel: bury this wave, lose the front wall, everyone falls back alive)" end
  if s.guard and s.turn == 1 then extra[#extra + 1] = "the line is braced this round (1 less damage per hit)" end
  if s.drill and s.turn <= (s.drill2 and 2 or 1) then extra[#extra + 1] = "drilled: +1 attack this round" end
  if #extra > 0 then out[#out + 1] = "Orders available: " .. table.concat(extra, "; ") .. "." end
  out[#out + 1] = forecast(s)
  out[#out + 1] = "Rules: a hero may move once a round, to a lane on the same wall or one wall nearer or farther (never back past a wall it left forward), or swap with another hero who has not moved. Only the front wall fights; Hrefna shoots from one wall behind."
  out[#out + 1] = "Commands: move <hero> <wall> <lane>, undo, flood, pipes, tunnel, fight (end the turn)."
  return table.concat(out, "\n")
end

local function musterText(m)
  local s = m.s
  local out = { "== The Muster: choose your defenders and their posts ==" }
  local cap = s.cap or W.cap or 6
  local placed = {}
  for key, i in pairs(m.place) do placed[i] = key end
  local n = 0; for _ in pairs(m.place) do n = n + 1 end
  out[#out + 1] = ("%d of %d chosen. At least one must stand on wall %d, %s (the front)."):format(n, cap, s.front, W.walls[s.front])
  for i, r in ipairs(m.roster) do
    local state
    if r.reason then state = "not available"
    elseif placed[i] then local w, l = placed[i]:match("(%d+)/(%d+)"); state = "on wall " .. w .. ", lane " .. l
    else state = "in reserve (not on the walls)" end
    out[#out + 1] = ("  %s%s: %s"):format(name(r.t), r.u and (" " .. r.u.h .. "/" .. W.book[r.t][4] .. " HP") or "", state)
  end
  local count = {}
  for _, wave in ipairs(W.wavesOf(s)) do
    local spec, cap2, k = wave[1], wave[2], 0
    for c in spec:gmatch(".") do if c ~= "." and (c == "H" or c == "B" or k < cap2) then count[c] = (count[c] or 0) + 1; k = k + 1 end end
  end
  local host = {}
  for t, k in pairs(count) do host[#host + 1] = name(t) .. " x" .. k end
  table.sort(host)
  out[#out + 1] = "What comes, over " .. #W.wavesOf(s) .. " rounds: " .. table.concat(host, ", ") .. "."
  local walls = {}
  for w = s.front, 6 do walls[#walls + 1] = ("wall %d %s lanes %d-%d"):format(w, W.walls[w], W.span[w][1], W.span[w][2]) end
  out[#out + 1] = "Walls standing: " .. table.concat(walls, "; ") .. "."
  out[#out + 1] = "Abilities: " .. (function()
    local a = {}
    for _, r in ipairs(m.roster) do if not r.reason then a[#a + 1] = name(r.t) .. " (" .. W.book[r.t][5] .. ")" end end
    return table.concat(a, "; ")
  end)()
  out[#out + 1] = "Commands: place <hero> <wall> <lane>, remove <hero>, muster (close the gates and start)."
  return table.concat(out, "\n")
end

local KIND = { Volley = "Volley", Clash = "Clash", Flank = "Flank", Recovery = "Recovery", Flood = "Flood" }
local function narrate(frames)
  local out = {}
  for _, f in ipairs(frames) do
    if KIND[f.kind] and type(f.info) == "table" then
      local parts = {}
      for key, n in pairs(f.info) do
        local w, l, t = key:match("(%d+)/(%d+)/(%a)")
        if n ~= 0 then parts[#parts + 1] = (HEROES[t] and "" or "enemy ") .. name(t) .. " (lane " .. l .. ") " .. (n > 0 and "+" or "") .. n end
      end
      table.sort(parts)
      if #parts > 0 then out[#out + 1] = f.kind .. " (HP change): " .. table.concat(parts, ", ") end
    elseif f.kind == "death" then out[#out + 1] = name(f.info) .. " falls."
    elseif f.kind == "fall" then out[#out + 1] = W.walls[f.info] .. " has fallen."
    end
  end
  return table.concat(out, "\n")
end

---------------------------------------------------------------------------------------------------------------
-- Below the keep
---------------------------------------------------------------------------------------------------------------
local function belowText()
  local g = B.g
  if not g then
    if B.text then return dialogText({ title = B.text.name or "", body = B.text.line or "", options = B.text.options }) end
    return "Below the keep."
  end
  local w = g.world; local p = g.player
  local S = require("modes.stride")
  local out = { "== Below the keep ==" }
  if B.level then out[#out + 1] = "In the shaft, level " .. B.level .. ". Commands: n / s to ride, e or w to step off." end
  local danger = {}
  for _, a in ipairs(g.foes or {}) do
    if not a.dead and a.tiles then for _, t in ipairs(a.tiles) do danger[t[1] * 1000 + t[2]] = true end end
  end
  local rows, legend, n, marks = {}, {}, 0, {}
  local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
  for _, o in pairs(g.objects or {}) do
    if n < #letters then n = n + 1; local c = letters:sub(n, n); marks[o.x * 1000 + o.y] = c; legend[#legend + 1] = c .. " " .. (o.label or o.key) .. " (x " .. o.x .. ", y " .. o.y .. ")" end
  end
  local foeAt = {}
  for i, a in ipairs(g.foes or {}) do if not a.dead and a.x then foeAt[a.x * 1000 + a.y] = tostring(i) end end
  for y = 0, w.h - 1 do
    local row = {}
    for x = 0, w.w - 1 do
      local k = x * 1000 + y
      local c
      if x == p.x and y == p.y then c = danger[k] and "&" or "@"
      elseif foeAt[k] then c = foeAt[k]
      elseif marks[k] then c = marks[k]
      elseif danger[k] then c = "!"
      elseif g.pool and g.pool[w:idx(x, y)] == "wet" then c = "~"
      elseif w:canEnter(p, x, y) then c = "."
      else c = "#" end
      row[#row + 1] = c
    end
    rows[#rows + 1] = table.concat(row)
  end
  out[#out + 1] = table.concat(rows, "\n")
  out[#out + 1] = "@ you (& means you stand on a tile under attack), 1-9 enemies, ! a tile an enemy will hit when you next act, ~ deep water, # wall. x grows east, y grows south."
  if #legend > 0 then out[#out + 1] = table.concat(legend, "; ") end
  for i, a in ipairs(g.foes or {}) do
    if not a.dead and a.x then
      local f = S.foes[a.k] or { a.k or "Enemy", nil, nil, nil, "" }
      out[#out + 1] = ("  %d. %s at x %d, y %d, %d HP%s. %s"):format(i, f[1], a.x, a.y, a.health or 0, a.rest and a.rest > 0 and ", recovering" or "", f[5] or "")
    end
  end
  out[#out + 1] = ("You: x %d, y %d. Health %s / 10. Weapon: %s."):format(p.x, p.y, tostring(B.r.hp or "?"), (S.arms[B.r.arm or 1] or { "?" })[1])
  if g.note then out[#out + 1] = g.note end
  if B.text then out[#out + 1] = dialogText({ title = B.text.name or "", body = B.text.line or "", options = B.text.options }) end
  out[#out + 1] = "Commands: n, s, e, w (walk; walk into an enemy to strike, into an object to use it), wait, home (climb back up from a safe room), or a number for a choice."
  return table.concat(out, "\n")
end

---------------------------------------------------------------------------------------------------------------
-- The whole picture
---------------------------------------------------------------------------------------------------------------
-- The game sets its camera while drawing: draw a frame into nothing before reading the screen. If a draw fails
-- here (it draws with no graphics), centre the camera on the player as the draw would.
local drawFailed
local function frame()
  if love.draw then
    local ok, err = pcall(love.draw)
    if not ok then drawFailed = err end
  end
  local v = H and H.render
  if v and (not v.sx or drawFailed) then
    v.sx, v.sy = v.sx or 0, v.sy or 0
    if H.g and H.g.player and not v.camx then v.camx, v.camy = H.g.player.x, H.g.player.y end
  end
end
T.frame = frame
function T.drawError() return drawFailed end

function T.look()
  frame()
  if solo and not War.war then
    local res = solo.result; solo = nil
    return "== Siege Mode over: " .. tostring(res and res.outcome) .. " ==\nType look to go back to the keep."
  end
  local z = War.war
  if z then
    if z.muster then return musterText(z.muster) end
    if z.s.outcome then return "The siege is over: " .. z.s.outcome .. ". Type fight to walk out at dawn." end
    return boardText(z)
  end
  if H.r.below then return belowText() end
  local out = { header() }
  if H.dialog then out[#out + 1] = ""; out[#out + 1] = dialogText(H.dialog); return table.concat(out, "\n") end
  if H.edit then out[#out + 1] = ""; out[#out + 1] = restorePanel(); return table.concat(out, "\n") end
  if H.level then
    local stops = {}
    for i = 1, H.maxLift() do stops[#stops + 1] = i .. " " .. (D.lift[i] and D.lift[i][3] or "?") end
    local here = H.level == 4.5 and "between the square and the cellar (ride off steps out west, to the inner town)" or ("level " .. H.level .. ", " .. (D.lift[H.level] and D.lift[H.level][3] or "?"))
    out[#out + 1] = ("You are in the great lift, at %s. Landings it reaches: %s. Up means a lower number. Commands: ride up, ride down, ride off."):format(here, table.concat(stops, ", "))
    return table.concat(out, "\n")
  end
  local map, legend = grid(10, 6)
  out[#out + 1] = ""
  out[#out + 1] = map
  out[#out + 1] = "@ you, p a person or creature, # blocked, . open, + door (walk into it), ' open door, = locked or bricked door. North is up. " .. table.concat(legend, "; ")
  local near = {}
  local p = H.g.player
  for i, o in ipairs(nearbyObjects(12)) do
    if i > 14 then break end
    near[#near + 1] = ("%s (%s)"):format(o.label or o.key, where(o.x - p.x, o.y - p.y))
  end
  if #near > 0 then out[#out + 1] = "Nearby: " .. table.concat(near, "; ") .. "." end
  out[#out + 1] = "Type help for commands."
  return table.concat(out, "\n")
end

---------------------------------------------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------------------------------------------
local function walkTo(x, y)
  local g = H.g; local p = g.player
  local path = H.path(x, y)
  if #path == 0 and not (p.x == x and p.y == y) then return false, "There is no way there from here." end
  for _, v in ipairs(path) do
    local n = 0
    while not g:canAct() and n < 600 do g:tick(); n = n + 1 end
    local dx, dy = v[1] - p.x, v[2] - p.y
    if math.abs(dx) + math.abs(dy) ~= 1 then return false, "Stopped at x " .. p.x .. ", y " .. p.y .. "." end
    H.step(dx, dy)
    step(1)
    if H.dialog or H.r.below or War.war or H.level then break end
  end
  return true
end

local function findObject(q)
  q = trim(q):lower()
  local best, bd
  local p = H.g.player
  for _, o in pairs(H.objects) do
    local lab = (o.label or o.key):lower()
    if (lab == q or lab:find(q, 1, true) or o.key:lower() == q) and H.g.world:isSeen(o.x, o.y) then
      local d = math.abs(o.x - p.x) + math.abs(o.y - p.y)
      if not bd or d < bd then best, bd = o, d end
    end
  end
  return best
end

local HELP = [[
Scyld, the text version. You are the captain of a ruined keep in a mountain pass. Hold through six sieges in thirty days (days 5, 11, 17, 22, 26, 30).
Repair the keep, find and restore what was lost, keep the market and the people, and explore below.

Anywhere:   look (or l), help, save, new (start a new campaign: replaces this one), siege (Siege Mode on its own).
In the keep:
  n / s / e / w [steps]     walk (north is up on the map); walking takes no time
  go <x> <y>                walk to a tile
  use <name>                walk to the nearest thing with that name and use it (talk, repair, sleep...)
  <number>                  choose an option in the box on screen
  wait                      the watch menu: pass time, sleep, go to battle, reports
  restore                   restorations near you (then pick, style, buy, close)
  ledger [place]            everything you have found, place by place
  map                       a larger map around you
  plan                      the repair jobs and where they are; travel <job> walks there
  ride up / ride down / ride off   in the great lift
In a siege:
  The Muster:  place <hero> <wall> <lane>, remove <hero>, muster
  The board:   move <hero> <wall> <lane>, undo, flood, pipes, tunnel, fight
Below the keep: n / s / e / w (walk into enemies to fight), wait, home, <number>.
Tips: jobs marked on the map cost a watch of time. Sieges come on fixed days (the header says when). Speak to a
defender before supper to promise them a seat: they survive one killing blow in the next siege.]]

function T.command(line)
  line = trim(line)
  local cmd, rest = line:match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  local z = War.war

  if cmd == "" or cmd == "look" or cmd == "l" then return T.look() end
  if cmd == "help" or cmd == "?" then return HELP end
  if cmd == "save" then H.save(); return "Saved." end
  if cmd == "new" then T.boot(true); return "A new campaign begins.\n\n" .. T.look() end

  if cmd == "siege" and not z then
    -- Siege Mode keeps its own state: the campaign's run and save hook are set aside until it ends
    solo = { r = War.r, save = War.hooks.save, after = War.hooks.after }
    War.r = {}; War.hooks.save = nil
    War.hooks.after = function(res)
      solo.result = res; War.r, War.hooks.save, War.hooks.after = solo.r, solo.save, solo.after
    end
    local s = W.new({}); s.muster = true
    War.launch(s)
    return "Siege Mode: the siege on its own, seven rounds, six walls.\n\n" .. T.look()
  end

  -- the Muster
  if z and z.muster then
    local m = z.muster; Mu = Mu or require("src.bells.muster")
    if cmd == "fight" then return "First close the gates: type muster." end
    if cmd == "place" then
      local hn, w, l = rest:match("^(.-)%s+(%d+)%s+(%d+)$")
      w, l = tonumber(w), tonumber(l)
      local idx
      for i, r in ipairs(m.roster) do if hn and name(r.t):lower():sub(1, #trim(hn)) == trim(hn):lower() then idx = i; break end end
      if not idx then return "Who? Type look for the company." end
      if m.roster[idx].reason then return name(m.roster[idx].t) .. " is not available." end
      if not (w and l and W.valid(w, l) and w >= m.s.front) then return "That is not a post on a standing wall." end
      local key = w .. "/" .. l
      local n = 0; for k, i in pairs(m.place) do if i == idx then m.place[k] = nil end end
      for _ in pairs(m.place) do n = n + 1 end
      local other = m.place[key]
      if not other and n >= (m.s.cap or W.cap or 6) then return "No more can be chosen. Remove someone first." end
      m.place[key] = idx
      return name(m.roster[idx].t) .. " takes wall " .. w .. ", lane " .. l .. (other and (". " .. name(m.roster[other].t) .. " goes back to reserve.") or ".") .. "\n\n" .. T.look()
    elseif cmd == "remove" then
      for k, i in pairs(m.place) do if name(m.roster[i].t):lower():sub(1, #rest) == rest:lower() then m.place[k] = nil; return name(m.roster[i].t) .. " stands down.\n\n" .. T.look() end end
      return "Nobody by that name is on the walls."
    elseif cmd == "muster" or cmd == "go" or cmd == "start" then
      local front = false
      for k in pairs(m.place) do if tonumber(k:match("^(%d+)/")) == m.s.front then front = true end end
      if not front then return "At least one defender must stand on the front wall, wall " .. m.s.front .. ". Use place first.\n\n" .. T.look() end
      War.launch(Mu.commit(m)); War.hooks_save = War.hooks_save
      if War.hooks.save then War.hooks.save() end
      return "The horn. The gates close.\n\n" .. T.look()
    end
    return "On the Muster: place <hero> <wall> <lane>, remove <hero>, muster. Type look to see it."
  end

  -- the board
  if z then
    local s = z.s
    z.undoText = z.undoText or {}
    if s.outcome then
      War.after(s)
      step(2)
      return T.look()
    end
    if cmd == "move" then
      local hn, w, l = rest:match("^(.-)%s+(%d+)%s+(%d+)$")
      local u = hn and heroByName(hn, (function() local a = {}; for _, v in ipairs(s.heroes) do if v.h > 0 then a[#a + 1] = v end end; return a end)())
      if not u then return "Who? Type look for the walls." end
      w, l = tonumber(w), tonumber(l)
      if not W.legal(s, u, w, l) then return name(u.t) .. " cannot reach wall " .. w .. ", lane " .. l .. " this round." end
      z.undoText[#z.undoText + 1] = W.copy(s)
      W.move(s, u, w, l)
      return name(u.t) .. " moves to wall " .. w .. ", lane " .. l .. ".\n\n" .. T.look()
    elseif cmd == "undo" then
      if #z.undoText == 0 then return "Nothing to undo." end
      z.s = table.remove(z.undoText); return "Undone.\n\n" .. T.look()
    elseif cmd == "flood" then
      if not s.flood then return "There is no flood to release." end
      z.undoText[#z.undoText + 1] = W.copy(s); W.toggleFlood(s); return T.look()
    elseif cmd == "pipes" then
      if not s.bell then return "The pipes are not ready." end
      z.undoText[#z.undoText + 1] = W.copy(s); W.knock(s); return "The pipes ring. The host shifts one lane.\n\n" .. T.look()
    elseif cmd == "tunnel" then
      if not W.canCut(s) then return "The tunnel cannot be used now." end
      z.undoText[#z.undoText + 1] = W.copy(s); s.cut = not s.cut; s.release = nil; return T.look()
    elseif cmd == "fight" or cmd == "end" or cmd == "space" then
      local s2, frames = W.resolve(s)
      local story = narrate(frames)
      z.s = s2; z.undoText = {}; War.r.battle = s2
      if War.hooks.save then War.hooks.save() end
      local text = "== Round " .. s.turn .. " ==\n" .. (story ~= "" and story or "A quiet round.")
      if s2.outcome then
        text = text .. "\n\n== " .. (s2.outcome == "The captain fell" and "Black Swerting falls" or s2.outcome) .. " ==\nType fight again to walk out at dawn."
        return text
      end
      return text .. "\n\n" .. T.look()
    end
    return "In the siege: move <hero> <wall> <lane>, undo, flood, pipes, tunnel, fight. Type look to see the walls."
  end

  -- below the keep
  if H.r.below then
    local keys = { n = "w", north = "w", s = "s", south = "s", e = "d", east = "d", w = "a", west = "a", wait = "space" }
    if tonumber(cmd) then
      if not B.text then return "There is nothing to choose." end
      B.key(cmd); step(3); return T.look()
    end
    if B.text then return "Answer the box first (type its number).\n\n" .. T.look() end
    if cmd == "home" then B.key("h"); step(3); return T.look() end
    if keys[cmd] then
      local hp0 = B.r.hp
      local times = math.max(1, math.min(20, tonumber(rest) or 1))
      for _ = 1, times do
        B.key(keys[cmd]); step(6)
        if B.text or not H.r.below or not B.g then break end
        local threat = false
        for _, a in ipairs(B.g.foes or {}) do if not a.dead and a.tiles and #a.tiles > 0 then threat = true end end
        if threat then break end
      end
      local lost = (hp0 or 0) - (B.r.hp or 0)
      return (lost > 0 and ("You lose " .. lost .. " HP.\n") or "") .. T.look()
    end
    return "Below the keep: n, s, e, w, wait, home, or a number. Type look."
  end

  -- the keep
  if tonumber(cmd) then
    local i = tonumber(cmd)
    if H.dialog then
      if not H.dialog.options[i] then return "There is no option " .. i .. "." end
      H.choose(i); step(4); return T.look()
    elseif H.edit then
      local v = H.edit.list[i]; if v then H.edit.p = v; H.edit.i = H.r.design[v.id] or 1; H.edit.message = nil end
      return T.look()
    end
    return "There is nothing to choose."
  end
  if cmd == "ledger" then return ledgerText(rest ~= "" and rest or nil) end
  if cmd == "map" and not H.r.below then local m, legend = grid(24, 12); return m .. "\n" .. table.concat(legend, "; ") end
  if cmd == "plan" then H.map = nil; return planText() end
  if H.map then H.map = nil end
  if H.dialog and cmd ~= "save" then
    return "Answer the box first (type its number).\n\n" .. T.look()
  end
  if H.edit then
    local e = H.edit
    if cmd == "pick" then local v = e.list[tonumber(rest) or 0]; if v then e.p = v; e.i = H.r.design[v.id] or 1; e.message = nil end; return T.look()
    elseif cmd == "style" then local n = tonumber(rest); if n and n >= 1 and n <= 3 then e.i = n; e.message = nil end; return T.look()
    elseif cmd == "buy" then R.buy(); step(4); return T.look()
    elseif cmd == "close" or cmd == "cancel" then H.edit = nil; return T.look() end
    return "Restoring: pick <number>, style <1-3>, buy, close."
  end
  if H.level then
    if cmd == "ride" then
      local d = ({ up = 1, down = 3, off = H.level == 4.5 and 4 or 2 })[rest:lower()]
      if not d then return "ride up, ride down or ride off." end
      H.ride(d); step(2); return T.look()
    end
    return "You are in the lift: ride up, ride down, ride off."
  end
  local dirs = { n = 1, north = 1, e = 2, east = 2, s = 3, south = 3, w = 4, west = 4 }
  if dirs[cmd] then
    local times = math.max(1, math.min(30, tonumber(rest) or 1))
    local d = DIRS[dirs[cmd]]
    local i, bumps = 0, 0
    while i < times do
      local p = H.g.player; local x, y = p.x, p.y
      local door = H.g.world:inBounds(x + d[1], y + d[2]) and H.g.world:terrain(x + d[1], y + d[2]).door == "closed"
      local n = 0
      while not H.g:canAct() and n < 600 do H.g:tick(); n = n + 1 end
      H.step(d[1], d[2]); step(1)
      if H.dialog or H.r.below or War.war or H.level then break end
      if p.x == x and p.y == y then
        bumps = bumps + 1
        if not door or bumps > 1 then break end -- a door opens on the first bump: walk on through it
      else i = i + 1 end
    end
    step(3)
    return T.look()
  end
  if cmd == "go" then
    local x, y = rest:match("^(%-?%d+)[%s,]+(%-?%d+)$")
    if not x then return "go <x> <y>" end
    local ok, why = walkTo(tonumber(x), tonumber(y)); step(3)
    return (ok and "" or (why .. "\n\n")) .. T.look()
  end
  if cmd == "use" or cmd == "talk" or cmd == "visit" then
    local o = findObject(rest)
    if not o then return "Nothing called '" .. rest .. "' that you have seen. Type look for what is nearby." end
    local ok, why = walkTo(o.x, o.y); step(3)
    return (ok and "" or (why .. "\n\n")) .. T.look()
  end
  if cmd == "travel" then
    local t = D.jobs[trim(rest):lower()]
    if not t then return "No job called '" .. rest .. "'. Type plan for the list." end
    local ok, why = walkTo(t[1], t[2]); step(3)
    return (ok and "" or (why .. " (Explore further, or use the great lift.)\n\n")) .. T.look()
  end
  if cmd == "close" or cmd == "cancel" then return "Nothing is open.\n\n" .. T.look() end
  if cmd == "wait" or cmd == "time" then H.use({ key = "wait" }); step(2); return T.look() end
  if cmd == "restore" then frame(); R.open(); step(1); return T.look() end
  if cmd == "ledger" then return ledgerText(rest ~= "" and rest or nil) end
  if cmd == "map" then local m, legend = grid(24, 12); return m .. "\n" .. table.concat(legend, "; ") end
  return "Unknown command '" .. cmd .. "'. Type help."
end

return T

-- A run (bible: Run structure): one fortress, run_sieges sieges, and the days between them. Between sieges
-- the leader walks the fortress (modes/fortress.lua), sends recruits on tasks, and turns resources into gear
-- and weapons of war.
-- The host returns on a random day within a known window; the sentries see it run_warning_days before.
-- No LOVE calls, so the tests run it headless. The sieges themselves are war boards (src/board.lua).
local U = require("src.util")
local RNG = require("src.rng")
local Data = require("src.data")

local Run = {}
Run.__index = Run

function Run.new(opts)
  opts = opts or {}
  local r = setmetatable({}, Run)
  r.D = opts.data or Data.load()
  r.G = U.copy(r.D.globals)
  r.def = require("maps." .. (opts.map or "war_slice"))
  r.seed = opts.seed or 20261210
  r.rng = RNG.new(r.seed)
  r.day, r.siege = 1, 1
  r.res = {}
  for id in pairs(r.D.resources) do r.res[id] = 0 end
  r.recruits = {}
  for _, g in ipairs(r.def.garrison) do r:addRecruit(g[1], { wall = g[2], slot = g[3], field = g[4] == "field" }) end
  r.stock = U.copy(r.def.fittings or {})
  r.keep = { health = r.def.keep_health, max = r.def.keep_health }
  r.visited, r.events_seen = {}, {}
  r.rooms = {}    -- restored rooms (data/rooms.lua): id = { day, by }
  r.folk = {}     -- people with a trade who have joined, in the order they came (data/folk.lua)
  r.fallen = {}   -- everyone who died defending the fortress: { name, title, siege, day }
  r.found = {}    -- what the leader has found in the fortress's hiding places (data/finds.lua), in order
  r.secrets = nil -- the hiding places this run chose (modes/fortress.lua deals them out on first sight)
  r.reached = 1   -- the deepest wall the host reached in the last siege (src/board.lua deepest)
  r.lost = 0      -- walls the host has taken, from the first: they stay lost for the rest of the run
  r.log = {}
  r.phase = "camp" -- camp | siege | won | lost
  r.watch = 0      -- the watch of the day (0 morning .. run_watches_per_day - 1); time away passes in watches
  r.trips = 0      -- expeditions out of the gates so far (each one's land is new: src/expedition.lua)
  r.scouted = false -- the host's marching orders, found in a tent on the north road: the arrival day is known
  r:setWindow()
  r:msg("The fortress is yours. Gather what you can: the host will come.")
  return r
end

function Run:msg(text)
  self.log[#self.log + 1] = text
  if self.sink then self.sink(text) end -- the fortress game shows run messages in its own log
  if #self.log > 200 then table.remove(self.log, 1) end
end

-- A recruit joins with a full company, standing in the first free slot along the pass if no place is given.
function Run:addRecruit(rid, pos)
  local rec = self.D.recruits[rid]
  local max = self.D.actors[rec.company].health
  local r = { rid = rid, recruit = rec, health = max, max = max, gear = {}, pos = pos } -- task: nil while at home
  self.recruits[#self.recruits + 1] = r
  if not pos then r.pos = self:freePlace(r) end
  return r
end

function Run:recruitById(rid)
  for _, r in ipairs(self.recruits) do if r.rid == rid then return r end end
end

function Run:isRanged(r)
  return self.D.actors[r.recruit.company].ranged ~= nil
end

-- The first place along the pass (wall 1 first) where no recruit stands and this company may stand.
function Run:freePlace(who)
  local taken = {}
  for _, r in ipairs(self.recruits) do
    if r ~= who and r.pos then taken[r.pos.wall .. ":" .. r.pos.slot .. ":" .. tostring(r.pos.field)] = true end
  end
  for wi, w in ipairs(self.def.walls) do
    if wi <= self.lost then goto continue end
    for s = 1, w.slots do
      if not taken[wi .. ":" .. s .. ":false"] then return { wall = wi, slot = s, field = false } end
    end
    if wi > 1 and (w.field or 0) > 0 and not self:isRanged(who) then
      for s = 1, w.field do
        if not taken[wi .. ":" .. s .. ":true"] then return { wall = wi, slot = s, field = true } end
      end
    end
    ::continue::
  end
end

---------------------------------------------------------------------------
-- When the host comes (bible: Run structure > Time between sieges)
---------------------------------------------------------------------------
function Run:warningDays()
  return self.G.run_warning_days + (self:working("watchtower") and 1 or 0)
end

function Run:setWindow()
  self.window = { self.day + self.G.run_gap_min, self.day + self.G.run_gap_max }
  self.windowFrom = self.day -- the day the wait began (the panel's day track starts here)
  self.arrival = self.rng:int(self.window[1], self.window[2])
  self.warned = false
end

function Run:daysLeft() return self.arrival - self.day end

---------------------------------------------------------------------------
-- The day's choices
---------------------------------------------------------------------------
function Run:men(r) return math.ceil(r.health / self.G.health_per_man) end

-- What a day in the fortress does for an idle company: it regains run_rest_heal of its full strength.
function Run:restOf(r)
  local rate = self.G.run_rest_heal * (self:working("barracks") and self.G.run_barracks_rest or 1)
  return math.min(r.max - r.health, r.max * rate)
end

-- What one day on a task brings in, for this company.
function Run:dailyHaul(r, taskId)
  local t = self.D.tasks[taskId]
  if not t.resource then return 0 end
  return math.ceil(self:men(r) / t.per_men)
end

-- Who a task would bring back the first time: a recruit or folk not yet with you (nil once found).
function Run:finds(taskId)
  local t = self.D.tasks[taskId]
  if self.visited[taskId] then return nil end
  if t.recruit and not self:recruitById(t.recruit) then return t.recruit end
  if t.folk and not self:hasFolk(t.folk) then return t.folk end
end

-- What a whole task would bring back: { resource = amount }, plus who it finds (if anyone).
function Run:taskHaul(r, taskId)
  local t, haul = self.D.tasks[taskId], {}
  if t.resource then haul[t.resource] = self:dailyHaul(r, taskId) * t.days end
  for res, n in pairs(t.gives or {}) do haul[res] = (haul[res] or 0) + n end
  return haul, self:finds(taskId)
end

function Run:hasFolk(id)
  for _, f in ipairs(self.folk) do if f == id then return true end end
  return false
end

---------------------------------------------------------------------------
-- The fortress grows (bible: Run structure > The fortress grows)
---------------------------------------------------------------------------
-- Is this room restored and still ours (not on ground the host holds)?
function Run:working(roomId)
  local h = self.rooms[roomId]
  return h ~= nil and not self:heldByHost(roomId)
end

-- Is this room behind a wall the host has taken (data/rooms.lua zone; bible: Run structure > Lost walls)?
function Run:heldByHost(roomId)
  local z = self.D.rooms[roomId].zone
  return z ~= nil and z <= self.lost
end

-- What restoring this room costs.
function Run:restoreCost(roomId) return self.D.rooms[roomId].cost end

-- Can this ruin be restored now? Needs its ground, its folk (if any) and its resources.
function Run:canRestore(roomId)
  local rm = self.D.rooms[roomId]
  if not rm then return false, "no such room" end
  if self.rooms[roomId] then return false, "already restored" end
  if self:heldByHost(roomId) then return false, "the host holds that ground" end
  if self.phase ~= "camp" then return false, "not now" end
  if rm.folk and not self:hasFolk(rm.folk) then
    return false, ("it needs someone who knows the work: %s"):format(self.D.folk[rm.folk].title)
  end
  if not self:canAfford(self:restoreCost(roomId)) then return false, "not enough resources" end
  return true
end

-- Restore a room. Who did it is remembered: their name goes into the fortress's history.
function Run:restore(roomId)
  local ok, why = self:canRestore(roomId)
  if not ok then return false, why end
  local rm = self.D.rooms[roomId]
  for res, n in pairs(self:restoreCost(roomId)) do self.res[res] = self.res[res] - n end
  local by = rm.folk and self.D.folk[rm.folk].name or "You"
  self.rooms[roomId] = { day = self.day, by = by }
  self:msg(("{c1}%s %s.{white} %s"):format(by, rm.built, rm.text))
  if roomId == "watchtower" and not self.warned and self:daysLeft() <= self:warningDays() then self:warn() end
  return true
end

-- The fortress's story so far, in the order it was built: { { room, by, day } }.
function Run:history()
  local list = {}
  for id, h in pairs(self.rooms) do list[#list + 1] = { room = id, by = h.by, day = h.day } end
  table.sort(list, function(a, b)
    if a.day ~= b.day then return a.day < b.day end
    return self.D.rooms[a.room].order < self.D.rooms[b.room].order
  end)
  return list
end

-- The recruits in the fortress: not away on a task.
function Run:present()
  local list = {}
  for _, r in ipairs(self.recruits) do if not r.task then list[#list + 1] = r end end
  return list
end

-- Can this recruit be sent on this task today? Not once the host is seen, if they would not be back in time.
function Run:canAssign(rid, taskId)
  local r, t = self:recruitById(rid), self.D.tasks[taskId]
  if self.phase ~= "camp" then return false, "not now" end
  if not r or not t then return false, "no such task" end
  if r.task then return false, r.recruit.name .. " is away" end
  if self.warned and t.days >= self:daysLeft() then return false, "they would not be back before the host arrives" end
  return true
end

-- Send a recruit and their company on a task. They leave at once and are gone for its days.
function Run:assign(rid, taskId)
  local ok, why = self:canAssign(rid, taskId)
  if not ok then return false, why end
  local r, t = self:recruitById(rid), self.D.tasks[taskId]
  r.task = { id = taskId, left = t.days, haul = {} }
  self:msg(("%s and %s set out: %s (%d days)."):format(r.recruit.name, self.D.actors[r.recruit.company].name,
    t.name:gsub("^%u", string.lower), t.days))
  return true
end

-- A recruit comes home: the haul goes into the stores. finished: the task ran its full length.
function Run:comeHome(r, finished)
  local t = self.D.tasks[r.task.id]
  local haul = r.task.haul
  if finished then for res, n in pairs(t.gives or {}) do haul[res] = (haul[res] or 0) + n end end
  local parts = {}
  for _, res in ipairs(self:resourceIds()) do
    if (haul[res] or 0) > 0 then
      self.res[res] = self.res[res] + haul[res]
      parts[#parts + 1] = ("%d %s"):format(haul[res], res)
    end
  end
  local with = #parts > 0 and table.concat(parts, ", ") or "nothing"
  if finished then
    self:msg(("%s is back from the task (%s) with %s."):format(r.recruit.name, t.name:gsub("^%u", string.lower), with))
  else
    self:msg(("{warn}Riders call %s home{white}, with %s."):format(r.recruit.name, with))
  end
  r.task = nil
  return finished and t
end

function Run:canAfford(cost)
  for res, n in pairs(cost) do if (self.res[res] or 0) < n then return false end end
  return true
end

-- Make something at the forge or the workshop. Gear is forged for the company of recruit `rid`.
function Run:craft(recipeId, rid)
  if self.phase ~= "camp" then return false, "not now" end
  local rc = self.D.recipes[recipeId]
  if not rc then return false, "no such recipe" end
  if rc.room and not self:working(rc.room) then return false, "the " .. rc.room:gsub("_", " ") .. " is still a ruin" end
  if not self:canAfford(rc.cost) then return false, "not enough resources" end
  local m = rc.makes
  local who
  if m.gear then
    who = self:recruitById(rid or "")
    if not who then return false, "choose a company to make it for" end
    local g = self.D.gear[m.gear]
    if g.fits and g.fits ~= (self:isRanged(who) and "ranged" or "melee") then
      return false, ("%s are for %s companies"):format(g.name:lower(), g.fits)
    end
    if who.gear[g.slot] == m.gear then return false, who.recruit.name .. "'s company already has them" end
  end
  if m.repair_keep and self.keep.health >= self.keep.max then return false, "the keep needs no repair" end
  for res, n in pairs(rc.cost) do self.res[res] = self.res[res] - n end
  if m.fitting then
    self.stock[#self.stock + 1] = m.fitting
    self:msg(("The workshop turns out {c2}%s{white}. They are in the stores."):format(rc.name:lower()))
  elseif m.gear then
    local g = self.D.gear[m.gear]
    who.gear[g.slot] = m.gear
    self:msg(("The forge makes {c2}%s{white} for %s's company."):format(g.name:lower(), who.recruit.name))
  elseif m.repair_keep then
    self.keep.health = math.min(self.keep.max, self.keep.health + m.repair_keep)
    self:msg("Masons repair the keep.")
  end
  return true
end

function Run:warn()
  self.warned = true
  self.notice = ("From the battlements: dust on the road, and banners. The host will be at the walls in %d day%s."):format(
    self:daysLeft(), self:daysLeft() == 1 and "" or "s")
  self:msg("{warn}" .. self.notice .. "{white}")
end

-- End the day (the leader sleeps): companies on tasks work, companies at home rest, the next morning comes.
-- Returns the recruits who came home this morning.
-- Time away from home passes in watches; when the day's last watch is spent, the day ends as a night's sleep
-- would end it (tasks, rest, the host's coming), and the next day's watches begin.
function Run:passWatches(n)
  local per = self.G.run_watches_per_day
  self.watch = (self.watch or 0) + n
  while self.watch >= per and self.phase == "camp" do
    local rest = self.watch - per
    self:endDay()
    self.watch = rest
  end
end

function Run:endDay()
  if self.phase ~= "camp" then return false end
  self.watch = 0
  local home = {}
  for _, r in ipairs(self.recruits) do
    if r.task then
      local t = self.D.tasks[r.task.id]
      if t.resource then r.task.haul[t.resource] = (r.task.haul[t.resource] or 0) + self:dailyHaul(r, r.task.id) end
      r.task.left = r.task.left - 1
    else
      r.health = r.health + self:restOf(r)
      if self:working("drill_yard") then r.drill = math.min(self.G.run_drill_max, (r.drill or 0) + 1) end
    end
  end
  local found = {}
  for _, r in ipairs(self.recruits) do
    if r.task and r.task.left <= 0 then
      local id = r.task.id
      local t = self:comeHome(r, true)
      home[#home + 1] = r
      local who = self:finds(id)
      if who then found[#found + 1] = { who = who, with = r } end
      self.visited[id] = true
    end
  end
  for _, f in ipairs(found) do
    if self.D.recruits[f.who] then
      local nr = self:addRecruit(f.who)
      self:msg(("{c1}%s{white}, %s, comes back with %s and brings a company of %d."):format(
        nr.recruit.name, nr.recruit.title, f.with.recruit.name, self:men(nr)))
      home[#home + 1] = nr
    else
      local fk = self.D.folk[f.who]
      self.folk[#self.folk + 1] = f.who
      self:msg(("{c1}%s{white}, %s, comes back with %s. %s"):format(fk.name, fk.title, f.with.recruit.name, fk.waiting))
    end
  end
  self.day = self.day + 1
  self.notice = nil
  if not self.warned and self:daysLeft() <= self:warningDays() then
    self:warn()
    for _, r in ipairs(self.recruits) do
      if r.task then self:comeHome(r, false); home[#home + 1] = r end
    end
  end
  if self.day >= self.arrival then
    self.phase = "siege"
    self:msg(("{warn}Day %d. The host is at the walls.{white}"):format(self.day))
  end
  return home
end

function Run:resourceIds()
  local ids = U.keys(self.D.resources)
  table.sort(ids, function(a, b) return self.D.resources[a].order < self.D.resources[b].order end)
  return ids
end

---------------------------------------------------------------------------
-- Hiding places (bible: Run structure > Secrets of the fortress)
---------------------------------------------------------------------------
-- Take what a hiding place holds: its resources go into the stores; the find is remembered.
function Run:takeFind(id)
  local f = self.D.finds[id]
  for res, n in pairs(f.gives) do self.res[res] = self.res[res] + n end
  self.found[#self.found + 1] = id
  if f.key then self.hasKey = true end
  return f
end

---------------------------------------------------------------------------
-- Sieges
---------------------------------------------------------------------------
-- What the war board needs: the fortress as it stands now.
function Run:boardOptions()
  for _, r in ipairs(self.recruits) do if r.task then self:comeHome(r, false) end end
  local units = {}
  self.siegeStart = {}
  for _, r in ipairs(self.recruits) do
    self.siegeStart[r.rid] = r.health
    units[#units + 1] = { rid = r.rid, health = r.health, gear = r.gear, drill = r.drill, wounded = r.wounded,
                          wall = r.pos.wall, slot = r.pos.slot, field = r.pos.field }
  end
  return { data = self.D, def = self.def, seed = self.seed * 7 + self.siege, units = units, fittings = self.stock,
           keep = self.keep, events_seen = self.events_seen, lost = self.lost,
           threat_mult = self.G.run_first_threat * self.G.run_siege_growth ^ (self.siege - 1),
           label = ("Siege %d of %d"):format(self.siege, self.G.run_sieges) }
end

-- After a siege: the dead stay dead, the wounded stay wounded, the keep keeps its damage, and the
-- companies keep the places they ended in.
function Run:afterSiege(b)
  local alive = {}
  b:splitSeconds()
  for _, u in ipairs(b.roster) do
    local r = self:recruitById(u.rid)
    if u.broken and not u.dead then
      -- Broken: the captain was carried off wounded, with the few who got out with them. A wound lasts until
      -- the end of the next siege (the infirmary heals it at once); broken again while wounded, the captain dies.
      r.health = r.max * self.G.run_broken_survivors
      r.drill = nil
      r.wounded = not self:working("infirmary") or nil
      self:msg(("{warn}%s is wounded%s.{white}"):format(r.recruit.name,
        r.wounded and ": broken again before the next siege ends, and they die" or ". The infirmary will see to it"))
      alive[#alive + 1] = r
    elseif u.health > 0 and not u.dead then
      r.wounded = nil -- the wound healed through a siege survived unbroken
      r.health, r.pos = u.health, { wall = u.wall, slot = u.slot, field = u.field }
      r.drill = nil -- drill is spent in the siege
      -- The infirmary saves a share of the men lost: they were only wounded.
      local start = self.siegeStart and self.siegeStart[r.rid] or r.health
      if self:working("infirmary") and start > r.health then
        local saved = (start - r.health) * self.G.run_infirmary_save
        r.health = r.health + saved
        if saved >= self.G.health_per_man then
          self:msg(("The infirmary saves %d of %s's wounded."):format(math.floor(saved / self.G.health_per_man), r.recruit.name))
        end
      end
      alive[#alive + 1] = r
    else
      self:msg(("{warn}%s did not survive the siege.{white}"):format(r.recruit.name))
      self.fallen[#self.fallen + 1] = { name = r.recruit.name, title = r.recruit.title, siege = self.siege, day = self.day }
    end
  end
  self.recruits = alive
  self.keep.health = b.keep.health
  -- Every wall the host took stays taken: the host camps on the ground behind it, and the rooms there are
  -- lost with it (bible: Run structure > Lost walls). The sixth wall is the last; past it is the keep.
  self.reached = b.deepest or 1
  local lost = math.min(math.max(self.lost, self.reached - 1), #self.def.walls - 1)
  for k = self.lost + 1, lost do
    local rooms = {}
    for _, h in ipairs(self:history()) do
      if self.D.rooms[h.room].zone == k then rooms[#rooms + 1] = self.D.rooms[h.room].name:lower() end
    end
    self:msg(("{warn}The host holds the %s.{white} The ground behind it is lost%s."):format(
      self.def.walls[k].name:lower(), #rooms > 0 and (", and the " .. table.concat(rooms, " and the ") .. " with it") or ""))
  end
  self.lost = lost
  if b.phase == "lost" or #alive == 0 then
    self.phase = "lost"
    self:msg(("{warn}The fortress falls{white} in siege %d, on day %d."):format(self.siege, self.day))
    self.chronicle = self:chronicleEntry()
    return
  end
  if self.siege >= self.G.run_sieges then
    self.phase = "won"
    self:msg(("{c2}The host breaks and does not come back.{white} The fortress holds, after %d days."):format(self.day))
    self.chronicle = self:chronicleEntry()
    return
  end
  self.siege = self.siege + 1
  self.day = self.day + 1
  self:setWindow()
  self.phase = "camp"
  self:msg(("The host falls back to lick its wounds. Scouts say it will return between day %d and day %d."):format(
    self.window[1], self.window[2]))
end

-- The record of this fortress, kept after the run ends (main.lua saves it; bible: Run structure > The chronicle).
function Run:chronicleEntry()
  local built = {}
  for _, h in ipairs(self:history()) do
    built[#built + 1] = { room = self.D.rooms[h.room].name, by = h.by, day = h.day }
  end
  local fallen = {}
  for _, f in ipairs(self.fallen) do fallen[#fallen + 1] = { name = f.name, siege = f.siege } end
  local survivors = {}
  for _, r in ipairs(self.recruits) do survivors[#survivors + 1] = r.recruit.name end
  return { held = self.phase == "won", days = self.day, siege = self.siege, sieges = self.G.run_sieges,
           built = built, fallen = fallen, survivors = survivors, seed = self.seed, secrets = #self.found }
end

return Run

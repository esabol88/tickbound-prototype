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
  r.built, r.visited, r.events_seen = {}, {}, {}
  r.log = {}
  r.phase = "camp" -- camp | siege | won | lost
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
    for s = 1, w.slots do
      if not taken[wi .. ":" .. s .. ":false"] then return { wall = wi, slot = s, field = false } end
    end
    if wi > 1 and (w.field or 0) > 0 and not self:isRanged(who) then
      for s = 1, w.field do
        if not taken[wi .. ":" .. s .. ":true"] then return { wall = wi, slot = s, field = true } end
      end
    end
  end
end

---------------------------------------------------------------------------
-- When the host comes (bible: Run structure > Time between sieges)
---------------------------------------------------------------------------
function Run:warningDays()
  return self.G.run_warning_days + (self.built.watchtower and 1 or 0)
end

function Run:setWindow()
  self.window = { self.day + self.G.run_gap_min, self.day + self.G.run_gap_max }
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
  return math.min(r.max - r.health, r.max * self.G.run_rest_heal)
end

-- What one day on a task brings in, for this company.
function Run:dailyHaul(r, taskId)
  local t = self.D.tasks[taskId]
  if not t.resource then return 0 end
  return math.ceil(self:men(r) / t.per_men)
end

-- What a whole task would bring back: { resource = amount }, plus the recruit it finds (if any).
function Run:taskHaul(r, taskId)
  local t, haul = self.D.tasks[taskId], {}
  if t.resource then haul[t.resource] = self:dailyHaul(r, taskId) * t.days end
  for res, n in pairs(t.gives or {}) do haul[res] = (haul[res] or 0) + n end
  local finds = t.recruit and not self.visited[taskId] and not self:recruitById(t.recruit) and t.recruit or nil
  return haul, finds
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
  if m.build and self.built[m.build] then return false, "already built" end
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
  elseif m.build then
    self.built[m.build] = true
    self:msg(("The {c2}%s{white} is built. %s"):format(rc.name:lower(), rc.text or ""))
    if m.build == "watchtower" and not self.warned and self:daysLeft() <= self:warningDays() then self:warn() end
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
function Run:endDay()
  if self.phase ~= "camp" then return false end
  local home = {}
  for _, r in ipairs(self.recruits) do
    if r.task then
      local t = self.D.tasks[r.task.id]
      if t.resource then r.task.haul[t.resource] = (r.task.haul[t.resource] or 0) + self:dailyHaul(r, r.task.id) end
      r.task.left = r.task.left - 1
    else
      r.health = r.health + self:restOf(r)
    end
  end
  local found = {}
  for _, r in ipairs(self.recruits) do
    if r.task and r.task.left <= 0 then
      local id = r.task.id
      local t = self:comeHome(r, true)
      home[#home + 1] = r
      if t.recruit and not self.visited[id] and not self:recruitById(t.recruit) then found[#found + 1] = t.recruit end
      self.visited[id] = true
    end
  end
  for _, rid in ipairs(found) do
    local nr = self:addRecruit(rid)
    self:msg(("{c1}%s{white}, %s, comes back with them and brings a company of %d."):format(
      nr.recruit.name, nr.recruit.title, self:men(nr)))
    home[#home + 1] = nr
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
-- Sieges
---------------------------------------------------------------------------
-- What the war board needs: the fortress as it stands now.
function Run:boardOptions()
  for _, r in ipairs(self.recruits) do if r.task then self:comeHome(r, false) end end
  local units = {}
  for _, r in ipairs(self.recruits) do
    units[#units + 1] = { rid = r.rid, health = r.health, gear = r.gear,
                          wall = r.pos.wall, slot = r.pos.slot, field = r.pos.field }
  end
  return { data = self.D, def = self.def, seed = self.seed * 7 + self.siege, units = units, fittings = self.stock,
           keep = self.keep, events_seen = self.events_seen,
           threat_mult = self.G.run_first_threat * self.G.run_siege_growth ^ (self.siege - 1),
           label = ("Siege %d of %d"):format(self.siege, self.G.run_sieges) }
end

-- After a siege: the dead stay dead, the wounded stay wounded, the keep keeps its damage, and the
-- companies keep the places they ended in.
function Run:afterSiege(b)
  local alive = {}
  for _, u in ipairs(b.roster) do
    local r = self:recruitById(u.rid)
    if u.health > 0 then
      r.health, r.pos = u.health, { wall = u.wall, slot = u.slot, field = u.field }
      alive[#alive + 1] = r
    else
      self:msg(("{warn}%s did not survive the siege.{white}"):format(r.recruit.name))
    end
  end
  self.recruits = alive
  self.keep.health = b.keep.health
  if b.phase == "lost" or #alive == 0 then
    self.phase = "lost"
    self:msg(("{warn}The fortress falls{white} in siege %d, on day %d."):format(self.siege, self.day))
    return
  end
  if self.siege >= self.G.run_sieges then
    self.phase = "won"
    self:msg(("{c2}The host breaks and does not come back.{white} The fortress holds, after %d days."):format(self.day))
    return
  end
  self.siege = self.siege + 1
  self.day = self.day + 1
  self:setWindow()
  self.phase = "camp"
  self:msg(("The host falls back to lick its wounds. Scouts say it will return between day %d and day %d."):format(
    self.window[1], self.window[2]))
end

return Run

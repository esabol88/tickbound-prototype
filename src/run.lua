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
  r.map = opts.map or "war_slice"
  r.def = require("maps." .. r.map)
  r.seed = opts.seed or 20261210
  r.rng = RNG.new(r.seed)
  r.day, r.siege = 1, 1
  r.res = {}
  for id in pairs(r.D.resources) do r.res[id] = 0 end
  r.recruits = {}
  r.gone = {}       -- recruits who left the fortress for good (sent away, or gone with their story)
  r.lostRooms = {}  -- rooms taken apart in a story: id -> why (data/stories.lua lose_room)
  r.bedMod = 0      -- beds won or lost through stories (data/stories.lua beds)
  r.flags = {}      -- what stories remember
  r.threatMod, r.siegeNotes = {}, {} -- by siege: the waves x this, and lines told on the war board
  r.closedTasks, r.lostTasks = {}, {} -- tasks nobody will do for now; tasks gone for the run (id = why)
  r.storyUpkeep = {} -- by story: what it costs each day while it runs ({ res = n })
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
  r:dealStories()
  r:msg("The fortress is yours. Gather what you can: the host will come.")
  return r
end

---------------------------------------------------------------------------
-- Saving and continuing (main.lua saves each morning in the fortress). A save is the run as plain data: the
-- game's data tables it points at (a recruit's sheet, ...) are written as their ids and joined up again on
-- load, the generator keeps its place, and things rebuilt from the run on load (the delve's floors, the
-- message sink) are left out. Returns a string of Lua that load() turns back into the table.
---------------------------------------------------------------------------
local SKIP = { D = true, def = true, rng = true, sink = true, delveFloors = true }
local function dataIndex(D)
  local idx = {}
  for cat, t in pairs(D) do
    if type(t) == "table" then
      for id, v in pairs(t) do if type(v) == "table" then idx[v] = { cat, id } end end
    end
  end
  return idx
end
local function plain(v, idx, seen)
  if type(v) ~= "table" then
    if type(v) == "function" or type(v) == "userdata" or type(v) == "thread" then return nil end
    return v
  end
  if idx[v] then return { __data = idx[v][1], id = idx[v][2] } end
  if seen[v] then error("Run:save: a table appears twice in the run", 0) end
  seen[v] = true
  local out = {}
  for k, x in pairs(v) do
    if type(k) == "string" or type(k) == "number" then out[k] = plain(x, idx, seen) end
  end
  seen[v] = nil
  return out
end
local function lua(v, ind)
  local t = type(v)
  if t == "string" then return ("%q"):format(v)
  elseif t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    return ("%.17g"):format(v)
  elseif t == "boolean" then return tostring(v)
  elseif t ~= "table" then return "nil" end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) == "number"
  end)
  local inner, parts = ind .. " ", {}
  for _, k in ipairs(keys) do
    local key = type(k) == "number" and ("[%s]"):format(lua(k, "")) or ("[%q]"):format(k)
    parts[#parts + 1] = inner .. key .. " = " .. lua(v[k], inner)
  end
  if #parts == 0 then return "{}" end
  return "{\n" .. table.concat(parts, ",\n") .. "\n" .. ind .. "}"
end

Run.SAVE_VERSION = 1
function Run:save()
  local t = {}
  local idx = dataIndex(self.D)
  for k, v in pairs(self) do if not SKIP[k] then t[k] = plain(v, idx, {}) end end
  t.rngState = { s = self.rng.s, calls = self.rng.calls }
  t.saveVersion = Run.SAVE_VERSION
  return "return " .. lua(t, "") .. "\n"
end

local function relink(v, D)
  if type(v) ~= "table" then return v end
  if v.__data then return D[v.__data] and D[v.__data][v.id] end
  for k, x in pairs(v) do v[k] = relink(x, D) end
  return v
end
-- A run from a save's text, or nil and why (an old or broken save).
function Run.load(text, data)
  local chunk, err = loadstring(text)
  if not chunk then return nil, err end
  setfenv(chunk, {})
  local ok, t = pcall(chunk)
  if not ok or type(t) ~= "table" then return nil, "the save is broken" end
  if t.saveVersion ~= Run.SAVE_VERSION then return nil, "the save is from another version of the game" end
  local D = data or Data.load()
  local r = setmetatable(relink(t, D), Run)
  r.D = D
  r.def = require("maps." .. (r.map or "war_slice"))
  r.rng = RNG.new(1)
  r.rng.s, r.rng.calls = t.rngState.s, t.rngState.calls
  r.rngState, r.saveVersion = nil, nil
  if r.battle then r.battle = Run.migrateBattle(r.battle, r) end -- a siege saved part-way (src/bells/campaign.lua)
  for _, rc in ipairs(r.recruits) do
    if not rc.recruit then return nil, "the save names a recruit this game does not have" end
  end
  return r
end

function Run:msg(text)
  self.log[#self.log + 1] = text
  if self.sink then self.sink(text) end -- the fortress game shows run messages in its own log
  if #self.log > 200 then table.remove(self.log, 1) end
end

-- A recruit joins with a full company, standing in the first free slot along the pass if no place is given.
-- Their Arms sets the company's strength. Someone with no company has none, and never stands on the walls.
function Run:addRecruit(rid, pos)
  local rec = self.D.recruits[rid]
  local max = 0
  if rec.company then max = self.D.actors[rec.company].health * (self.G.attr_arms[rec.arms or 2] or 1) end
  local r = { rid = rid, recruit = rec, health = max, max = max, gear = {}, pos = pos } -- task: nil while at home
  self.recruits[#self.recruits + 1] = r
  if rec.company and not pos then r.pos = self:freePlace(r) end
  return r
end

-- Beds (bible: Recruits in a run): the keep sleeps run_keep_beds recruits; the barracks adds more.
function Run:beds()
  local n = self.G.run_keep_beds + (self:working("barracks") and self.G.run_barracks_beds or 0)
  return math.max(0, math.min(self.G.run_beds_max, n) + self.bedMod)
end
function Run:bedFree() return #self.recruits < self:beds() end

-- A recruit leaves the fortress for good. how: "sent" (the player sent them away) or "left" (their story).
function Run:sendAway(rid, how)
  for k, r in ipairs(self.recruits) do
    if r.rid == rid then
      table.remove(self.recruits, k)
      self.gone[#self.gone + 1] = { name = r.recruit.name, how = how or "sent", day = self.day }
      if how ~= "left" then self:msg(("%s leaves the fortress%s."):format(r.recruit.name,
        r.recruit.company and (" with " .. self.D.actors[r.recruit.company].name) or "")) end
      return true
    end
  end
  return false
end

-- Can this recruit be sent away? Not while a siege is on, and never the last company.
function Run:canSendAway(rid)
  if self.phase ~= "camp" then return false, "not now" end
  local r = self:recruitById(rid)
  if not r then return false, "no such recruit" end
  local fighters = 0
  for _, o in ipairs(self.recruits) do if o.recruit.company and o ~= r then fighters = fighters + 1 end end
  if r.recruit.company and fighters == 0 then return false, "they are your last company" end
  return true
end

-- The best Hands among the recruits at home: restoring and forge work cost this much less.
function Run:handsMult()
  local best = 1
  for _, r in ipairs(self:present()) do best = math.max(best, r.recruit.hands or 1) end
  return self.G.attr_hands[best] or 1
end
function Run:scaledCost(cost)
  local m, out = self:handsMult(), {}
  for res, n in pairs(cost) do out[res] = math.ceil(n * m - 1e-9) end
  return out
end

-- How long a task takes this recruit: Field 3 brings them home a day sooner.
function Run:taskDays(r, taskId)
  local t = self.D.tasks[taskId]
  return math.max(1, t.days - (self.G.attr_field_days[r.recruit.field or 2] or 0))
end

function Run:recruitById(rid)
  for _, r in ipairs(self.recruits) do if r.rid == rid then return r end end
end

function Run:isRanged(r)
  return r.recruit.company ~= nil and self.D.actors[r.recruit.company].ranged ~= nil
end

-- The first place along the pass (wall 1 first) where no recruit stands and this company may stand.
function Run:freePlace(who)
  local taken = {}
  for _, r in ipairs(self.recruits) do
    if r ~= who and r.pos and r.recruit.company then taken[r.pos.wall .. ":" .. r.pos.slot .. ":" .. tostring(r.pos.field)] = true end
  end
  for wi, w in ipairs(self.def.walls) do
    if wi > self.lost then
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
end

---------------------------------------------------------------------------
-- When the host comes (bible: Run structure > Time between sieges)
---------------------------------------------------------------------------
function Run:warningDays()
  return self.G.run_warning_days + (self:working("watchtower") and 1 or 0) + (self:upgraded("watchtower") and 1 or 0)
end

function Run:setWindow()
  self.window = { self.day + self.G.run_gap_min, self.day + self.G.run_gap_max }
  self.windowFrom = self.day -- the day the wait began (the panel's day track starts here)
  self.arrival = self.rng:int(self.window[1], self.window[2])
  self.warned = false
end

function Run:daysLeft() return self.arrival - self.day end

-- The host's advance (bible: Exploration > The host's advance): out on the road north, the host's soldiers go
-- about in bands. Break one (kill every soldier in it) and the host pays for it in the next siege. kind:
-- "scouts" (the host loses a day looking for them: the window and the arrival move a day later) or "foragers"
-- (their camp burned: the next siege's waves x run_band_thin). Each has a cap per siege; past it, the band
-- still dies but changes nothing. Returns the line to tell, and whether it changed anything.
function Run:bandRoom(kind)
  local s = self.siege
  if kind == "scouts" then return (self.delayed and self.delayed[s] or 0) < self.G.run_band_delay_max end
  return (self.thinned and self.thinned[s] or 0) < self.G.run_band_thin_max
end
function Run:breakBand(kind)
  if self.phase ~= "camp" then return nil, false end
  local s = self.siege
  if not self:bandRoom(kind) then
    return kind == "scouts" and "Another scouting party that will not report back; the host has already lost all the time it will."
      or "Another forager camp burned; the host is as hungry as it will get.", false
  end
  if kind == "scouts" then
    self.delayed = self.delayed or {}
    self.delayed[s] = (self.delayed[s] or 0) + 1
    self.arrival = self.arrival + 1
    self.window = { self.window[1] + 1, self.window[2] + 1 }
    local when = (self.warned or self.scouted) and ("day %d"):format(self.arrival)
      or ("days %d-%d"):format(self.window[1], self.window[2])
    return ("The scouting party will not report back. {c2}The host loses a day{white} looking for them: it comes %s."):format(when), true
  end
  self.thinned = self.thinned or {}
  self.thinned[s] = (self.thinned[s] or 0) + 1
  self.threatMod[s] = (self.threatMod[s] or 1) * self.G.run_band_thin
  if self.thinned[s] == 1 then -- told once on the war board, however many camps burned
    self.siegeNotes[s] = self.siegeNotes[s] or {}
    table.insert(self.siegeNotes[s], "The foragers' camps you burned on the road north: the host comes hungry, and fewer.")
  end
  return "The foragers' camp is broken and their stores burn. {c2}The host will come fewer{white}, and hungry.", true
end

-- The leader (the hero on foot): level, experience and attributes, kept with the run so they last between
-- days and saves (Game:gainXP writes them here; modes/fortress.lua on_start puts them back on the hero).
-- Every leader_orders_every levels past the first, one more order point a round on the war board.
-- The captain's name (the player chose it; main.lua), or a stand-in.
function Run:heroName() return self.hero and self.hero.name or "Ecgwulf" end

function Run:leaderOrders()
  local lv = self.hero and self.hero.level or 1
  return math.min(self.G.leader_orders_max, math.floor((lv - 1) / self.G.leader_orders_every))
end
function Run:keepHero(p)
  self.hero = { name = self.hero and self.hero.name, level = p.level, xp = p.xp, points = p.points, attr = U.copy(p.attr) }
end
function Run:restoreHero(p)
  local h = self.hero
  if not h then return end
  p.level, p.xp, p.points = h.level or 1, h.xp or 0, h.points or 0
  for k, v in pairs(h.attr or {}) do p.attr[k] = v end
end

---------------------------------------------------------------------------
-- The day's choices
---------------------------------------------------------------------------
function Run:men(r) return math.ceil(r.health / self.G.health_per_man) end
function Run:menMax(r) return math.ceil(r.max / self.G.health_per_man - 1e-9) end

-- What a day in the fortress does for an idle company: it regains run_rest_heal of its full strength.
function Run:restOf(r)
  local rate = self.G.run_rest_heal * (self:working("barracks") and self.G.run_barracks_rest or 1)
    * (self:working("bakehouse") and self.G.run_bakehouse_rest or 1)
    * (self:upgraded("barracks") and 1.5 or 1)
  return math.min(r.max - r.health, r.max * rate)
end

-- What one day on a task brings in, for this company.
function Run:dailyHaul(r, taskId)
  local t = self.D.tasks[taskId]
  if not t.resource then return 0 end
  if self:men(r) <= 0 then return 0 end
  return math.ceil(self:men(r) / t.per_men * (self.G.attr_field[r.recruit.field or 2] or 1) - 1e-9)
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
  if t.resource then haul[t.resource] = self:dailyHaul(r, taskId) * self:taskDays(r, taskId) end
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
  local rm = self.D.rooms[roomId]
  if rm.recruit and not self:recruitById(rm.recruit) then return false end -- nobody left who can work it
  if self.lostRooms and self.lostRooms[roomId] then return false end -- taken apart in a story
  return h ~= nil and not self:heldByHost(roomId)
end

-- Is this room behind a wall the host has taken (data/rooms.lua zone; bible: Run structure > Lost walls)?
function Run:heldByHost(roomId)
  local z = self.D.rooms[roomId].zone
  return z ~= nil and z <= self.lost
end

-- What restoring this room costs.
function Run:restoreCost(roomId) return self:scaledCost(self.D.rooms[roomId].cost) end
-- What a recipe costs. Gear (per_men) costs that much for every per_men men of the company it is forged for,
-- rounded up (bible: Equipment); without a company it is the cost for one lot.
function Run:recipeCost(recipeId, r)
  local rc = self.D.recipes[recipeId]
  if not rc.per_men then return self:scaledCost(rc.cost) end
  local lots = r and math.max(1, math.ceil(self:menMax(r) / rc.per_men - 1e-9)) or 1
  local cost = {}
  for res, n in pairs(rc.cost) do cost[res] = n * lots end
  if rc.room == "forge" and self:upgraded("forge") then -- the great bellows
    for res, n in pairs(cost) do cost[res] = math.max(1, math.ceil(n * 0.75)) end
  end
  return self:scaledCost(cost)
end

-- Can gear `gearId` be forged for recruit rid's company? Returns false and why not.
function Run:canForgeFor(gearId, rid)
  local g = self.D.gear[gearId]
  local who = self:recruitById(rid or "")
  if not who then return false, "choose a company to make it for" end
  if not who.recruit.company then return false, who.recruit.name .. " has no company" end
  if who.recruit.solitary then return false, "nothing forged by men fits " .. (who.recruit.short or who.recruit.name) end
  local kit = self.D.actors[who.recruit.company].kit
  local KIT = { spears = "spear", bows = "archer", axes = "axe" }
  if g.kit and g.kit ~= kit then return false, ("%s are for %s companies"):format(g.name:lower(), KIT[g.kit] or g.kit) end
  if who.gear[g.slot] == gearId then return false, who.recruit.name .. "'s company already has them" end
  return true
end

-- Can this ruin be restored now? Needs its ground, its folk (if any) and its resources.
function Run:canRestore(roomId)
  local rm = self.D.rooms[roomId]
  if not rm then return false, "no such room" end
  if self.rooms[roomId] then
    if rm.recruit and not self:recruitById(rm.recruit) then return false, "nobody is left who can work it" end
    return false, "already restored"
  end
  if self:heldByHost(roomId) then return false, "the host holds that ground" end
  if self.lostRooms and self.lostRooms[roomId] then return false, self.lostRooms[roomId] end
  if self.phase ~= "camp" then return false, "not now" end
  if rm.folk and not self:hasFolk(rm.folk) then
    return false, ("it needs someone who knows the work: %s"):format(self.D.folk[rm.folk].title)
  end
  if rm.recruit and not self:recruitById(rm.recruit) then return false, "it needs someone who knows the work" end
  if not self:canAfford(self:restoreCost(roomId)) then return false, "not enough resources" end
  return true
end

-- Restore a room. Who did it is remembered: their name goes into the fortress's history.
-- Room upgrades (data/rooms.lua upgrade): a second tier for a room that works.
function Run:upgraded(roomId) return self.upgrades ~= nil and self.upgrades[roomId] ~= nil and self:working(roomId) end
function Run:upgradeCost(roomId) return self:scaledCost(self.D.rooms[roomId].upgrade.cost) end
function Run:canUpgrade(roomId)
  local rm = self.D.rooms[roomId]
  if self.phase ~= "camp" then return false, "not now" end
  if not rm or not rm.upgrade then return false, "nothing more to build here" end
  if not self:working(roomId) then return false, "restore it first" end
  if self.upgrades and self.upgrades[roomId] then return false, "already built" end
  if not self:canAfford(self:upgradeCost(roomId)) then return false, "not enough resources" end
  return true
end
function Run:upgrade(roomId)
  local ok, why = self:canUpgrade(roomId)
  if not ok then return false, why end
  local up = self.D.rooms[roomId].upgrade
  for res, n in pairs(self:upgradeCost(roomId)) do self.res[res] = self.res[res] - n end
  self.upgrades = self.upgrades or {}
  self.upgrades[roomId] = { day = self.day }
  self:msg(("{c1}You %s.{white} %s"):format(up.built, up.text))
  if roomId == "watchtower" and not self.warned and self:daysLeft() <= self:warningDays() then self:warn() end
  return true
end

function Run:restore(roomId)
  local ok, why = self:canRestore(roomId)
  if not ok then return false, why end
  local rm = self.D.rooms[roomId]
  for res, n in pairs(self:restoreCost(roomId)) do self.res[res] = self.res[res] - n end
  local by = rm.folk and self.D.folk[rm.folk].name or (rm.recruit and self.D.recruits[rm.recruit].name) or "You"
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
  if not r.recruit.company then return false, (r.recruit.short or r.recruit.name) .. " has no company to send" end
  if self.lostTasks[taskId] then return false, self.lostTasks[taskId] end
  if self.closedTasks[taskId] then return false, "nobody will go there now" end
  if self.warned and self:taskDays(r, taskId) >= self:daysLeft() then return false, "they would not be back before the host arrives" end
  return true
end

-- Send a recruit and their company on a task. They leave at once and are gone for its days.
function Run:assign(rid, taskId)
  local ok, why = self:canAssign(rid, taskId)
  if not ok then return false, why end
  local r, t = self:recruitById(rid), self.D.tasks[taskId]
  r.task = { id = taskId, left = self:taskDays(r, taskId), haul = {} }
  self:msg(("%s and %s set out: %s (%d days)."):format(r.recruit.name, self.D.actors[r.recruit.company].name,
    t.name:gsub("^%u", string.lower), r.task.left))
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
  local cost = self:recipeCost(recipeId)
  if not rc.makes.gear and not self:canAfford(cost) then return false, "not enough resources" end
  local m = rc.makes
  local who
  if m.gear then
    if self.D.gear[m.gear].step == "steel" and not self.flags.steel then return false, "the forge cannot make steel" end
    local ok, why = self:canForgeFor(m.gear, rid)
    if not ok then return false, why end
    who = self:recruitById(rid)
    cost = self:recipeCost(recipeId, who)
    if not self:canAfford(cost) then return false, "not enough resources" end
  end
  if m.repair_keep and self.keep.health >= self.keep.max then return false, "the keep needs no repair" end
  for res, n in pairs(cost) do self.res[res] = self.res[res] - n end
  if m.fitting then
    self.stock[#self.stock + 1] = m.fitting
    self:msg(("The workshop turns out {c2}%s{white}. They are in the stores."):format(rc.name:lower()))
  elseif m.gear then
    local g = self.D.gear[m.gear]
    who.gear[g.slot] = m.gear
    self:msg(("The forge makes {c2}%s{white} for %s's company."):format(g.name:lower(), who.recruit.name))
  elseif m.repair_keep then
    self.keep.health = math.min(self.keep.max, self.keep.health + m.repair_keep * (self:upgraded("workshop") and 2 or 1))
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
      if self:working("drill_yard") then
        r.drill = math.min(self.G.run_drill_max, (r.drill or 0) + (self:upgraded("drill_yard") and 2 or 1))
      end
    end
  end
  self:payUpkeep()
  local found = {}
  for _, r in ipairs(self.recruits) do
    if r.task and r.task.left <= 0 then
      local id = r.task.id
      self:comeHome(r, true)
      home[#home + 1] = r
      local who = self:finds(id)
      if who then found[#found + 1] = { who = who, with = r } end
      self.visited[id] = true
      self:storyTaskHome(id)
    end
  end
  for _, f in ipairs(found) do
    if self.D.recruits[f.who] and not self:bedFree() then
      self:msg(("%s found %s, but there was no bed for them in the fortress."):format(f.with.recruit.name,
        self.D.recruits[f.who].name))
    elseif self.D.recruits[f.who] then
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
  self:storyDeadlines()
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

-- What some recruits and stories cost each day (data/recruits.lua upkeep, data/stories.lua upkeep). If the stores
-- run short, a recruit who needs feeding loses a tenth of their strength.
function Run:payUpkeep()
  local function pay(cost)
    local ok = true
    for res, n in pairs(cost) do
      if self.res[res] >= n then self.res[res] = self.res[res] - n else self.res[res] = 0; ok = false end
    end
    return ok
  end
  for _, r in ipairs(self.recruits) do
    if r.recruit.upkeep and not pay(r.recruit.upkeep) then
      r.health = math.max(self.G.health_per_man, r.health - r.max * 0.1)
      self:msg(("{warn}%s goes hungry.{white} There was not enough in the stores."):format(r.recruit.name))
    end
  end
  for _, id in ipairs(self.storyOrder or {}) do
    local c = self.storyUpkeep[id]
    if c and not pay(c) then self:msg("{warn}Someone in the fortress goes hungry.{white} The stores ran short.") end
  end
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
    if r.recruit.company then
      self.siegeStart[r.rid] = r.health
      if not r.pos then r.pos = self:freePlace(r) end
      units[#units + 1] = { rid = r.rid, health = r.health, max = r.max, gear = r.gear, drill = r.drill, wounded = r.wounded,
                            wall = r.pos.wall, slot = r.pos.slot, field = r.pos.field }
    end
  end
  return { data = self.D, def = self.def, seed = self.seed * 7 + self.siege, units = units, fittings = self.stock,
           keep = self.keep, events_seen = self.events_seen, lost = self.lost,
           threat_mult = self.G.run_first_threat * self.G.run_siege_growth ^ (self.siege - 1) * (self.threatMod[self.siege] or 1),
           notes = self.siegeNotes[self.siege], teach = self.siege == 1, leader_orders = self:leaderOrders(),
           hesitant = self.burned or nil, -- the order burned in the prologue: the men are slow to follow (modes/prologue.lua)
           label = ("Siege %d of %d"):format(self.siege, self.G.run_sieges) }
end

-- After a siege: the dead stay dead, the wounded stay wounded, the keep keeps its damage, and the
-- companies keep the places they ended in.
function Run:afterSiege(b)
  local alive = {}
  for _, r in ipairs(self.recruits) do if not r.recruit.company then alive[#alive + 1] = r end end
  b:splitSeconds()
  for _, u in ipairs(b.roster) do
    local r = self:recruitById(u.rid)
    if u.broken and not u.dead then
      -- Broken: the captain was carried off wounded, with the few who got out with them. A wound lasts until
      -- the end of the next siege (the infirmary heals it at once); broken again while wounded, the captain dies.
      r.health = math.max(self.G.health_per_man, r.max * self.G.run_broken_survivors)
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
        local saved = (start - r.health) * self.G.run_infirmary_save * (self:upgraded("infirmary") and 2 or 1)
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
  self:closeSiege(b.deepest or 1, b.phase == "lost" or #alive == 0)
end

-- The end of any siege (the war board's, or the Three Bells board's: src/bells/campaign.lua): the deepest wall the
-- host reached, and whether the fortress fell. Lost walls stay lost, with the rooms behind them; then the run is
-- lost, won, or on to the next siege.
function Run:closeSiege(reached, fell)
  -- Every wall the host took stays taken: the host camps on the ground behind it, and the rooms there are
  -- lost with it (bible: Run structure > Lost walls). The sixth wall is the last; past it is the keep.
  self.reached = reached
  local lost = math.min(math.max(self.lost, self.reached - 1), #self.def.walls - 1)
  for k = self.lost + 1, lost do
    local rooms = {}
    for _, h in ipairs(self:history()) do
      if self.D.rooms[h.room].zone == k then rooms[#rooms + 1] = self.D.rooms[h.room].name:lower() end
    end
    self:msg(("{warn}The host holds the %s.{white} The ground behind it is lost%s."):format(
      self.def.walls[k].name:lower(), #rooms > 0 and (", and the " .. table.concat(rooms, " and the ") .. " with it") or ""))
  end
  -- Children who stayed in the fortress (data/stories.lua hanna) die when a wall falls.
  if lost > self.lost and self.flags.children then
    self:msg("{warn}Two of the valley children were on the ground the host took.{white} They are buried with the soldiers.")
    self.fallen[#self.fallen + 1] = { name = "two children from the valley", title = "", siege = self.siege, day = self.day }
  end
  self.lost = lost
  if fell then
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
  self:storyAfterSiege()
  self:msg(("The host falls back to lick its wounds. Scouts say it will return between day %d and day %d."):format(
    self.window[1], self.window[2]))
end

-- The run in a few sentences, for the end of the campaign and the chronicle: how long the pass held, who stood
-- on the walls at the end, whose names went into the stone, what was rebuilt.
local ORDINAL = { "first", "second", "third", "fourth", "fifth" }
local function names(list)
  if #list == 0 then return nil end
  if #list == 1 then return list[1] end
  return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end
function Run:epitaph()
  local living, dead = {}, {}
  for _, r in ipairs(self.recruits) do if r.recruit.company then living[#living + 1] = r.recruit.name end end
  for _, f in ipairs(self.fallen) do dead[#dead + 1] = f.name end
  local rooms = #self:history()
  local out = {}
  if self.phase == "won" then
    out[#out + 1] = ("The pass held for %d days, through %d sieges."):format(self.day, self.G.run_sieges)
    out[#out + 1] = names(living) and ("%s stood on the walls at the end."):format(names(living))
      or "No captain was left standing at the end, but the walls were."
  else
    out[#out + 1] = ("The keep fell on day %d, in the %s siege."):format(self.day, ORDINAL[self.siege] or tostring(self.siege))
    out[#out + 1] = names(living) and ("%s held it to the last."):format(names(living)) or "No one was left to hold it."
  end
  out[#out + 1] = names(dead) and ("Cut into the stone: %s."):format(names(dead)) or "No name was cut into the stone."
  out[#out + 1] = rooms == 0 and "Nothing was rebuilt." or (rooms == 1 and "One room stood again." or ("%d rooms stood again."):format(rooms))
  return table.concat(out, " ")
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
           epitaph = self:epitaph(),
           built = built, fallen = fallen, survivors = survivors, seed = self.seed, secrets = #self.found,
           stories = U.copy(self.storyLog or {}), gone = U.copy(self.gone) }
end

require("src.story")(Run)
require("src.bells.campaign")(Run) -- the Three Bells siege (src/bells)

return Run

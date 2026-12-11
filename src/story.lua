-- Recruits' stories (bible: Recruits and companies > Stories; data/stories.lua). Adds the story methods to Run
-- (src/run.lua). A run deals stories at its start; each one waits for its trigger, shows a beat, and the
-- player's choice runs that beat's effects. No LOVE calls: the tests play whole stories headless.
--
-- self.stories[id] = { beat, on ("morning" | "task" | "delve" | "after_siege" | "talk" | "go"), due (a day), task,
--   depth, who (talk: a recruit or folk id), room (talk: only once this room works), place (go: a map place id),
--   by (a last day), late (the beat if that day passes), hint (what its giver says meanwhile), hintWho,
--   witness (a recruit id, fixed the first time a beat needs one), done }
local U = require("src.util")

return function(Run)

-- Deal this run's stories: every story marked always, then up to run_stories_dealt in all, in a random order.
function Run:dealStories()
  self.stories, self.storyOrder, self.storyLog = {}, {}, {}
  local ids = U.keys(self.D.stories)
  table.sort(ids)
  for i = #ids, 2, -1 do local j = self.rng:int(1, i); ids[i], ids[j] = ids[j], ids[i] end
  table.sort(ids, function(a, b) -- stable enough: always-stories first, the rest keep their shuffled order
    local x, y = self.D.stories[a].always and 1 or 0, self.D.stories[b].always and 1 or 0
    if x ~= y then return x > y end
    return false
  end)
  for i = 1, math.min(#ids, math.max(self.G.run_stories_dealt, 0)) do
    local id = ids[i]
    local s = self.D.stories[id]
    self.stories[id] = {}
    self.storyOrder[#self.storyOrder + 1] = id
    self:scheduleBeat(id, s.first, s.start)
  end
end

-- Set a story's next beat. when: days from now (a number), "after_siege", or a start table.
function Run:scheduleBeat(id, beat, when)
  local st = self.stories[id]
  st.beat, st.on, st.due, st.task, st.depth, st.who, st.room, st.place = beat, "morning", nil, nil, nil, nil, nil, nil
  st.by, st.late, st.hint, st.hintWho = nil, nil, nil, nil
  if type(when) == "number" then st.due = self.day + when
  elseif when == "after_siege" then st.on = "after_siege"
  else
    st.on = when.on or "morning"
    if st.on == "morning" then
      st.due = when.day and self.rng:int(when.day[1], when.day[2]) or (self.day + (when.days or 0))
    end
    st.task, st.depth, st.who, st.room, st.place = when.task, when.depth, when.who, when.room, when.place
    if when.by then st.by, st.late = self.day + when.by, when.late end
    st.hint, st.hintWho = when.hint, when.hint_who or when.who
  end
end

-- Deadlines: a story whose beat was not reached by its last day moves to its late beat that morning.
function Run:storyDeadlines()
  for _, id in ipairs(self.storyOrder or {}) do
    local st = self.stories[id]
    if not st.done and st.by and self.day > st.by and st.late then self:scheduleBeat(id, st.late, 0) end
  end
end

-- What someone says while a story waits on the player (bible: Stories that take legwork): one line, or nil.
function Run:storyHint(who)
  for _, id in ipairs(self.storyOrder or {}) do
    local st = self.stories[id]
    if not st.done and st.hint and st.hintWho == who and not self:storyDue("talk", who) then
      return self:storyText(id, st.hint)
    end
  end
end

-- A task's crew came home (src/run.lua endDay): stories waiting on it come due this morning.
function Run:storyTaskHome(taskId)
  for _, id in ipairs(self.storyOrder or {}) do
    local st = self.stories[id]
    if not st.done and st.on == "task" and st.task == taskId then st.on, st.due = "morning", self.day + 1 end
  end
end

-- A siege is over: stories waiting on it come due at once.
function Run:storyAfterSiege()
  for _, id in ipairs(self.storyOrder or {}) do
    local st = self.stories[id]
    if not st.done and st.on == "after_siege" then st.on, st.due = "morning", self.day end
  end
end

-- The first story with a beat due here: where is "morning" (in the fortress) or "delve" (arg: the level).
function Run:storyDue(where, arg)
  if self.phase ~= "camp" then return nil end
  for _, id in ipairs(self.storyOrder or {}) do
    local st = self.stories[id]
    if not st.done then
      if where == "morning" and st.on == "morning" and st.due and st.due <= self.day then return id end
      if where == "delve" and st.on == "delve" and (arg or 0) >= (st.depth or 1) then return id end
      if where == "talk" and st.on == "talk" and st.who == arg and (not st.room or self:working(st.room)) then return id end
      if where == "go" and st.on == "go" and st.place == arg then return id end
    end
  end
end

-- The witness: the first recruit in the story's list who is with you (not the story's own recruit).
function Run:storyWitness(id)
  local st, s = self.stories[id], self.D.stories[id]
  if st.witness and self:recruitById(st.witness) then return st.witness end
  for _, rid in ipairs(s.witness or {}) do
    if rid ~= s.recruit and self:recruitById(rid) then st.witness = rid; return rid end
  end
end

local function shortName(rec) return rec.short or rec.name:match("^%S+") end

function Run:storyText(id, text)
  if not text then return nil end
  local w = self:storyWitness(id)
  local name = w and shortName(self.D.recruits[w]) or "One of your captains"
  return (text:gsub("{w}", name))
end

-- Does this effect list need a free bed (it brings someone in)?
local function recruits(effects)
  for _, e in ipairs(effects) do if e[1] == "recruit" then return e[2] end end
end

-- The beat as the popup shows it: { story, beat, title, text, who, choices = { { label, detail, disabled } } }.
function Run:storyScene(id)
  local st, s = self.stories[id], self.D.stories[id]
  local b = s.beats[st.beat]
  local who = b.who == "$witness" and self:storyWitness(id) or b.who
  local scene = { story = id, beat = st.beat, title = b.title, text = self:storyText(id, b.text), who = who, choices = {} }
  for _, ch in ipairs(b.choices) do
    local c = { label = ch.label, detail = self:storyText(id, ch.detail) }
    local rid = recruits(ch.effects)
    if rid and not self:recruitById(rid) and not self:bedFree() then
      c.disabled, c.detail = true, "No bed is free. Send someone away first (talk to them in the great hall)."
    end
    if ch.cost and not self:canAfford(ch.cost) then -- a choice that costs resources waits until you have them
      local parts = {}
      for _, res in ipairs(self:resourceIds()) do if ch.cost[res] then parts[#parts + 1] = ch.cost[res] .. " " .. res end end
      c.disabled, c.detail = true, "Not enough: needs " .. table.concat(parts, ", ") .. "."
    end
    scene.choices[#scene.choices + 1] = c
  end
  return scene
end

local EFFECT = {}

function EFFECT.next(run, id, e) run:scheduleBeat(id, e[2], e[3] or 0) end

function EFFECT.recruit(run, id, e)
  if run:recruitById(e[2]) then return end
  local r = run:addRecruit(e[2])
  local rec = r.recruit
  if rec.company then
    run:msg(("{c1}%s{white}, %s, joins you%s."):format(rec.name, rec.title, rec.solitary and ". He fights alone"
      or (" with a company of %d"):format(run:men(r))))
  else
    run:msg(("{c1}%s{white}, %s, joins you."):format(rec.name, rec.title))
  end
end

function EFFECT.leave(run, id, e)
  local rid = e[2] == "$witness" and run:storyWitness(id) or e[2]
  if rid and run:recruitById(rid) then
    if e[3] then run:msg(run:storyText(id, e[3])) end
    run:sendAway(rid, "left")
  end
end

function EFFECT.threat(run, id, e)
  run.threatMod[run.siege] = (run.threatMod[run.siege] or 1) * e[2]
  if e[3] then EFFECT.siege_note(run, id, { "siege_note", e[3] }) end
end

function EFFECT.siege_note(run, id, e)
  local l = run.siegeNotes[run.siege] or {}
  l[#l + 1] = run:storyText(id, e[2])
  run.siegeNotes[run.siege] = l
end

function EFFECT.close_task(run, id, e) run.closedTasks[e[2]] = true end
function EFFECT.open_task(run, id, e) run.closedTasks[e[2]] = nil end
function EFFECT.lose_task(run, id, e)
  run.lostTasks[e[2]] = e[3] or "it is gone"
  run.closedTasks[e[2]] = nil
  -- Whoever the task would have brought home comes anyway, so nobody a run needs is lost with it (Hild and the mine).
  local t = run.D.tasks[e[2]]
  if t and t.folk and not run:hasFolk(t.folk) then
    run.folk[#run.folk + 1] = t.folk
    local f = run.D.folk[t.folk]
    run:msg(("{c1}%s{white}, %s, comes up out of %s and joins the fortress."):format(f.name, f.title, t.short:lower()))
  end
end
-- Not yet: the beat stays as it was, deadline and all (it was spent when shown; put it back).
function EFFECT.wait(run, id)
  local st = run.stories[id]
  for k, v in pairs(st.before or {}) do st[k] = v end
end
function EFFECT.lose_room(run, id, e) run.lostRooms[e[2]] = e[3] or "it is gone" end

function EFFECT.upkeep(run, id, e) run.storyUpkeep[id] = { [e[2]] = e[3] } end
function EFFECT.upkeep_end(run, id) run.storyUpkeep[id] = nil end

function EFFECT.beds(run, id, e) run.bedMod = run.bedMod + e[2] end
function EFFECT.flag(run, id, e) run.flags[e[2]] = true end
function EFFECT.msg(run, id, e) run:msg(run:storyText(id, e[2])) end

function EFFECT.done(run, id, e)
  local st = run.stories[id]
  st.done = true
  run.storyUpkeep[id] = nil
  if e[2] then run.storyLog[#run.storyLog + 1] = { story = id, line = e[2], day = run.day } end
end
EFFECT["end"] = EFFECT.done

Run.STORY_EFFECTS = EFFECT

-- The player chose choice i of the story's beat. Returns false (and why) if it cannot be chosen now.
function Run:storyChoose(id, i)
  local st = self.stories[id]
  local b = self.D.stories[id].beats[st.beat]
  local ch = b.choices[i]
  if not ch then return false, "no such choice" end
  local scene = self:storyScene(id)
  if scene.choices[i].disabled then return false, scene.choices[i].detail end
  st.before = { on = st.on, due = st.due, task = st.task, depth = st.depth, who = st.who, room = st.room,
                place = st.place, by = st.by, late = st.late, hint = st.hint, hintWho = st.hintWho }
  st.due = nil -- shown: the beat is spent unless an effect sets the next one
  st.on = "spent"
  self:storyWitness(id)
  for res, n in pairs(ch.cost or {}) do self.res[res] = self.res[res] - n end
  for _, e in ipairs(ch.effects) do EFFECT[e[1]](self, id, e) end
  return true
end

end

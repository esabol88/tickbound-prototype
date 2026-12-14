-- The war board: defense mode (bible: Defense mode). Turn-based rounds along a pass of walls.
-- No tile map and no tick loop, but the same data tables, formulas (src/rules.lua) and seeded RNG
-- as the rest of the game. No LOVE calls, so the tests run it headless.
local U = require("src.util")
local RNG = require("src.rng")
local R = require("src.rules")
local C = require("src.combat")
local Data = require("src.data")

local Board = {}
Board.__index = Board

function Board.new(opts)
  opts = opts or {}
  local b = setmetatable({}, Board)
  b.D = opts.data or Data.load()
  b.G = U.copy(b.D.globals)
  b.def = opts.def or require("maps." .. (opts.map or "war_slice"))
  b.seed = opts.seed or 20261210
  b.rng = RNG.new(b.seed)
  b.walls = {}
  for i, w in ipairs(b.def.walls) do
    -- field: the killing ground in front of this wall, where companies may stand (never in front of wall 1).
    -- hp: the wall's own health. The host hacks at it; at 0 it is breached (no cover, and no vanguard can keep
    -- the host off it).
    local hp = w.hp or b.G.board_wall_health
    b.walls[i] = { name = w.name, size = w.slots, slots = {}, hp = hp, max_hp = hp,
                   field = (i > 1 and (w.field or 0) > 0) and { size = w.field, slots = {} } or nil }
  end
  -- Walls lost in earlier sieges of a run stay lost: no one stands on them, and the host starts at the
  -- first wall still held (bible: Run structure > Lost walls).
  b.lost = math.min(opts.lost or 0, #b.walls - 1)
  for i = 1, b.lost do b.walls[i].lost = true end
  b.keep = { health = b.def.keep_health, max = b.def.keep_health }
  -- In a run (src/run.lua) the fortress comes as the run left it: its keep, stores, companies and gear,
  -- and the host grows fiercer with each siege.
  if opts.keep then b.keep = { health = opts.keep.health, max = opts.keep.max } end
  b.threat_mult = opts.threat_mult or 1
  b.events_seen = opts.events_seen -- war events already seen this run (each happens once)
  b.label = opts.label
  b.units, b.enemies, b.roster = {}, {}, {}
  b.log, b.events = {}, {}
  b.wave, b.round, b.beat = 0, 0, 0
  b.deepest = b.lost + 1 -- the deepest wall the host has reached: it took every wall before it
  b.points = 0
  b.hesitant = opts.hesitant -- orders must be held, not tapped (main.lua boardAction; the prologue's burned order)
  -- A board that breaks after so many rounds whatever you do (the prologue's ford: you were always going to run).
  b.breakAfter, b.breakText = opts.breakAfter, opts.breakText
  -- Bonds (bible: Bonds): { a = rid, b = rid, kind = "friend" | "rival", why = text }. Side by side on a wall, a
  -- friend makes each strike harder, a rival softer: felt in where you put them.
  b.bonds, b.bondSaid = opts.bonds or {}, {}
  -- A voice over the battle (the prologue's ford: Freawyn telling it as Hrothmund told her): called with what
  -- just happened ("start", "round", "kill", "hurt", "climb") and the board; returns a line or nil.
  b.commentary, b.killed, b.fordSaid = opts.commentary, 0, opts.fordSaid
  b.leaderOrders = opts.leader_orders or 0 -- the leader's experience: more order points a round (src/run.lua leaderOrders)
  b.next_wave_mult = 1
  b.stock = opts.fittings or b.def.fittings or {}
  for _, id in ipairs(b.stock) do
    if not b.D.fittings[id] then error(("Board %s: unknown fitting '%s'"):format(b.def.name, id), 0) end
  end
  b.phase = "deploy" -- deploy | orders | event | won | lost
  if opts.units then
    for _, g in ipairs(opts.units) do
      local u = b:newUnit(g.rid)
      u.health, u.gear, u.drill, u.wounded = g.health, g.gear, g.drill, g.wounded
      u.max = g.max or u.max -- a captain's Arms makes the company stronger or weaker (src/run.lua addRecruit)
      b:placeOrFirstFree(u, g.wall, g.slot, g.field)
      if opts.names and opts.names[g.rid] then u.name = opts.names[g.rid] end -- who they were, then (the ford)
    end
  else
    for _, g in ipairs(b.def.garrison) do
      local u = b:newUnit(g[1])
      b:place(u, g[2], g[3], g[4] == "field")
    end
  end
  b:msg("Deploy your companies and place your fittings, then start the first wave.")
  -- The first siege of a campaign teaches its rules as they come up, once each (Board:tip).
  b.teach = opts.teach and {} or nil
  if b:ladderCount(b.lost + 1) > 1 then
    b:tip("vanguard", ("The host raises %d ladders at a wall: against its outer place (the vanguard, at the right-hand "
      .. "end) and the places beside it. The company in a ladder's place fights the band on it; only spears and axes "
      .. "push a ladder off. Put fighting companies at the ladders and archers further in."):format(b:ladderCount(b.lost + 1)))
  else
    b:tip("vanguard", "The company in a wall's outer place, at its right-hand end, is the vanguard: the only one that "
      .. "fights the band on the ladders. Put a strong spear or axe company there.")
  end
  for _, n in ipairs(opts.notes or {}) do b:msg(n) end -- what recruits' stories did to this siege (src/story.lua)
  if b.leaderOrders > 0 then
    b:msg(("Your experience in the field: {c2}%d more order%s{white} each round."):format(b.leaderOrders, b.leaderOrders == 1 and "" or "s"))
  end
  return b
end

function Board:tip(id, text)
  if not self.teach or self.teach[id] then return end
  self.teach[id] = true
  self:msg("{c1}Tip:{white} " .. text)
end

-- Tidy a line built from names: a name ending in s takes a bare apostrophe ("the green bows' archers"),
-- and a name that brings its own "the" doesn't get a second one.
function Board.tidy(text)
  if type(text) ~= "string" then return text end
  return (text:gsub("(%a)s's(%f[%A])", "%1s'%2"):gsub("([Tt])he [Tt]he ", "%1he "))
end

function Board:msg(text)
  text = Board.tidy(text)
  self.log[#self.log + 1] = text
  if #self.log > 200 then table.remove(self.log, 1) end
end

-- Events exist only for the picture. Each carries the beat it belongs to: one exchange the renderer
-- shows on its own (a volley, a clash, oil, the keep struck, the bands moving).
function Board:emit(kind, data)
  data.kind, data.beat = kind, self.beat
  data.text = Board.tidy(data.text)
  self.events[#self.events + 1] = data
end
function Board:newBeat() self.beat = self.beat + 1 end

---------------------------------------------------------------------------
-- Units. A company is led by a recruit; an enemy band is a group of one kind of soldier
-- or beast, sometimes led by a champion. Both are shaped like actors (def, health, status) so the
-- shared formulas read them.
---------------------------------------------------------------------------
function Board:newUnit(recruitId)
  local rec = self.D.recruits[recruitId]
  local def = self.D.actors[rec.company]
  local u = { side = "ally", recruit = rec, rid = recruitId, def = def, kind = rec.company, name = rec.name,
              health = def.health, max = def.health, status = {}, buffs = {}, used = false, moved = false }
  self.units[#self.units + 1] = u
  self.roster[#self.roster + 1] = u
  return u
end

function Board:newBand(kind, count, wall)
  local def = self.D.actors[kind]
  local e = { side = "enemy", stage = "ground", def = def, kind = kind, name = def.name, count = count,
              health = def.health * count, max = def.health * count, status = {}, buffs = {}, wall = wall }
  self.enemies[#self.enemies + 1] = e
  return e
end

-- Men left in a company, or fighters left in a band.
function Board:size(u)
  if u.side == "ally" then return math.ceil(u.health / self.G.health_per_man) end
  return math.ceil(u.health / u.def.health)
end

-- "1 clan spearman", "44 clan spearmen", "3 war hounds".
function Board.plural(name, n)
  if n == 1 then return name end
  if name:match("man$") then return name:sub(1, -4) .. "men" end
  if name:match("[^aeiou]y$") then return name:sub(1, -2) .. "ies" end
  return name .. "s"
end
function Board:bandName(e) local n = self:size(e); return ("%d %s"):format(n, Board.plural(e.def.name, n)) end
function Board:bandPlural(e) return Board.plural(e.def.name, self:size(e)) end

-- The slots of a wall's walkway, or of the killing ground in front of it.
function Board:holder(wall, field)
  local w = self.walls[wall]
  if not w or w.lost then return nil end
  if field then return w.field end
  return w
end

function Board:unitAt(wall, slot, field)
  local h = self:holder(wall, field)
  return h and h.slots[slot]
end

function Board:place(u, wall, slot, field)
  if u.wall then self:holder(u.wall, u.field).slots[u.slot] = nil end
  u.wall, u.slot, u.field = wall, slot, field or false
  self:holder(wall, field).slots[slot] = u
end

-- At the start of a siege: a company whose place is gone (its wall was lost) or taken goes to the first
-- free place along the pass.
function Board:placeOrFirstFree(u, wall, slot, field)
  local h = wall and self:holder(wall, field)
  if h and slot and slot >= 1 and slot <= h.size and not h.slots[slot] then return self:place(u, wall, slot, field) end
  for _, p in ipairs(self:places(u)) do
    if not self:holder(p.wall, p.field).slots[p.slot] then return self:place(u, p.wall, p.slot, p.field) end
  end
  error("Board: no free place for " .. tostring(u.name), 0)
end

local function list(h)
  local out = {}
  if not h then return out end
  for s = 1, h.size do if h.slots[s] then out[#out + 1] = h.slots[s] end end
  return out
end
function Board:unitsOn(wall) return list(self.walls[wall]) end                       -- on the walkway
function Board:unitsIn(wall) return list(self.walls[wall] and self.walls[wall].field) end -- on the ground in front

function Board:enemiesAt(wall)
  local out = {}
  for _, e in ipairs(self.enemies) do if e.wall == wall and e.health > 0 then out[#out + 1] = e end end
  return out
end

local function isRanged(board, u) return R.rangedWeapon(board, u) ~= nil end
Board.isRanged = isRanged

-- The vanguard: the company in a wall's outer slot (slot 1), where the host's ladders go up. While it holds,
-- the host cannot climb that wall (unless the wall is breached).
-- The wall under attack: the first wall still held with bands coming at it (else the first wall still held).
function Board:frontWall()
  local first
  for wi, w in ipairs(self.walls) do
    if not w.lost then
      first = first or wi
      if #self:enemiesAt(wi) > 0 then return wi end
    end
  end
  return first or 1
end
function Board:vanguard(wall)
  local w = self.walls[wall]
  local u = w and not w.lost and w.slots[1]
  return (u and u.health > 0) and u or nil
end
function Board:breached(wall) local w = self.walls[wall]; return w ~= nil and w.hp <= 0 end

-- The host at a wall as a column, front first: a band holding a foothold on the walkway, the band at the foot,
-- then the bands queued behind it on the ground (in the order they came up the pass).
function Board:column(wall)
  local top, foot, ground = {}, {}, {}
  for _, e in ipairs(self:enemiesAt(wall)) do
    local l = e.stage == "wall" and top or (e.stage == "foot" and foot or ground)
    l[#l + 1] = e
  end
  table.sort(foot, function(a, b) return (a.ladderAt or 1) < (b.ladderAt or 1) end)
  return top, foot, ground
end

-- Ladders: the host raises up to board_ladders at a held wall at once (never more than the wall has places),
-- the first against the outer place (the vanguard's), the next against the place beside it. The company in a
-- ladder's place fights the band on it; only a company that fights hand to hand pushes a ladder off.
function Board:ladderCount(wi)
  local w = self.walls[wi]
  return w and math.min(self.def.ladders or self.G.board_ladders, w.size) or 0 -- (a map may set fewer: Hunlaf's game)
end
function Board:pusher(wi, k)
  local u = self:holder(wi) and self:holder(wi).slots[k]
  return (u and u.health > 0 and not isRanged(self, u)) and u or nil
end
-- The band on ladder k of wall wi, or nil.
function Board:onLadder(wi, k)
  for _, e in ipairs(self:enemiesAt(wi)) do
    if e.stage == "foot" and (e.ladderAt or 1) == k then return e end
  end
end

-- Every place a company can stand, in order along the pass from the plain to the keep: wall 1's slots from
-- its outer end, the killing ground in front of wall 2, wall 2's slots, and so on. Archers never stand on
-- open ground, so for an archer company the killing grounds are left out.
function Board:places(u)
  local out = {}
  local archers = u and isRanged(self, u)
  for wi, w in ipairs(self.walls) do
    if not w.lost then
      if w.field and not archers then
        for s = 1, w.field.size do out[#out + 1] = { wall = wi, slot = s, field = true } end
      end
      for s = 1, w.size do out[#out + 1] = { wall = wi, slot = s, field = false } end
    end
  end
  return out
end

local function placeIndex(places, wall, slot, field)
  for i, p in ipairs(places) do
    if p.wall == wall and p.slot == slot and p.field == (field or false) then return i end
  end
end

---------------------------------------------------------------------------
-- Strength and blows (bible: Defense mode > A round). Every unit's strength is a row of pips; a blow takes
-- pips. Health stays counted in men (or a band's fighters' health) so the run can carry it between sieges; a pip
-- is board_pip_men men of a company, or board.pip fighters of a band (data/actors.lua).
-- A blow takes 1 pip, and 1 more with an edge: each kind has an edge against one kind of foe (board.edge).
-- A forged weapon, or a company drilled for board_drill_edge days, has an edge against every foe. Armour
-- (board.armoured, or armour from the forge) turns edges aside. A champion's blows take 1 more. A shield wall
-- or a brace takes 1 off a blow of 2 or more. No rolls.
---------------------------------------------------------------------------
function Board:pipSize(u)
  if u.side == "ally" then return self.G.board_pip_men * self.G.health_per_man end
  return ((u.def.board and u.def.board.pip) or 1) * u.def.health
end
function Board:pips(u) return math.max(0, math.ceil(u.health / self:pipSize(u) - 1e-9)) end
function Board:maxPips(u) return math.max(1, math.ceil(u.max / self:pipSize(u) - 1e-9)) end
Board.hp = Board.pips

-- A company's forged piece in a slot ("weapon" or "armour"), as data/gear.lua has it, or nil.
function Board:gearOf(u, slot)
  local id = u.side == "ally" and u.gear and u.gear[slot]
  return id and self.D.gear[id] or nil
end
local function armourOf(board, u) local g = board:gearOf(u, "armour"); return g and g.armour or 0 end

function Board:armoured(u)
  if u.def.board and u.def.board.armoured then return true end
  return armourOf(self, u) > 0
end

-- Is tgt in the open: a company on a killing ground or on a breached wall?
function Board:inOpen(tgt)
  return tgt.side == "ally" and (tgt.field or (tgt.wall and self:breached(tgt.wall))) or false
end

-- Does att have an edge against tgt (a unit, or "wall")?
function Board:edge(att, tgt)
  if att.side == "ally" then
    local w = self:gearOf(att, "weapon")
    if (w and w.edge) or (att.drill or 0) >= self.G.board_drill_edge then return true end
  end
  local e = att.def.board and att.def.board.edge
  if not e then return false end
  if tgt == "wall" then return e == "wall" end
  if e == "ladders" then return tgt.side ~= "ally" and (tgt.stage == "foot" or tgt.stage == "wall") end
  if e == "bowmen" then return tgt.side ~= "ally" and isRanged(self, tgt) end
  if e == "hounds" then return tgt.side ~= "ally" and tgt.def.sprite == "hound" end
  if e == "crossing" then return tgt.side ~= "ally" and tgt.stage == "ground" end
  if e == "open" then return self:inOpen(tgt) end
  return false
end

-- Pips one blow of att's takes from tgt (a unit, or "wall").
function Board:blow(att, tgt)
  if att.health <= 0 then return 0 end
  -- A band of the host strikes a pip for every board_band_blow fighters still standing (rounded up): wear a band
  -- down and it hits softer. A company above half its strength strikes 2, a worn one 1: rotate the tired out.
  local d
  if att.side == "ally" then d = (self:pips(att) * 2 > self:maxPips(att)) and 2 or 1
  else d = U.clamp(math.ceil(self:pips(att) / self.G.board_band_blow), 1, self.G.board_band_blow_max) end
  local w = self:gearOf(att, "weapon")
  if self:edge(att, tgt) and not (tgt ~= "wall" and self:armoured(tgt) and not (w and w.pierce)) then d = d + 1 end
  -- A champion's extra blow, unless mail or better turns it aside (bible: Equipment).
  if att.champion and not (tgt ~= "wall" and armourOf(self, tgt) >= 2) then d = d + 1 end
  if w and w.bite and tgt ~= "wall" and tgt.champion then d = d + w.bite end
  if tgt ~= "wall" and tgt.side == "ally" then
    -- Plate blunts a heavy blow, never below 1. (A brace or a shield wall turns whole blows aside: Board:hurt.)
    if armourOf(self, tgt) >= 3 and d > 1 then d = d - 1 end
  end
  return d
end
-- What att's blow is against a plain foe: for the cards.
function Board:atk(u)
  if u.health <= 0 then return 0 end
  if u.side == "ally" then return (self:pips(u) * 2 > self:maxPips(u)) and 2 or 1 end
  return U.clamp(math.ceil(self:pips(u) / self.G.board_band_blow), 1, self.G.board_band_blow_max) + (u.champion and 1 or 0)
end

-- Take pips from u. A company that loses its last pip breaks: its captain (and any second) is carried off
-- wounded, or dies if already wounded.
function Board:hurt(u, pips)
  pips = math.max(0, pips)
  -- Braced, or behind a shield wall: the first blow this round is turned aside (one each).
  if u.side == "ally" and pips > 0 and (u.blocks or 0) > 0 then
    u.blocks = u.blocks - 1
    self:emit("block", { unit = u, text = ("%s's shields take the blow."):format(u.recruit.short or u.name:match("^%S+")) })
    return
  end
  local was = u.health
  u.health = u.health - pips * self:pipSize(u)
  self:emit("hit", { unit = u, amount = pips })
  if u.side == "ally" and u.max and was > u.max / 2 and u.health <= u.max / 2 and u.health > 0 then self:comment("hurt", u) end
  if u.health <= 1e-9 then
    u.health = 0
    if u.side == "ally" then
      self:holder(u.wall, u.field).slots[u.slot] = nil
      for k = #self.units, 1, -1 do if self.units[k] == u then table.remove(self.units, k) end end
      u.broken = true
      local function fate(p)
        if p.recruit.solitary then -- a solitary champion has nobody to carry them off (bible: Solitary champions)
          p.dead = true
          self:msg(("{warn}%s falls on the wall, alone.{white}"):format(p.name))
        elseif p.wounded then
          p.dead = true
          self:msg(("{warn}%s falls.{white} The wound from the last siege had not healed."):format(p.name))
        else
          p.wounded = true
          self:msg(("%s is carried off the wall, wounded."):format(p.name))
        end
      end
      if not u.recruit.solitary then self:msg(("{warn}%s's %s breaks.{white}"):format(u.name, u.def.name)) end
      fate(u)
      if u.second then fate(u.second) end
      self:emit("broken", { unit = u })
    else
      self:msg(("The %s are destroyed."):format(Board.plural(u.def.name, u.count)))
      self.killed = (self.killed or 0) + 1
      self:comment("kill", u)
      if u.champion then self:msg(("{c2}%s, their champion, falls.{white}"):format(u.champion)) end
    end
  end
end

-- The partner of u in a bond who stands beside u now (the next place along the same wall, or the same ground).
function Board:bondBeside(u)
  for _, bd in ipairs(self.bonds) do
    local other = (bd.a == u.rid and bd.b) or (bd.b == u.rid and bd.a)
    if other then
      for _, v in ipairs(self.units) do
        if v.rid == other and v.health > 0 and v.wall and v.wall == u.wall and (v.field or false) == (u.field or false)
          and math.abs((v.slot or 0) - (u.slot or 0)) == 1 then return v, bd end
      end
    end
  end
end
function Board:comment(kind, u)
  if not self.commentary then return end
  local line = self.commentary(self, kind, u)
  if line then self:msg(line) end
end

function Board:bondMult(u)
  if u.side ~= "ally" then return 1 end
  local _, bd = self:bondBeside(u)
  if not bd then return 1 end
  return bd.kind == "rival" and (1 - self.G.bond_rival) or (1 + self.G.bond_friend)
end

function Board:strike(att, tgt, ranged, extra)
  local d = (self:blow(att, tgt) + (extra or 0)) * self:bondMult(att)
  self:emit("strike", { from = att, to = tgt, ranged = ranged, amount = d, edge = self:edge(att, tgt) and not self:armoured(tgt) }) -- for the picture only
  self:hurt(tgt, d)
  -- Pikes hold the band at the foot off the wall: its ladders go back a round, once a band (data/gear.lua setback).
  local w = self:gearOf(att, "weapon")
  if w and w.setback and tgt ~= "wall" and tgt.health > 0 and tgt.stage == "foot" and not tgt.setBack and att.wall then
    tgt.setBack = true
    tgt.ladder = (tgt.ladder or self:climbRounds(att.wall)) + 1
    self:msg(("%s's pikes hold the %s off the wall. They lose a round on their ladders."):format(att.name, self:bandPlural(tgt)))
  end
end

local function front(l)
  for _, e in ipairs(l) do if e.health > 0 then return e end end
end

-- What a company of archers on wall wi shoots: the head of the column (a foothold, then the band at the foot,
-- then the first band on the ground). Never past their own wall. While their own men fight the front band on
-- the killing ground they never shoot at it (they would hit them), only at the band queued behind it.
-- Returns the target, and whether the archers held their fire.
function Board:archerTarget(wi)
  local top, foot, ground = self:column(wi)
  -- In range: a foothold, the band on the ladders, and the first board_archer_reach bands on the ground (not
  -- the one your own men are fighting on the killing ground). Enemy bowmen first, then the head of the column.
  local engaged = #self:unitsIn(wi) > 0 and front(ground)
  local inRange = {}
  for _, e in ipairs(top) do if e.health > 0 then inRange[#inRange + 1] = e end end
  for _, e in ipairs(foot) do if e.health > 0 then inRange[#inRange + 1] = e end end
  local k = 0
  for _, e in ipairs(ground) do
    if e.health > 0 and e ~= engaged and k < self.G.board_archer_reach then k = k + 1; inRange[#inRange + 1] = e end
  end
  for _, e in ipairs(inRange) do if R.rangedWeapon(self, e) then return e, false end end
  if inRange[1] then return inRange[1], false end
  return nil, engaged and true or false
end

---------------------------------------------------------------------------
-- Waves (bible: Run structure > Ferocity): companies of the host, with now and then war beasts and,
-- from the second wave, sometimes a champion at the head of a band.
---------------------------------------------------------------------------
function Board:waveBudget(n)
  return self.G.board_wave_threat * self.G.board_wave_growth ^ (n - 1) * self.threat_mult
end

function Board:startWave()
  if self.phase ~= "deploy" then return false end
  self.wave = self.wave + 1
  self:comment("start")
  local level = 2 * self.wave - 1
  local pool = {}
  for _, id in ipairs(U.keys(self.D.war_host)) do
    local g = self.D.war_host[id]
    if level >= g.level[1] and level <= g.level[2] then
      for _ = 1, g.weight do pool[#pool + 1] = g end
    end
  end
  -- The wave is a column (bible: Defense mode > The column): band after band of the host, queued up the pass
  -- in the order drawn, so that each one the defenders destroy is replaced by the next.
  local budget, spent = self:waveBudget(self.wave) * self.next_wave_mult, 0
  self.next_wave_mult = 1
  local biggest
  for _ = 1, 200 do
    if spent >= budget or #pool == 0 then break end
    local group = self.rng:pick(pool)
    for _, mem in ipairs(group.members) do
      local n = self.rng:int(mem[2], mem[3])
      local e = self:newBand(mem[1], n, self.lost + 1)
      spent = spent + n * R.threat(self, self.D.actors[mem[1]])
      if not biggest or e.max > biggest.max then biggest = e end
    end
  end
  -- A champion leads the strongest band.
  if biggest and self.rng:chance(math.min(1, self.G.board_champion_chance * (self.wave - 1))) then
    biggest.champion = self.rng:pick(self.D.champions)
  end
  for _, w in ipairs(self.walls) do if w.fitting then w.fitting.charges = w.fitting.def.charges or 0 end end
  self:msg(("{c2}Wave %d of %d{white} comes up the pass: %s."):format(self.wave, self.def.waves, self:describeWave()))
  if biggest and biggest.champion then
    self:msg(("{warn}%s{white} leads the %s."):format(biggest.champion, self:bandPlural(biggest)))
    -- He offers a duel for an end to the wave (bible: Defense mode > Duels).
    -- He calls one of your fighting captains out by name: the choice is his, not yours.
    local pool = self:meleeCaptains()
    if #pool > 0 then
      self.challenge = { band = biggest, called = self.rng:pick(pool) }
      self.phase = "challenge"
      self:tip("duel", "He has called out one of your captains. Win the duel and the wave goes home; lose it and "
        .. "that captain dies. Refuse, and more bands come.")
      self:msg(self:challengeText(self.D.duels.challenge))
      return true
    end
  end
  self:beginRound()
  return true
end

---------------------------------------------------------------------------
-- Duels (bible: Defense mode > Duels; data/duels.lua)
---------------------------------------------------------------------------
function Board:challengeText(t)
  local c = self.challenge or self.duel
  local band = c.band or c.foe
  local called = c.called or c.ally
  return (t:gsub("{c}", band.champion or "The champion"):gsub("{b}", self:bandPlural(band))
    :gsub("{u}", called and (called.recruit and called.recruit.short or called.name:match("^%S+")) or "Captain"))
end

-- The captains a champion may call out: the living companies that fight hand to hand. Never the archers:
-- with no one to meet him blade to blade, there is no challenge.
function Board:meleeCaptains()
  local l = {}
  for _, u in ipairs(self.units) do
    if u.health > 0 and not u.dead and not isRanged(self, u) then l[#l + 1] = u end
  end
  return l
end

-- Who may answer the challenge on the table: only the captain he called out.
function Board:duelists()
  if self.challenge and self.challenge.called then
    local u = self.challenge.called
    return (u.health > 0 and not u.dead) and { u } or {}
  end
  return {}
end

local function tell(board, move)
  local lines = board.D.duels.tells
  if not board.rng:chance(board.G.duel_tell) then -- he gives a false sign
    local others = {}
    for _, m in ipairs(board.D.duels.order) do if m ~= move then others[#others + 1] = m end end
    move = board.rng:pick(others)
  end
  return board.rng:pick(lines[move])
end
Board.duelTell = tell -- for the tests
local function nextMove(board, d)
  d.next = board.rng:pick(board.D.duels.order)
  d.tell = tell(board, d.next)
end

-- Answer the challenge: 1 sends the captain he called out; anything else refuses.
function Board:answerChallenge(i)
  if self.phase ~= "challenge" then return false end
  local band = self.challenge.band
  local u = self:duelists()[i or 0]
  if not u then
    self:msg(self:challengeText(self.D.duels.refused))
    for _ = 1, self.G.duel_refused_bands do
      local e = self:newBand(band.kind, self:size(band), band.wall)
      e.stage = "ground"
    end
    self:msg(("Two more bands of %s join the column."):format(self:bandPlural(band)))
    self.challenge = nil
    self.phase = "orders"
    self:beginRound()
    return true
  end
  local wounds = self.G.duel_wounds[u.recruit.arms or 2] or 4
  self.duel = { ally = u, foe = band, hpA = wounds, maxA = wounds, hpB = self.G.duel_champion_wounds,
                maxB = self.G.duel_champion_wounds, exchange = 0 }
  nextMove(self, self.duel)
  self.challenge = nil
  self.phase = "duel"
  self:msg(("%s climbs down from the wall to meet %s."):format(u.name, band.champion))
  return true
end

-- Kill a company's captain outright (a lost duel): the company breaks, and its second is carried off wounded.
function Board:killCaptain(u)
  self:holder(u.wall, u.field).slots[u.slot] = nil
  for k = #self.units, 1, -1 do if self.units[k] == u then table.remove(self.units, k) end end
  u.health, u.broken, u.dead = 0, true, true
  if u.second then u.second.wounded = true end
  self:emit("broken", { unit = u })
end

-- One exchange of the duel: move is "strike", "guard" or "feint".
function Board:duelMove(move)
  if self.phase ~= "duel" then return false end
  local d, M = self.duel, self.D.duels.moves
  if not M[move] then return false end
  local his = d.next
  d.exchange = d.exchange + 1
  local hitA, hitB = 0, 0
  if move == his then
    if move == "strike" then hitA, hitB = 1, 1 end
  elseif M[move].beats == his then hitB = 1
  else hitA = 1 end
  d.hpA, d.hpB = math.max(0, d.hpA - hitA), math.max(0, d.hpB - hitB)
  d.last = { mine = move, his = his, hitA = hitA, hitB = hitB }
  local who, champ = d.ally.name, d.foe.champion
  if hitB > 0 and hitA > 0 then self:msg(("%s and %s both strike, and both are cut."):format(who, champ))
  elseif hitB > 0 then self:msg(("%s: %s. %s is cut."):format(who, M[move].name:lower(), champ))
  elseif hitA > 0 then self:msg(("%s: %s. %s is cut."):format(champ, M[his].name:lower(), who))
  else self:msg("Blade rings on blade. Neither gives ground.") end
  if d.hpB <= 0 then
    self:msg(("{c2}%s falls.{white} The host takes up his body and goes back down the pass."):format(champ))
    d.foe.champion = nil
    d.won = true
    self.duel = nil
    self.duelDone = d
    for _, e in ipairs(self.enemies) do e.health = 0 end -- they withdraw: the wave is over
    self:checkWaveOver()
    return true
  end
  if d.hpA <= 0 then
    self:msg(("{warn}%s falls.{white} %s's men carry the body back up the wall, and the host comes on."):format(who,
      d.ally.recruit.short or who))
    self:killCaptain(d.ally)
    d.won = false
    self.duel = nil
    self.duelDone = d
    if #self.units == 0 then self.phase = "lost"; self:comment("lost"); return true end
    self.phase = "orders"
    self:beginRound()
    return true
  end
  nextMove(self, d)
  return true
end

-- "a column of 26 bands: 140 clan spearmen, 60 clan axemen, 30 clan bowmen".
function Board:describeWave()
  local counts, order, bands = {}, {}, 0
  for _, e in ipairs(self.enemies) do
    if e.health > 0 then
      bands = bands + 1
      if not counts[e.def.name] then counts[e.def.name] = 0; order[#order + 1] = e.def.name end
      counts[e.def.name] = counts[e.def.name] + self:size(e)
    end
  end
  local parts = {}
  for _, name in ipairs(order) do parts[#parts + 1] = ("%d %s"):format(counts[name], Board.plural(name, counts[name])) end
  return ("a column of %d band%s: %s"):format(bands, bands == 1 and "" or "s", table.concat(parts, ", "))
end

-- Bands still to come, at every wall.
function Board:bandsLeft()
  local n = 0
  for _, e in ipairs(self.enemies) do if e.health > 0 then n = n + 1 end end
  return n
end

function Board:beginRound()
  self.round = self.round + 1
  self:comment("round")
  for _, e in ipairs(self.enemies) do if e.health > 0 and e.stage == "foot" then self:comment("climb"); break end end
  if self.breakAfter and self.round > self.breakAfter then
    self.phase = "lost"
    if self.breakText then self:msg(self.breakText) end
    return
  end
  for _, u in ipairs(self.units) do -- a bond in play is said once, the first round it counts
    local v, bd = self:bondBeside(u)
    if bd and not self.bondSaid[bd] then
      self.bondSaid[bd] = true
      self:msg(("%s and %s stand side by side%s: %s."):format(u.name, v.name, bd.why and (", " .. bd.why) or "",
        bd.kind == "rival" and "both strike softer" or "both strike harder"))
    end
  end
  self.points = self.G.board_order_points + (self.leaderOrders or 0)
  self.shielded, self.repaired = {}, {}
  for _, u in ipairs(self.units) do
    u.used, u.moved = false, false
    if u.second then u.second.used = false end
  end
  self.phase = "orders"
  self:plan()
  self:tip("orders", "The red line on a band says what it will do. Give orders (the squares are the orders "
    .. "left), then Space.")
  local fw = self:frontWall()
  local v = self:vanguard(fw)
  if v and self:pips(v) <= self:maxPips(v) * 0.4 then
    self:tip("rotate", "Your vanguard is tiring. Swap the fresh company beside it into the outer place: 1 order.")
  end
  local w = self.walls[fw]
  if w and w.hp < w.max_hp * 0.6 then
    self:tip("mend", "The wall is breaking. M mends it, if a company stands on it.")
  end
end

---------------------------------------------------------------------------
-- Orders (bible: Defense mode > Orders)
---------------------------------------------------------------------------
function Board:moveCost(u)
  if self.phase == "deploy" then return 0 end
  local slow = u and self:gearOf(u, "armour")
  return self.G.board_move_cost * ((u and u.recruit and u.recruit.solitary) and 2 or 1) -- a solitary champion is slow
    + (slow and slow.slow or 0) -- and so is a company in plate
end

-- Before a wave a company may go to any slot, swapping with the company there. During a wave it may step
-- once a round to the slot next to it along the pass, for an order; if a company stands there, the two
-- swap places, and neither may move again that round.
-- Could u move to that place now? Returns true and the cost, or false and why. Changes nothing.
function Board:canMove(u, wall, slot, field)
  field = field or false
  if self.phase ~= "deploy" and self.phase ~= "orders" then return false, "not now" end
  local h = self:holder(wall, field)
  if not h or slot < 1 or slot > h.size then return false, "no such slot" end
  if u.wall == wall and u.slot == slot and u.field == field then return false, "already there" end
  if field and isRanged(self, u) then return false, "archers cannot stand on open ground" end
  local other = h.slots[slot]
  if other and u.field and isRanged(self, other) then return false, "archers cannot stand on open ground" end
  if self.phase == "orders" then
    if u.moved then return false, "it has already moved this round" end
    if other and other.moved then return false, other.name .. "'s company has already moved this round" end
    local places = self:places(u)
    local a, b = placeIndex(places, u.wall, u.slot, u.field), placeIndex(places, wall, slot, field)
    if not a or not b or math.abs(a - b) ~= 1 then return false, "during a wave a company moves one slot at a time" end
  end
  local cost = math.max(self:moveCost(u), other and self:moveCost(other) or 0)
  if self.points < cost then return false, "not enough orders" end
  return true, cost
end

function Board:move(u, wall, slot, field)
  field = field or false
  local ok, cost = self:canMove(u, wall, slot, field)
  if not ok then return false, cost end
  local other = self:holder(wall, field).slots[slot]
  self.points = self.points - cost
  local fromWall, fromSlot, fromField = u.wall, u.slot, u.field
  self:place(u, wall, slot, field)
  if other then other.wall = nil; self:place(other, fromWall, fromSlot, fromField) end
  if self.phase == "orders" then u.moved = true; if other then other.moved = true end; self:plan() end
  return true
end

---------------------------------------------------------------------------
-- Seconds. Before a wave a company may take another as its second: the second's captain stands beside the
-- first, its men join the ranks (their pips add up), and its ability becomes the company's second order. One
-- second to a company. If the company breaks, both captains are carried off. After the siege each goes home
-- with its share of the men left.
---------------------------------------------------------------------------
function Board:canSecond(u, other)
  if self.phase ~= "deploy" then return false, "only before a wave" end
  if not u or not other or u == other then return false, "no" end
  if u.second then return false, u.name .. " already has a second" end
  if other.second then return false, other.name .. " has a second of their own" end
  if other.secondOf or u.secondOf then return false, "already a second" end
  if u.recruit.solitary then return false, u.name .. " fights alone" end
  if other.recruit.solitary then return false, other.name .. " fights alone" end
  if other.health <= 0 or u.health <= 0 then return false, "broken" end
  return true
end
function Board:takeSecond(u, other)
  local ok, why = self:canSecond(u, other)
  if not ok then return false, why end
  self:holder(other.wall, other.field).slots[other.slot] = nil
  for k = #self.units, 1, -1 do if self.units[k] == other then table.remove(self.units, k) end end
  other.secondOf, other.ownMax = u, other.max
  other.home = { wall = other.wall, slot = other.slot, field = other.field }
  u.second = other
  u.health, u.max = u.health + other.health, u.max + other.max
  other.health = 0
  self:msg(("%s stands beside %s as second."):format(other.name, u.name))
  return true
end
-- Part a company from its second; each takes its share of the men left. place: put the second back on the board.
function Board:releaseSecond(u, place)
  local o = u.second
  if not o then return false, "no second" end
  local share = o.ownMax / u.max
  o.health = u.health * share
  u.health, u.max = u.health - o.health, u.max - o.ownMax
  o.broken = o.broken or (u.broken and true) or nil
  u.second, o.secondOf, o.ownMax = nil, nil, nil
  if place then
    self.units[#self.units + 1] = o
    local h = o.home or {}
    o.wall = nil
    self:placeOrFirstFree(o, h.wall or u.wall, h.slot or 1, h.field)
  end
  return true
end
-- Before a wave: give a company the next company in the line as its second (none after the last).
function Board:cycleSecond(u)
  if self.phase ~= "deploy" then return false, "only before a wave" end
  if not u or u.secondOf then return false, "no company" end
  local after = u.second
  if after then self:releaseSecond(u, true) end
  local passed = after == nil
  for _, o in ipairs(self.roster) do
    if passed and o ~= u and o.wall and o.health > 0 and self:canSecond(u, o) then return self:takeSecond(u, o) end
    if o == after then passed = true end
  end
  return true
end

-- At the end of a siege: every company parts from its second.
function Board:splitSeconds()
  for _, u in ipairs(self.roster) do if u.second then self:releaseSecond(u, false) end end
end

local ABILITY = {}

function ABILITY.volley(board, u, by)
  if not isRanged(board, u) then return false, "only a company with bows can loose a volley" end
  local t = not u.field and board:archerTarget(u.wall)
  if not t then return false, "no enemy in reach" end
  board:msg(("%s's archers loose an extra volley at the %s."):format(by.name, board:bandPlural(t)))
  board:newBeat()
  board:strike(u, t, true)
  return true
end

-- Osric's militia brace behind their pikes: every blow against them takes a pip less this round.
function ABILITY.brace(board, u, by)
  u.braced = true
  u.blocks = (u.blocks or 0) + 1
  board:msg(("%s braces the company: the first blow against it this round is turned aside."):format(by.name))
  return true
end

-- Old Ealhstan rallies the wall: the company there with the fewest men gets back stragglers.
function ABILITY.rally(board, u, by)
  local n = (board.D.abilities.rally.pips or 2) * board:pipSize(u)
  local best
  for _, c in ipairs(u.field and board:unitsIn(u.wall) or board:unitsOn(u.wall)) do
    if c.health < c.max and (not best or c.health < best.health) then best = c end
  end
  if not best then return false, "nobody here needs rallying" end
  local got = math.min(n, best.max - best.health)
  best.health = best.health + got
  board:msg(("%s rallies the %s: stragglers come back to the line."):format(by.name, best.def.name))
  return true
end

-- Beorn's axemen go down the ladders and strike the band at the foot of their wall, a pip harder.
function ABILITY.sally(board, u, by)
  if u.field then return false, "only from a wall" end
  local _, foot = board:column(u.wall)
  local t = board:onLadder(u.wall, u.slot) or front(foot)
  if not t then return false, "nobody at the foot of this wall" end
  board:msg(("%s leads them over the wall at the %s."):format(by.name, board:bandPlural(t)))
  board:newBeat()
  board:strike(u, t, false, 1)
  return true
end

-- Brand knows where the host will put its ladders: the band at the foot of his wall takes a round longer.
function ABILITY.foresight(board, u, by)
  if u.field then return false, "only from a wall" end
  local _, foot = board:column(u.wall)
  local t = front(foot)
  if not t then return false, "nobody at the foot of this wall" end
  -- Once a band, like the pikes' setback: otherwise a wave with nobody in the outer place never ends.
  if t.foreseen then return false, "they have already lost a round to it" end
  t.foreseen = true
  t.ladder = (t.ladder or board:climbRounds(u.wall)) + 1
  board:msg(("%s calls where the %s will set their ladders. They lose a round."):format(by.name, board:bandPlural(t)))
  return true
end

-- Eormen throws the ladders down: the band at the foot takes a blow and starts its climb again.
function ABILITY.breaker(board, u, by)
  if u.field then return false, "only from a wall" end
  local _, foot = board:column(u.wall)
  local t = front(foot)
  if not t then return false, "nobody at the foot of this wall" end
  board:msg(("%s tears the ladders from the wall and hurls them down on the %s."):format(by.name, board:bandPlural(t)))
  board:newBeat()
  board:strike(u, t, false)
  if t.health > 0 then t.ladder = board:climbRounds(u.wall) end
  return true
end

function ABILITY.shield_wall(board, u, by)
  if u.field then return false, "only on a wall" end
  if board.shielded[u.wall] then return false, "shields are already locked on this wall" end
  board.shielded[u.wall] = true
  for _, c in ipairs(board:unitsOn(u.wall)) do c.blocks = (c.blocks or 0) + 1 end
  board:msg(("%s locks shields: the first blow against each company on the %s this round is turned aside."):format(by.name, board.walls[u.wall].name:lower()))
  return true
end

-- A company's orders: its captain's ability, and its second's if it has one (which = 2). Each once a round.
function Board:useAbility(u, which)
  if self.phase ~= "orders" then return false, "only during a wave" end
  local by = which == 2 and u.second or u
  if not by then return false, "no second" end
  local id = by.recruit.ability
  if not id then return false, "no ability" end
  local ab = self.D.abilities[id]
  if by.used then return false, "already used this round" end
  if self.points < ab.cost then return false, "not enough orders" end
  local ok, why = ABILITY[ab.effect](self, u, by)
  if not ok then return false, why end
  self.points = self.points - ab.cost
  by.used = true
  if not self:checkWaveOver() then self:plan() end
  return true
end

---------------------------------------------------------------------------
-- What each band means to do this round (its intent), shown before you give your orders and worked out
-- again after each one, so you see what a volley or oil changes. When you end the round the intents are fixed:
-- your companies strike first, then each band still standing does what it showed, as hard as it showed.
-- intent = { act, text, target (a company), dmg, wall (the wall it hacks) }. act is one of: fight (hand to
-- hand, no cover), shoot (from below), hack (the wall), climb (raising ladders), cross (to the next wall),
-- keep (strike the keep), wait.
---------------------------------------------------------------------------
-- Rounds a band at the foot of a wall needs to get its ladders up, with nobody in the vanguard's place to push
-- them away (or through a breach).
function Board:climbRounds(wi)
  local f = self.walls[wi] and self.walls[wi].fitting
  return self.G.board_climb_rounds + (f and f.def.climb_rounds or 0)
end

-- Who a band strikes at a wall: from below, the vanguard first; on the walkway, the first company that fights
-- hand to hand. Nil if nobody stands there.
function Board:shotTarget(wi)
  local alive = self:unitsOn(wi)
  return self:vanguard(wi) or alive[1]
end
-- A band holding a foothold fights the company next to it: the nearest on the walk.
function Board:wallTarget(wi)
  return self:unitsOn(wi)[1]
end

function Board:plan()
  for _, e in ipairs(self.enemies) do e.intent = nil end
  if self.phase ~= "orders" then return end
  local G = self.G
  for wi = 1, #self.walls + 1 do
    local foes = self:enemiesAt(wi)
    if wi > #self.walls then
      for _, e in ipairs(foes) do
        local a = self:blow(e, "wall")
        e.intent = { act = "keep", dmg = a, text = ("Strike the keep %d"):format(a) }
      end
    elseif #foes > 0 then
      local top, foot, ground = self:column(wi)
      local fieldHeld = #self:unitsIn(wi) > 0
      local lead = front(ground)
      local held = #self:unitsOn(wi) > 0
      if fieldHeld and lead then
        local t = self:unitsIn(wi)[1]
        local d = self:blow(lead, t)
        lead.intent = { act = "fight", target = t, dmg = d, text = ("Fight %s %d"):format(t.recruit.short or t.name:match("^%S+"), d) }
      end
      if not held then
        for _, e in ipairs(foes) do
          if not e.intent and not (fieldHeld and e.stage == "ground") then
            e.intent = { act = "cross", text = "Cross to the next wall" }
          end
        end
      end
      for _, e in ipairs(top) do
        if held and not e.intent then
          local t = self:wallTarget(wi)
          local d = self:blow(e, t)
          e.intent = { act = "fight", target = t, dmg = d, text = ("Fight %s %d"):format(t.recruit.short or t.name:match("^%S+"), d) }
        end
      end
      for _, e in ipairs(foot) do
        if held and not e.intent then
          if not e.ladder then e.ladder = self:climbRounds(wi) end
          local k = e.ladderAt or 1
          local canClimb = (not self:pusher(wi, k) or self:breached(wi)) and not front(top)
          local climb = canClimb and (e.ladder <= 1 and "climbs this round" or ("climbs in %d"):format(e.ladder)) or nil
          if R.rangedWeapon(self, e) then
            local t = self:holder(wi).slots[k] or self:shotTarget(wi)
            local d = self:blow(e, t)
            e.intent = { act = "shoot", target = t, dmg = d, climb = canClimb,
                         text = ("Shoot %s %d"):format(t.recruit.short or t.name:match("^%S+"), d) .. (climb and (", " .. climb) or "") }
          elseif self:holder(wi).slots[k] and not (e.def.board and e.def.board.hacks) then
            -- From its ladder a band fights the company in that ladder's place (axemen hack the wall).
            local t = self:holder(wi).slots[k]
            local d = self:blow(e, t)
            e.intent = { act = "fight", target = t, dmg = d, climb = canClimb,
                         text = ("Fight %s %d"):format(t.recruit.short or t.name:match("^%S+"), d) .. (climb and (", " .. climb) or "") }
          elseif self.walls[wi].hp > 0 then
            local d = self:blow(e, "wall")
            e.intent = { act = "hack", wall = wi, dmg = d, climb = canClimb,
                         text = ("Hack the wall %d"):format(d) .. (climb and (", " .. climb) or "") }
          else
            e.intent = { act = "climb", climb = canClimb, text = canClimb and ("Ladders up: " .. climb) or "Held off" }
          end
        end
      end
      local k = 0
      for _, e in ipairs(ground) do
        k = k + 1
        if not e.intent then
          if held and k <= G.board_enemy_reach and R.rangedWeapon(self, e) then
            local t = self:shotTarget(wi)
            local d = self:blow(e, t)
            e.intent = { act = "shoot", target = t, dmg = d, text = ("Shoot %s %d"):format(t.recruit.short or t.name:match("^%S+"), d) }
          elseif held and k == 1 and not front(foot) and not fieldHeld then
            e.intent = { act = "wait", text = "Step up to the foot" }
          else
            e.intent = { act = "wait", text = "Wait in the column" }
          end
        end
      end
    end
  end
end

-- One band carries out its intent. Its blow was fixed when the round began; if its target has fallen it
-- strikes the next in line instead.
function Board:act(e, wi)
  local it = e.intent
  if not it or e.health <= 0 then return end
  if it.act == "fight" or it.act == "shoot" then
    local t = it.target
    if not (t and t.health > 0 and t.wall == wi) then
      t = (it.act == "fight" and t and t.field) and self:unitsIn(wi)[1]
        or (it.act == "shoot" and self:shotTarget(wi)) or self:wallTarget(wi)
    end
    if t then
      self:newBeat()
      local d = (t == it.target) and it.dmg or self:blow(e, t)
      self:emit("strike", { from = e, to = t, ranged = it.act == "shoot", amount = d, edge = self:edge(e, t) and not self:armoured(t) })
      self:hurt(t, d)
    end
  elseif it.act == "hack" then
    local w = self.walls[wi]
    if w.hp > 0 then
      self:newBeat()
      w.hp = math.max(0, w.hp - it.dmg)
      self:emit("wall", { wall = wi, from = e, amount = it.dmg })
      if w.hp <= 0 then
        self:msg(("{warn}The %s is breached.{white} It no longer covers its defenders, and the host can climb it."):format(w.name:lower()))
      end
    end
  end
end

-- Mend a wall between blows: a company on it, not fighting a foothold, shores it up (once a round a wall).
function Board:repair(wi)
  if self.phase ~= "orders" then return false, "only during a wave" end
  local w = self.walls[wi]
  if not w or w.lost then return false, "no wall" end
  if #self:unitsOn(wi) == 0 then return false, "nobody on this wall to mend it" end
  if w.hp >= w.max_hp then return false, "the wall is whole" end
  if self.repaired and self.repaired[wi] then return false, "already mended this round" end
  local cost = self.G.board_repair_cost
  if self.points < cost then return false, "not enough orders" end
  self.points = self.points - cost
  local was = w.hp
  w.hp = math.min(w.max_hp, w.hp + self.G.board_repair)
  self.repaired = self.repaired or {}
  self.repaired[wi] = true
  self:emit("repair", { wall = wi, amount = w.hp - was })
  self:msg(("The %s is shored up (+%d)."):format(w.name:lower(), math.floor(w.hp - was + 0.5)))
  self:plan()
  return true
end

---------------------------------------------------------------------------
-- The assault: resolve one round (bible: Defense mode > A round). Each exchange is its own beat.
-- At each wall, front to back: your archers shoot; companies on the killing ground strike the band crossing it;
-- companies on the walkway strike a band that holds a foothold, or else the band at the foot.
-- Then the host does what it showed; then the ladders go up, and bands step up or cross.
---------------------------------------------------------------------------
function Board:endRound()
  if self.phase ~= "orders" then return false end
  self:plan()
  local advancing = {}
  local G = self.G
  for wi = 1, #self.walls do
    local foes = self:enemiesAt(wi)
    if #foes > 0 then
      local top, foot, ground = self:column(wi)
      -- 1-4 Your companies, one at a time: archers, then the killing ground, then the walk (a band holding a
      --   foothold first; else the band on the ladders). A company with nothing in reach waits, and says why.
      local lead = front(ground)
      local fieldHeld = #self:unitsIn(wi) > 0
      local function short(u) return u.recruit.short or u.name:match("^%S+") end
      local wasOn, wasCrossing = {}, front(ground) -- who stood there before anyone struck, to say why a company waits
      for k = 1, self:ladderCount(wi) do wasOn[k] = self:onLadder(wi, k) end
      for _, u in ipairs(self:unitsOn(wi)) do
        if isRanged(self, u) and u.health > 0 then
          local t, hold = self:archerTarget(wi)
          self:newBeat()
          if t then self:strike(u, t, true)
          else self:emit("idle", { unit = u, text = hold and ("%s's archers hold: their own men are fighting below."):format(short(u))
                                                       or ("%s's archers wait: nothing in range."):format(short(u)) }) end
        end
      end
      -- Melee strikes only what is next to it: on the killing ground the company nearest the enemy; on the walk
      -- the company in the outer place (the ladders rest there), or the company nearest a foothold. Companies
      -- further back cannot reach, and take no turn.
      local fieldFront = self:unitsIn(wi)[1]
      if fieldFront and fieldFront.health > 0 then
        local t = front(ground)
        self:newBeat()
        if t then self:strike(fieldFront, t, false)
        else self:emit("idle", { unit = fieldFront, text = wasCrossing and ("%s waits: the band crossing fell first."):format(short(fieldFront))
                                                          or ("%s waits: nothing is crossing."):format(short(fieldFront)) }) end
      end
      local nearest = self:unitsOn(wi)[1]
      for _, u in ipairs(self:unitsOn(wi)) do
        if not isRanged(self, u) and u.health > 0 then
          local t
          if front(top) then t = u == nearest and front(top) or nil
          elseif u.slot <= self:ladderCount(wi) then t = self:onLadder(wi, u.slot) end
          if t then self:newBeat(); self:strike(u, t, false)
          elseif u.slot <= self:ladderCount(wi) then
            self:newBeat()
            self:emit("idle", { unit = u, text = wasOn[u.slot] and ("%s waits: the band on its ladder fell first."):format(short(u))
                                                  or ("%s waits: no one is on its ladder."):format(short(u)) })
          end
        end
      end
      lead = front(ground)
      -- 5 The host acts: footholds, the band on the killing ground, the foot, then the bowmen behind.
      for _, e in ipairs(top) do self:act(e, wi) end
      if lead and fieldHeld then self:act(lead, wi) end
      for _, e in ipairs(foot) do self:act(e, wi) end
      for _, e in ipairs(ground) do if e ~= lead or not fieldHeld then self:act(e, wi) end end
      -- 6 Moving. A wall with no companies on it is taken: every band at it crosses the next killing ground
      --   (except bands still held on the ground in front of it). At a held wall the ladders of the band at the
      --   foot go up a round nearer, unless the vanguard pushes them off; then the next band steps up to the foot.
      if #self:unitsOn(wi) == 0 then
        for _, e in ipairs(foes) do
          if e.health > 0 and not (fieldHeld and e.stage == "ground") then advancing[#advancing + 1] = e end
        end
      else
        for k = 1, self:ladderCount(wi) do
          local climber = self:onLadder(wi, k)
          if climber and climber.health > 0 and not front(top) then
            self:newBeat()
            local v = self:pusher(wi, k)
            if not v or self:breached(wi) then
              climber.ladder = (climber.ladder or self:climbRounds(wi)) - 1
              if climber.ladder <= 0 then
                climber.stage, climber.ladder, climber.ladderAt = "wall", nil, nil
                self:msg(("{warn}The %s win a foothold on the %s.{white}"):format(self:bandPlural(climber), self.walls[wi].name:lower()))
                self:emit("move", { unit = climber, what = "climb", text = ("The %s %s onto the wall."):format(self:bandPlural(climber), self:size(climber) == 1 and "climbs" or "climb") })
              else
                self:emit("move", { unit = climber, what = "ladder", text = ("The %s's ladders go higher: up in %d."):format(self:bandPlural(climber), climber.ladder) })
              end
            else
              self:emit("idle", { unit = v, what = "push", text = ("%s's men push the ladders off."):format(v.recruit.short or v.name:match("^%S+")) })
            end
          end
        end
        if not fieldHeld then
          for k = 1, self:ladderCount(wi) do
            if not self:onLadder(wi, k) then
              local nextUp = front(select(3, self:column(wi)))
              if nextUp then
                nextUp.stage = "foot"; nextUp.ladder = self:climbRounds(wi); nextUp.ladderAt = k
                self:newBeat()
                self:emit("move", { unit = nextUp, what = "ladder_set", text = ("The %s %s ladders against the wall."):format(self:bandPlural(nextUp), self:size(nextUp) == 1 and "sets" or "set") })
              end
            end
          end
        end
      end
    end
  end
  -- Bands at the keep strike it.
  local atKeep = self:enemiesAt(#self.walls + 1)
  if #atKeep > 0 then self:newBeat() end
  for _, e in ipairs(atKeep) do
    local dmg = e.intent and e.intent.dmg or self:blow(e, "wall")
    self.keep.health = math.max(0, self.keep.health - dmg * self.G.board_keep_pip)
    self:emit("keep", { from = e, amount = dmg })
  end
  local told = {}
  for _, e in ipairs(advancing) do
    e.wall, e.stage, e.ladder, e.ladderAt = e.wall + 1, "ground", nil, nil
    self.deepest = math.max(self.deepest, e.wall)
    if not told[e.wall] then -- one message per wall taken
      told[e.wall] = true
      if e.wall > #self.walls then
        self:msg("{warn}The enemy reaches the keep.{white}")
      else
        self:msg(("{warn}The %s is taken.{white} The enemy crosses the killing ground toward the %s."):format(
          self.walls[e.wall - 1].name:lower(), self.walls[e.wall].name:lower()))
      end
    end
  end
  for _, u in ipairs(self.units) do u.braced, u.blocks = nil, nil end
  for _, u in ipairs(self.roster) do u.braced, u.blocks = nil, nil end
  self:newBeat()
  self:emit("move", { what = #advancing > 0 and "cross" or nil, text = #advancing > 0 and "The host crosses the killing ground." or nil }) -- everyone walks to where they now stand
  if self.keep.health <= 0 then
    self.phase = "lost"
    -- In a run, the prologue or Hunlaf's game there is no retry (main.lua sets inRun): Space goes on.
    self:msg(("{warn}The keep has fallen{white} in wave %d. %s"):format(self.wave,
      self.inRun and "Press Space to go on." or "Press R to try again."))
    self:comment("lost")
    return true
  end
  if not self:checkWaveOver() then self:beginRound() end
  return true
end

-- What the round would bring if it ended now: the board played forward on a copy. Returns, by unit (and
-- band), its HP after; by wall, its health after; the keep's; and the bands that would win a foothold.
local function clone(v, memo)
  if type(v) ~= "table" then return v end
  if memo[v] then return memo[v] end
  local c = {}
  memo[v] = c
  for k, x in pairs(v) do c[clone(k, memo)] = clone(x, memo) end
  return setmetatable(c, getmetatable(v))
end
-- prep(copy, map), if given, is an order given first on the copy (map: a real unit or wall to its copy), so the
-- picture can show what an order would do before it is given; when prep returns false the forecast is nil, why.
-- Besides hp, wall, keep and foothold the result says what each unit does: acts[u] = list of { to = a unit or
-- "wall" or "keep", amount, ranged, now (the order itself, not the round) }; idle[u] = the words of a company
-- that waits; broken[u] = true; blocked[u] = blows turned aside; points = orders left after prep.
function Board:forecast(prep)
  if self.phase ~= "orders" then return nil end
  local memo = { [self.D] = self.D, [self.G] = self.G, [self.def] = self.def }
  for _, t in pairs(self.D) do memo[t] = t end
  local c = clone(self, memo)
  c.events, c.log, c.forecasting, c.commentary = {}, {}, true, nil
  local back = {}
  for real, copy in pairs(memo) do if type(real) == "table" then back[copy] = real end end
  local out = { hp = {}, wall = {}, keep = 0, foothold = {}, fallen = {}, acts = {}, idle = {}, broken = {}, blocked = {} }
  if prep then
    local ok, why = prep(c, memo)
    if not ok then return nil, why end
  end
  out.points = c.points
  local now = #c.events
  if c.phase == "orders" then c:endRound() end
  out.phase = c.phase
  for i, ev in ipairs(c.events) do
    local from = ev.from and back[ev.from]
    local function act(to)
      if not from then return end
      out.acts[from] = out.acts[from] or {}
      table.insert(out.acts[from], { to = to, amount = ev.amount or 0, ranged = ev.ranged, now = i <= now })
    end
    if ev.kind == "strike" then act(back[ev.to] or ev.to)
    elseif ev.kind == "wall" then act("wall")
    elseif ev.kind == "keep" then act("keep")
    elseif ev.kind == "idle" and ev.unit then out.idle[back[ev.unit]] = { text = ev.text, what = ev.what }
    elseif ev.kind == "broken" and ev.unit then out.broken[back[ev.unit]] = true
    elseif ev.kind == "block" and ev.unit then local u = back[ev.unit]; out.blocked[u] = (out.blocked[u] or 0) + 1 end
  end
  out.keep = c.keep.health
  for _, u in ipairs(self.roster) do out.hp[u] = c:hp(memo[u]) end
  for _, e in ipairs(self.enemies) do
    local ce = memo[e]
    out.hp[e] = c:hp(ce)
    if ce.stage == "wall" and e.stage ~= "wall" then out.foothold[e] = true end
  end
  for wi, w in ipairs(self.walls) do out.wall[wi] = math.ceil(memo[w].hp) end
  return out
end

---------------------------------------------------------------------------
-- Fittings (bible: Defense mode > Fittings): one per wall, placed only before a wave.
---------------------------------------------------------------------------
function Board:fittingsFree(id, except)
  local n = 0
  for _, s in ipairs(self.stock) do if s == id then n = n + 1 end end
  for wi, w in ipairs(self.walls) do if wi ~= except and w.fitting and w.fitting.id == id then n = n - 1 end end
  return n
end

-- Before a wave: put the next available fitting on a wall (none, then each kind in turn).
function Board:cycleFitting(wi)
  if self.phase ~= "deploy" then return false, "fittings can only be moved before a wave" end
  local w = self.walls[wi]
  if w.lost then return false, "the host holds that wall" end
  local kinds = U.keys(self.D.fittings)
  table.sort(kinds)
  local start = 0
  for i, id in ipairs(kinds) do if w.fitting and w.fitting.id == id then start = i end end
  for k = start + 1, #kinds do
    if self:fittingsFree(kinds[k], wi) > 0 then
      local def = self.D.fittings[kinds[k]]
      w.fitting = { id = kinds[k], def = def, charges = def.charges or 0 }
      return true
    end
  end
  w.fitting = nil
  return true
end

local FITTING = {}
function FITTING.pour_oil(board, wi, f)
  local t
  for _, e in ipairs(board:enemiesAt(wi)) do if e.stage == "foot" then t = e; break end end
  if not t then return false, "nobody at the foot of this wall" end
  board:msg(("Burning oil pours onto the %s below the %s."):format(board:bandPlural(t), board.walls[wi].name:lower()))
  board:newBeat()
  board:emit("oil", { wall = wi, to = t })
  board:hurt(t, f.def.pips)
  return true
end

function Board:useFitting(wi)
  if self.phase ~= "orders" then return false, "only during a wave" end
  local f = self.walls[wi] and self.walls[wi].fitting
  if not f or not f.def.effect then return false, "nothing here to use" end
  if f.charges <= 0 then return false, "used up for this wave" end
  if self.points < f.def.cost then return false, "not enough orders" end
  local ok, why = FITTING[f.def.effect](self, wi, f)
  if not ok then return false, why end
  self.points = self.points - f.def.cost
  f.charges = f.charges - 1
  if not self:checkWaveOver() then self:plan() end
  return true
end

-- After a wave is beaten: victory, a war event, or the next deployment. Returns true if the wave is over.
function Board:checkWaveOver()
  for _, e in ipairs(self.enemies) do if e.health > 0 then return false end end
  self.enemies = {}
  if self.wave >= self.def.waves then
    self.phase = "won"
    self:msg("{c2}The last wave breaks.{white} The keep stands.")
    self:comment("won")
    return true
  end
  self:msg(("Wave %d is broken."):format(self.wave))
  for _, id in ipairs(U.keys(self.D.war_events)) do
    local ev = self.D.war_events[id]
    if ev.after_wave == self.wave and not (self.events_seen and self.events_seen[id]) then
      if self.events_seen then self.events_seen[id] = true end
      self.event = ev
      self.phase = "event"
      return true
    end
  end
  self.phase = "deploy"
  self:msg("Redeploy freely, then start the next wave.")
  return true
end

---------------------------------------------------------------------------
-- War events (bible: Defense mode > War events)
---------------------------------------------------------------------------
local EFFECT = {}
function EFFECT.msg(b, e) b:msg(e[2]) end
function EFFECT.chance(b, e)
  b:runEffects(b.rng:chance(e[2]) and e[3] or e[4])
end
function EFFECT.weaken_next_wave(b, e) b.next_wave_mult = b.next_wave_mult * (1 - e[2]) end
function EFFECT.unit_loss(b, e)
  for _, u in ipairs(b.units) do
    if u.rid == e[2] then u.health = math.max(1, u.health * (1 - e[3])) end
  end
end

function Board:runEffects(l)
  for _, e in ipairs(l) do EFFECT[e[1]](self, e) end
end

function Board:choose(i)
  if self.phase ~= "event" then return false end
  local ch = self.event.choices[i]
  if not ch then return false end
  self:runEffects(ch.effects)
  self.event = nil
  self.phase = "deploy"
  self:msg("Redeploy freely, then start the next wave.")
  return true
end

-- The wall the fighting has reached: the lowest wall with a living band (#walls + 1 = the keep), or nil.
function Board:frontWall()
  local f
  for _, e in ipairs(self.enemies) do
    if e.health > 0 and (not f or e.wall < f) then f = e.wall end
  end
  return f
end

-- Before a wave: move a fitting from one wall to another, swapping with what is there.
function Board:moveFitting(from, to)
  if self.phase ~= "deploy" then return false, "fittings can only be moved before a wave" end
  local a, b = self.walls[from], self.walls[to]
  if not a or not b or from == to or not a.fitting then return false, "nothing to move" end
  if a.lost or b.lost then return false, "the host holds that wall" end
  a.fitting, b.fitting = b.fitting, a.fitting
  return true
end

-- A short hash of the board, for determinism tests.
function Board:stateHash()
  local parts = { self.wave, self.round, self.rng.calls, string.format("%.3f", self.keep.health) }
  for _, u in ipairs(self.units) do
    parts[#parts + 1] = ("%s@%d.%d%s:%.3f"):format(u.rid, u.wall, u.slot, u.field and "f" or "", u.health)
  end
  for _, e in ipairs(self.enemies) do
    parts[#parts + 1] = ("%s@%d%s:%.3f%s"):format(e.kind, e.wall, e.stage, e.health, e.champion or "")
  end
  return table.concat(parts, "|")
end

return Board

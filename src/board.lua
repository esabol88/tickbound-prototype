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
  b.next_wave_mult = 1
  b.stock = opts.fittings or b.def.fittings or {}
  for _, id in ipairs(b.stock) do
    if not b.D.fittings[id] then error(("Board %s: unknown fitting '%s'"):format(b.def.name, id), 0) end
  end
  b.phase = "deploy" -- deploy | orders | event | won | lost
  if opts.units then
    for _, g in ipairs(opts.units) do
      local u = b:newUnit(g.rid)
      u.health, u.gear, u.drill = g.health, g.gear, g.drill
      b:placeOrFirstFree(u, g.wall, g.slot, g.field)
    end
  else
    for _, g in ipairs(b.def.garrison) do
      local u = b:newUnit(g[1])
      b:place(u, g[2], g[3], g[4] == "field")
    end
  end
  b:msg("Deploy your companies and place your fittings, then start the first wave.")
  return b
end

function Board:msg(text)
  self.log[#self.log + 1] = text
  if #self.log > 200 then table.remove(self.log, 1) end
end

-- Events exist only for the picture. Each carries the beat it belongs to: one exchange the renderer
-- shows on its own (a volley, a clash, oil, the keep struck, the bands moving).
function Board:emit(kind, data)
  data.kind, data.beat = kind, self.beat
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
  return top, foot, ground
end

-- Every place a company can stand, in order along the pass from the plain to the keep: wall 1's slots from
-- its outer end, the killing ground in front of wall 2, wall 2's slots, and so on. Archers never stand on
-- open ground, so for an archer company the killing grounds are left out.
function Board:places(u)
  local out = {}
  local archers = u and isRanged(self, u)
  for wi, w in ipairs(self.walls) do
    if w.lost then goto continue end
    if w.field and not archers then
      for s = 1, w.field.size do out[#out + 1] = { wall = wi, slot = s, field = true } end
    end
    for s = 1, w.size do out[#out + 1] = { wall = wi, slot = s, field = false } end
    ::continue::
  end
  return out
end

local function placeIndex(places, wall, slot, field)
  for i, p in ipairs(places) do
    if p.wall == wall and p.slot == slot and p.field == (field or false) then return i end
  end
end

---------------------------------------------------------------------------
-- One strike: the combat pipeline's roll, scale and armour steps (bible: Combat), times the unit's
-- weight (health / board_strength_health). Dodge becomes a damage cut. No poise or statuses here.
---------------------------------------------------------------------------
function Board:strikeDamage(att, tgt, w, mult)
  local G = self.G
  local weight = att.health / G.board_strength_health
  local p = C.roll(self, w.phys or 0, w.variance or 0) * R.curve(G, R.stat(att, w.category == "ranged" and "ranged" or "melee"))
  local m = C.roll(self, w.mag or 0, w.variance or 0) * R.curve(G, R.stat(att, "magic"))
  local pd, md = 0, 0
  if tgt then pd, md = R.defence(self, tgt) end
  local function cut(x, def)
    if def >= 100 then return 0 end
    return x * (1 - G.armour_max_cut * math.min(def, G.armour_max_def) / G.armour_max_def)
  end
  local dmg = (cut(p, pd) + cut(m, md)) * weight * (mult or 1)
  if att.champion then dmg = dmg * (1 + G.board_champion_bonus) end
  -- Gear forged between sieges (data/gear.lua).
  if att.drill then dmg = dmg * (1 + G.run_drill_bonus * att.drill) end -- days of drill (the drill yard)
  if att.gear and att.gear.weapon then dmg = dmg * (1 + (self.D.gear[att.gear.weapon].strike or 0)) end
  if tgt and tgt.gear and tgt.gear.armour then dmg = dmg * (1 - (self.D.gear[tgt.gear.armour].guard or 0)) end
  if tgt then dmg = dmg * (1 - R.dodge(self, tgt)) end
  if tgt and tgt.side == "ally" and not tgt.field then
    if self.shielded and self.shielded[tgt.wall] then dmg = dmg * 0.5 end
    -- The wall covers its defenders from anything below it. Companies on open ground have no cover.
    if att.side == "enemy" and att.stage ~= "wall" and not self:breached(tgt.wall) then dmg = dmg * G.board_wall_cover end
  end
  return dmg
end

function Board:hurt(u, amount)
  amount = math.max(0, amount)
  u.health = u.health - amount
  self:emit("hit", { unit = u, amount = math.floor(amount + 0.5) })
  if u.health <= 0 then
    u.health = 0
    if u.side == "ally" then
      self:holder(u.wall, u.field).slots[u.slot] = nil
      for k = #self.units, 1, -1 do if self.units[k] == u then table.remove(self.units, k) end end
      self:msg(("{warn}%s's %s is destroyed.{white} %s falls with them."):format(u.name, u.def.name, u.name))
    else
      self:msg(("The %s are destroyed."):format(Board.plural(u.def.name, u.count)))
      if u.champion then self:msg(("{c2}%s, their champion, falls.{white}"):format(u.champion)) end
    end
  end
end

function Board:strike(att, tgt, w, mult)
  self:emit("strike", { from = att, to = tgt, ranged = w.category == "ranged" }) -- for the picture only
  self:hurt(tgt, self:strikeDamage(att, tgt, w, mult))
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
  if #self:unitsIn(wi) > 0 and ground[1] then
    return front(top) or front(foot) or ground[2], not (front(top) or front(foot) or ground[2])
  end
  return top[1] or foot[1] or ground[1], false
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
  end
  self:beginRound()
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
  self.points = self.G.board_order_points
  self.shielded = {}
  for _, u in ipairs(self.units) do u.used, u.moved = false, false end
  self.phase = "orders"
end

---------------------------------------------------------------------------
-- Orders (bible: Defense mode > Orders)
---------------------------------------------------------------------------
function Board:moveCost()
  return self.phase == "deploy" and 0 or self.G.board_move_cost
end

-- Before a wave a company may go to any slot, swapping with the company there. During a wave it may step
-- once a round to the slot next to it along the pass, for an order; if a company stands there, the two
-- swap places, and neither may move again that round.
function Board:move(u, wall, slot, field)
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
  local cost = self:moveCost()
  if self.points < cost then return false, "not enough orders" end
  self.points = self.points - cost
  local fromWall, fromSlot, fromField = u.wall, u.slot, u.field
  self:place(u, wall, slot, field)
  if other then other.wall = nil; self:place(other, fromWall, fromSlot, fromField) end
  if self.phase == "orders" then u.moved = true; if other then other.moved = true end end
  return true
end

local ABILITY = {}

function ABILITY.volley(board, u)
  local w = R.rangedWeapon(board, u)
  local t = not u.field and board:archerTarget(u.wall)
  if not w or not t then return false, "no enemy in reach" end
  board:msg(("%s's archers loose an extra volley at the %s."):format(u.name, board:bandPlural(t)))
  board:newBeat()
  board:strike(u, t, w)
  return true
end

function ABILITY.shield_wall(board, u)
  if u.field then return false, "only on a wall" end
  board.shielded[u.wall] = true
  board:msg(("%s locks shields: the %s takes half damage this round."):format(u.name, board.walls[u.wall].name:lower()))
  return true
end

function Board:useAbility(u)
  if self.phase ~= "orders" then return false, "only during a wave" end
  local id = u.recruit.ability
  if not id then return false, "no ability" end
  local ab = self.D.abilities[id]
  if u.used then return false, "already used this round" end
  if self.points < ab.cost then return false, "not enough orders" end
  local ok, why = ABILITY[ab.effect](self, u)
  if not ok then return false, why end
  self.points = self.points - ab.cost
  u.used = true
  self:checkWaveOver()
  return true
end

---------------------------------------------------------------------------
-- The assault: resolve one round (bible: Defense mode > A round). Each exchange is its own beat.
---------------------------------------------------------------------------
function Board:endRound()
  if self.phase ~= "orders" then return false end
  local advancing = {}
  local G = self.G
  for wi = 1, #self.walls do
    local foes = self:enemiesAt(wi)
    if #foes > 0 then
      local top, foot, ground = self:column(wi)
      -- 1 Archers on this wall shoot, one volley each.
      local held = false
      for _, u in ipairs(self:unitsOn(wi)) do
        if isRanged(self, u) and u.health > 0 then
          local t, hold = self:archerTarget(wi)
          if t then self:newBeat(); self:strike(u, t, R.rangedWeapon(self, u))
          elseif hold then held = true end
        end
      end
      if held then
        self:msg(("The archers on the %s hold their fire: their own men are fighting below."):format(self.walls[wi].name:lower()))
      end
      -- 2 The killing ground: companies standing on it meet the front band crossing it, hand to hand. The
      --   ground is narrow, so the bands behind wait their turn.
      local lead = front(ground)
      local fieldHeld = #self:unitsIn(wi) > 0
      if fieldHeld and lead then
        self:newBeat()
        for _, u in ipairs(self:unitsIn(wi)) do
          if lead.health > 0 and u.health > 0 then self:strike(u, lead, R.weapon(self, u)) end
        end
        local alive = self:unitsIn(wi)
        if lead.health > 0 and #alive > 0 then self:strike(lead, alive[1], R.weapon(self, lead)) end
      end
      -- 3 The walkway: companies fight the band that holds a foothold.
      if front(top) then
        self:newBeat()
        for _, u in ipairs(self:unitsOn(wi)) do
          local t = front(top)
          if t and u.health > 0 and not isRanged(self, u) then self:strike(u, t, R.weapon(self, u)) end
        end
        for _, e in ipairs(top) do
          local alive = self:unitsOn(wi)
          if e.health > 0 and #alive > 0 then
            local t
            for _, u in ipairs(alive) do if not isRanged(self, u) then t = u; break end end
            self:strike(e, t or alive[1], R.weapon(self, e))
          end
        end
      end
      -- 4 The foot of the wall. The vanguard fights the band there down at its ladders; the band throws up at the
      --   vanguard (bowmen shoot it) and hacks at the wall.
      local atFoot = front(foot)
      if atFoot then
        local v = self:vanguard(wi)
        self:newBeat()
        if v then
          self:strike(v, atFoot, isRanged(self, v) and R.rangedWeapon(self, v) or R.weapon(self, v))
          if atFoot.health > 0 then
            local rw = R.rangedWeapon(self, atFoot)
            if rw then self:strike(atFoot, v, rw) else self:strike(atFoot, v, R.weapon(self, atFoot), G.board_throw) end
          end
        end
        local w = self.walls[wi]
        if atFoot.health > 0 and w.hp > 0 and not R.rangedWeapon(self, atFoot) then
          local dmg = self:strikeDamage(atFoot, nil, R.weapon(self, atFoot)) * G.board_wall_damage
          w.hp = math.max(0, w.hp - dmg)
          self:emit("wall", { wall = wi, from = atFoot, amount = math.floor(dmg + 0.5) })
          if w.hp <= 0 then
            self:msg(("{warn}The %s is breached.{white} It no longer covers its defenders, and the host can climb it."):format(w.name:lower()))
          end
        end
      end
      -- 5 Bowmen near the head of the column shoot the wall's defenders (the vanguard first), who have the
      --   wall's cover. Only the first few bands in the column are in reach.
      local engaged = fieldHeld and lead
      local reach = G.board_enemy_reach
      for i, e in ipairs(ground) do
        if i > reach then break end
        local rw = R.rangedWeapon(self, e)
        local alive = self:unitsOn(wi)
        if rw and e.health > 0 and not (engaged and e == lead) and #alive > 0 then
          self:newBeat()
          self:strike(e, self:vanguard(wi) or self.rng:pick(alive), rw)
        end
      end
      -- 6 Moving. A wall with no companies on it is taken: every band at it crosses the next killing ground
      --   (except bands still held on the ground in front of it). At a held wall the band at the foot may climb
      --   (only with no vanguard to stop it, or through a breach), and the next band in the column steps up
      --   to the foot when it is free.
      if #self:unitsOn(wi) == 0 then
        for _, e in ipairs(foes) do
          if e.health > 0 and not (fieldHeld and e.stage == "ground") then advancing[#advancing + 1] = e end
        end
      else
        local climber = front(foot)
        if climber and not front(top) and (not self:vanguard(wi) or self:breached(wi))
           and self.rng:chance(self:climbChance(wi)) then
          climber.stage = "wall"
          self:msg(("{warn}The %s win a foothold on the %s.{white}"):format(self:bandPlural(climber), self.walls[wi].name:lower()))
        end
        if not front(foot) and not fieldHeld then
          local nextUp = front(ground)
          if nextUp then nextUp.stage = "foot" end
        end
      end
    end
  end
  -- Bands at the keep strike it.
  local atKeep = self:enemiesAt(#self.walls + 1)
  if #atKeep > 0 then self:newBeat() end
  for _, e in ipairs(atKeep) do
    local dmg = self:strikeDamage(e, nil, R.rangedWeapon(self, e) or R.weapon(self, e))
    self.keep.health = math.max(0, self.keep.health - dmg)
    self:emit("keep", { from = e, amount = math.floor(dmg + 0.5) })
  end
  local told = {}
  for _, e in ipairs(advancing) do
    e.wall, e.stage = e.wall + 1, "ground"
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
  self:newBeat()
  self:emit("move", {}) -- everyone walks to where they now stand
  if self.keep.health <= 0 then
    self.phase = "lost"
    self:msg(("{warn}The keep has fallen{white} in wave %d. Press R to try again."):format(self.wave))
    return true
  end
  if not self:checkWaveOver() then self:beginRound() end
  return true
end

---------------------------------------------------------------------------
-- Fittings (bible: Defense mode > Fittings): one per wall, placed only before a wave.
---------------------------------------------------------------------------
function Board:climbChance(wi)
  local f = self.walls[wi] and self.walls[wi].fitting
  return self.G.board_climb_chance * (f and f.def.climb_mult or 1)
end

-- How many of a fitting are in stock and not placed on another wall than `except`.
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
  board:hurt(t, f.def.damage)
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
  self:checkWaveOver()
  return true
end

-- After a wave is beaten: victory, a war event, or the next deployment. Returns true if the wave is over.
function Board:checkWaveOver()
  for _, e in ipairs(self.enemies) do if e.health > 0 then return false end end
  self.enemies = {}
  if self.wave >= self.def.waves then
    self.phase = "won"
    self:msg("{c2}The last wave breaks.{white} The keep stands.")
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

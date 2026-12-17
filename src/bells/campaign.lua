-- The Three Bells siege in the campaign (SCYLD-Siege-Handoff.zip; src/bells/rules.lua, src/bells/board.lua): what a
-- run puts on the walls, how a finished siege changes the run, and how a siege saved part-way is read back.
-- Headless (no love.*), so the tests can drive it.
--
-- Roster: the prototype's heroes by their short keys, mapped to this game's recruits. Only recruits in the
-- fortress and alive take the field; Hrefna and Beorn come with recruiting them (the prototype's sella and bram
-- unlocks). The prototype's surgeon (d) and Halvar (k) are no one in this game, so they appear only in the
-- reference fixture. Recruits without a hero here (Freawyn, Brand, Eormen, Eadburh) sit the siege out: giving
-- them a hero is a proposal for Erik (SIEGE-NOTES.md), not part of this port.
--
-- Unlocks the fortress has no counterpart for yet (stair, flood, firelit, knocked) are off. A fixture
-- (main.lua --bells-fixture) can turn any of them on, or seat the prototype's own roster, for testing.
local W = require("src.bells.rules")
local U = require("src.util")

local M = {}
M.HERO = { aldo = "g", tam = "o", hesk = "e", sella = "f", cuthred = "c", bram = "m" }
M.UNLOCKS = { "sella", "bram", "stair", "flood", "firelit", "knocked" }
M.VERSION = 1 -- run.battleVersion: the shape of a saved siege

-- fixture: nil, or { reference = true (the prototype's roster, every hero), stair = true, ... }
local function fixtureFlags(fixture)
  local f = {}
  for _, k in ipairs(M.UNLOCKS) do if fixture and fixture[k] then f[k] = true end end
  return f
end

-- Where each hero stands: the prototype's formation (walls 1 and 2), moved up to the first wall still standing.
-- A post off the narrower walls, or taken, gives way to the nearest free post on that wall, then the next wall.
local function place(front, wanted, taken)
  local function free(w, l) return W.valid(w, l) and not taken[w .. "/" .. l] end
  local w0 = math.min(6, wanted[2] + front - 1)
  for w = w0, 6 do
    for i = 0, 5 do
      for _, l in ipairs({ wanted[3] - i, wanted[3] + i }) do
        if free(w, l) then return w, l end
      end
    end
  end
  for w = w0 - 1, front, -1 do
    for l = 1, 6 do if free(w, l) then return w, l end end
  end
end

return function(Run)
  Run.Bells = M

  -- A new siege for this run: the first standing wall, the heroes who are here, the unlocks earned.
  function Run:bellsState(fixture)
    for _, r in ipairs(self.recruits) do if r.task then self:comeHome(r, false) end end
    local flags = fixtureFlags(fixture)
    local front = math.min(6, (self.lost or 0) + 1)
    local present = {}
    for _, r in ipairs(self.recruits) do
      local t = M.HERO[r.rid]
      if t then present[t] = r.rid end
    end
    if present.f then flags.sella = true end
    if present.m then flags.bram = true end
    local form, taken = {}, {}
    for _, v in ipairs(W.form) do
      local t = v[1]
      local rid = present[t]
      local seat = rid or (fixture and fixture.reference)
      if t == "f" and not flags.sella then seat = false end
      if t == "m" and not flags.bram then seat = false end
      if seat then
        local w, l = place(front, v, taken)
        if w then taken[w .. "/" .. l] = true; form[#form + 1] = { t, w, l, rid } end
      end
    end
    flags.front, flags.form = front, form
    local s = W.new(flags)
    self.battleVersion = M.VERSION
    return s
  end

  -- A finished siege, applied once (main.lua clears run.battle in the same step). Translates the board's result:
  -- the fallen heroes die with their recruits; the walls lost are front - 1 in all, and only the newly lost
  -- ones change the run; "Lost" (the host past the last wall) loses the campaign; "Dawn" and "The captain fell"
  -- (the enemy leader killed: the defenders win) end the siege held. Survivors keep their strength: how a
  -- hero's wounds carry over between sieges is Erik's to decide (SIEGE-NOTES.md).
  function Run:afterBells(s)
    local alive = {}
    for _, r in ipairs(self.recruits) do
      local dead = false
      for _, u in ipairs(s.heroes or {}) do
        if u.rid == r.rid and (u.h or 0) <= 0 then dead = true end
      end
      if dead then
        self:msg(("{warn}%s did not survive the siege.{white}"):format(r.recruit.name))
        self.fallen[#self.fallen + 1] = { name = r.recruit.name, title = r.recruit.title, siege = self.siege, day = self.day }
      else
        alive[#alive + 1] = r
      end
    end
    self.recruits = alive
    self.lastBells = { outcome = s.outcome, front = s.front, kills = s.kills, dead = U.copy(s.dead or {}), siege = self.siege }
    self:closeSiege(math.min(7, s.front or 1), s.outcome == "Lost")
  end

  -- A siege read back from a save: fill anything missing with safe defaults, drop what this game cannot place,
  -- and line the host's lanes up with the wall again. Returns the siege, or nil if there is nothing to keep.
  function Run.migrateBattle(b, run)
    if type(b) ~= "table" then return nil end
    local version = run and run.battleVersion or 0
    if version > M.VERSION then return nil end -- from a newer game: start the siege afresh
    local front = math.max(tonumber(b.front) or 1, run and (run.lost or 0) + 1 or 1)
    local s = { front = front, turn = math.max(1, math.min(#W.waves, tonumber(b.turn) or 1)), heroes = {}, foes = {},
                dead = {}, kills = tonumber(b.kills) or 0, outcome = b.outcome,
                stair = b.stair, flood = b.flood, release = b.release, fire = b.fire, bell = b.bell }
    for _, u in ipairs(type(b.heroes) == "table" and b.heroes or {}) do
      if type(u) == "table" and W.book[u.t] and tonumber(u.w) and tonumber(u.l) then
        s.heroes[#s.heroes + 1] = { t = u.t, w = u.w, l = u.l, h = math.max(0, math.min(W.book[u.t][4], tonumber(u.h) or W.book[u.t][4])),
                                    limit = tonumber(u.limit) or 1, moved = u.moved or nil, rid = u.rid }
      end
    end
    for l = 1, 6 do
      local v = type(b.foes) == "table" and (b.foes[l] or b.foes[tostring(l)])
      if type(v) == "table" and W.book[v.t] and (tonumber(v.h) or 0) > 0 then
        s.foes[l] = { t = v.t, w = s.front, l = l, h = math.min(W.book[v.t][4], tonumber(v.h)), limit = 1 }
      end
    end
    for _, t in ipairs(type(b.dead) == "table" and b.dead or {}) do
      if W.book[t] then s.dead[#s.dead + 1] = t end
    end
    if #s.heroes == 0 then return nil end
    if not s.outcome then
      W.align(s)
      if next(s.foes) == nil then W.reinforce(s) end -- a save without the host's ranks: the wave for this round
    end
    return s
  end
end

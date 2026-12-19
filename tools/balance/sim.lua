-- Balance simulator: the real rules (src/bells/rules.lua), a greedy player, compact results.
local W = require("src.bells.rules")
local book = W.book
local S = {}

local function score(s, base)
  local v = 0
  if s.outcome == "Lost" then v = v - 3000 elseif s.outcome then v = v + 500 end
  v = v - 400 * (#s.dead - #base.dead) - 250 * (s.front - base.front)
  for _, u in ipairs(s.heroes) do if u.h > 0 then v = v + 3 * u.h end end
  for l = 1, 6 do local f = s.foes[l]; if f and f.h > 0 then v = v - f.h end end
  return v + 15 * (s.kills - base.kills)
end
S.score = score

-- every legal single move: each living hero to each post it may take
local function moves(s)
  local out = {}
  for i, u in ipairs(s.heroes) do if u.h > 0 then
    for w = s.front, 6 do local sp = W.span[w]
      for l = sp[1], sp[2] do if W.legal(s, u, w, l) then out[#out + 1] = { i, w, l } end end
    end
  end end
  return out
end

-- greedy: up to k moves a round, each the best single improvement by a one-round look-ahead
function S.plan(s, k)
  for _ = 1, k do
    local best, bm = score(W.resolve(s, true), s), nil
    for _, m in ipairs(moves(s)) do
      local t = W.copy(s); W.move(t, t.heroes[m[1]], m[2], m[3])
      local v = score(W.resolve(t, true), s)
      if v > best + 0.5 then best, bm = v, m end
    end
    if not bm then break end
    W.move(s, s.heroes[bm[1]], bm[2], bm[3])
  end
end

-- one siege: form = { {t,w,l}, ... }; returns the end state
function S.siege(form, night, k, pattern)
  local s = W.new({ form = form, noReserve = true, pattern = pattern or 0 })
  if night then s.night = night; s.rounds = #W.nights[night]; s.foes = {}; s.turn = 1
    -- (rebuild the first wave for the night's own waves)
    local r = W.new({ night = night, sella = true, bram = true, pattern = pattern or 0 })
    s.foes = r.foes; s.rounds = r.rounds; s.night = night; s.keep = nil
  end
  local guard = 0
  while not s.outcome and guard < 20 do
    guard = guard + 1
    if k > 0 then S.plan(s, k) end
    s = W.resolve(s, true)
  end
  return s
end
return S

-- The one seeded generator for all gameplay randomness (law 8: deterministic).
-- Park-Miller minimal standard generator: exact in double-precision arithmetic, so it gives
-- the same sequence in LuaJIT, Lua 5.1 and Lua 5.4.
-- Cosmetic randomness (particles, sound pitch) must NOT use this generator.
local RNG = {}
RNG.__index = RNG

function RNG.new(seed)
  seed = math.floor(seed or 1) % 2147483646
  return setmetatable({ s = seed + 1, calls = 0 }, RNG)
end

function RNG:next()
  self.s = (self.s * 16807) % 2147483647
  self.calls = self.calls + 1
  return self.s
end

-- Uniform in [0, 1).
function RNG:float() return (self:next() - 1) / 2147483646 end

-- Uniform integer in [a, b].
function RNG:int(a, b)
  if b < a then a, b = b, a end
  return a + math.floor(self:float() * (b - a + 1))
end

function RNG:chance(p) return self:float() < p end

function RNG:pick(t)
  if #t == 0 then return nil end
  return t[self:int(1, #t)]
end

function RNG:shuffle(t)
  for i = #t, 2, -1 do
    local j = self:int(1, i)
    t[i], t[j] = t[j], t[i]
  end
  return t
end

return RNG

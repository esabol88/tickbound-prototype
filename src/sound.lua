-- A tiny sfxr-style synth (bible: Audio direction). Each data/sounds.lua entry is rendered once at load.
local Sound = {}
Sound.__index = Sound

local RATE = 22050

local function render(p)
  local n = math.floor(p.dur * RATE)
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  local phase, freq = 0, p.freq
  local hold, holdPhase = 0, 1
  local duty = p.duty or 0.5
  for i = 0, n - 1 do
    local t = i / RATE
    freq = math.max(20, p.freq + p.slide * t)
    phase = phase + freq / RATE
    local v
    if p.wave == "square" then v = (phase % 1) < duty and 1 or -1
    elseif p.wave == "saw" then v = 2 * (phase % 1) - 1
    elseif p.wave == "sine" then v = math.sin(phase * 2 * math.pi)
    else
      if phase - holdPhase >= 0 then holdPhase = math.floor(phase) + 1; hold = love.math.random() * 2 - 1 end
      v = hold
    end
    local env = t < p.attack and t / p.attack or 1 - (t - p.attack) / math.max(0.001, p.dur - p.attack)
    sd:setSample(i, v * env * p.vol)
  end
  return sd
end

function Sound.new(defs)
  local self = setmetatable({ sources = {}, volume = 1, muted = false }, Sound)
  for name, p in pairs(defs) do
    local ok, sd = pcall(render, p)
    if ok then self.sources[name] = love.audio.newSource(sd, "static") end
  end
  return self
end

-- Volume falls with distance from the player; pitch varies a little (cosmetic randomness).
function Sound:play(name, dist, volume)
  if self.muted then return end
  local src = self.sources[name]
  if not src then return end
  dist = dist or 0
  if dist > 12 then return end
  local s = src:clone()
  s:setVolume(self.volume * (volume or 1) * math.max(0.15, 1 - dist / 12))
  s:setPitch(0.94 + love.math.random() * 0.12)
  s:play()
end

return Sound

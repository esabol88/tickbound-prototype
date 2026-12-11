-- A tiny sfxr-style synth (bible: Audio direction). Each data/sounds.lua entry is rendered once at load.
--
-- An entry is either one voice (the fields below) or `layers = { voice, ... }`, mixed together. A voice:
--   wave    square | saw | sine | noise
--   freq    Hz (for noise: how often the value changes, unless lp or hp is set, which make it white noise)
--   slide   Hz per second;  dur, attack, delay (seconds; delay starts the voice later within the sound)
--   vol     0..1;  duty (square);  decay (exponential fall per second after the attack; else a straight fade)
--   lp, hp  one-pole low-pass and high-pass cutoffs in Hz;  vib = { Hz, depth in Hz }
--   trem    { Hz, depth 0..1 }: the loudness swells and falls (gusts of wind)
-- Other fields of an entry:
--   variants  render it this many times (noise differs each time) and pick one at random when played
--   file / files  a sound file (or several), used instead of the synth when present
--   bus       "fx" (default) or "amb";  loop  loops it (ambience);  max  copies playing at once (default 6)
--   pitch     { low, high } random pitch range (default { 0.94, 1.06 })
local Sound = {}
Sound.__index = Sound

local RATE = 22050

local function voice(sd, n, p, total)
  local start = math.floor((p.delay or 0) * RATE)
  local len = math.min(math.floor(p.dur * RATE), total - start)
  local phase = 0
  local hold, holdPhase = 0, 1
  local duty = p.duty or 0.5
  local white = p.wave == "noise" and (p.lp or p.hp)
  local aLp = p.lp and (1 - math.exp(-2 * math.pi * p.lp / RATE))
  local aHp = p.hp and (1 - math.exp(-2 * math.pi * p.hp / RATE))
  local lpv, hpv = 0, 0
  local vib = p.vib
  for i = 0, len - 1 do
    local t = i / RATE
    local freq = math.max(20, p.freq + (p.slide or 0) * t)
    if vib then freq = freq + vib[2] * math.sin(2 * math.pi * vib[1] * t) end
    phase = phase + freq / RATE
    local v
    if p.wave == "square" then v = (phase % 1) < duty and 1 or -1
    elseif p.wave == "saw" then v = 2 * (phase % 1) - 1
    elseif p.wave == "sine" then v = math.sin(phase * 2 * math.pi)
    elseif white then v = love.math.random() * 2 - 1
    else
      if phase - holdPhase >= 0 then holdPhase = math.floor(phase) + 1; hold = love.math.random() * 2 - 1 end
      v = hold
    end
    if aLp then lpv = lpv + aLp * (v - lpv); v = lpv end
    if aHp then hpv = hpv + aHp * (v - hpv); v = v - hpv end
    local a = p.attack or 0.002
    local env
    if t < a then env = t / a
    elseif p.decay then env = math.exp(-p.decay * (t - a))
    else env = 1 - (t - a) / math.max(0.001, p.dur - a) end
    if p.trem then env = env * (1 - p.trem[2] * (0.5 + 0.5 * math.sin(2 * math.pi * p.trem[1] * t))) end
    local tail = (p.dur - t) / 0.004 -- a few milliseconds of fade so nothing ends in a click
    if tail < 1 then env = env * math.max(0, tail) end
    local k = start + i
    sd:setSample(k, sd:getSample(k) + v * env * (p.vol or 0.3))
  end
end

local function render(def)
  local layers = def.layers or { def }
  local total = 0
  for _, l in ipairs(layers) do total = math.max(total, (l.delay or 0) + l.dur) end
  local n = math.max(1, math.floor(total * RATE))
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  for _, l in ipairs(layers) do voice(sd, n, l, n) end
  for i = 0, n - 1 do -- keep the mix inside full scale
    local v = sd:getSample(i)
    if v > 1 then sd:setSample(i, 1) elseif v < -1 then sd:setSample(i, -1) end
  end
  if def.loop then -- fold the last half second over the start, so the loop has no seam
    local f = math.min(math.floor(0.5 * RATE), math.floor(n / 4))
    local out = love.sound.newSoundData(n - f, RATE, 16, 1)
    for i = 0, n - f - 1 do
      local v = sd:getSample(i)
      if i < f then local w = i / f; v = v * w + sd:getSample(n - f + i) * (1 - w) end
      out:setSample(i, v)
    end
    sd = out
  end
  return sd
end

local function fileSources(def)
  local list = {}
  for _, path in ipairs(def.files or { def.file }) do
    if love.filesystem.getInfo(path) then
      local ok, src = pcall(love.audio.newSource, path, "static")
      if ok then list[#list + 1] = src end
    end
  end
  return #list > 0 and list or nil
end

function Sound.new(defs)
  local self = setmetatable({ sources = {}, defs = defs, live = {}, volume = 1, muted = false,
    bus = { fx = 1, amb = 1, music = 0.55 }, amb = {}, failed = {}, tracks = {} }, Sound)
  for name, def in pairs(defs) do
    local list = (def.file or def.files) and fileSources(def)
    if not list then
      list = {}
      for _ = 1, def.variants or 1 do
        local ok, sd = pcall(render, def)
        if ok then list[#list + 1] = love.audio.newSource(sd, "static")
        else self.failed[name] = sd; print("sound " .. name .. ": " .. tostring(sd)) end
      end
    end
    if #list > 0 then self.sources[name] = list end
  end
  return self
end

-- F5 cycles: everything, effects without the ambience, silence.
function Sound:cycleMode()
  self.mode = ((self.mode or 0) + 1) % 3
  self.muted = self.mode == 2
  self.bus.amb = self.mode == 0 and 1 or 0
  self.bus.music = self.mode == 0 and 0.55 or 0
  if self.muted then love.audio.stop(); self.live, self.amb, self.tracks = {}, {}, {} end
  return ({ "Sound on.", "Sound effects only.", "Sound off." })[self.mode + 1]
end

-- Volume falls with distance from the player; pitch varies a little (cosmetic randomness).
-- pitch, if given, scales the random pitch.
function Sound:play(name, dist, volume, pitch)
  if self.muted then return end
  local list = self.sources[name]
  if not list then return end
  dist = dist or 0
  if dist > 12 then return end
  local def = self.defs[name] or {}
  local live = self.live[name] or {}
  for i = #live, 1, -1 do if not live[i]:isPlaying() then table.remove(live, i) end end
  if #live >= (def.max or 6) then live[1]:stop(); table.remove(live, 1) end
  self.live[name] = live
  local s = list[love.math.random(#list)]:clone()
  s:setVolume(self.volume * self.bus[def.bus or "fx"] * (volume or 1) * math.max(0.15, 1 - dist / 12))
  local pr = def.pitch or { 0.94, 1.06 }
  s:setPitch((pitch or 1) * (pr[1] + love.math.random() * (pr[2] - pr[1])))
  s:play()
  live[#live + 1] = s
end

-- A looping sound held at a level (0 stops it). The level eases there over a second or so (update).
function Sound:ambience(name, level)
  local a = self.amb[name]
  if not a then
    if level <= 0 or self.muted or not self.sources[name] then return end
    local s = self.sources[name][1]:clone()
    s:setLooping(true); s:setVolume(0); s:play()
    a = { src = s, level = 0 }
    self.amb[name] = a
  end
  a.goal = level
end

-- The music (tools/audio.py renders audio/music/<name>.ogg): one track for each setting. Changing it fades
-- the old one out and the new one in, over two seconds or so (update). nil: silence.
function Sound:music(name)
  if name == self.track then return end
  self.track = name
  for n, m in pairs(self.tracks) do if n ~= name then m.goal = 0 end end
  if not name or self.muted then return end
  local m = self.tracks[name]
  if not m then
    local path = "audio/music/" .. name .. ".ogg"
    if not love.filesystem.getInfo(path) then return end
    local ok, src = pcall(love.audio.newSource, path, "stream")
    if not ok then return end
    src:setLooping(true); src:setVolume(0); src:play()
    m = { src = src, level = 0 }
    self.tracks[name] = m
  end
  m.goal = 1
end

function Sound:update()
  for name, m in pairs(self.tracks) do
    m.level = m.level + ((m.goal or 0) - m.level) * 0.02
    m.src:setVolume(self.volume * self.bus.music * m.level)
    if (m.goal or 0) <= 0 and m.level < 0.01 then m.src:stop(); self.tracks[name] = nil end
  end
  for name, a in pairs(self.amb) do
    a.level = a.level + ((a.goal or 0) - a.level) * 0.03
    local def = self.defs[name] or {}
    a.src:setVolume(self.volume * self.bus[def.bus or "amb"] * a.level)
    if (a.goal or 0) <= 0 and a.level < 0.01 then a.src:stop(); self.amb[name] = nil end
  end
end

return Sound

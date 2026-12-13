-- Music (bible: Audio direction): the owner's tracks in art/music, streamed. One plays at a time; a new one
-- fades the old one out. Ascent plays under the opening cutscene (src/intro.lua) and runs straight on into
-- Title Loop, which loops for as long as the start menu is up. Starting a game fades the music out.
-- F5's sound modes (src/sound.lua): music plays only in the first ("Sound on").
local Music = { volume = 0.8, playing = {}, current = nil }

local TRACKS = {
  ascent = { file = "art/music/ascent.ogg" },
  title = { file = "art/music/title_loop.ogg", loop = true },
}

local function source(name)
  local t = TRACKS[name]
  if not t then return nil end
  if not t.src then
    if not love.filesystem.getInfo(t.file) then return nil end
    t.src = love.audio.newSource(t.file, "stream")
    t.src:setLooping(t.loop or false)
  end
  return t.src
end

function Music.enabled() return not Music.sound or (Music.sound.mode or 0) == 0 end

-- Play a track from its start (or keep it going if it already is), fading in over `fade` seconds.
function Music.play(name, fade)
  if Music.current == name and Music.playing[name] and Music.playing[name].target > 0 then return end
  for other, p in pairs(Music.playing) do if other ~= name then p.target, p.rate = 0, 1 / 0.8 end end
  local src = source(name)
  if not src then return end
  local p = Music.playing[name]
  if not p then
    src:stop(); src:seek(0)
    p = { src = src, level = fade and fade > 0 and 0 or 1 }
    Music.playing[name] = p
  end
  p.target, p.rate = 1, fade and fade > 0 and 1 / fade or math.huge
  Music.current = name
  src:setVolume(p.level * Music.volume * (Music.enabled() and 1 or 0))
  if not src:isPlaying() then src:play() end
end

-- Fade everything out over `fade` seconds (0: stop now).
function Music.stop(fade)
  for _, p in pairs(Music.playing) do p.target, p.rate = 0, (fade and fade > 0) and 1 / fade or math.huge end
  Music.current = nil
end

-- Seconds into the current track, and its length (for the cutscene's clock).
function Music.tell(name)
  local p = Music.playing[name]
  if p and p.src:isPlaying() then return p.src:tell("seconds"), p.src:getDuration("seconds") end
end

function Music.isPlaying(name)
  local p = Music.playing[name]
  return p ~= nil and p.src:isPlaying()
end

function Music.update(dt)
  local on = Music.enabled() and 1 or 0
  for name, p in pairs(Music.playing) do
    if p.level < p.target then p.level = math.min(p.target, p.level + dt * p.rate)
    elseif p.level > p.target then p.level = math.max(p.target, p.level - dt * p.rate) end
    if p.level <= 0 and p.target <= 0 then
      p.src:stop()
      Music.playing[name] = nil
    elseif not p.src:isPlaying() and not p.src:isLooping() then
      Music.playing[name] = nil -- it ran to its end
      if Music.current == name then Music.current = nil end
    else
      p.src:setVolume(p.level * Music.volume * on)
    end
  end
end

return Music

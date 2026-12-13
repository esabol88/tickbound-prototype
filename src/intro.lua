-- The opening cutscene, after the studio splash (src/splash.lua): the owner's "Winter III" film, 30 seconds,
-- with Ascent under it (src/music.lua). It ends on the SCYLD title with "Select any key to continue" painted
-- in, and holds there; Ascent runs on into Title Loop. Any key or click then crossfades to the start menu's
-- backdrop (the same scene with only the logo: art/intro/menu.jpg). Any key or click during the film skips
-- straight to the menu. Drawn in window pixels, covering the window, like the splash.
--
-- The film: art/intro/intro.ogv, Ogg Theora (the only video LOVE 11 plays), silent: the music is Ascent,
-- and the picture is kept in time with it. art/intro/last.jpg is the last frame at full size, for the hold.
-- Made from the owner's MP4 with ffmpeg: -an -vf scale=1280:720 -r 30 -c:v libtheora -q:v 7.
local Music = require("src.music")
local Backdrop = require("src.backdrop")

local Intro = {}
Intro.__index = Intro

local LENGTH = 30.0
local FADE_IN, SKIP_FADE, KEY_FADE = 0.8, 0.45, 0.6
local FILM = "art/intro/intro.ogv"

function Intro.available() return love.filesystem.getInfo(FILM) ~= nil end

function Intro.new()
  local s = setmetatable({ t = 0, state = "film", done = false }, Intro)
  s.last = love.graphics.newImage("art/intro/last.jpg")
  s.menu = love.graphics.newImage("art/intro/menu.jpg")
  s.last:setFilter("linear", "linear"); s.menu:setFilter("linear", "linear")
  s.video = love.graphics.newVideo(FILM, { audio = false })
  s.video:play()
  Music.play("ascent", 0)
  return s
end

-- The film's clock: the music's, while it plays, else our own.
function Intro:clock()
  local t = Music.tell("ascent")
  if t and t > 0 then return t end
  return self.t
end

function Intro:stopFilm()
  if self.video and self.video:isPlaying() then self.video:pause() end
end

-- Any key or click.
function Intro:skip()
  if self.state == "film" then
    self:stopFilm()
    self.state, self.ft, self.flen, self.from = "out", 0, SKIP_FADE, self:filmFrame()
    Music.play("title", 1.2)
  elseif self.state == "hold" then
    self.state, self.ft, self.flen, self.from = "out", 0, KEY_FADE, self.last
  end
end

function Intro:update(dt)
  self.t = self.t + dt
  if self.state == "film" then
    local t = self:clock()
    -- Keep the picture in time with the music: if it drifts more than a few frames, put it right.
    -- (At most once a second: seeking again before the decoder has caught up can stall it.)
    self.nextSync = self.nextSync or 1.5
    if self.t >= self.nextSync then
      self.nextSync = self.t + 1
      if math.abs(self.video:tell() - t) > 0.2 and t < LENGTH - 1 then self.video:seek(t) end
    end
    if t >= LENGTH - 0.05 or (not self.video:isPlaying() and self.t > 1) then
      self:stopFilm()
      self.state = "hold" -- hold on the title, and let Ascent run on into Title Loop
    end
  end
  if self.state ~= "film" and not Music.isPlaying("ascent") and Music.current ~= "title" then Music.play("title", 0) end
  if self.state == "out" then
    self.ft = self.ft + dt
    if self.ft >= self.flen then self.done = true end
  end
end

-- The film's current frame, as a canvas (a mesh can't take a Video, and the backdrop fades its edges with one).
function Intro:filmFrame()
  local vw, vh = self.video:getDimensions()
  if not self.frame then self.frame = love.graphics.newCanvas(vw, vh); self.frame:setFilter("linear", "linear") end
  love.graphics.push("all")
  love.graphics.setCanvas(self.frame)
  love.graphics.clear(0, 0, 0, 1)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.video, 0, 0)
  love.graphics.pop()
  return self.frame
end

function Intro:draw()
  local W, H = love.graphics.getDimensions()
  love.graphics.clear(0, 0, 0, 1)
  if self.state == "out" then -- crossfade from what was on screen to the menu's backdrop
    Backdrop.draw(self.from, 1)
    Backdrop.draw(self.menu, math.min(1, self.ft / self.flen))
  else
    Backdrop.draw(self.state == "film" and self:filmFrame() or self.last, 1)
    local black = 1 - math.min(1, self.t / FADE_IN)
    if black > 0 then love.graphics.setColor(0, 0, 0, black); love.graphics.rectangle("fill", 0, 0, W, H) end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

function Intro:release()
  self:stopFilm()
  if self.video then self.video:release(); self.video = nil end
end

return Intro

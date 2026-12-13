-- The studio splash when the game launches: the Imaginary Game Studios logo over Erik's planets, faded in from
-- black with a little parallax (the planets drift and settle slowly, the logo rises and settles faster, as if
-- nearer), held, then faded out to the title. Any key, click or tap skips it. Drawn in window pixels, not on
-- the game's small canvas, so the art stays smooth at any window size.
local Splash = {}
Splash.__index = Splash

local FADE_IN, LOGO_IN, HOLD_END, FADE_OUT = 1.2, 0.5, 3.6, 0.8 -- seconds
local SKIP_OUT = 0.25                                         -- the quick fade when skipped

local function ease(t) t = math.max(0, math.min(1, t)); return 1 - (1 - t) ^ 3 end -- fast, then settling

function Splash.new()
  local s = setmetatable({ t = 0, done = false }, Splash)
  s.bg = love.graphics.newImage("art/splash/planets.jpg")
  s.logo = love.graphics.newImage("art/splash/igs_logo.png")
  s.bg:setFilter("linear", "linear"); s.logo:setFilter("linear", "linear")
  s.outAt, s.outLen = HOLD_END, FADE_OUT
  return s
end

-- Any input: go straight to a short fade out (or finish now, if already fading).
function Splash:skip()
  if self.t >= self.outAt then return end
  self.outAt, self.outLen = self.t, SKIP_OUT
end

function Splash:update(dt)
  self.t = self.t + dt
  if self.t >= self.outAt + self.outLen then self.done = true end
end

function Splash:draw()
  local W, H = love.graphics.getDimensions()
  local t = self.t
  local settle = ease(t / HOLD_END) -- 0 to 1 across the whole show
  love.graphics.clear(0, 0, 0, 1)
  -- The planets: cover the window, start a little closer and to the right, drift back and left.
  local bw, bh = self.bg:getDimensions()
  local cover = math.max(W / bw, H / bh)
  local zoom = cover * (1.14 - 0.10 * settle)
  local dx = (0.035 - 0.07 * settle) * W
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.bg, W / 2 + dx, H / 2, 0, zoom, zoom, bw / 2, bh / 2)
  -- The logo: nearer, so it moves more: rises into place and grows to size, fading in after the planets.
  local lt = ease((t - LOGO_IN) / (HOLD_END - LOGO_IN) * 1.6)
  local lw, lh = self.logo:getDimensions()
  local size = math.min(W * 0.46 / lw, H * 0.62 / lh) * (0.88 + 0.12 * lt)
  local rise = (1 - lt) * H * 0.06
  love.graphics.setColor(0, 0, 0, 0.35 * lt) -- a soft shadow, so the logo lifts off the planets
  love.graphics.draw(self.logo, W / 2 + W * 0.006, H / 2 + rise + H * 0.012, 0, size, size, lw / 2, lh / 2)
  love.graphics.setColor(1, 1, 1, lt)
  love.graphics.draw(self.logo, W / 2, H / 2 + rise, 0, size, size, lw / 2, lh / 2)
  -- Black over everything: lifting at the start, falling at the end.
  local black = 1 - ease(t / FADE_IN)
  if t >= self.outAt then black = math.max(black, (t - self.outAt) / self.outLen) end
  if black > 0 then
    love.graphics.setColor(0, 0, 0, math.min(1, black))
    love.graphics.rectangle("fill", 0, 0, W, H)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return Splash

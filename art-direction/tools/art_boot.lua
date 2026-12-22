-- The temporary copy's main.lua: the tracer, then the real game, then an optional capture script.
require("art_trace")
require("game_main")
local mode, every = os.getenv("ART_TOUR"), tonumber(os.getenv("ART_AUTOSHOT") or "")
if mode and mode ~= "" then require("art_tour")(mode) end
if every then
  local load0 = love.load
  love.load = function(...)
    if load0 then load0(...) end
    local upd, n = love.update, 0
    love.update = function(dt)
      upd(dt); n = n + 1
      if n % every == 0 then love.graphics.captureScreenshot(string.format("auto_%05d.png", n)) end
    end
  end
end
local sw, sh = (os.getenv("ART_SIZE") or ""):match("^(%d+)x(%d+)$")
if sw then -- same screens in a window of another size
  local load1 = love.load
  love.load = function(...)
    love.window.setMode(tonumber(sw), tonumber(sh), { resizable = true })
    if load1 then load1(...) end
    if love.resize then love.resize(love.graphics.getDimensions()) end
  end
end

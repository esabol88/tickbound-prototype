-- Scyld: the siege on its own (built by tools/build_siege_zip.py from the game's own files). The Three Bells
-- board, its rules, set pieces, scenery and sounds, with no campaign around it: each siege starts fresh.
--   1  a siege with the base rules        2  a siege with every unlock (the stair, the flood, the fires, the pipes,
--                                            Sella, Bram)
-- First the Muster: click recruits to choose them (up to six), click a post then another to move them, Muster.
-- In the siege: click a hero, then a post; Space or End turn plays the round; Tab or Preview shows the forecast;
-- Z or right-click undoes; W/S or the wall tiles look along the walls; Space or a click skips a set piece.
local Bells, Host, W, sound
local SIEGE_SOUNDS = { "horn_start", "horn_won", "horn_lost", "tramp", "edge", "clash", "hit", "bow", "heal",
  "slosh", "death", "broken", "step", "ui_place", "ui_pick", "drum", "pipe_reply" }
local result, unlocks

local function start(all)
  unlocks = all
  result = nil
  local s = W.new(all and { sella = true, bram = true, firelit = true, stair = true, knocked = true, flood = true } or {})
  s.muster = true -- the Muster first: choose the defenders and their posts
  Bells.launch(s)
end

function love.load()
  love.graphics.setDefaultFilter("linear", "linear")
  W = require("src.bells.rules")
  Bells = require("src.bells.board")
  Host = require("src.bells.host")
  local ok, Sound = pcall(require, "src.sound")
  if ok then
    local all, defs = require("data.sounds"), {}
    for _, k in ipairs(SIEGE_SOUNDS) do defs[k] = all[k] end
    local ok2, s = pcall(Sound.new, defs)
    if ok2 then sound = s end
  end
  Host.hooks.sfx = function(name) if sound then pcall(sound.play, sound, name) end end
  Host.hooks.after = function(r) result = r end
  start(false)
end

function love.update(dt)
  if sound and sound.update then sound:update() end
  if Host.war then Bells.warUpdate(math.min(dt, 0.1)) end
end

local font
function love.draw()
  if Host.war then return Bells.warDraw() end
  font = font or love.graphics.newFont("art/fonts/Cinzel-Bold.ttf", 34)
  local w, h = love.graphics.getDimensions()
  love.graphics.clear(0.035, 0.045, 0.066)
  love.graphics.setFont(font)
  love.graphics.setColor(1, 0.81, 0.51)
  love.graphics.printf(result and (result.outcome or "The siege is over") or "Scyld: the siege", 0, h / 2 - 70, w, "center")
  love.graphics.setColor(0.97, 0.92, 0.83)
  love.graphics.printf("1  a new siege        2  with every unlock        Esc  quit", 0, h / 2 + 10, w, "center")
end

function love.keypressed(k)
  if Host.war then
    if k == "f11" then love.window.setFullscreen(not love.window.getFullscreen()) end
    return Bells.warKey(k)
  end
  if k == "1" or k == "space" or k == "return" then start(false)
  elseif k == "2" then start(true)
  elseif k == "escape" then love.event.quit() end
end

function love.wheelmoved(dx, dy) if Host.war then Bells.warWheel(dx, dy) end end

function love.mousepressed(x, y, b)
  if Host.war then return Bells.warClick(x, y, b) end
  start(unlocks)
end

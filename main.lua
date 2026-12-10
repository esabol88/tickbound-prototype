-- Entry point: fixed 40 Hz simulation, input buffering, screens.
-- `love .` plays. `lovec . --test` runs the headless tests and exits with their result.
local U = require("src.util")
local Game, Render, Sound, R
local game, render, sound
local ui = { overlay = "title", aim = nil }
local acc = 0
local buffered = nil -- the last command pressed while the player could not act
local modeId = "dungeon"

local DIRKEYS = {
  up = { 0, -1 }, w = { 0, -1 }, kp8 = { 0, -1 },
  right = { 1, 0 }, d = { 1, 0 }, kp6 = { 1, 0 },
  down = { 0, 1 }, s = { 0, 1 }, kp2 = { 0, 1 },
  left = { -1, 0 }, a = { -1, 0 }, kp4 = { -1, 0 },
}

local function runTests()
  local ok, passed, text = pcall(function() return dofile("tests/run.lua") end)
  if not ok then print(passed); return false end
  return passed
end

local function newGame(mode)
  modeId = mode or modeId
  game = Game.new({ mode = modeId, seed = os.time() })
  if render then render:setGame(game) else render = Render.new(game) end
  ui.overlay, ui.aim, buffered = nil, nil, nil
end

function love.load(args)
  for _, a in ipairs(args or {}) do
    if a == "--test" then
      local ok = runTests()
      love.event.quit(ok and 0 or 1)
      return
    end
  end
  Game = require("src.game")
  Render = require("src.render")
  Sound = require("src.sound")
  R = require("src.rules")
  love.keyboard.setKeyRepeat(false)
  game = Game.new({ mode = "dungeon", seed = os.time() })
  render = Render.new(game)
  sound = Sound.new(game.D.sounds)
  ui.overlay = "title"
end

function love.resize(w, h) if render then render:resize(w, h) end end

---------------------------------------------------------------------------
-- Commands: each returns true if it was carried out (or needs no game time).
---------------------------------------------------------------------------
local function cycleTarget()
  local p, list = game.player, {}
  for _, a in ipairs(game.world.actors) do
    if not a.dead and R.hostile(p, a) and game.world:isVisible(a.x, a.y) then list[#list + 1] = a end
  end
  table.sort(list, function(a, b) return U.dist(a.x, a.y, p.x, p.y) < U.dist(b.x, b.y, p.x, p.y) end)
  if #list == 0 then game.locked_target = nil; return end
  local idx = 1
  for i, a in ipairs(list) do if a == game.locked_target then idx = i % #list + 1 end end
  game.locked_target = list[idx]
end

local function execute(cmd)
  if cmd.kind == "move" then return game:playerMove(cmd.dx, cmd.dy)
  elseif cmd.kind == "wait" then return game:playerWait()
  elseif cmd.kind == "power" then return game:playerAction(cmd.id, cmd.ctx)
  elseif cmd.kind == "item" then
    if not game:useItem(cmd.id) then game:msg("You have no " .. game.D.items[cmd.id].name .. "."); return true end
    return true
  end
end

-- Run a command now if the player can act; otherwise keep only the newest one.
local function command(cmd)
  if game:canAct() then execute(cmd) else buffered = cmd end
end

local function heldDirection()
  for key, d in pairs(DIRKEYS) do
    if love.keyboard.isDown(key) then return d end
  end
end

---------------------------------------------------------------------------
-- The fixed-step loop
---------------------------------------------------------------------------
function love.update(dt)
  if not game or not render then return end
  acc = math.min(acc + dt, 0.25)
  local step = 1 / game.G.tick_rate
  while acc >= step do
    acc = acc - step
    if not ui.overlay or ui.overlay == "help" then
      if game:canAct() then
        if buffered then
          local cmd = buffered
          buffered = nil
          execute(cmd)
        elseif not ui.aim and not ui.overlay then
          local d = heldDirection() -- hold a direction to keep walking
          if d and game.player.held_ticks and game.player.held_ticks > 6 then game:playerMove(d[1], d[2]) end
        end
      end
      game.player.held_ticks = heldDirection() and (game.player.held_ticks or 0) + 1 or 0
      game:tick()
    else
      game.frame = game.frame + 1
    end
    render:consume(sound)
    render:tick()
    if game.state == "dead" and ui.overlay ~= "dead" then ui.overlay = "dead" end
    if game.state == "won" and ui.overlay ~= "won" then ui.overlay = "won" end
  end
end

function love.draw()
  if render then render:draw(ui) end
end

---------------------------------------------------------------------------
-- Keys
---------------------------------------------------------------------------
function love.keypressed(key)
  if not game then return end
  if key == "f2" then render.scanlines = not render.scanlines; return end
  if key == "f3" then
    render.calm = not render.calm
    game:msg(render.calm and "Calm mode on: no shake or flashes." or "Calm mode off.")
    return
  end

  if ui.overlay == "title" then
    if key == "1" then newGame("dungeon") elseif key == "2" then newGame("arena")
    elseif key == "3" then newGame("siege")
    elseif key == "escape" then love.event.quit() end
    return
  end
  if ui.overlay == "dead" or ui.overlay == "won" then
    if key == "r" then newGame() elseif key == "escape" then ui.overlay = "title" end
    return
  end
  if ui.overlay == "help" then
    if key == "f1" or key == "escape" then ui.overlay = nil end
    return
  end
  if ui.overlay == "inventory" then
    if key == "escape" or key == "i" then
      ui.overlay = nil
      game:closeInventory()
      return
    end
    local i = string.byte(key) and #key == 1 and string.byte(key) - 96
    local slot = i and game.player.inventory[i]
    if slot then
      local it = game.D.items[slot.id]
      if it.use then
        ui.overlay = nil
        game:closeInventory()
        command({ kind = "item", id = slot.id })
      elseif game:equip(slot.id) then
        game:msg(("You change your gear: {c1}%s{white}."):format(it.name))
      end
    end
    return
  end
  if ui.overlay == "character" then
    local attrs = { "might", "finesse", "endurance", "wits", "presence", "luck" }
    local n = tonumber(key)
    if n and attrs[n] then
      if game:raiseAttribute(attrs[n]) then game:msg(("{c1}%s{white} rises."):format(U.capitalise(attrs[n]))) end
    elseif key == "escape" or key == "c" then ui.overlay = nil end
    return
  end

  -- Aiming: F or V, then a direction.
  if ui.aim then
    local d = DIRKEYS[key]
    local id = ui.aim
    ui.aim = nil
    if d then command({ kind = "power", id = id, ctx = { dir = d, tx = game.player.x + d[1], ty = game.player.y + d[2] } })
    elseif key == "f" and id == "fire_bolt" and game.locked_target then
      command({ kind = "power", id = id, ctx = { target = game.locked_target } })
    end
    return
  end

  local d = DIRKEYS[key]
  if d then game.player.held_ticks = 0; command({ kind = "move", dx = d[1], dy = d[2] }); return end
  if key == "space" or key == "." or key == "kp5" then command({ kind = "wait" })
  elseif key == "f" then ui.aim = "fire_bolt"; game:msg("Fire bolt: choose a direction (F again: target).")
  elseif key == "v" then ui.aim = "shove"; game:msg("Shove: choose a direction.")
  elseif key == "m" then command({ kind = "power", id = "mend" })
  elseif key == "q" then command({ kind = "item", id = "healing_draught" })
  elseif key == "e" then command({ kind = "item", id = "ration" })
  elseif key == "x" then
    game.player.sneaking = not game.player.sneaking
    game:msg(game.player.sneaking and "You move quietly (half speed, quarter noise)." or "You stop sneaking.")
  elseif key == "t" then game:modeCommand("fall_back")
  elseif key == "tab" then cycleTarget()
  elseif key == "i" then ui.overlay = "inventory"
  elseif key == "c" then ui.overlay = "character"
  elseif key == "f1" then ui.overlay = "help"
  elseif key == "r" then newGame()
  elseif key == "escape" then ui.overlay = "title" end
end

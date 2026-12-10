-- Siege (the slice): waves of rising threat attack two walls and a keep.
-- Bible: Run structure, Recruits and companies, Fortress and sieges > The siege slice.
-- Win: the keep stands when the last wave breaks. Lose: the keep falls or the player dies.
local U = require("src.util")
local R = require("src.rules")

local Siege = {
  id = "siege",
  name = "The Siege",
  map = "siege",
  globals = { food_drain_ticks = 1e9, think_radius = 99, player_sight = 30 },
  commands = {},
}

local function state(game) return game.modeState end

-- The free tile nearest to (x, y) on or behind the given wall (deterministic order).
local function freeTileNear(game, a, x, y, row)
  local world = game.world
  if world:isFree(a, x, y) then return x, y end
  for r = 1, 4 do
    for dy = 0, r do
      for dx = -r, r do
        local nx, ny = x + dx, y + dy
        if ny > row and world:isFree(a, nx, ny) then return nx, ny end
      end
    end
  end
end

-- Move every living company on the current wall to the next one. loss: share of men lost.
local function fallBack(game, loss)
  local m = state(game)
  local walls = game.world.def.walls
  local nxt = walls[m.wall + 1]
  for _, a in ipairs(game.world.actors) do
    if not a.dead and a.wall == m.wall then
      if loss > 0 then a.health = math.max(1, a.health * (1 - loss)) end
      local spot = (a.role == "slot" and nxt.slots or nxt.posts)[a.index] or nxt.slots[1]
      local x, y = freeTileNear(game, a, spot[1], spot[2], nxt.row - 1)
      if x then
        game.world:moveActor(a, x, y)
        a.warp = true
      end
      a.wall = m.wall + 1
    end
  end
  m.wall = m.wall + 1
end

function Siege.commands.fall_back(game)
  local m = state(game)
  if m.wall >= #game.world.def.walls then game:msg("This is the last wall. There is nowhere left to fall back to."); return false end
  if m.phase ~= "lull" then game:msg("You can only fall back between waves."); return false end
  fallBack(game, 0)
  game:msg(("{c1}You fall back to wall %d.{white} The companies arrive whole."):format(m.wall))
  return true
end

-- Wave n's threat budget (bible: Run structure > Ferocity).
function Siege.waveBudget(G, n) return G.siege_wave_threat * G.siege_wave_growth ^ (n - 1) end

local function spawnWave(game)
  local m, G = state(game), game.G
  m.wave = m.wave + 1
  local level = 2 * m.wave - 1
  local pool = {}
  for _, id in ipairs(U.keys(game.D.encounters)) do
    local e = game.D.encounters[id]
    if level >= e.level[1] and level <= e.level[2] then
      for _ = 1, e.weight do pool[#pool + 1] = e end
    end
  end
  local budget, spent, rows = Siege.waveBudget(G, m.wave), 0, game.world.def.spawn_rows
  for _ = 1, 20 do
    if spent >= budget or #pool == 0 then break end
    local group = game.rng:pick(pool)
    for _, mem in ipairs(group.members) do
      for _ = 1, game.rng:int(mem[2], mem[3]) do
        for _ = 1, 40 do
          local x = game.rng:int(1, game.world.w - 2)
          local y = game.rng:int(rows[1], rows[2])
          if game.world:isFree({ def = game.D.actors[mem[1]] }, x, y) then
            local a = game:spawn(mem[1], x, y, { awake = true })
            a.awareness = "alert"
            a.brain = "brain_assault"
            spent = spent + R.threat(game, a.def)
            break
          end
        end
      end
    end
  end
  m.phase = "assault"
  game:msg(("{c2}Wave %d of %d{white}: the host comes up the pass."):format(m.wave, G.siege_waves))
end

function Siege.on_start(game)
  local def = game.world.def
  game.modeState = { wave = 0, wall = 1, phase = "lull", countdown = game.G.siege_lull_ticks }
  local m = game.modeState
  m.keep = game:spawn("keep", def.keep[1], def.keep[2])
  game.siege_goal = m.keep
  for _, c in ipairs(def.companies) do
    local wall = def.walls[1]
    local spot = (c[2] == "slot" and wall.slots or wall.posts)[c[3]]
    local a = game:spawn(c[1], spot[1], spot[2], { awake = true })
    a.awareness = "alert"
    a.role, a.index, a.wall = c[2], c[3], 1
  end
  game:msg("Hold the pass. Space waits. Between waves, T falls back to the next wall.")
end

function Siege.on_tick(game)
  local m, G = state(game), game.G
  if game.state ~= "play" then return end
  if m.phase == "lull" then
    m.countdown = m.countdown - 1
    if m.countdown <= 0 then spawnWave(game) end
    return
  end
  -- Overrun: an attacker is behind the current wall, and there is a wall left to run to.
  local walls = game.world.def.walls
  if m.wall < #walls then
    for _, a in ipairs(game.world.actors) do
      if not a.dead and a.faction == "enemy" and a.y > walls[m.wall].row then
        game:msg(("{warn}Wall %d is overrun!{white} Its companies flee to wall %d."):format(m.wall, m.wall + 1))
        fallBack(game, G.rout_loss)
        game:emit("shake", { power = 4, ticks = 12 })
        break
      end
    end
  end
  if game.world:countFaction("enemy") == 0 and m.wave < G.siege_waves then
    m.phase, m.countdown = "lull", G.siege_lull_ticks
    game:msg(("Wave %d is broken. The next one is forming."):format(m.wave))
  end
end

function Siege.check_victory(game)
  local m = state(game)
  return m.phase == "assault" and m.wave >= game.G.siege_waves and game.world:countFaction("enemy") == 0
end

function Siege.on_kill(game, a, killer)
  local m = state(game)
  if a == m.keep then
    game.state = "dead"
    game:msg(("{warn}The keep has fallen{white} in wave %d. Press R to try again."):format(m.wave))
  elseif a.def.men then
    game:msg(("{warn}The %s is destroyed.{white}"):format(a.def.name))
  elseif a.faction == "enemy" then
    game.score = game.score + math.floor(R.threat(game, a.def))
  end
end

function Siege.on_death(game)
  game.state = "dead"
  game:msg(("{warn}You fall{white} in wave %d. Press R to try again."):format(state(game).wave))
end

-- One line for the side panel.
function Siege.hud(game)
  local m = state(game)
  local keep = m.keep.dead and 0 or math.floor(m.keep.health + 0.5)
  if m.phase == "lull" then
    return ("Wave %d/%d next  Wall %d  Keep %d"):format(m.wave + 1, game.G.siege_waves, m.wall, keep)
  end
  return ("Wave %d/%d  Wall %d  Keep %d"):format(m.wave, game.G.siege_waves, m.wall, keep)
end

return Siege

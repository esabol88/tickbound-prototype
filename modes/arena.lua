-- Arena: waves of encounter groups of rising level on one battle map.
-- Score = threat of creatures killed. Death ends the run. Only tunable globals are changed.
local R = require("src.rules")

local function spawnWave(game)
  local m = game.modeState
  m.wave = m.wave + 1
  local pool = {}
  for _, id in ipairs(require("src.util").keys(game.D.encounters)) do
    local e = game.D.encounters[id]
    if m.wave >= e.level[1] and m.wave <= e.level[2] then
      for _ = 1, e.weight do pool[#pool + 1] = e end
    end
  end
  if #pool == 0 then
    for _, e in pairs(game.D.encounters) do if e.level[2] >= m.wave - 2 then pool[#pool + 1] = e end end
  end
  local group = game.rng:pick(pool)
  local rows = game.world.def.spawn_rows
  for _, mem in ipairs(group.members) do
    for _ = 1, game.rng:int(mem[2], mem[3]) do
      for _ = 1, 40 do
        local x = game.rng:int(1, game.world.w - 2)
        local y = game.rng:int(rows[1], rows[2])
        if game.world:isFree({ def = game.D.actors[mem[1]] }, x, y) then
          local a = game:spawn(mem[1], x, y, { awake = true })
          a.awareness = "alert"
          a.target = game.player
          break
        end
      end
    end
  end
  game:msg(("{c2}Wave %d{white}: the gate opens."):format(m.wave))
end

return {
  id = "arena",
  name = "Arena",
  map = "arena",
  globals = { food_drain_ticks = 1e9, health_regen = 0 }, -- no food in the pit; health comes back only from draughts
  on_start = function(game)
    game.modeState = { wave = 0, countdown = 0 }
    spawnWave(game)
  end,
  on_tick = function(game)
    local m = game.modeState
    if game.world:countFaction("enemy") == 0 then
      if m.countdown == 0 then m.countdown = 80 end
      m.countdown = m.countdown - 1
      if m.countdown <= 0 then
        spawnWave(game)
        game.world:addItem(10, 10, "healing_draught")
      end
    end
  end,
  on_kill = function(game, a, killer)
    local t = R.threat(game, a.def)
    game.score = game.score + math.floor(t)
  end,
  on_death = function(game)
    game.state = "dead"
    game:msg(("{c2}You fall in wave %d.{white} Score {c2}%d{white}. Press R to try again."):format(
      game.modeState.wave, game.score))
  end,
}

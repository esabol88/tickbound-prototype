-- The default mode: explore the crypt. Uses the default death rule.
return {
  id = "dungeon",
  name = "The Crypt",
  map = "crypt",
  globals = {},
  on_death = function(game) game:respawnAtShrine() end,
  check_victory = function(game) return game.world:countFaction("enemy") == 0 end,
}

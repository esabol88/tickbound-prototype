-- Hunlaf's game of siege, on a table in the prologue's inn (modes/prologue.lua): the war board in miniature. Two
-- walls and a keep scratched into the wood, three companies of painted pegs, and one wave of beans. It teaches
-- what the fortress will ask: who stands at the vanguard, what the bows are for, and when to give an order.
return {
  name = "Hunlaf's board",
  walls = {
    { name = "Outer wall", slots = 3 },
    { name = "Inner wall", slots = 2, field = 1 },
  },
  keep_health = 120,
  waves = 1,
  ladders = 1, -- pegs and beans: one ladder, so the lesson is the vanguard alone (the real walls take more)
  fittings = { "oil_vats" },
  -- As Hunlaf sets it up: the vanguard (slot 1) left bare, the way he has lost for forty years. Played as it
  -- stands it nearly always falls; with the spears moved to the vanguard it mostly holds; with the orders given
  -- as well, it holds (tests/run.lua, at modes/prologue.lua's threat).
  garrison = { { "toy_spears", 1, 3 }, { "toy_bows", 1, 2 }, { "toy_pikes", 2, 1 } },
}

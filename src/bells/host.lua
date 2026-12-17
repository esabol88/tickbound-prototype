-- The siege board's host (in place of the prototype's src/three.lua adapter). src/bells/board.lua writes the siege
-- under way to B.r.battle and calls B.sfx and B.after; main.lua points those at the campaign:
--   B.r          the run (src/run.lua), so the orders in hand are saved with it (run.battle)
--   B.hooks.sfx  the game's sound (names the game lacks are skipped)
--   B.hooks.save called whenever the orders change or a round has played, to write the save
--   B.hooks.after(result) the outcome, applied once to the run (main.lua endBells)
--   B.notes      lines the run's stories set for this siege, told as it opens (src/bells/scenes.lua storyNote)
-- While B.war is set, main.lua sends update, draw, mouse and keyboard to the board and nothing else.
local B = { r = {}, hooks = {} }

function B.sfx(name) if B.hooks.sfx then B.hooks.sfx(name) end end

function B.saved() if B.hooks.save then B.hooks.save() end end

function B.after(result)
  B.war = nil
  if B.hooks.after then B.hooks.after(result) end
end

return B

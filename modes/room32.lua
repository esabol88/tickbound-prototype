-- 32px tile prototype mode: one keep room at ZOOM=4 (tiles at 32 canvas pixels each).
-- Render.setZoom(4, true) is called by main.lua before Game.new; showTitle() restores it.
return {
  id        = "room32",
  name      = "32px tile room",
  map       = "room32",
  intro     = "32px tile prototype. Arrows to walk. Esc to return.",
  peaceful  = true,
  on_death  = function(game) game:respawnAtShrine() end,
}

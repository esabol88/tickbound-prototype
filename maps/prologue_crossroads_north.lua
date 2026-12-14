-- The prologue, chapter 3, first screen: the crossroads again, walked north this time with Freawyn (modes/prologue.lua
-- LEG). The same place as chapter 2's (maps/prologue_crossroads.lua), from the other side: the family has gone on
-- with their cart, the shoe is still in the snow, and NORTH is still scratched out on the signpost.
local base = require("maps.prologue_crossroads")
local d = {}
for k, v in pairs(base) do d[k] = v end
d.leg = "prologue_crossroads_north"
d.name = "The crossroads"
d.ambient_light = 0.65 -- later in the day
d.rows = base.rows:gsub("k", ",") -- the cart has gone south with them
d.start = { 13, 16 }
d.leg_exit = { { 13, 0 }, { 14, 0 } }
d.spots = {}
return d

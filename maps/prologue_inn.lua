-- The prologue, chapter 1 (modes/prologue.lua): the Golden Hart, an inn on the border, before dawn. The taproom.
-- Drawn from the owner's Golden Hart study (2026-12, Golden-Hart-v3: Taproom-empty.png, 22 x 13 cells of 32 px,
-- lit and shadowed in the picture): the rows below are only what stands where (walls, tables, barrels), for
-- walking and sight; the picture is what is drawn (def.baked, src/render.lua).
-- You come to slumped at the rug table by the hearth, with Eadwig the innkeeper standing over you. He goes back
-- to stand by the front door (east) until you settle with him; the south door is the road south, paid or not.
-- Two travellers argue at the long table under the bar; Cuthred, very drunk, sits by a sleeping carter at the
-- far rug table; old Hunlaf plays his game of siege (G) at the table by the crates. The logs by the hearth are
-- the wood to split. The stair (^) goes up to the lodgings (maps/prologue_inn_up.lua).
return {
  name = "The Golden Hart",
  floor = "down",
  baked = "art/hart/Taproom.png",
  placeholders = { siege_game = true }, -- no art yet for Hunlaf's board: the purple square on the table
  ambient_light = 1,
  rows = [[
######################
######################
###################^^#
#bw..............b...#
#k........TTTTTTTT..k#
#p.......p........p..#
#..TTTT..............s
#....................s
#....................#
#..TTTT......TTGT...c#
#..................cc#
#bb......p........pbb#
##########ss##########
]],
  legend = {
    ["#"] = "wall", ["."] = "floor", ["s"] = "snow", ["^"] = "stairs_up", ["b"] = "barrels", ["c"] = "crate",
    ["k"] = "bookcase", ["p"] = "pillar", ["T"] = "long_table", ["G"] = "siege_game", ["w"] = "stash_wood",
  },
  start = { 2, 6 }, -- the captain's seat, at the rug table nearest the fire
  -- Where the people of the scene stand, and the way out (modes/prologue.lua reads these).
  spots = {
    innkeeper_open = { 2, 5 },   -- Eadwig, standing over you as the scene opens
    innkeeper = { 20, 7 },       -- Eadwig by the front door
    innkeeper_aside = { 20, 8 }, -- Eadwig out of the way, once you've settled
    drunk = { 4, 10 }, carter = { 6, 10 },
    traveller = { 12, 5 }, drover = { 14, 5 },
    hunlaf = { 12, 9 }, opponent = { 17, 9 }, game = { 15, 9 },
    wood = { 2, 3 }, hearth = { 5, 2 },
  },
  stairs = { arrive = { 19, 3 } }, -- where you come down to
  exit = { { 10, 12 }, { 11, 12 }, { 21, 6 }, { 21, 7 } },
  actors = {},
  items = {},
}

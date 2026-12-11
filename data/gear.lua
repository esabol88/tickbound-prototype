-- Gear made at the forge for a recruit's company (bible: Run structure > Equipment). One weapon and one armour per
-- company; a new piece replaces the old. kit: the kind of company a weapon is for (data/actors.lua kit: spears,
-- bows or axes); armour fits any company. step: "iron" (the forge, from the start) or "steel" (after Hild's story,
-- the "steel" flag). On the war board (src/board.lua):
--   edge = true        an edge against every foe
--   pierce = true      the edge goes through armour
--   setback = true     striking the band at the foot of the wall puts its ladders back a round (once a band)
--   bite = n           blows take n more pips from a band led by a champion
--   armour = 1 | 2 | 3 armoured (edges turned aside); 2 and up also turns aside a champion's extra pip; 3 takes 1
--                      pip off every blow (never below 1)
--   slow = n           moving the company costs n more orders
return {
  iron_spears = { name = "Iron-shod spears", slot = "weapon", kit = "spears", step = "iron", edge = true,
                  text = "Long iron heads on ash shafts. An edge against every foe." },
  steel_pikes = { name = "Steel pikes", slot = "weapon", kit = "spears", step = "steel", edge = true, setback = true,
                  text = "Eighteen feet of ash and steel. An edge, and the band at the foot loses a round on its ladders." },
  war_bows    = { name = "Yew war bows", slot = "weapon", kit = "bows", step = "iron", edge = true,
                  text = "Heavier bows with a longer reach. An edge against every foe." },
  bodkins     = { name = "Steel bodkins", slot = "weapon", kit = "bows", step = "steel", edge = true, pierce = true,
                  text = "Narrow steel heads that find the rings of mail. An edge that goes through armour." },
  bearded_axes = { name = "Bearded axes", slot = "weapon", kit = "axes", step = "iron", edge = true,
                  text = "Long-bladed axes that hook a shield down. An edge against every foe." },
  war_axes    = { name = "Steel war axes", slot = "weapon", kit = "axes", step = "steel", edge = true, bite = 1,
                  text = "Heavy steel heads. An edge, and a pip more against a band led by a champion." },
  shields     = { name = "Wooden shields", slot = "armour", step = "iron", armour = 1,
                  text = "Planks and rawhide. Edges are turned aside." },
  mail        = { name = "Mail shirts", slot = "armour", step = "iron", armour = 2,
                  text = "Rings of iron, riveted by hand. Edges are turned aside, and a champion's extra blow too." },
  plate       = { name = "Steel plate", slot = "armour", step = "steel", armour = 3, slow = 1,
                  text = "Every blow takes a pip less. Moving the company costs an order more." },
}

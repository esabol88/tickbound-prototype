-- Gear made at the forge for a recruit's company (bible: Run structure > The forge and the workshop).
-- One weapon and one armour per company. strike: extra damage the company deals (0.25 = +25%).
-- armour: taken off every blow the company takes (data/globals.lua board rules: never below 1). fits: "melee" or "ranged" companies only.
return {
  iron_spears = { name = "Iron-shod spears", slot = "weapon", strike = 0.25, fits = "melee",
                  text = "Long iron heads on ash shafts." },
  war_bows    = { name = "Yew war bows", slot = "weapon", strike = 0.25, fits = "ranged",
                  text = "Heavier bows with a longer reach." },
  shields     = { name = "Wooden shields", slot = "armour", armour = 1,
                  text = "Planks and rawhide. Better than nothing." },
  mail        = { name = "Mail shirts", slot = "armour", armour = 2,
                  text = "Rings of iron, riveted by hand." },
}

-- Gear made at the forge for a recruit's company (bible: Run structure > The forge and the workshop).
-- One weapon and one armour per company. strike: extra damage the company deals (0.25 = +25%).
-- guard: damage the company takes is cut by this share. fits: "melee" or "ranged" companies only.
return {
  iron_spears = { name = "Iron-shod spears", slot = "weapon", strike = 0.25, fits = "melee",
                  text = "Long iron heads on ash shafts." },
  war_bows    = { name = "Yew war bows", slot = "weapon", strike = 0.25, fits = "ranged",
                  text = "Heavier bows with a longer reach." },
  shields     = { name = "Wooden shields", slot = "armour", guard = 0.1,
                  text = "Planks and rawhide. Better than nothing." },
  mail        = { name = "Mail shirts", slot = "armour", guard = 0.2,
                  text = "Rings of iron, riveted by hand." },
}

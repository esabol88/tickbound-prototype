-- What the forge and the workshop can make (bible: Run structure > The forge and the workshop).
-- cost: resources. makes: { fitting = id } adds one to the fortress stores; { gear = id } is forged for
-- the selected company; { repair_keep = n } restores the keep; { build = id } is built once.
return {
  oil_vats     = { name = "Oil vats", order = 1, cost = { wood = 6, pitch = 8 }, makes = { fitting = "oil_vats" } },
  ladder_poles = { name = "Ladder poles", order = 2, cost = { wood = 10 }, makes = { fitting = "ladder_poles" } },
  repair_keep  = { name = "Repair the keep", order = 3, cost = { stone = 10 }, makes = { repair_keep = 50 } },
  watchtower   = { name = "Watchtower", order = 4, cost = { stone = 15, wood = 10 }, makes = { build = "watchtower" },
                   text = "Sentries see the host a day sooner: one more day of warning." },
  iron_spears  = { name = "Iron-shod spears", order = 5, cost = { iron = 8, wood = 2 }, makes = { gear = "iron_spears" } },
  war_bows     = { name = "Yew war bows", order = 6, cost = { wood = 8, iron = 2 }, makes = { gear = "war_bows" } },
  shields      = { name = "Wooden shields", order = 7, cost = { wood = 6 }, makes = { gear = "shields" } },
  mail         = { name = "Mail shirts", order = 8, cost = { iron = 12 }, makes = { gear = "mail" } },
}

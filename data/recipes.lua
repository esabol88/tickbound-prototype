-- What the forge and the workshop can make (bible: Run structure > The forge and the workshop).
-- room: the restored room that makes it (data/rooms.lua). cost: resources. makes: { fitting = id } adds one
-- to the fortress stores; { gear = id } is forged for the chosen company; { repair_keep = n } restores the keep.
return {
  oil_vats     = { name = "Oil vats", order = 1, room = "workshop", cost = { wood = 6, pitch = 8 }, makes = { fitting = "oil_vats" } },
  ladder_poles = { name = "Ladder poles", order = 2, room = "workshop", cost = { wood = 10 }, makes = { fitting = "ladder_poles" } },
  repair_keep  = { name = "Repair the keep", order = 3, room = "workshop", cost = { stone = 10 }, makes = { repair_keep = 50 } },
  iron_spears  = { name = "Iron-shod spears", order = 5, room = "forge", cost = { iron = 8, wood = 2 }, makes = { gear = "iron_spears" } },
  war_bows     = { name = "Yew war bows", order = 6, room = "forge", cost = { wood = 8, iron = 2 }, makes = { gear = "war_bows" } },
  shields      = { name = "Wooden shields", order = 7, room = "forge", cost = { wood = 6 }, makes = { gear = "shields" } },
  mail         = { name = "Mail shirts", order = 8, room = "forge", cost = { iron = 12 }, makes = { gear = "mail" } },
}

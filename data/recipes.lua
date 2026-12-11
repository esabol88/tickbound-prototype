-- What the forge and the workshop can make (bible: Run structure > The forge and the workshop, and Equipment).
-- room: the restored room that makes it (data/rooms.lua). cost: resources; for gear, per_men = 10 makes it the cost
-- for every 10 men of the company, rounded up. makes: { fitting = id } adds one to the fortress stores;
-- { gear = id } is forged for the chosen company; { repair_keep = n } restores the keep.
return {
  oil_vats     = { name = "Oil vats", order = 1, room = "workshop", cost = { wood = 6, pitch = 8 }, makes = { fitting = "oil_vats" } },
  ladder_poles = { name = "Ladder poles", order = 2, room = "workshop", cost = { wood = 10 }, makes = { fitting = "ladder_poles" } },
  repair_keep  = { name = "Repair the keep", order = 3, room = "workshop", cost = { stone = 10 }, makes = { repair_keep = 50 } },
  iron_spears  = { name = "Iron-shod spears", order = 5, room = "forge", per_men = 10, cost = { iron = 2, wood = 1 }, makes = { gear = "iron_spears" } },
  war_bows     = { name = "Yew war bows", order = 6, room = "forge", per_men = 10, cost = { wood = 3, iron = 1 }, makes = { gear = "war_bows" } },
  bearded_axes = { name = "Bearded axes", order = 7, room = "forge", per_men = 10, cost = { iron = 2, wood = 1 }, makes = { gear = "bearded_axes" } },
  shields      = { name = "Wooden shields", order = 8, room = "forge", per_men = 10, cost = { wood = 2 }, makes = { gear = "shields" } },
  mail         = { name = "Mail shirts", order = 9, room = "forge", per_men = 10, cost = { iron = 2 }, makes = { gear = "mail" } },
  steel_pikes  = { name = "Steel pikes", order = 10, room = "forge", per_men = 10, cost = { iron = 3, wood = 1 }, makes = { gear = "steel_pikes" } },
  bodkins      = { name = "Steel bodkins", order = 11, room = "forge", per_men = 10, cost = { iron = 2, wood = 1 }, makes = { gear = "bodkins" } },
  war_axes     = { name = "Steel war axes", order = 12, room = "forge", per_men = 10, cost = { iron = 3, wood = 1 }, makes = { gear = "war_axes" } },
  plate        = { name = "Steel plate", order = 13, room = "forge", per_men = 10, cost = { iron = 3, stone = 2 }, makes = { gear = "plate" } },
}

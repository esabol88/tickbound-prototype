-- Wall fittings (bible: Defense mode > Fittings). Placed on a wall before a wave, one per wall; they stay
-- until moved. A fitting with an effect is used as an order; charges refill at the start of each wave.
return {
  oil_vats = { name = "Oil vats", effect = "pour_oil", cost = 1, charges = 2, damage = 30,
               text = "Order: pour burning oil on the front band at the foot of this wall (30 damage, ignores armour)." },
  ladder_poles = { name = "Ladder poles", climb_rounds = 1,
                   text = "Notched poles push ladders away: bands need a round longer to climb this wall." },
}

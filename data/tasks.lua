-- Tasks a recruit and their company can be sent on between sieges (bible: Run structure > The days between
-- sieges). Talk to a recruit in the great hall to send them; they are gone until the task ends.
-- short: its name on a card in the popup. days: how long it takes. resource, per_men: each day away brings in 1 of the resource per per_men men
-- (rounded up). gives: a fixed haul, only if the task is finished. recruit (a company leader) or folk (someone
-- with a trade): who comes back with them, the first time only. If the host is sighted, riders call everyone home with what they have gathered so far.
return {
  timber = { name = "Fell timber in the pine wood", short = "Pine wood", order = 1, days = 2, resource = "wood", per_men = 15, folk = "wenna",
             text = "Old pines on the north slope. Every company can swing an axe." },
  quarry = { name = "Quarry stone at the stony brook", short = "Stony brook", order = 2, days = 2, resource = "stone", per_men = 20, folk = "corran",
             text = "Smooth stones by the cartload, half a day's walk down the pass." },
  pitch  = { name = "Boil pitch at the tar seep", short = "Tar seep", order = 3, days = 2, resource = "pitch", per_men = 20,
             text = "Black tar oozing from the rocks. It stinks, and it burns." },
  mine   = { name = "Work the old mine", short = "Old mine", order = 4, days = 3, resource = "iron", per_men = 30, folk = "hild",
             text = "Abandoned workings with good ore still in the walls." },
  farms  = { name = "Ride to the hill farms", short = "Hill farms", order = 5, days = 2, gives = { wood = 4, stone = 4 }, recruit = "bram",
             text = "Scattered farms above the tree line. Their people know the fortress is their only shelter." },
  watchpost = { name = "Search the burnt watchpost", short = "Burnt watchpost", order = 6, days = 3, gives = { iron = 6, pitch = 6 }, recruit = "sella",
             text = "A ruined outpost on the far ridge. Someone has been living in it." },
}

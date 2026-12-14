-- Named recruits (bible: Recruits and companies). Each leads one company (an actors row with men).
-- The board slice uses a subset of the recruit record: name, title, company, ability.
-- Names are placeholders, original to Scyld.
-- portrait: their face on the roster. crest: the device on the shield above their company on the field
-- (bar, pale, chevron, cross, chief or saltire), in the company's colours.
-- arms, hands, field: 1 to 3 pips (bible: Recruits and companies > Attributes). Arms sets their company's
-- strength, hands what restoring and forge work cost, field what their tasks bring home and how long they take.
-- Arms 4 is a solitary champion's alone.
-- company: the actors row they lead, or nil for someone who brings no company (they never stand on the walls).
-- solitary: they fight alone (bible: Solitary champions). sprite, ramp: the figure of someone with no company.
-- story: the data/stories.lua story they come through; such a recruit is never in the garrison or on a task.
return {
  aldo  = { name = "Garmund", arms = 2, hands = 2, field = 1, title = "captain of spears", company = "infantry_company", ability = "shield_wall",
            portrait = "portrait_aldo", crest = "chevron" },
  mirel = { name = "Freawyn", arms = 2, hands = 1, field = 2, title = "master of bows", company = "archer_company", ability = "volley",
            portrait = "portrait_mirel", crest = "pale" },
  tam   = { name = "Osric", arms = 2, hands = 2, field = 2, title = "farmer with a pike", company = "militia_company", ability = "brace",
            portrait = "portrait_tam", crest = "bar" },
  hesk  = { name = "Old Ealhstan", arms = 2, hands = 2, field = 1, short = "Ealhstan", title = "keeper of the guard", company = "guard_company", ability = "rally",
            portrait = "portrait_hesk", crest = "cross" },
  -- From the prologue (modes/prologue.lua): the drunk at the Golden Hart, if you didn't throw him out. He walks
  -- north behind you and stands on the outer wall, and stays.
  cuthred = { name = "Cuthred", arms = 1, hands = 2, field = 1, title = "who looked for you at the ford", company = "militia_company",
              ability = "brace", crest = "saltire" }, -- no portrait yet: the purple placeholder
  -- Found between sieges (data/tasks.lua).
  bram  = { name = "Beorn", arms = 2, hands = 3, field = 2, title = "woodcutter of the hill farms", company = "axe_company", ability = "sally",
            portrait = "portrait_bram", crest = "chief" },
  sella = { name = "Hrefna", arms = 2, hands = 1, field = 3, title = "hunter of the high passes", company = "hunter_company", ability = "volley",
            portrait = "portrait_sella", crest = "saltire" },
  -- Found through their stories (data/stories.lua).
  dell  = { name = "Brand", short = "Brand", title = "a man from a burned village", arms = 1, hands = 1, field = 3,
            company = "burned_company", ability = "foresight", portrait = "portrait_dell", crest = "bar", story = "stranger" },
  ruk   = { name = "Eormen", title = "from under the mine", arms = 4, hands = 1, field = 2,
            company = "ruk_alone", solitary = true, ability = "breaker", portrait = "portrait_ruk", crest = "cross",
            story = "deep_knocking", upkeep = { stone = 2 } },
  -- The pegs of Hunlaf's game of siege in the prologue's inn (modes/prologue.lua, maps/tabletop.lua): wooden
  -- companies on a scratched board. toy: never recruited, never in a campaign.
  toy_spears = { name = "The red spears", short = "Red spears", title = "pegs painted red", arms = 2, hands = 1, field = 1,
                 company = "infantry_company", ability = "shield_wall", crest = "chevron", toy = true },
  toy_bows   = { name = "The green bows", short = "Green bows", title = "pegs painted green", arms = 2, hands = 1, field = 1,
                 company = "archer_company", ability = "volley", crest = "pale", toy = true },
  toy_pikes  = { name = "The white pikes", short = "White pikes", title = "pegs painted white", arms = 2, hands = 1, field = 1,
                 company = "militia_company", ability = "brace", crest = "bar", toy = true },
  hanna = { name = "Eadburh", short = "Eadburh", title = "a baker from the valley farms", arms = 1, hands = 3, field = 2,
            sprite = "bearer", ramp = "bone", portrait = "portrait_hanna", story = "hanna" },
}

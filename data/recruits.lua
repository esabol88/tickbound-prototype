-- Named recruits (bible: Recruits and companies). Each leads one company (an actors row with men).
-- The board slice uses a subset of the recruit record: name, title, company, ability.
-- Names are placeholders, original to Scyld.
-- portrait: their face on the roster. crest: the device on the shield above their company on the field
-- (bar, pale, chevron, cross, chief or saltire), in the company's colours.
return {
  aldo  = { name = "Aldo Vern", title = "captain of spears", company = "infantry_company", ability = "shield_wall",
            portrait = "portrait_aldo", crest = "chevron" },
  mirel = { name = "Mirel Ashdown", title = "master of bows", company = "archer_company", ability = "volley",
            portrait = "portrait_mirel", crest = "pale" },
  tam   = { name = "Tam Brennick", title = "farmer with a pike", company = "militia_company", ability = "brace",
            portrait = "portrait_tam", crest = "bar" },
  hesk  = { name = "Old Hesk", short = "Hesk", title = "keeper of the guard", company = "guard_company", ability = "rally",
            portrait = "portrait_hesk", crest = "cross" },
  -- Found between sieges (data/tasks.lua).
  bram  = { name = "Bram Holloway", title = "woodcutter of the hill farms", company = "axe_company", ability = "sally",
            portrait = "portrait_bram", crest = "chief" },
  sella = { name = "Sella Rook", title = "hunter of the high passes", company = "hunter_company", ability = "volley",
            portrait = "portrait_sella", crest = "saltire" },
}

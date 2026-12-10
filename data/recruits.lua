-- Named recruits (bible: Recruits and companies). Each leads one company (an actors row with men).
-- The board slice uses a subset of the recruit record: name, title, company, ability.
-- Names are placeholders, original to Scyld.
-- portrait: their face on the roster. crest: the device on the shield above their company on the field
-- (bar, pale, chevron or cross), in the company's colours.
return {
  aldo  = { name = "Aldo Vern", title = "captain of spears", company = "infantry_company", ability = "shield_wall",
            portrait = "portrait_aldo", crest = "chevron" },
  mirel = { name = "Mirel Ashdown", title = "master of bows", company = "archer_company", ability = "volley",
            portrait = "portrait_mirel", crest = "pale" },
  tam   = { name = "Tam Brennick", title = "farmer with a pike", company = "militia_company",
            portrait = "portrait_tam", crest = "bar" },
  hesk  = { name = "Old Hesk", title = "keeper of the guard", company = "guard_company",
            portrait = "portrait_hesk", crest = "cross" },
}

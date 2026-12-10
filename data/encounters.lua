-- Groups that spawn together. members: { actor id, min, max }. level: { low, high } band.
return {
  rat_nest     = { members = { { "marsh_rat", 3, 5 } }, level = { 1, 2 }, terrain = { "swamp", "floor" }, weight = 10 },
  spitter_bank = { members = { { "marsh_spitter", 1, 2 }, { "marsh_rat", 1, 2 } }, level = { 2, 3 },
                   terrain = { "swamp", "water" }, weight = 10 },
  hound_pack   = { members = { { "bog_hound", 2, 3 } }, level = { 3, 5 }, terrain = { "grass", "swamp" }, weight = 10 },
  cult_cell    = { members = { { "cultist", 1, 1 }, { "marsh_rat", 2, 3 } }, level = { 4, 6 },
                   terrain = { "floor" }, weight = 8 },
  sentry_guard = { members = { { "stone_sentry", 1, 1 }, { "bog_hound", 1, 2 } }, level = { 6, 9 },
                   terrain = { "floor", "gravel" }, weight = 6 },
}

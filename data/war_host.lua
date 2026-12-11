-- The host that comes up the pass (bible: Defense mode > Waves). Groups like encounters: members are
-- { actor id, min, max }; level is the band of wave levels (2n - 1 for wave n) the group can appear in.
-- Each group is one band of the column (src/board.lua): small, so that one falls and the next steps up.
-- Mostly soldiers; war beasts now and then. Names are original to Scyld.
return {
  spear_line = { members = { { "host_spearman", 3, 5 } }, level = { 1, 9 }, weight = 10 },
  axe_band   = { members = { { "host_axeman", 3, 4 } }, level = { 1, 9 }, weight = 8 },
  bow_line   = { members = { { "host_bowman", 3, 4 } }, level = { 1, 9 }, weight = 6 },
  war_hounds = { members = { { "war_hound", 2, 3 } }, level = { 3, 9 }, weight = 2 },
}

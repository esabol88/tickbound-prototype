-- The player template, creatures and allies. Every row fills every required field (src/data.lua).
-- Levels come from the threat budget (src/rules.lua R.threat); tests print them.
local function actor(t)
  local base = {
    health = 10, might = 5, magic = 0, luck = 0, dodge = 0.1, phys_def = 0, mag_def = 0, move_speed = 1,
    sight = 7, hearing = 7, smell = 0, faction = "enemy", brain = "brain_normal", flee_at = 0, back_off = 0,
    powers = {}, power_delay = { 0, 0 }, flags = {}, corpse = "corpse", xp = 0, resist = {},
  }
  for k, v in pairs(t) do base[k] = v end
  return base
end

return {
  -- The player's row is a template: health, poise and energy come from attributes (src/rules.lua).
  player = actor { name = "you", sprite = "player", ramp = "bone", faction = "player", brain = "none",
    melee = "fists", corpse = "corpse", sight = 12, hearing = 12 },

  bog_hound = actor { name = "bog hound", sprite = "hound", tile = "bog_hound", ramp = "ember",
    health = 22, might = 8, magic = 0, luck = 2, dodge = 0.15, move_speed = 1.5,
    sight = 7, hearing = 8, smell = 10, flee_at = 0.2, melee = "bite",
    flags = { sleeps = true }, xp = 12 },

  marsh_rat = actor { name = "marsh rat", sprite = "rat", tile = "marsh_rat", ramp = "ember", brain = "brain_stupid",
    health = 6, might = 2, dodge = 0.2, sight = 5, hearing = 6, melee = "rat_teeth",
    flags = { sleeps = true }, xp = 3 },

  marsh_spitter = actor { name = "marsh spitter", sprite = "spitter", tile = "marsh_spitter", ramp = "blood",
    health = 14, might = 6, dodge = 0.1, sight = 7, hearing = 6, flee_at = 0.3, back_off = 3,
    melee = "fists", ranged = "spit", resist = { poisoned = 1 }, xp = 8 },

  cultist = actor { name = "ash cultist", sprite = "cultist", tile = "cultist", ramp = "blood",
    health = 26, might = 6, magic = 10, luck = 4, dodge = 0.1, phys_def = 4, mag_def = 10, energy = 60,
    sight = 8, hearing = 8, melee = "staff", powers = { "fire_bolt", "summon_rats" }, power_delay = { 40, 90 },
    resist = { aflame = 0.5 }, xp = 20 },

  stone_sentry = actor { name = "stone sentry", sprite = "sentry", tile = "stone_sentry", ramp = "stone",
    health = 40, might = 14, dodge = 0, phys_def = 50, mag_def = 0, move_speed = 0.5, poise = 20, energy = 60,
    sight = 6, hearing = 5, melee = "stone_fist", powers = { "slam" }, power_delay = { 60, 120 },
    resist = { bleeding = 1, poisoned = 1 }, flags = { boss = true }, corpse = "rubble", xp = 40 },

  lantern_bearer = actor { name = "lantern bearer", sprite = "bearer", tile = "bearer", ramp = "sea", faction = "ally",
    brain = "brain_follower", health = 30, might = 6, dodge = 0.1, sight = 8, hearing = 8, melee = "lantern_club",
    light = 3, xp = 0,
    talk = "Stay close. The lamp only reaches so far." },

  -- Companies (bible: Recruits and companies). Health = men x health_per_man, set at load by src/data.lua.
  -- move_speed 0: a company holds its slot; the siege mode moves it between walls.
  infantry_company = actor { name = "spear company", kit = "spears", board = { edge = "ladders", armoured = true }, sprite = "soldier", tile = "aldo", ramp = "sea", faction = "ally",
    brain = "brain_hold", men = 100, might = 10, dodge = 0, phys_def = 10, sight = 8, hearing = 8, move_speed = 0,
    melee = "company_spears", flags = { always_process = true } },
  archer_company = actor { name = "archer company", kit = "bows", board = { edge = "bowmen" }, sprite = "bowman", tile = "mirel", ramp = "moss", faction = "ally",
    brain = "brain_hold", men = 60, might = 8, dodge = 0, sight = 10, hearing = 8, move_speed = 0,
    melee = "fists", ranged = "company_bows", flags = { always_process = true } },
  militia_company = actor { name = "militia", kit = "spears", board = { edge = "hounds" }, sprite = "soldier", tile = "tam", ramp = "bone", faction = "ally",
    brain = "brain_hold", men = 80, might = 6, dodge = 0, sight = 8, hearing = 8, move_speed = 0,
    melee = "company_spears", flags = { always_process = true } },
  guard_company = actor { name = "keep guard", kit = "spears", board = { edge = "ladders", armoured = true }, sprite = "soldier", tile = "hesk", ramp = "gold", faction = "ally",
    brain = "brain_hold", men = 40, might = 14, dodge = 0.1, phys_def = 20, sight = 8, hearing = 8, move_speed = 0,
    melee = "company_spears", flags = { always_process = true } },
  -- The host (bible: Defense mode > Waves): companies of soldiers, now and then war beasts.
-- board (src/board.lua): pip = fighters for each pip of a band's strength (a company's pip is board_pip_men men);
-- edge = the foe its blows take an extra pip from (ladders, bowmen, hounds, crossing, open, wall); armoured = edges
-- against it are turned aside; hacks = at the foot it hacks the wall rather than fight the vanguard.
  host_spearman = actor { name = "clan spearman", board = { pip = 1, armoured = true }, sprite = "soldier", tile = "host_spearman", ramp = "blood",
    health = 10, might = 7, dodge = 0.05, phys_def = 6, melee = "host_spear", xp = 6 },
  host_axeman = actor { name = "clan axeman", board = { pip = 1, edge = "wall", hacks = true }, sprite = "axeman", tile = "host_axeman", ramp = "ember",
    health = 12, might = 10, dodge = 0.05, phys_def = 2, melee = "host_axe", xp = 8 },
  host_bowman = actor { name = "clan bowman", board = { pip = 1, edge = "open" }, sprite = "bowman", tile = "host_bowman", ramp = "ember", brain = "brain_hold",
    health = 8, might = 6, dodge = 0.1, melee = "fists", ranged = "host_bow", xp = 6 },
  war_hound = actor { name = "war hound", board = { pip = 1, edge = "open" }, sprite = "hound", tile = "war_hound", ramp = "blood",
    health = 18, might = 9, dodge = 0.15, move_speed = 1.5, smell = 10, melee = "bite", xp = 10 },

  axe_company = actor { name = "axe company", kit = "axes", board = { edge = "crossing" }, sprite = "axeman", tile = "bram", ramp = "moss", faction = "ally",
    brain = "brain_hold", men = 60, might = 12, dodge = 0, phys_def = 4, sight = 8, hearing = 8, move_speed = 0,
    melee = "company_axes", flags = { always_process = true } },
  hunter_company = actor { name = "hunters", kit = "bows", board = { edge = "hounds" }, sprite = "bowman", tile = "sella", ramp = "bone", faction = "ally",
    brain = "brain_hold", men = 40, might = 9, dodge = 0.15, sight = 10, hearing = 8, move_speed = 0,
    melee = "fists", ranged = "company_bows", flags = { always_process = true } },

  -- Companies found through stories (data/stories.lua).
  burned_company = actor { name = "burned villagers", kit = "axes", board = { edge = "crossing" }, sprite = "axeman", tile = "dell", ramp = "ember", faction = "ally",
    brain = "brain_hold", men = 30, might = 7, dodge = 0.05, sight = 8, hearing = 8, move_speed = 0,
    melee = "company_axes", flags = { always_process = true } },
  -- A solitary champion (bible: Solitary champions): one fighter worth a company. Armoured: edges do not bite.
  ruk_alone = actor { name = "Eormen", alone = true, board = { edge = "ladders", armoured = true }, sprite = "sentry", tile = "ruk", ramp = "stone", faction = "ally",
    brain = "brain_hold", men = 100, might = 16, dodge = 0, phys_def = 30, sight = 6, hearing = 10, move_speed = 0,
    melee = "company_axes", flags = { always_process = true } },

  -- The fortress between sieges (modes/fortress.lua): people to talk to, not to fight.
  -- Recruits and folk in the fortress are "hero" actors drawn with their own sprite and colours.
  hero = actor { name = "recruit", sprite = "soldier", ramp = "sea", faction = "neutral", brain = "none",
    health = 50, move_speed = 0, dodge = 0, sight = 0, hearing = 0, flags = { always_process = false } },

  -- The prologue (modes/prologue.lua): Freawyn, the old lord's rider, who comes with you once you have saved her,
  -- and Garmund, the sellsword captain you must beat in single combat.
  pro_rider = actor { name = "Freawyn", sprite = "bowman", tile = "mirel", ramp = "moss", faction = "ally",
    brain = "brain_follower", health = 30, might = 6, dodge = 0.15, sight = 9, hearing = 8, melee = "fists",
    ranged = "host_bow", xp = 0 },
  pro_duelist = actor { name = "Garmund", sprite = "soldier", tile = "aldo", ramp = "sea", faction = "neutral", brain = "none",
    health = 60, might = 9, dodge = 0.1, phys_def = 6, poise = 30, sight = 8, hearing = 8, move_speed = 1,
    melee = "host_spear", xp = 30 },
  -- The keep: the core of a siege. If it falls, the run is lost.
  keep = actor { name = "keep", sprite = "shrine", ramp = "gold", faction = "ally", brain = "none",
    health = 300, phys_def = 20, mag_def = 20, dodge = 0, sight = 0, hearing = 0, move_speed = 0,
    flags = { always_process = true }, corpse = "rubble" },
}

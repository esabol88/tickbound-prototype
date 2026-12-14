-- Every tuning number in the game. See the design bible, "Data schemas > Core globals".
-- Content code must read numbers from here, never hard-code them.
return {
  -- Time model
  tick_rate              = 40,     -- fixed ticks per real second
  step_units             = 8,      -- ticks for one step at speed 1
  overworld_tick_mult    = 10,     -- per-tick systems run this many times per overworld tick
  think_radius           = 10,     -- creatures farther than this from the player do not think
  safety_valve_ticks     = 15,     -- extra ticks allowed with no input before budgets are cut to -1
  inventory_close_extra  = 24,     -- added to the next action after changing gear

  -- Stats
  stat_soft_cap          = 35,
  stat_over_divisor      = 128,
  attribute_start        = 8,
  xp_base                = 100,
  xp_growth              = 1.5,
  points_per_level       = 2,

  -- Resources
  health_base            = 50,
  health_per_endurance   = 10,
  energy_base            = 50,
  energy_per_wits        = 5,
  poise_base             = 40,
  poise_delay            = 36,
  poise_regen            = 0.0125,
  health_delay           = 48,
  health_regen           = 0.001,
  health_regen_food_cost = 0.05,
  creature_energy_regen  = 0.00025,
  food_max               = 100,
  food_drain_ticks       = 432,
  burden_free            = 5,
  burden_min_mult        = 0.8,
  capacity_base          = 40,
  capacity_endurance     = 75,
  low_health_fraction    = 0.2,
  low_health_every       = 40,     -- player actions between warnings
  starving_every         = 20,

  -- Combat
  dodge_base             = 0.10,
  dodge_finesse          = 0.15,
  finesse_dodge_cut      = 0.25,
  crit_luck              = 0.10,
  crit_mult              = 2,
  asleep_mult            = 2,
  unaware_mult           = 1.5,
  vulnerable_mult        = 1.25,
  armour_max_def         = 40,
  armour_max_cut         = 0.6,
  energy_from_damage     = 0.25,
  energy_hit_cap         = 10,
  push_might_range       = 30,
  push_extra_time        = 6,
  shield_energy_per_damage = 0.4,

  -- Status effects
  status_res_armour_cap  = 0.8,
  status_res_endurance   = 0.3,
  status_res_cap         = 0.9,
  boss_decay_mult        = 4,
  bleed_per_tick         = 0.0005,
  poison_per_tick        = 0.001,
  aflame_per_tick        = 0.0032,
  aflame_ignite_tile     = 0.01,
  rot_max_health_cut     = 0.5,

  -- Perception
  player_sight           = 12,
  lamp_radius            = 5,
  dark_light_level       = 0.1,
  sleep_chance           = 0.6,
  sleep_min              = 600,
  sleep_max              = 20000,
  sleep_wake_per_wait    = 0.006,
  wake_chance_per_noise  = 0.05,
  sneak_speed            = 0.5,
  sneak_noise            = 0.25,
  hurt_memory_ticks      = 120,
  search_ticks           = 120,

  -- AI
  flee_scream_chance     = 0.2,
  flee_recover_margin    = 0.2,
  occupied_path_cost     = 8,
  path_recompute_every   = 4,
  path_retry_ticks       = 16,
  path_max_nodes         = 1500,

  -- World
  fire_spread            = 0.02,
  fire_burnout           = 0.008,
  summon_budget          = -6,

  -- Sieges (bible: Run structure, Recruits and companies, Fortress and sieges)
  health_per_man         = 1,      -- a company's health per man
  company_min_strength   = 0.5,    -- damage multiplier of a company with one man left (1 at full strength)
  siege_waves            = 3,      -- waves in one siege (the slice)
  siege_wave_threat      = 60,     -- threat budget of the first wave
  siege_wave_growth      = 1.5,    -- each wave's budget = the last one's x this
  siege_lull_ticks       = 160,
  -- War board (bible: Defense mode)
  board_order_points     = 3,      -- order points each round
  board_move_cost        = 1,      -- moving one company during a wave (free before a wave)
  board_wave_threat      = 800,    -- threat budget of the board's first column (about 8 bands)
  board_wave_growth      = 1.3,    -- each column's budget = the last one's x this
  board_band_blow        = 3,      -- a band of the host strikes 1 pip per this many fighters left (rounded up)
  board_band_blow_max    = 3,      -- and never more than this (a champion's blow comes on top)
  board_ladders          = 3,      -- ladders the host raises at a held wall at once (never more than its places)
  board_climb_rounds     = 2,      -- rounds a band at the foot needs to get its ladders up (no vanguard, or a breach)
  board_repair           = 2,      -- pips of a wall mended by one repair order
  board_repair_cost      = 1,
  board_champion_chance  = 0.5,    -- chance per wave after the first (x waves since) that a champion leads a band
  duel_wounds            = { 3, 4, 5, 6 }, -- wounds a captain can take in a duel, by their Arms (data/duels.lua)
  duel_champion_wounds   = 5,      -- wounds a champion can take
  duel_tell              = 0.5,    -- chance that what a champion says gives his next move away truly: an Arms 2
                                   -- captain who trusts it wins about 3 duels in 4 (Arms 1: 3 in 5; Arms 4: 19 in 20)
  prologue_wall_threat   = 2.5,    -- the outer wall's one wave, x the first siege's threat: blind play loses (20 seeds:
                                    -- ending rounds only wins 3; the vanguard and every order used wins 20)
  prologue_duel_lost     = 1.15,   -- lost Garmund's duel: half his men went home, so the wave is that much heavier
  prologue_inn_logs      = 1,      -- logs to split for Eadwig: one beat, not a chore (modes/prologue.lua)
  prologue_croft_wood    = 1,      -- armfuls of dead wood before the croft's hearth will light
  bond_friend            = 0.25,   -- bonds (bible: Bonds): a company strikes this much harder beside a friend
  bond_rival             = 0.15,   -- and this much softer beside a rival
  prologue_hand_might    = 0.7,    -- the ambush: your sword hand won't close; you fight with the other (x might)
  prologue_bow_burned    = 0.7,    -- Freawyn's bow on the croft's fire: her company's strength after (outer wall, day 1)
  prologue_ealhstan_bonus = 1.25,  -- Ealhstan liked your answer at the gate: his guard's strength on the outer wall
  prologue_ford_rounds   = 4,      -- rounds the ford holds in the croft's flashback before it breaks, whatever you do
  prologue_ford_threat   = 2.0,    -- the ford's wave: heavy enough to feel, before the break
  prologue_duel_wounds   = 4,      -- wounds each side can take in Garmund's duel (modes/prologue.lua)
  prologue_duel_ford     = 0.35,   -- chance Garmund speaks of the ford before a move: always a lie (data/duels.lua)
  duel_refused_bands     = 2,      -- bands like his that join the column when a duel is refused
  board_wall_health      = 10,     -- a wall's pips; the band at its foot hacks at it (0 = breached)
  board_pip_men          = 10,     -- men in one pip of a company's strength
  board_keep_pip         = 10,     -- the keep's health in one pip
  board_drill_edge       = 3,      -- days of drill that give a company an edge against every foe
  board_archer_reach     = 3,      -- your archers reach the ladders and this many bands queued on the ground
  board_enemy_reach      = 3,      -- the first this many bands queued on the ground can shoot the wall's defenders
  -- A run (bible: Run structure)
  run_sieges             = 3,      -- sieges in a run; survive them all to win
  run_first_threat       = 1.7,    -- the first siege's waves x this (later sieges grow by run_siege_growth)
  run_siege_growth       = 1.3,
  run_gap_min            = 6,      -- days until the host returns, at least
  run_gap_max            = 10,     -- and at most (the day is random within the window)
  run_warning_days       = 2,      -- sentries see the host this many days before it arrives
  run_band_delay_max     = 2,      -- days the host can lose, per siege, to scouting parties broken on the road north
  run_band_thin          = 0.9,    -- a forager camp broken: the next siege's waves x this
  run_band_thin_max      = 3,      -- camps that can thin one siege
  leader_orders_every    = 2,      -- the leader's levels per extra order point on the war board
  leader_orders_max      = 3,      -- and at most this many extra
  run_rest_heal          = 0.15,   -- share of its full strength a company in the fortress regains each day
  run_barracks_rest      = 2,      -- rest x this once the barracks is restored
  run_infirmary_save     = 1 / 3,  -- share of the men lost in a siege the infirmary saves
  run_broken_survivors   = 0.2,    -- share of its full strength a broken company brings home with its wounded captain
  run_drill_max          = 5,      -- days of drill a company can bank
  rout_loss              = 0.3,    -- share of its men a company loses when its wall is overrun
  -- Recruits (bible: Recruits and companies > Recruits in a run, Attributes)
  run_stories_dealt      = 25,     -- recruits' stories a run deals out (data/stories.lua)
  run_keep_beds          = 10,     -- recruits the keep sleeps
  run_barracks_beds      = 5,      -- more once the barracks is restored
  run_beds_max           = 15,
  run_bakehouse_rest     = 1.5,    -- rest x this while the bakehouse bakes
  attr_arms              = { 0.8, 1, 1.25, 1 }, -- a company's strength x this, by its captain's Arms (4: solitary)
  attr_hands             = { 1, 0.85, 0.7 },    -- restoring and forge costs x this, by the best Hands at home
  attr_field             = { 1, 1.25, 1.5 },    -- a task's daily haul x this, by its leader's Field
  attr_field_days        = { 0, 0, 1 },         -- and this many days shorter
  -- Beyond the fortress (bible: Exploration; src/expedition.lua)
  run_watches_per_day    = 4,      -- a day away from home passes in watches: morning, midday, evening, night
  trip_screen_watches    = 1,      -- watches each stretch of road crossed costs (out of a gate)
  trip_screens_max       = 0,      -- how far the roads go, in stretches from the gate; 0: they never end
  delve_floor_watches    = 1,      -- watches each floor of the delve you go down costs (climbing back is free)
  delve_floors_max       = 0,      -- the delve's deepest floor; 0: it has no bottom

  -- Movement visuals (never affect logic)
  bump_nudge             = 0.2,
  attack_lean            = 0.25,
  offset_decay           = 0.8,
  recoil_ticks           = 12,

  -- Keys a game mode may override (see "Content recipes > New game mode").
  tunable = {
    food_drain_ticks = true, health_regen = true, poise_regen = true,
    xp_base = true, xp_growth = true, sleep_chance = true,
    wake_chance_per_noise = true, fire_spread = true, player_sight = true,
    think_radius = true,
  },
}

-- World tiles. Every tile the game draws is our own 16 px art (the `hd` of each entry, or an entry on an art/
-- sheet), drawn at twice its size: a world tile is 32 canvas pixels (ZOOM in src/render.lua). The entries'
-- first fields still name cells of the old 8 px pack (Mini Medieval, removed): they are no longer drawn, and
-- the test "every tile the game draws is our own 16 px art" keeps it that way.
--
-- A tile is { sheet, col, row } in 8 px cells; sheet names a key of `sheets` below. Other fields:
--   frames = n, step = s   an animation of n frames, s cells apart (default 1) along the row
--   vary = n               a ground tile with n variants side by side; each cell picks one
--   on = "<tile>"          draw this ground tile first (else the ground of the nearest open neighbour)
--   ground = true          an open floor: objects next to it stand on it
--   wall = "room" | "castle" | "rock" | "forest" | "forest_snow"
--   hd = the same tile at 16 px (tools/drawroom16.py), the art that is drawn
--                          drawn by its neighbours: a border on top, and a face where open ground lies
--                          to the south. face = { sheet, col, row } replaces the face (the hiding
--                          places' tells).
--   doorway = true         an open door: the ground under it, with the wall's border on each side
--   blank = "label"        no art yet: a marked placeholder square, to draw ourselves later
local sheets = {
  units = "base/Units.png", monsters = "base/Monsters.png", animals = "base/Animals.png", icons = "ui/Icons.png",
  ores = "base/Ores.png",
  -- Our own art, not the pack's. The 16 px set is the game's look.
  hero = "art/hero/captain.png",       -- 8 px (tools/drawhero.py)
  hero16 = "art/hero/captain16.png",   -- 16 px (tools/drawhero16.py)
  hero32 = "art/hero/captain32.png",   -- 32 px, cut from Erik's red-caped captain sheet (tools/cuthero32.py)
  hero_carry32 = "art/hero/captain_carry32.png", -- carrying Freawyn (tools/cutpeople32.py cut_carry)
  hero_wounded32 = "art/hero/captain_wounded32.png", -- hurt: sitting, kneeling, falling (cutpeople32.py cut_wounded)
  keep16 = "art/tiles16/keep.png",     -- the keep's floor, walls, door, bed, brazier (tools/drawroom16.py)
  keep32 = "art/tiles32/keep32.png",   -- 32 px keep room art assembled from Erik's Atlas (tools/assembleroom32.py)
  -- Erik's 32 px environment collection (art/env32/README.txt, tools/importenv32.py).
  env_flag = "art/env32/Flagstones.png", env_walls = "art/env32/Walls.png", env_furn = "art/env32/Furnishings.png",
  env_world = "art/env32/World.png", env_keep = "art/env32/Keep.png", env_crypt = "art/env32/CryptAndCastle.png",
  env_weather = "art/env32/Weathering.png", env_wear = "art/env32/Wear.png", env_pass = "art/env32/Pass.png",
  env_stairs = "art/env32/Stairs32.png", -- the recessed stairs (art/env32/Stairs32-README.txt): 2 x 2, down then up
  world16 = "art/tiles16/world.png",   -- the world's tiles (tools/drawtiles16.py)
  ui16 = "art/ui16/frames.png",          -- the interface frames and the recruit mark (tools/drawframes16.py)
  keepset16 = "art/tiles16/keepset.png", -- the keep's furnishings, its wreck, set dressing (tools/drawkeep16.py)
  uniter = "art/folk16/uniter.png",       -- the host's warlord (tools/drawfolk16.py)
  bellwarden = "art/folk16/bellwarden.png", steppe_khan = "art/folk16/steppe_khan.png", -- tools/drawfolk16.py
  -- The creatures at 16 px (tools/drawbeasts16.py).
  bog_hound16 = "art/beasts16/bog_hound.png",
  war_hound16 = "art/beasts16/war_hound.png",
  marsh_rat16 = "art/beasts16/marsh_rat.png",
  marsh_spitter16 = "art/beasts16/marsh_spitter.png",
  stone_sentry16 = "art/beasts16/stone_sentry.png",
  -- Everyone else at 16 px (tools/drawpeople16.py).
  aldo16 = "art/people16/aldo.png",
  hesk16 = "art/people16/hesk.png",
  mirel16 = "art/people16/mirel.png",
  tam16 = "art/people16/tam.png",
  bram16 = "art/people16/bram.png",
  sella16 = "art/people16/sella.png",
  hild16 = "art/people16/hild.png",
  wenna16 = "art/people16/wenna.png",
  corran16 = "art/people16/corran.png",
  dell16 = "art/people16/dell.png",
  ruk16 = "art/people16/ruk.png",
  hanna16 = "art/people16/hanna.png",
  host_spearman16 = "art/people16/host_spearman.png",
  host_axeman16 = "art/people16/host_axeman.png",
  host_bowman16 = "art/people16/host_bowman.png",
  cultist16 = "art/people16/cultist.png",
  bearer16 = "art/people16/bearer.png",
  over = "base/Overworld.png", walls = "base/Walls.png", items = "base/Items.png", misc = "base/Misc.png",
  interior = "kingdom/Interior.png", furniture = "kingdom/Furniture.png", deco = "kingdom/Decorations.png",
  fixtures = "kingdom/Fixtures.png", court = "kingdom/Units.png", kmisc = "kingdom/Misc.png",
  cave = "cave/Interior.png", cavemon = "cave/Monsters.png", cmisc = "cave/Misc.png",
}

-- A figure from base/Units.png: its idle loop, six frames from column 3.
local function unit(row) return { "units", 3, row, frames = 6 } end
-- A figure from kingdom/Units.png: two frames, 9 columns apart.
local function court(col, row) return { "court", col, row, frames = 2, step = 9 } end
-- A figure that has a 16 px four-way sheet (tools/drawfolk16.py) as well as its 8 px pack figure.
local function hd16(t, sheet) t.hd = { sheet, 0, 0, hero = true, size = 16 }; return t end

local TL = {
  sheets = sheets,
  -- By terrain id (data/terrain.lua).
  terrain = {
    floor = { "interior", 21, 10, ground = true, hd = { "keep16", 0, 0, size = 16, vary = 4, ground = true }, hd32 = { "env_flag", 0, 0, size = 32, vary = 8, ground = true } }, -- the collection's flagstones, made to sit side by side
    road = { "over", 12, 38, vary = 2, ground = true },
    gravel = { "over", 0, 0, vary = 4, ground = true },
    grass = { "over", 0, 1, vary = 4, ground = true },
    weeds = { "over", 0, 2, vary = 4, ground = true },
    rubble = { "cmisc", 0, 3, on = "gravel", ground = true },
    ash = { "cmisc", 0, 7, on = "gravel", ground = true },
    debris = { "cmisc", 2, 3, on = "gravel", ground = true },
    water = { "over", 3, 35, ground = true },
    swamp = { "over", 15, 35, ground = true },
    wall = { wall = "room" },
    parapet = { wall = "castle" },
    rock = { wall = "rock" },
    loose_stone = { wall = "room", face = { "walls", 13, 53 } },
    bricked_door = { wall = "room", face = { "interior", 28, 1 } },
    door_closed = { "interior", 5, 48, on = "floor", hd = { "keep16", 6, 0, size = 16 }, hd32 = { "keep32", 6, 0, size = 32 } },
    door_open = { doorway = true }, -- an empty gap in the wall: the floor, framed by the wall's edge
    door_locked = { "interior", 4, 48, on = "floor" },
    sealed_door = { "interior", 9, 47, on = "floor" },
    gate = { "fixtures", 10, 13, on = "road" },
    web = { "kmisc", 0, 34 },
    fire = { "kmisc", 0, 29, frames = 2 },
    brazier = { "deco", 4, 58, frames = 4, above = true, hd = { "keep16", 8, 1, size = 16, frames = 2, above = true }, hd32 = { "keep32", 8, 1, size = 32, above = true } },
    signal_fire = { "kmisc", 0, 29, frames = 2 },
    cold_brazier = { blank = "cold brazier" },
    forge_fire = { "fixtures", 7, 12, frames = 2 },
    oven = { "fixtures", 7, 12, frames = 2 }, -- the forge's fire for now (16 px: TL.terrain.oven.hd below)
    cold_hearth = { "fixtures", 7, 14 },
    shrine = { blank = "shrine" },
    memorial = { blank = "memorial" },
    bed = { "furniture", 28, 0, hd = { "keep16", 7, 0, size = 16 } },
    bunk = { "furniture", 36, 0 },
    cot = { "furniture", 28, 13 },
    workbench = { "fixtures", 1, 8 },
    practice_post = { "misc", 0, 48 },
    bookcase = { "kmisc", 0, 21 },
    false_bookcase = { "kmisc", 0, 21 },
    barrels = { "kmisc", 0, 1 },
    heap = { "cmisc", 2, 7 },
    choked = { "cmisc", 2, 7, on = "gravel" },
    well = { blank = "well" },
    stairs_down = { "interior", 23, 46 },
    stairs_up = { "interior", 23, 50 },
    keep_stair = { "interior", 23, 50 },      -- 8 px: the stair up for now (16 px: tools/drawtiles16.py)
    keep_stair_down = { "interior", 23, 50 }, -- 8 px: the stair up for now
    war_table = { "fixtures", 1, 8 },      -- 8 px: the workbench for now
    crack = { blank = "crack" },
    cache = { "kmisc", 0, 0 },
    -- Beyond the gates (src/expedition.lua): 16 px only; the 8 px look borrows the nearest pack tile.
    snow = { "over", 0, 0, vary = 4, ground = true },
    trail = { "over", 12, 38, vary = 2, ground = true },
    pine = { blank = "pine" },
    forest = { wall = "forest" },
    forest_snow = { wall = "forest_snow" },
    boulder = { "cmisc", 2, 7 },
    tent = { blank = "tent" },
    siege_game = { blank = "siege game" }, -- Hunlaf's board in the prologue's inn: no art yet
    ice = { blank = "thin ice" },          -- the prologue's pond (modes/prologue.lua): no art yet
    dead_horse = { blank = "dead horse" },
    hoofprints = { blank = "hoofprints" }, cairn = { blank = "cairn" }, gallows = { blank = "gallows" }, -- no art yet
    signpost = { blank = "signpost" }, handcart = { blank = "handcart" }, stream = { blank = "black water" },
    stepping_stones = { blank = "stepping stones" }, -- the rider's horse on the Graven road: no art yet
    campfire = { "kmisc", 0, 29, frames = 2 },
    stash_wood = { "kmisc", 0, 1 },
    stash_stone = { "cmisc", 2, 7 },
    stash_iron = { "kmisc", 0, 0 },
    stash_pitch = { "kmisc", 0, 1 },
    -- Keep props (hd from keepset16, hd32 from assembleroom32.py)
    keep_bed_top    = { "furniture", 28, 0, hd = { "keepset16",  0,  3, size = 16 }, hd32 = { "keep32", 0, 1, size = 32 } },
    keep_bed_bot    = { "furniture", 28, 0, hd = { "keepset16",  1,  3, size = 16 }, hd32 = { "keep32", 1, 1, size = 32 } },
    keep_armour_top = { "fixtures",  1,  8, hd = { "keepset16",  8,  2, size = 16 }, hd32 = { "keep32", 2, 1, size = 32 } },
    keep_armour_bot = { "fixtures",  1,  8, hd = { "keepset16",  8,  2, size = 16 }, hd32 = { "keep32", 3, 1, size = 32 } },
    keep_chest      = { "kmisc",     0,  0, hd = { "keepset16", 11,  3, size = 16 }, hd32 = { "keep32", 4, 1, size = 32 } },
    keep_sconce     = { "deco",      4, 58, hd = { "keepset16", 10, 12, size = 16 }, hd32 = { "keep32", 5, 1, size = 32 } },
    keep_books      = { "kmisc",     0, 21, hd = { "keepset16", 12,  2, size = 16 }, hd32 = { "keep32", 6, 1, size = 32 } },
    keep_hearth_top = { "fixtures",  7, 14, hd = { "keepset16",  7,  4, size = 16 }, hd32 = { "keep32", 0, 2, size = 32 } },
    keep_hearth_bot = { "fixtures",  7, 14, hd = { "keepset16",  7,  4, size = 16 }, hd32 = { "keep32", 1, 2, size = 32 } },
    keep_tap_l      = { "fixtures",  1,  8, hd = { "keepset16",  2, 12, size = 16 }, hd32 = { "keep32", 2, 2, size = 32 } },
    keep_tap_m      = { "fixtures",  1,  8, hd = { "keepset16",  4, 12, size = 16 }, hd32 = { "keep32", 3, 2, size = 32 } },
    keep_tap_r      = { "fixtures",  1,  8, hd = { "keepset16",  6, 12, size = 16 }, hd32 = { "keep32", 4, 2, size = 32 } },
    keep_banner_top = { "fixtures",  1,  8, hd = { "keepset16",  8, 12, size = 16 }, hd32 = { "keep32", 5, 2, size = 32 } },
    keep_banner_bot = { "fixtures",  1,  8, hd = { "keepset16",  8, 12, size = 16 }, hd32 = { "keep32", 6, 2, size = 32 } },
    keep_shelf_tl   = { "kmisc",     0, 21, hd = { "keepset16", 12,  2, size = 16 }, hd32 = { "keep32", 0, 3, size = 32 } },
    keep_shelf_tm   = { "kmisc",     0, 21, hd = { "keepset16", 13,  2, size = 16 }, hd32 = { "keep32", 1, 3, size = 32 } },
    keep_shelf_tr   = { "kmisc",     0, 21, hd = { "keepset16", 14,  2, size = 16 }, hd32 = { "keep32", 2, 3, size = 32 } },
    keep_shelf_bl   = { "kmisc",     0, 21, hd = { "keepset16", 12,  2, size = 16 }, hd32 = { "keep32", 3, 3, size = 32 } },
    keep_shelf_bm   = { "kmisc",     0, 21, hd = { "keepset16", 13,  2, size = 16 }, hd32 = { "keep32", 4, 3, size = 32 } },
    keep_shelf_br   = { "kmisc",     0, 21, hd = { "keepset16", 14,  2, size = 16 }, hd32 = { "keep32", 5, 3, size = 32 } },
    keep_rug_tl     = { "interior", 21, 10, ground = true, hd = { "keepset16",  6, 11, size = 16, ground = true }, hd32 = { "keep32", 0, 4, size = 32, ground = true } },
    keep_rug_tm     = { "interior", 21, 10, ground = true, hd = { "keepset16",  7, 11, size = 16, ground = true }, hd32 = { "keep32", 1, 4, size = 32, ground = true } },
    keep_rug_tr     = { "interior", 21, 10, ground = true, hd = { "keepset16",  8, 11, size = 16, ground = true }, hd32 = { "keep32", 2, 4, size = 32, ground = true } },
    keep_rug_ml     = { "interior", 21, 10, ground = true, hd = { "keepset16",  9, 11, size = 16, ground = true }, hd32 = { "keep32", 0, 5, size = 32, ground = true } },
    keep_rug_mm     = { "interior", 21, 10, ground = true, hd = { "keepset16", 10, 11, size = 16, ground = true }, hd32 = { "keep32", 1, 5, size = 32, ground = true } },
    keep_rug_mr     = { "interior", 21, 10, ground = true, hd = { "keepset16", 11, 11, size = 16, ground = true }, hd32 = { "keep32", 2, 5, size = 32, ground = true } },
    keep_rug_bl     = { "interior", 21, 10, ground = true, hd = { "keepset16", 12, 11, size = 16, ground = true }, hd32 = { "keep32", 0, 6, size = 32, ground = true } },
    keep_rug_bm     = { "interior", 21, 10, ground = true, hd = { "keepset16", 13, 11, size = 16, ground = true }, hd32 = { "keep32", 1, 6, size = 32, ground = true } },
    keep_rug_br     = { "interior", 21, 10, ground = true, hd = { "keepset16", 14, 11, size = 16, ground = true }, hd32 = { "keep32", 2, 6, size = 32, ground = true } },
    keep_candle     = { "deco",      4, 58, hd = { "keepset16", 10, 12, size = 16 }, hd32 = { "keep32", 7, 0, size = 32 } },
  },
  -- By sprite name (data/actors.lua, data/items.lua, corpses).
  sprites = {
    -- Four-way figures (hero = true): src/render.lua heroTile picks the frame by facing and pose.
    player = { "hero", 0, 0, hero = true, hd = { "hero16", 0, 0, hero = true, size = 16 },
      -- classic: the first captain walks as he always did, on the walk's own clock with the hop (src/render.lua)
      hd32 = { "hero32", 0, 0, hero = true, size = 32, classic = true } },
    soldier = unit(33),
    axeman = unit(52),
    bowman = unit(18),
    champion = court(0, 4),
    hound = { "animals", 0, 16, frames = 4 },
    rat = { "cavemon", 0, 3, frames = 4 },
    spitter = { "monsters", 0, 6, frames = 2, step = 2 },
    cultist = unit(22),
    sentry = { "monsters", 0, 2, frames = 4 },
    bearer = { "monsters", 0, 8, frames = 2, step = 2 },
    shrine = { blank = "shrine" },
    corpse = { "items", 0, 42 },
    potion = { "items", 4, 11 },
    ration = { "items", 1, 22 },
    key = { blank = "key" },
    i_blade = { "items", 0, 0 },
    i_axe = { "items", 0, 4 },
    i_coat = { blank = "coat" },
    i_shield = { blank = "shield" },
  },
  -- By recruit or folk id: each person's own figure.
  people = {
    aldo = hd16(unit(42), "aldo16"),     -- captain of spears
    mirel = hd16(unit(19), "mirel16"),   -- master of bows
    tam = hd16(unit(75), "tam16"),       -- farmer with a pike
    hesk = hd16(unit(34), "hesk16"),     -- keeper of the guard, an old swordsman
    bram = hd16(unit(64), "bram16"),     -- woodcutter
    sella = hd16(unit(20), "sella16"),   -- hunter
    hild = hd16(unit(63), "hild16"),     -- smith
    wenna = hd16(unit(24), "wenna16"),   -- herbwoman
    corran = hd16(unit(53), "corran16"), -- old sergeant
    -- Recruits found through their stories (data/stories.lua): 16 px only.
    dell = { "dell16", 0, 0, hero = true, size = 16 },   -- a man from a burned village
    ruk = { "ruk16", 0, 0, hero = true, size = 16 },     -- the thing from under the mine
    hanna = { "hanna16", 0, 0, hero = true, size = 16 }, -- a baker from the valley farms
    -- Creatures drawn as people (data/actors.lua tile): 16 px only.
    host_spearman = { "host_spearman16", 0, 0, hero = true, size = 16 },
    host_axeman = { "host_axeman16", 0, 0, hero = true, size = 16 },
    host_bowman = { "host_bowman16", 0, 0, hero = true, size = 16 },
    cultist = { "cultist16", 0, 0, hero = true, size = 16 },
    bog_hound = { "bog_hound16", 0, 0, hero = true, size = 16 },
    war_hound = { "war_hound16", 0, 0, hero = true, size = 16 },
    marsh_rat = { "marsh_rat16", 0, 0, hero = true, size = 16 },
    marsh_spitter = { "marsh_spitter16", 0, 0, hero = true, size = 16 },
    stone_sentry = { "stone_sentry16", 0, 0, hero = true, size = 16 },
    bearer = hd16({ "monsters", 0, 8, frames = 2, step = 2 }, "bearer16"),
    -- The pegs of Hunlaf's game (data/recruits.lua toy_*): no art yet.
    cuthred = { blank = "Cuthred" }, -- no figure yet: the placeholder
    toy_spears = { blank = "toy spears" }, toy_bows = { blank = "toy bows" }, toy_pikes = { blank = "toy pikes" },
  },
  -- People at 16 px, drawn from pose sheets (tools/drawfolk16.py), not yet anyone in the game.
  folk16 = {
    bellwarden = { "bellwarden", 0, 0, hero = true, size = 16 },
    steppe_khan = { "steppe_khan", 0, 0, hero = true, size = 16 },
    uniter = { "uniter", 0, 0, hero = true, size = 16 }, -- the antagonist: not yet in the game
  },
  -- Icons in the interface: each resource, and the mark for "someone may join you".
  icons = {
    wood = { "over", 8, 44 }, stone = { "ores", 1, 11 }, iron = { "ores", 1, 1 }, pitch = { "kmisc", 0, 1 },
    recruit = { "icons", 7, 16, hd = { "ui16", 11, 0 } }, -- 8 px cells of art/ui16/frames.png
    pointer = { "icons", 0, 0, hd = { "ui16", 12, 0 } },
  },
}

-- The 16 px world tiles (tools/drawtiles16.py writes data/tiles16.lua): each becomes its tile's hd, drawn
-- instead of the pack's. Faces are walls; src/render.lua reads them as TL.faces16.
local T16 = require("data.tiles16")
local function hd(e)
  local t = { "world16", e[1], e[2], size = 16 }
  for k, v in pairs(e) do if type(k) == "string" then t[k] = v end end
  return t
end
for _, group in ipairs({ "terrain", "sprites", "icons" }) do
  for id, e in pairs(T16[group]) do
    local t = TL[group][id]
    assert(t, "data/tiles16.lua: no tile '" .. id .. "' in " .. group)
    t.hd = hd(e)
  end
end
TL.terrain.oven.hd = TL.terrain.oven.hd or TL.terrain.forge_fire.hd
TL.faces16 = {}
for id, e in pairs(T16.faces) do TL.faces16[id] = hd(e) end
-- The keep's furnishings and set dressing at 16 px (tools/drawkeep16.py writes data/keepset16.lua). New terrain
-- has no 8 px art. Decor is drawn over a tile by src/render.lua (map decor).
local KS = require("data.keepset16")
local function ks(e)
  local t = { "keepset16", e[1], e[2], size = 16 }
  for k, v in pairs(e) do if type(k) == "string" then t[k] = v end end
  return t
end
for id, e in pairs(KS.terrain) do
  TL.terrain[id] = TL.terrain[id] or { blank = id:gsub("_", " "), ground = e.ground }
  TL.terrain[id].hd = ks(e)
end
TL.terrain.steps = { "interior", 21, 10, ground = true, hd = TL.terrain.floor.hd } -- the flight is drawn as decor
TL.decor = {}
for id, e in pairs(KS.decor) do TL.decor[id] = ks(e) end
TL.terrain.loose_stone.face.hd = TL.faces16.loose_stone
TL.terrain.bricked_door.face.hd = TL.faces16.bricked_door

-- Erik's 32 px environment collection keeps the 16 px sheets' layout, cell for cell: World.png is
-- art/tiles16/world.png and Furnishings.png is art/tiles16/keepset.png (its row 13 is new furniture). So every
-- 16 px piece from those sheets gets a 32 px twin at the same cell (hd32 on the 16 px table; src/render.lua
-- drawTile takes it). Pieces that already have their own hd32 (the floor, the keep room's Atlas art) keep it.
do
  local SWAP = { world16 = "env_world", keepset16 = "env_furn" }
  local function twin(t)
    if type(t) ~= "table" or t.hd32 ~= nil or t.size ~= 16 or not SWAP[t[1]] then return end
    local c = {}
    for k, v in pairs(t) do c[k] = v end
    c[1], c.size = SWAP[t[1]], 32
    t.hd32 = c
  end
  for _, e in pairs(TL.terrain) do
    twin(e.hd)
    if e.face then twin(e.face.hd) end
  end
  for _, e in pairs(TL.sprites) do twin(e.hd) end
  for _, e in pairs(TL.decor) do twin(e) end
  for _, e in pairs(TL.faces16) do twin(e) end
end
-- The keep's stairs, recessed into the masonry and met from below (Erik's Recessed set): a 2 x 2 arch laid over
-- the wall, its lower row on the stair tile you bump. maps/fortress.lua places them as decor.
TL.decor.alcove_down = { "env_stairs", 0, 0, size = 32, w = 2, h = 2 }
TL.decor.alcove_up = { "env_stairs", 2, 0, size = 32, w = 2, h = 2 }

-- The pool of characters (data/roster.lua, tools/importroster.py): Erik's complete roster, 32 px, three facings
-- and a mirrored left (layout = "roster", src/render.lua heroTile), each with a painted portrait. The named people
-- get one each, and the rest are the fortress's residents (modes/fortress.lua). TL.roster32 lists them in order.
TL.roster32 = {}
TL.rosterById = {}
-- Art round 8 (art/people8): these figures' sheets carry a side-on jog strip, as the keep's residents' do
-- (tools/composepeople8.py writes art/people8/sheets/<id>.png).
local JOG8 = {}
for id in ("05 08 09 10 11 12 14 16 17 18 21 23 25 26 27 28 30 31 32 36 38 43 49 55 65 67"):gmatch("%d+") do JOG8[id] = true end
for _, e in ipairs(require("data.roster")) do
  local key = "roster" .. e.id
  local jog = JOG8[e.id] or nil
  sheets[key] = jog and ("art/people8/sheets/" .. e.id .. ".png") or e.sprite
  local t = { key, 0, 0, hero = true, size = 32, layout = "roster", note = e.name, portrait = e.portrait, jog = jog }
  TL.rosterById[e.id] = e
  TL.roster32[#TL.roster32 + 1] = t
  TL.people["resident" .. e.id] = { key, 0, 0, hero = true, size = 32, layout = "roster", jog = jog, hd32 = t }
end
-- The keep's fourteen residents in their own figures (art round 5, pack B: tools/importkeep5.py): the roster's
-- layout, six columns wide, with each one's jog strip side on. src/home.lua dresses a resident in keep5_<id>.
TL.keep5, TL.keep5work = {}, {}
for _, id in ipairs({ "garm", "cuth", "osric", "old", "wenna", "hal", "archer", "axe", "bram", "hild", "hanna", "asta", "rusk", "pell" }) do
  local key = "keep5_" .. id
  sheets[key] = "art/keep5/residents/" .. id .. ".png"
  local t = { key, 0, 0, hero = true, size = 32, layout = "roster", jog = true }
  TL.people[key] = { key, 0, 0, hero = true, size = 32, layout = "roster", jog = true, hd32 = t }
  TL.keep5[id] = key
  -- the two work poses (src/render.lua: while a working resident stands)
  sheets[key .. "w"] = "art/keep5/residents/" .. id .. "_work.png"
  TL.people[key .. "w"] = { key .. "w", 0, 0, size = 32, frames = 2, step = 1 }
  TL.keep5work[id] = key .. "w"
end
-- The named people's 32 px figures. Eadburh is the roster's Eadburh; the rest take figures in order.
TL.rosterNamed = { hanna = "48" }
do
  local taken, order = { ["48"] = true }, { "aldo", "mirel", "tam", "hesk", "bram", "sella", "dell", "hild", "wenna", "corran" } -- not Eormen: he is the thing from under the mine
  local i = 1
  for _, id in ipairs(order) do
    while TL.roster32[i] and taken[TL.roster32[i][1]:sub(7)] do i = i + 1 end
    if TL.roster32[i] then TL.rosterNamed[id] = TL.roster32[i][1]:sub(7); taken[TL.rosterNamed[id]] = true; i = i + 1 end
  end
  -- Freawyn (mirel) is chosen, not dealt: figure 32 (Mara Yarrow), brown hair and a green tunic, a rider who
  -- shoots. The figure she was dealt goes back to the residents.
  taken[TL.rosterNamed.mirel or ""] = nil
  TL.rosterNamed.mirel, taken["32"] = "32", true
  -- Old Ealhstan (hesk) is chosen too: figure 62 (Elder Sablefur), a white-maned old warrior (Erik, 2026-12-15).
  taken[TL.rosterNamed.hesk or ""] = nil
  TL.rosterNamed.hesk, taken["62"] = "62", true
  -- The prologue's speakers who are not recruits wear a chosen figure and its portrait (Erik, 2026-12-15):
  -- Eadwig the innkeeper is 55 (Tomas Taproom), Old Hunlaf is 19 (Old Wonred). Keyed by the name they speak under.
  TL.speakerFigure = { ["Eadwig"] = "55", ["Old Hunlaf"] = "19" }
  for _, num in pairs(TL.speakerFigure) do taken[num] = true end
  for id, num in pairs(TL.rosterNamed) do
    if TL.people[id] then TL.people[id].hd32 = TL.people["resident" .. num].hd32 end
  end
  -- Residents use the figures no named person has.
  TL.residents = {}
  for _, t in ipairs(TL.roster32) do
    if not taken[t[1]:sub(7)] then TL.residents[#TL.residents + 1] = "resident" .. t[1]:sub(7) end
  end
end
-- The prologue's people in the first captain's style (SCYLD-Eight.zip, tools/importeight.py):
-- art/people32/<file>.png in the roster's layout. They replace the dealt roster figures; the portraits stay as
-- they are (TL.rosterNamed, TL.speakerFigure). Keyed by the tile the game asks for.
-- Erik's crowd (data/crowd.lua, tools/importcrowd.py): people who walk and run, layout "crowd" (src/render.lua
-- heroTile). TL.people.crowd_<id>; TL.crowd[group] lists the keys: Villagers, Keep (our soldiers), Host (the
-- clans); TL.crowd.adults and .children split the villagers.
TL.crowd = { Villagers = {}, Keep = {}, Host = {}, children = {}, adults = {} }
TL.crowdById = {}
for _, e in ipairs(require("data.crowd")) do
  local key = "crowd_" .. e.id
  sheets[key] = e.sprite
  local t = { key, 0, 0, hero = true, size = 32, layout = "crowd" }
  TL.people[key] = { key, 0, 0, hero = true, size = 32, layout = "crowd", hd32 = t }
  TL.crowdById[e.id] = e
  local g = TL.crowd[e.group]
  if g then g[#g + 1] = key end
  if e.group == "Villagers" then
    local list = e.child and TL.crowd.children or TL.crowd.adults
    list[#list + 1] = key
  end
end

-- Who lives in the fortress (modes/fortress.lua placeResidents): the keep's soldiers and the valley's folk,
-- taken in turn so no two of a kind stand together, the children among the folk.
TL.fortressFolk = {}
do
  local at = { Keep = 1, adults = 1, children = 1 }
  local pattern = { "Keep", "adults", "Keep", "adults", "children" }
  local total = #TL.crowd.Keep + #TL.crowd.adults + #TL.crowd.children
  local p = 0
  while #TL.fortressFolk < total do
    p = p % #pattern + 1
    local kind = pattern[p]
    local key = TL.crowd[kind][at[kind]]
    if key then TL.fortressFolk[#TL.fortressFolk + 1] = key; at[kind] = at[kind] + 1 end
  end
end

-- The captain carrying Freawyn through the blizzard, in the hero's own layout (modes/prologue.lua Prologue.figure).
TL.people.captain_carry = { "hero_carry32", 0, 0, hero = true, size = 32,
  hd32 = { "hero_carry32", 0, 0, hero = true, size = 32 } }
-- The captain hurt and hunched by the inn's table at the start (art/hero/captain_wounded32.png, row 2 column 1:
-- kneeling, facing out, his arms round his middle; Erik, 2026-12-15, not the frame slumped onto a table that
-- isn't under him): one still frame (still: src/render.lua heroTile).
TL.people.captain_slumped = { "hero_wounded32", 1, 2, hero = true, still = true, size = 32,
  hd32 = { "hero_wounded32", 1, 2, hero = true, still = true, size = 32 } }
TL.drawn32 = { mirel = "freawyn", aldo = "garmund", tam = "osric", hesk = "old_ealhstan", cuthred = "cuthred",
               eadwig = "eadwig", hunlaf = "old_hunlaf", hildeburh = "hildeburh" }
for id, file in pairs(TL.drawn32) do
  local key = "p32_" .. file
  sheets[key] = "art/people32/" .. file .. ".png"
  -- classic: they walk as the first captain does, step A, idle, step B, idle on the walk's own clock, with the hop
  -- (src/render.lua heroTile). Their sheets are Erik's, in his style (tools/importeight.py, SCYLD-Eight.zip).
  local t = { key, 0, 0, hero = true, size = 32, layout = "roster", classic = true }
  if TL.people[id] then TL.people[id].hd32 = t
  else TL.people[id] = { key, 0, 0, hero = true, size = 32, layout = "roster", classic = true, hd32 = t } end
end
-- The 04G characters (art/chars48, src/chars48.lua): mark the figures that are one of the ten. The tile world draws
-- a marked figure from the new sheets (src/render.lua); the old art stays for every other use.
do
  local function mark(entry, name)
    if not entry then return end
    local t = {}
    for k, v in pairs(entry.hd32 or entry) do t[k] = v end
    t.c48 = name
    entry.hd32 = t
  end
  mark(TL.sprites.player, "Captain") -- (its hd32 is the 32 px captain)
  for id, name in pairs({ aldo = "Garmund", tam = "Osric", bram = "Beorn", sella = "Hrefna", dell = "Brand",
                          ["crowd_Spear-Watch"] = "Spear-Watch", ["crowd_Clan-Sword-Guard"] = "Clan-Sword-Guard" }) do
    mark(TL.people[id], name)
  end
  for id, name in pairs({ garm = "Garmund", osric = "Osric", wenna = "Wenna", hal = "Halvar", archer = "Hrefna", axe = "Beorn" }) do
    mark(TL.people[TL.keep5[id]], name)
  end
end
return TL

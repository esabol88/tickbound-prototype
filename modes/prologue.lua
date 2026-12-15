-- The prologue (Erik, 2026-12-13): how the reluctant captain came to the fortress and took command. About half an
-- hour, five chapters; seasoned players skip it and lose nothing the campaign needs.
--
-- The shape is Rek's road to Dros Delnoch in Gemmell's Legend (a man running from the war whom the war comes to
-- fetch), told in our own people and place. The whole arc keeps Coyne's five commandments, and so does each
-- chapter, more quietly:
--   inciting incident  Freawyn, the old lord's rider, was riding to find YOU, with a sealed letter (chapter 2)
--   complications      the host hunts the letter; the fortress is abandoned; you need a company to get there
--   turning point      Lord Hrothmund is dead: the letter is an order from a dead man (end of chapter 4)
--   crisis             at the gate: read it aloud and take a hopeless fortress, or burn it and go south
--   climax             your choice, then holding the outer wall (the war board, one wave)
--   resolution         the high seat in a roofless hall: day 1 of the campaign
-- One debt runs through it, rising a rung a chapter: what you owe the innkeeper (chapter 1), whether you stay
-- with the rider who trusts you (chapter 3), and what you owe the man who spared you after you deserted at the
-- ford (chapter 5). The player answers the same question five times.
--
-- What it hands the campaign (main.lua finishPrologue; src/run.lua): the captain's name, his level and
-- experience, and the choices (game.pro.f). Reading the order: the letter names one of the fortress's hiding
-- places. Burning it: the men are slow to follow (orders on the war board are held, not tapped), and an old
-- habit comes back (double-tap away from an enemy to spring clear: Game:backstep). Neither is needed to play.
--
-- Like the fortress, this mode only shows and asks: it sets game.prompt and game.fade; main.lua shows them.
local U = require("src.util")
local R = require("src.rules")
local S = require("src.status")

local Prologue = {
  id = "prologue",
  name = "The road to the fortress",
  map = "prologue_inn",
  globals = { food_drain_ticks = 1e9 },
  intro = "Arrows move; walk into people and things to use them. F1 for help.", -- logged at the start; the opening hides it
}

Prologue.CHAPTERS = {
  { map = "prologue_inn", title = "I. The road south" },
  { map = "prologue_road", title = "II. The Graven road", legs = { "prologue_woods", "prologue_crossroads", "prologue_road" } },
  { map = "prologue_croft", title = "III. The cold night", legs = { "prologue_crossroads_north", "prologue_track", "prologue_blizzard", "prologue_croft" } },
  { map = "prologue_camp", title = "IV. The price of a company" },
  { map = "prologue_gate", title = "V. The outer wall" },
}
Prologue.pendingName = nil -- main.lua sets the captain's name here before it makes the game

-- Faces on the popups (src/render/board.lua drawPrompt): { sprite, ramp, person }.
local FACE = {
  freawyn = { "portrait_mirel", "moss", "mirel" }, garmund = { "portrait_aldo", "sea", "aldo" },
  ealhstan = { "portrait_hesk", "gold", "hesk" }, osric = { "portrait_tam", "bone", "tam" },
}

local function N(game) return game.pro.name end

local function objective(game, text) game.pro.goal = text; game:msg("{c1}" .. text .. "{white}") end

-- Someone in the scene: a "hero" actor (data/actors.lua: neutral, still) wearing a person's figure.
local function person(game, id, x, y, name, tile, sprite, ramp)
  local a = game:spawn("hero", x, y)
  a.def = U.copy(a.def)
  a.def.tile, a.def.sprite, a.def.ramp = tile, sprite or "soldier", ramp or "bone"
  a.name, a.npc = name, id
  return a
end

local function find(game, id)
  for _, a in ipairs(game.world.actors) do if a.npc == id and not a.dead then return a end end
end

local function heal(game)
  local p = game.player
  p.dead = false
  p.status, p.fresh, p.buffs, p.cooldowns = {}, {}, {}, {}
  p.health, p.poise, p.energy = R.maxHealth(game, p), R.maxPoise(game, p), R.maxEnergy(game, p)
  p.since_hurt = 100000
  p.move_fraction, p.warp = 1, false
  game.running, game.overtime, game.block = 0, 0, 0
end

-- The roster's 32 px figures (data/tiles.lua TL.residents) for the nameless: the innkeeper, the drunk, the men.
local function resident(game, k)
  local list = game.D.tiles.residents or {}
  if #list == 0 then return nil end
  return list[(k - 1) % #list + 1]
end

-- The nameless, cast from Erik's crowd (data/crowd.lua) by role (2026-12-15): the inn's men in work clothes and a
-- traveller's good coat, Garmund's sellswords and the gate's guards in the keep's blue, a mother and her boy on
-- the road, the host's outriders in the clans' red. A role whose figure is missing falls back to the roster.
local CAST = {
  carter = "Man-Porter", traveller = "Man-Alderman", drover = "Man-Crofter", opponent = "Man-Beggar",
  sellsword = { "Spear-Watch", "Shield-Sentry", "Axe-Forester", "Bow-Warden", "Sword-Captain" },
  guard = { "Spear-Veteran", "Shield-Guard", "Axe-Sergeant" },
  mother = "Woman-Weaver", boy = "Boy-Patches",
  outrider = { host_spearman = { "Clan-Spear-Rider", "Clan-Spear-Elder" }, host_bowman = { "Clan-Bow-Raider" } },
}
local function cast(game, role, k, fallback)
  local id = CAST[role]
  if type(id) == "table" then id = id[(k - 1) % #id + 1] end
  local key = id and "crowd_" .. id
  if key and game.D.tiles.people[key] then return key end
  return resident(game, fallback or 1)
end

---------------------------------------------------------------------------
-- Chapters
---------------------------------------------------------------------------
local setup = {}

-- Move to chapter n: a fade, the new place, its people, its first lines.
function Prologue.go(game, n)
  game.fade = function() Prologue.enter(game, n) end
end

local enterMap, startLeg -- (the legs, below)
function Prologue.enter(game, n)
  local ch = Prologue.CHAPTERS[n]
  local pro = game.pro
  pro.ch, pro.stage = n, nil
  local first = ch.legs and ch.legs[1] or ch.map
  if n > 1 or game.mapId ~= ch.map then enterMap(game, first)
  else pro.leg, pro.legSteps, pro.said = first, 0, pro.said or {} end
  heal(game)
  if pro.handMight and n >= 3 and game.player.attr then -- the hand, bound up again after the ambush
    game.player.attr.might, pro.handMight = pro.handMight, nil
  end
  game:msg("{c1}" .. ch.title .. "{white}")
  startLeg(game, first)
end

function Prologue.on_start(game)
  game.pro = { ch = 1, name = Prologue.pendingName or "Ecgwulf", f = {}, wood = 0, moves = 0 }
  Prologue.pendingName = nil
  Prologue.enter(game, 1)
end

---------------------------------------------------------------------------
-- I. The road south: the Golden Hart. Debt, rung one: three nights you can't pay for.
--   inciting: you come to at a table, bleeding, owing; complication: Eadwig stands in the door, and Cuthred
--   knows your face; turning point: Eadwig offers a way to square it; crisis: work it off, or slip out the back;
--   climax: you do one; resolution: he won't take your money. (The inn brief, Erik, 2026-12-13.)
--
-- The opening: black, a line spoken in the dark, the room heard before it is seen; then the inn fades in with no
-- interface, the captain slumped at the table. The first step the player takes stands him up, and the interface
-- comes with him. Any key cuts the dark short.
---------------------------------------------------------------------------
local OPEN = { creak = 30, dice = 62, cough = 96, line_in = 110, line_full = 140, line_out = 280, line_gone = 330,
               fade_in = 310, fade_full = 420, hint = 600 } -- frames, at 40 a second
local OPEN_LINE = "“You’re bleeding on my floor again.”"

-- What the two at the near table argue about, set by set: the world explained by people disagreeing about it.
local RUMOURS = {
  { { "traveller", "They say the fortress in the pass has grain enough for six years." },
    { "drover", "Six months. I carted it up there myself, two summers back.", heard = "grain" },
    { "traveller", "Then the old lord had better hope the host can't count." } },
  { { "drover", "Hrothmund sent his riders away. Kept twelve men, no more." },
    { "traveller", "Twelve? I heard he's a thousand in the hills, waiting for the host." },
    { "drover", "You heard it from someone who wanted it to be true." } },
  { { "traveller", "The host burned Wyrmstead to the ground. Every house." },
    { "drover", "Wyrmstead burned itself. Lamp oil and a drunk. The host's a week off yet." },
    { "traveller", "Then why are you sitting by the door with your boots on?" } },
}
local TALK_GAP, TALK_REST = 140, 480 -- frames between lines, and between one argument and the next

local function say(game, text, delay)
  local q = game.pro.later
  q[#q + 1] = { at = game.frame + (delay or 0), text = text }
end

setup[1] = function(game, def)
  local s = def.spots
  local pro, p = game.pro, game.player
  person(game, "innkeeper", s.innkeeper_open[1], s.innkeeper_open[2], "Eadwig", "eadwig")
  person(game, "drunk", s.drunk[1], s.drunk[2], "Cuthred", "cuthred")
  person(game, "carter", s.carter[1], s.carter[2], "a carter", cast(game, "carter", 1, 4))
  person(game, "traveller", s.traveller[1], s.traveller[2], "a traveller", cast(game, "traveller", 1, 3))
  person(game, "drover", s.drover[1], s.drover[2], "a drover", cast(game, "drover", 1, 5))
  person(game, "hunlaf", s.hunlaf[1], s.hunlaf[2], "Old Hunlaf", "hunlaf")
  person(game, "opponent", s.opponent[1], s.opponent[2], "a carter at the game", cast(game, "opponent", 1, 7))
  p.health = math.floor(R.maxHealth(game, p) * 0.6) -- the blood on the floor is his
  p.gold = 9
  p.facing = 2
  pro.later, pro.talkSet, pro.talkRest = {}, 0, 0
  if game.mapId == "prologue_inn" and not pro.retry then
    pro.open = { t = 0, stage = "dark" }
    pro.goal = "Get up. (Any arrow key.)"
  else -- come back to the chapter after a fall: no second opening
    pro.open = { t = OPEN.hint, stage = "up" }
    objective(game, "Leave the inn by the road south.")
  end
end

-- An actor walking somewhere on its own, a tile at a time (Eadwig back to his door).
local function walkTo(game, a, x, y, face)
  game.pro.walk = { a = a, x = x, y = y, face = face, next = game.frame + 10, world = game.world }
end
local function stepWalk(game)
  local w, world = game.pro.walk, game.world
  if not w or game.frame < w.next or w.world ~= world then return end -- (you're upstairs: he waits)
  local a = w.a
  if a.dead or (a.x == w.x and a.y == w.y) then
    if not a.dead then a.facing = w.face end
    game.pro.walk = nil
    return
  end
  w.next = game.frame + 9
  local sx, sy = U.sign(w.x - a.x), U.sign(w.y - a.y)
  for _, d in ipairs({ { sx, 0 }, { 0, sy } }) do
    if (d[1] ~= 0 or d[2] ~= 0) and world:isFree(a, a.x + d[1], a.y + d[2]) then
      a.fx, a.fy = a.x, a.y
      world:moveActor(a, a.x + d[1], a.y + d[2])
      a.move_fraction, a.warp = 0, false
      a.facing = (d[1] > 0 and 2) or (d[1] < 0 and 4) or (d[2] < 0 and 1) or 3
      return
    end
  end
end

-- The first step: he gets up. The interface comes with him.
local function stand(game)
  local pro = game.pro
  pro.open.stage = "up"
  game.block = 24
  game:emit("sound", { name = "creak", volume = 0.8 })
  local k = find(game, "innkeeper")
  say(game, "{c1}Eadwig{white} drops a rag on the table. \"Wrap that hand. Then we'll talk about the three nights you owe me.\"")
  if k then
    local s = game.world.def.spots.innkeeper
    walkTo(game, k, s[1], s[2], 4)
  end
  say(game, "Walk into people and things to use them.", 260)
  objective(game, "Leave the inn by the road south.")
end

local function stepAside(game, k)
  local s = game.world.def.spots.innkeeper_aside
  if k and game.world:isFree(k, s[1], s[2]) then walkTo(game, k, s[1], s[2], 4) end
end

-- The work is done (the wood split, or Cuthred gone): go back and settle with Eadwig.
local function worked(game, how)
  local f = game.pro.f
  if f.worked then return end
  f.worked = how
  objective(game, "Go back to Eadwig.")
end

-- He won't take it. (The old lord's "Not today", a rung lower.)
local function refusal(game, k)
  local f = game.pro.f
  return { title = "Eadwig, the innkeeper", speaker = "Eadwig",
    text = "You hold out your purse: nine pennies, all you have. He looks at it a while, then closes your hand back over it. \"Keep it. You'll need it on the road.\" He wipes his hands on his apron. \"Three nights I watched you sit in that corner and bleed. I didn't want your money. I wanted you on your feet.\"",
    options = { { label = "Go on", act = function()
      f.settled, f.paid, f.kept = true, f.worked, true
      stepAside(game, k)
      objective(game, "Leave the inn by the road south.")
    end } } }
end

local function cuthredGoes(game, a, how)
  local f = game.pro.f
  f.cuthred = how
  game.world:remove(a)
  if how == "thrown" then
    game:msg("You haul him out. He doesn't fight you. At the door he says, \"You left us.\" Then the snow has him.")
  else
    game:msg("\"Go home, Cuthred.\" He looks at you a long time. Then he takes his coat and goes out into the snow on his own feet.")
  end
  worked(game, "drunk")
end
local function cuthredChoices(game, a, stay)
  return {
    { label = "Put him out in the snow", fade = true, act = function() cuthredGoes(game, a, "thrown") end },
    { label = "Tell him to go home", fade = true, act = function() cuthredGoes(game, a, "sent") end },
    { label = stay, act = function()
      local f = game.pro.f
      f.cuthred = f.cuthred or "silent"
      f.heardTell = true
      -- Silence gets him talking: about the ford, and young Garmund's tell (data/duels.lua: the front foot).
      game:msg("He laughs, and it turns into a cough. \"Garmund was there. Young Garmund. Put all his weight on his front foot before he went for you, every time. Every time. We used to laugh at him.\" Then his head goes down on the table.")
    end },
  }
end
local function cuthred(game, a)
  local f, name = game.pro.f, N(game)
  if f.metCuthred then
    return { title = "Cuthred, very drunk", speaker = "Cuthred",
      text = "He has his head on the table. He doesn't look up. \"Where did you go, captain?\"",
      options = cuthredChoices(game, a, "Leave him") }
  end
  f.metCuthred = true
  local ask = "\"When the line broke at the ford, I looked for you. Where did you go?\""
  return { title = "Cuthred, very drunk", speaker = "Cuthred",
    text = ("He has a hand in a sleeping carter's coat. He sees you and goes still, and takes the hand out. \"Captain.\" He tries to sit up straight, and doesn't manage it. \"Captain %s. Eleven years.\""):format(name),
    options = {
      { label = "You've mistaken me", act = function()
        return { title = "Cuthred, very drunk", speaker = "Cuthred",
          text = "He laughs. \"I carried your shield three years. I'd know you dead.\" He leans in, all ale. " .. ask,
          options = cuthredChoices(game, a, "Say nothing") }
      end },
      { label = "Cuthred", act = function()
        return { title = "Cuthred, very drunk", speaker = "Cuthred",
          text = "\"So you do know me.\" He sits back, hard. " .. ask,
          options = cuthredChoices(game, a, "Say nothing") }
      end },
    } }
end

-- Old Hunlaf's game of siege: the war board in miniature (maps/tabletop.lua). main.lua plays it on "tabletop".
local function hunlaf(game)
  local f = game.pro.f
  if f.board then
    return { title = "Old Hunlaf, at a game of siege", speaker = "Old Hunlaf",
      text = f.board == "won" and "He's setting the pegs up again, and humming. \"The walls held. I saw it. Nobody'll believe me.\" He nods at your side of the board. \"Again?\""
        or "He sets the pegs up again. \"Another game?\"",
      options = { { label = "Take the walls", act = function() return "tabletop" end }, { label = "Not now" } } }
  end
  return { title = "Old Hunlaf, at a game of siege", speaker = "Old Hunlaf",
    text = "Two walls and a keep scratched into the tabletop. Painted pegs for the companies, beans for the host. Old Hunlaf has the walls; a carter has the beans, and is winning. \"Forty years I've played the walls,\" Hunlaf says, \"and never held them once.\" He looks at your hands, and the way you stand. \"You've held a wall. Take my side for a game?\"",
    options = {
      { label = "Take the walls", act = function() return "tabletop" end },
      { label = "Watch a while", act = function()
        game:msg("{c1}Hunlaf{white}: \"See? I left the end of the wall bare, and up the ladders they come. Your stoutest pegs go at the vanguard, there, and the bows behind them.\"")
      end },
      { label = "Not now" },
    } }
end

-- The war board's options for Hunlaf's game: his board, his pegs, one wave of beans, with the rules taught.
function Prologue.tableOptions(game)
  return { def = require("maps.tabletop"), seed = os.time() + game.frame, teach = true, threat_mult = 2.0,
           label = "Hunlaf's game", tabletop = true,
           notes = { "Hunlaf's game: two walls, three companies of pegs, one wave of beans. Hold the keep." } }
end

-- Back from the table: won, lost, or left half played (won = nil).
function Prologue.afterTable(game, won, left)
  local f = game.pro.f
  local text
  if left then
    text = "You leave the game half played. Hunlaf takes his side back without a word."
  elseif won then
    text = f.board == "won" and "The beans go off the edge of the table again. Hunlaf claps you on the back. \"Twice! Wait till I tell them.\""
      or "Hunlaf looks at the board a long time. The beans are swept off the edge, and his pegs still stand. \"Forty years,\" he says, and laughs, and keeps laughing. He presses the red peg from the vanguard into your hand. \"Keep it. Something to remember how.\" Then, quieter, tapping the scratches at the outer wall's west end: \"I didn't make this up, you know. I stood that wall. There's an old sally port there, under a loose stone the size of a man's head. I put the stone back myself.\""
    f.board = "won"
  else
    text = "The beans spill over the last wall, and the carter sweeps up his winnings. Hunlaf only shrugs. \"Now you know how it feels.\" He sets the pegs up again."
    f.board = f.board or "lost"
  end
  game.prompt = { title = "Hunlaf's game", speaker = "Old Hunlaf", text = text, options = { { label = "Go on" } } }
end

-- The stair between the taproom and the lodgings: each floor is kept as it was left (game.pro.floors).
local function changeFloor(game, up)
  local pro = game.pro
  game.fade = function()
    pro.floors = pro.floors or {}
    pro.floors[game.world.def.floor] = game.world
    local key = up and "up" or "down"
    local w, fresh = pro.floors[key], false
    if not w then
      w, fresh = game:makeWorld(require(up and "maps.prologue_inn_up" or "maps.prologue_inn")), true
      pro.floors[key] = w
    end
    local a = w.def.stairs.arrive
    game:enterWorld(w, a[1], a[2])
    game.player.facing = 3
    if fresh and up then
      local s = w.def.spots.daughter
      person(game, "daughter", s[1], s[2], "Hildeburh", "hildeburh")
    end
    w.dirty = true
    w:refresh(game.player)
    game:msg(up and "You go up to the lodgings. It's colder up here, and quiet." or "You go back down to the taproom.")
  end
end

-- Upstairs: nothing needed, a look at the man he has been these three nights.
local function bumpUp(game, other, tx, ty)
  local f, world, def = game.pro.f, game.world, game.world.def
  local id = world:terrainId(tx, ty)
  if other and other.npc == "daughter" then
    if f.bread then
      game:msg("{c1}Hildeburh{white} is kneading the next batch. She doesn't look up. \"Go on. He's waiting for you.\"")
    else
      f.bread = true
      game:msg("{c1}Hildeburh{white}, Eadwig's daughter, is pulling loaves out of the oven. \"Father says you're to eat before you go.\" She puts one in your hand. It's too hot to hold.")
    end
    return true
  end
  if id == "bed" or id == "bed_foot" then game:msg("Someone else's bed. Someone else's boots under it.")
  elseif id == "lectern" and tx == def.spots.tally[1] and ty == def.spots.tally[2] then
    game:msg("A writing desk, and Eadwig's tally on it. Three nights, a meal each night, a basin of hot water. Your name, spelled wrong.")
  elseif id == "lectern" then game:msg("A writing desk. The ink has frozen in the pot.")
  elseif id == "chest_open" then game:msg("Someone's things, folded small. Not yours.")
  elseif id == "oven" then game:msg("The ovens are hot. Bread, onions, a ham hung in the smoke. None of it yours.")
  elseif id == "long_table" then game:msg("Dice, and somebody's cold supper.")
  else return false end
  return true
end

local function bump1(game, other, tx, ty)
  local f, world = game.pro.f, game.world
  local id = world:terrainId(tx, ty)
  if id == "stairs_up" or id == "stairs_down" then changeFloor(game, id == "stairs_up"); return true end
  if world.def.floor == "up" then return bumpUp(game, other, tx, ty) end
  if other and other.npc == "innkeeper" then
    if f.settled then
      game.prompt = { title = "Eadwig, the innkeeper", speaker = "Eadwig", text = "\"Safe road. Whatever's south of here.\"", options = { { label = "Go on" } } }
    elseif f.worked then
      game.prompt = refusal(game, other)
    elseif f.agreed then
      game:msg("{c1}Eadwig{white} jerks his head at the hearth. \"The logs. Or Cuthred.\"")
    else
      game.prompt = { title = "Eadwig, the innkeeper", speaker = "Eadwig",
        text = "He fills the doorway. \"Three nights, and you're short. I've a daughter to feed.\" He looks at your hand, then out at the dark. \"Carters say the host is over the border. You'll want to be well ahead of it. Split me some wood, or put Cuthred out in the snow, and we're square.\"",
        options = {
          { label = "I'll work it off", fade = true, act = function()
            -- The logs, folded into the scene (no chore): an hour, one-handed, then his answer.
            f.agreed = true
            f.worked = "wood"
            return { layout = "dialogue", title = "The logs",
              text = "The axe is too heavy for the hand that works, and the other won't close. You split the pile anyway, badly, one-handed, for an hour. Hildeburh watches from the stair and doesn't laugh. When you straighten up, Eadwig is standing in the doorway.",
              options = { { label = "Go on", act = function() return refusal(game, other) end } } }
          end },
          { label = "Put Cuthred out instead", act = function()
            f.agreed = true
            stepAside(game, other)
            objective(game, "Put Cuthred out, or tell him to go.")
          end },
          { label = "Not now" },
        } }
    end
    return true
  end
  if other and other.npc == "drunk" then
    game.prompt = cuthred(game, other)
    return true
  end
  if other and other.npc == "carter" then
    game:msg("{c1}A carter{white} is asleep with his head on the table, his purse still on his belt.")
    return true
  end
  if other and (other.npc == "traveller" or other.npc == "drover") then
    if game.pro.talk then game:msg(("{c1}%s{white} holds up a hand: they're arguing."):format(U.capitalise(other.name)))
    elseif game.pro.talkSet < #RUMOURS then game.pro.talkRest = 0 -- they start up again with you standing there
    else game:msg(("{c1}%s{white} has said all they mean to say to a stranger."):format(U.capitalise(other.name))) end
    return true
  end
  if (other and (other.npc == "hunlaf" or other.npc == "opponent")) or world:terrainId(tx, ty) == "siege_game" then
    game.prompt = hunlaf(game)
    return true
  end
  if world:terrainId(tx, ty) == "stash_wood" then
    if f.worked then game:msg("There's wood enough split for a week."); return true end
    game.pro.wood = game.pro.wood + 1
    game:emit("sound", { name = "hack", volume = 0.7 })
    local need = game.G.prologue_inn_logs
    if game.pro.wood >= need then
      if not world.def.baked then world:setTerrain(tx, ty, "snow") end -- (a picture's logs stay where they are)
      game:msg("You split the pile in one long, ugly hour, one-handed, and stack it by the fire.")
      worked(game, "wood")
    else
      game:msg(("You split a log. (%d of %d)"):format(game.pro.wood, need))
    end
    return true
  end
  return false
end

local function near(a, b, r) return a and b and math.max(math.abs(a.x - b.x), math.abs(a.y - b.y)) <= r end

-- The clock of the inn, running whether or not you move: the opening, Eadwig's walk, the argument at the table,
-- and lines said a moment after something happens.
local function frame1(game)
  local pro = game.pro
  local o = pro.open
  if o then
    o.t = o.t + 1
    if o.stage == "dark" then
      if o.t == OPEN.creak then game:emit("sound", { name = "creak", volume = 0.6 }) end
      if o.t == OPEN.dice then game:emit("sound", { name = "dice", volume = 0.9 }) end
      if o.t == OPEN.cough then game:emit("sound", { name = "cough", volume = 0.7 }) end
      if o.t >= OPEN.fade_full then o.stage = "slumped" end
    end
  end
  -- The fire.
  if (pro.crackle or 0) <= game.frame then
    pro.crackle = game.frame + 50 + (game.frame * 37) % 130
    local h = game.world.def.spots.hearth or { 3, 2 }
    game:emit("sound", { name = "crackle", x = h[1], y = h[2], volume = 0.6 })
  end
  stepWalk(game)
  -- Lines said a moment after the thing that prompts them.
  for i = #pro.later, 1, -1 do
    local l = pro.later[i]
    if game.frame >= l.at then table.remove(pro.later, i); game:msg(l.text) end
  end
  -- The argument at the near table, a line at a time, when you're close enough to hear it.
  if o and o.stage ~= "up" then return end
  local t = pro.talk
  if t then
    if game.frame >= t.next then
      local line = RUMOURS[t.set][t.line]
      local who = find(game, line[1])
      if who then game:msg(("{c1}%s{white}: \"%s\""):format(U.capitalise(who.name), line[2])) end
      if who and line.heard then pro.f.heard = pro.f.heard or {}; pro.f.heard[line.heard] = true end -- a clue (campaign)
      t.line, t.next = t.line + 1, game.frame + TALK_GAP
      if t.line > #RUMOURS[t.set] then pro.talk, pro.talkRest = nil, game.frame + TALK_REST end
    end
  elseif pro.talkSet < #RUMOURS and game.frame >= pro.talkRest and not game.prompt then
    local p = game.player
    if near(p, find(game, "traveller"), 2) or near(p, find(game, "drover"), 2) then
      pro.talkSet = pro.talkSet + 1
      pro.talk = { set = pro.talkSet, line = 1, next = game.frame + 20 }
    end
  end
end

local function tick1(game)
  local p, f = game.player, game.pro.f
  for _, e in ipairs(game.world.def.exit) do
    if p.x == e[1] and p.y == e[2] and not game.pro.leaving then
      game.pro.leaving = true
      f.inn = (f.settled or f.worked) and "paid" or "slipped"
      local text
      if f.settled then text = ("The light comes up grey. You have %d pennies, and a debt he wouldn't let you pay. The road goes south."):format(p.gold or 9)
      elseif f.worked then text = "You did the work and didn't go back to say so. The light comes up grey, and the road goes south."
      elseif f.agreed then text = "You said you'd work it off. You didn't. The road goes south, and you don't look back."
      else text = "You don't look back. Eadwig will be counting those three nights for a long time." end
      game.prompt = { layout = "dialogue", title = "The road south", text = text,
        options = { { label = "Walk on", act = function() Prologue.go(game, 2) end } } }
    end
  end
end

---------------------------------------------------------------------------
-- II. The Graven road: the ambush. Inciting incident of the whole arc.
--   inciting: a rider down, outriders closing; complication: there's no way past them; turning point: you
--   fight, or the fight finds you; crisis: in the open, or out onto the thin ice; climax: the fight;
--   resolution: she knows your name, and has a letter for you.
---------------------------------------------------------------------------
setup[2] = function(game, def)
  local s = def.spots
  local r = person(game, "freawyn_down", s.rider[1], s.rider[2], "Freawyn", "mirel", "bowman", "moss")
  r.awareness = "alert"
  local seen = {}
  for _, o in ipairs(def.outriders) do
    local a = game:spawn(o[1], o[2], o[3], { awake = true })
    a.outrider = true
    -- In the clans' red (CAST.outrider): each its own figure.
    local ids = CAST.outrider[o[1]]
    if ids then
      seen[o[1]] = (seen[o[1]] or 0) + 1
      local key = "crowd_" .. ids[(seen[o[1]] - 1) % #ids + 1]
      if game.D.tiles.people[key] then a.def = U.copy(a.def); a.def.tile = key end
    end
  end
  objective(game, "Follow the road south.")
end

local function outridersLeft(game)
  local n = 0
  for _, a in ipairs(game.world.actors) do if a.outrider and not a.dead then n = n + 1 end end
  return n
end

local function tick2(game)
  local p, f, pro, world = game.player, game.pro.f, game.pro, game.world
  if not pro.stage and p.y >= world.def.spots.see then
    pro.stage = "seen"
    game.prompt = { layout = "dialogue", title = "On the road ahead",
      text = "A horse lies dead across the road. Its rider crouches behind it with an empty quiver, and three men in the host's colours close in. It isn't your fight.",
      options = {
        { label = "Help her", act = function()
          f.helped = true
          for _, a in ipairs(world.actors) do if a.outrider then a.awareness = "alert"; a.target = p end end
          -- The hand: your sword hand won't close. You fight with the other, and hit softer.
          if p.attr and not pro.handMight then
            pro.handMight = p.attr.might
            p.attr.might = math.floor(p.attr.might * game.G.prologue_hand_might + 0.5)
          end
          game:msg("You go for your sword, and your right hand won't close on it. You draw with the left.")
          objective(game, "Break the outriders.")
        end },
        { label = "Keep to the trees", act = function()
          f.helped = false
          objective(game, "Get past them to the road south.")
        end },
      } }
  end
  -- Freawyn sees the ice before you do (the shove is yours to find).
  if pro.stage == "seen" and f.helped and not pro.iceCall then
    for _, a in ipairs(world.actors) do
      if a.outrider and not a.dead then
        for dy = -1, 1 do for dx = -1, 1 do
          if world:inBounds(a.x + dx, a.y + dy) and world:terrainId(a.x + dx, a.y + dy) == "ice" then pro.iceCall = true end
        end end
      end
    end
    if pro.iceCall then game:msg('{c1}Freawyn{white}: "The ice! Get them onto the ice!"') end
  end
  -- Thin ice: anyone stunned on it (a shove stuns) goes through.
  for _, a in ipairs(world.actors) do
    if not a.dead and not a.is_player and world:terrainId(a.x, a.y) == "ice" and S.level(a, "stunned") > 0 then
      world:setTerrain(a.x, a.y, "water")
      game:msg(("The ice gives way under {c1}%s{white}. The pond takes them."):format(a.name))
      require("src.combat").kill(game, a, p)
    end
  end
  if pro.stage == "seen" and outridersLeft(game) == 0 then
    pro.stage = "won"
    f.rider = true
    game.prompt = { title = "Freawyn", speaker = "Freawyn", portrait = FACE.freawyn,
      text = ("She lowers the bow and looks at you a long moment. \"You're %s.\" It isn't a question. \"I've ridden two days to find you. Lord Hrothmund sent me.\" She holds up a letter sealed in green wax. \"It's for you. But not here. At the fortress. Those were his words.\""):format(N(game)),
      options = {
        { label = "Why me?", act = function()
          return { title = "Freawyn", speaker = "Freawyn", portrait = FACE.freawyn,
            text = "\"He didn't say. He said you'd know.\" She tries to stand, and doesn't. The wound in her side is worse than she's letting on. \"The fortress is north. I can't get there alone.\"",
            options = { { label = "Take her north", act = function() Prologue.go(game, 3) end } } }
        end },
      } }
  end
end

---------------------------------------------------------------------------
-- III. The cold night: the croft. Debt, rung two: a person who trusts you. You learn your own debt here.
--   inciting: a blizzard, and her wound; complication: wood before the light goes; turning point: by the fire,
--   the ford; crisis: stay with her, or slip away south while she sleeps; climax: either; resolution: dawn.
---------------------------------------------------------------------------
setup[3] = function(game, def)
  game.pro.wood, game.pro.moves, game.pro.lastPos = 0, 0, nil
  game.prompt = { title = "The light is going", speaker = "Freawyn", portrait = FACE.freawyn,
    text = "Snow comes sideways off the hills. Freawyn is grey in the face. There's a croft ahead with no roof, and a cold hearth. You need a fire before dark, and everything under that roofless sky is soaked through.",
    options = { { label = "Go in" } } }
  objective(game, "Light the croft's hearth.")
end

local DARK_STEPS = 140 -- steps before the light is gone

local function fireside(game)
  local f = game.pro.f
  return { title = "By the fire", speaker = "Freawyn", portrait = FACE.freawyn,
    text = "\"He kept the fortress when everyone else rode away. Twelve men and a hall with no roof, and the host coming back.\" She watches the fire. \"He told me about you. About the ford.\"",
    -- The ford is played, not told (bible: the prologue): the same war board as the outer wall, eleven years
    -- earlier. It breaks after a few rounds however it is played. Prologue.afterFord picks the story up again.
    options = { { label = "The ford", act = function()
        f.fordTold = true
        return { title = "The ford", speaker = "Freawyn", portrait = FACE.freawyn,
          text = "\"He said you held the left bank, at the start.\" She waits. \"Did you?\"",
          options = {
            { label = "For a while", act = function() f.fordSaid = "held"; return "ford" end },
            { label = "I ran", act = function() f.fordSaid = "ran"; return "ford" end },
          } }
      end },
      { label = "Don't think about it", act = function() return Prologue.afterFord(game, true) end } } }
end

-- The men the letter says walked out of the river: more for every band broken at the ford before it broke
-- (game.pro.f.fordKilled, main.lua endSiege). The ford is lost whatever you do; how well is yours.
local SAVED = { [20] = "Twenty", [30] = "Thirty", [40] = "Forty", [50] = "Fifty", [60] = "Sixty" }
function Prologue.fordSaved(game)
  local k = game.pro.f.fordKilled
  if not k then return "Forty" end -- (the ford not played: told, or not thought of)
  return SAVED[math.min(60, 20 + 10 * k)]
end

function Prologue.fordOptions(game)
  local Run = require("src.run")
  local r = Run.new({ data = game.D, seed = 1100 + (game.seed or 0) % 97 })
  local o = r:boardOptions()
  local def = {}
  for k, v in pairs(o.def) do def[k] = v end
  def.waves = 1
  o.def = def
  local names, units = {}, {}
  for _, u in ipairs(o.units) do
    local who = game.D.recruits[u.rid].name
    if who == "Garmund" then names[u.rid] = "Garmund, aged twenty" end
    if who == "Freawyn" then names[u.rid] = "Your riders" end
    if who == "Osric" then names[u.rid] = "Cuthred's file" end
    if names[u.rid] then units[#units + 1] = u end -- (Ealhstan was not at the ford)
  end
  o.units, o.names = units, names
  o.threat_mult = game.G.prologue_ford_threat
  o.teach = true
  o.label = "The ford, eleven years ago"
  o.notes = { "The river ford, eleven years ago. Your riders, Garmund's spears, Cuthred's file. Hold the crossing." }
  o.commentary = Prologue.fordVoice
  o.fordSaid = game.pro.f.fordSaid
  o.breakAfter = game.G.prologue_ford_rounds
  o.breakText = "The line breaks. Not your wall: the one beside it. Garmund is shouting your name across the water. You turn your horse south, and you run."
  return o
end

-- Freawyn, by the fire, telling the ford as Hrothmund told it to her, while you play it: what she says follows
-- what happens on the board (Board:comment). Each kind of line once, or as the battle turns.
local function FV(text) return '{c1}Freawyn{white}: "' .. text .. '"' end
function Prologue.fordVoice(b, kind, u)
  b.voice = b.voice or {}
  local v = b.voice
  local function once(key, text) if v[key] then return nil end; v[key] = true; return text end
  if kind == "start" then
    local said = b.fordSaid
    return once("start", (said == "ran" and (FV("Show me, then. From the start.") .. " ") or (said == "held" and (FV("Show me.") .. " ") or ""))
      .. FV("He said they came across at first light. Out of the mist, on the stones. Like this."))
  elseif kind == "kill" then
    if b.killed == 1 then return once("kill1", FV("One band,") .. " she says quietly. " .. '"He told me you counted them."') end
    if b.killed == 3 then return once("kill3", "You count them. You always counted them.") end
  elseif kind == "hurt" then
    if u and u.name and u.name:find("Garmund", 1, true) then
      return once("garmund", FV("Garmund's line bent first. Not yours. He was twenty. He'd never stood in a line before."))
    end
    return once("hurt", FV("He said the water was red to the knee."))
  elseif kind == "climb" then
    return once("climb", FV("They came up out of the river onto the bank. You could see their faces, couldn't you?"))
  elseif kind == "round" then
    if b.round == 2 then
      return once("r2", b.killed >= 1 and FV("He said you broke the first of them at the water's edge. He'd never seen it done better.")
        or FV("He said the first of them were over the stones before anyone had drawn a blade."))
    elseif b.round == 3 then
      return once("r3", b.killed >= 2 and FV("You were winning,") .. " she says. " .. '"That\'s the part he never understood. You were winning."'
        or FV("How long did you hold?") .. " You don't answer. You're there.")
    elseif b.round == b.breakAfter then
      return once("last", "She stops talking. The fire cracks. You can hear the river.")
    end
  end
end

-- The outer wall, rhyming with the ford: when the host gets a foothold, she says it; how it ends, she says that too.
function Prologue.wallVoice(b, kind, u)
  b.voice = b.voice or {}
  local v = b.voice
  local function once(key, text) if v[key] then return nil end; v[key] = true; return text end
  if kind == "start" then return once("start", FV("Same as the ford. First light, and up the stones.")) end
  if kind == "climb" then return once("climb", FV("Not the one beside it. Not this time.")) end
  if kind == "hurt" and u and u.name == "Garmund" then return once("garmund", "Garmund's line bends. It doesn't break.") end
end

-- After the ford (or refusing to think of it): what happened next, and the night.
function Prologue.afterFord(game, refused)
  local f = game.pro.f
  local text = refused and "You watch the fire instead. Eleven years ago the line broke at the river ford, and you ran. That's all. That's enough."
    or "Hrothmund's riders caught you on the south road. Deserters hang. He looked at you for a long time and said: \"Not today.\" You never knew why. The fire in the croft cracks, and you are eleven years older. Freawyn is watching you."
  local p = { layout = "dialogue", title = "The ford", text = text,
        options = { { label = "Go on", act = function()
          return { title = "The night", speaker = "Freawyn", portrait = FACE.freawyn,
            text = "\"He's calling it in,\" she says, and then she's asleep. The track south is a mile behind you, and no one would follow.",
            options = {
              { label = "Sit with her through the night", fade = true, act = function()
                f.stayed = true
                game:msg("You feed the fire till the light comes. She wakes, and finds you there.")
                Prologue.go(game, 4)
              end },
              { label = "Slip away south while she sleeps", fade = true, act = function()
                f.stayed = false
                -- A hidden ending, ten minutes in (bible: Secrets, loops and endings, 6): keep walking and the
                -- prologue is over. The title screen remembers (main.lua, the chronicle's "ran").
                return { layout = "dialogue", title = "The track south",
                  text = "Two miles on, the snow stops, and you see them: campfires along the southern road, hundreds, in the host's colours. The war is behind you and ahead of you.",
                  options = {
                    { label = "Go back before she wakes", act = function()
                      return { layout = "dialogue", title = "The croft",
                        text = "You are back at the croft before she wakes. She never knows.",
                        options = { { label = "Go on", act = function() Prologue.go(game, 4) end } } }
                    end },
                    { label = "Keep walking", act = function()
                      f.ran = true
                      return { layout = "dialogue", title = "South",
                        text = ("You go around the campfires in the dark, and keep going. In the spring a carter tells you the fortress in the pass held through the winter: twelve men, a woman with a bow, and a farmer with a pike. Nobody knew who led them. Nobody asks you. Your name is %s, and nobody asks that either."):format(N(game)),
                        options = { { label = "The end", act = function() return "ran_south" end } } }
                    end },
                  } }
              end },
            } }
        end } } }
  return p
end

local function bump3(game, other, tx, ty)
  local world, pro = game.world, game.pro
  local id = world:terrainId(tx, ty)
  if id == "stash_wood" then
    world:setTerrain(tx, ty, "snow")
    pro.wood = pro.wood + 1
    local need = game.G.prologue_croft_wood
    game:msg(pro.wood >= need and "An armful of dead wood, dry enough to last the night. Now the hearth."
      or ("Dead wood, dry enough. (%d of %d)"):format(pro.wood, need))
    return true
  end
  if id == "cold_hearth" then
    local function light(how)
      world:setTerrain(tx, ty, "campfire")
      pro.f.cold = pro.moves > DARK_STEPS
      if how then game:msg(how) end
      if pro.f.cold then game:msg("You light it by feel, in the dark. Freawyn is shaking.") end
      return fireside(game)
    end
    if pro.wood >= game.G.prologue_croft_wood then game.prompt = light(); return true end
    -- Nothing dry. The fire can cost something (bible: the prologue's A+ moments): her bow, or the time.
    game.prompt = { title = "Nothing dry", speaker = "Freawyn", portrait = FACE.freawyn,
      text = "The thatch is wet through, the door is wet through. Freawyn unslings her bow, the one thing in the croft that is dry, and holds it out to you. The string is cut. \"I've no arrows anyway. Burn it.\"",
      options = {
        { label = "Burn her bow", act = function()
          pro.f.bowBurned = true
          return light("It catches slowly, then all at once. She watches it burn and doesn't say anything.")
        end },
        { label = "Find dead wood outside", act = function()
          game:msg("She lowers the bow. Out in the snow somewhere there's dead wood under the drifts, if the light holds.")
          objective(game, "Find dry wood in the snow, before dark.")
        end },
      } }
    return true
  end
  if other and other.npc == "freawyn" then
    game:msg(pro.wood >= game.G.prologue_croft_wood and "{c1}Freawyn{white}: \"The fire. Then we can talk.\""
      or "{c1}Freawyn{white} holds her bow across her knees and doesn't look at the hearth.")
    return true
  end
  return false
end

local function tick3(game)
  local p, pro = game.player, game.pro
  local key = p.x * 1000 + p.y
  if pro.lastPos and pro.lastPos ~= key then
    pro.moves = pro.moves + 1
    if pro.moves == DARK_STEPS then game:msg("The light is gone. Work by feel.") end
  end
  pro.lastPos = key
end

---------------------------------------------------------------------------
-- IV. The price of a company: Garmund. Turning point of the arc at its end: the lord is dead.
--   inciting: twelve men won't hold a fortress; complication: sellswords follow only the man who beats their
--   captain; turning point: Garmund knows your name, and the ford; crisis: kill him or spare him; climax: the
--   duel and the choice; resolution: they follow, and the news comes.
---------------------------------------------------------------------------
setup[4] = function(game, def)
  local s = def.spots
  local g = game:spawn("pro_duelist", s.garmund[1], s.garmund[2])
  g.npc = "garmund"
  for k, m in ipairs(s.men) do person(game, "sellsword", m[1], m[2], "a sellsword", cast(game, "sellsword", k, 4 + k)) end
  game:msg("{c1}Freawyn{white}: \"The fortress has twelve men. You'll need more than twelve.\"")
  objective(game, "Find who leads the sellswords.")
end

local function news(game)
  return { layout = "dialogue", title = "A rider from the north",
    text = "Wynstan, one of Hrothmund's, white with cold, almost falls from his horse. \"He's dead. Three days ago. The old lord's dead.\" Freawyn looks at the letter in your coat. It is an order from a dead man now.",
    options = {
      { label = "Then it's mine to finish", act = function()
        game.pro.f.took = "finish"
        game:msg('{c1}Freawyn{white}: "That\'s what he said you\'d say. The second time."')
        Prologue.go(game, 5)
      end },
      { label = "A dead man's order isn't an order", act = function()
        game.pro.f.took = "doubt"
        game:msg('{c1}Freawyn{white}: "No. It\'s a debt." She turns her horse north, and doesn\'t look back to see if you follow. You follow.')
        Prologue.go(game, 5)
      end },
    } }
end

local function yielded(game, g)
  g = g or find(game, "garmund")
  local f = game.pro.f
  return { title = "Garmund yields", speaker = "Garmund", portrait = FACE.garmund,
    text = "He's on one knee in the snow, his spear out of reach. \"Finish it or don't. They'll follow you either way.\"",
    options = {
      { label = "Spare him", act = function()
        f.spared = true
        return { title = "Garmund", speaker = "Garmund", portrait = FACE.garmund,
          text = "He takes your hand and gets up. \"The ford,\" he says. \"I ran too.\" His men are already striking the tents.",
          options = { { label = "Go on", act = function() return news(game) end } } }
      end },
      { label = "Kill him", act = function()
        f.spared = false
        if g then require("src.combat").kill(game, g, game.player) end
        game:msg("His men look at the body, then at you. They'll follow. They won't forget.")
        return news(game)
      end },
    } }
end

Prologue.yielded = function(game) return yielded(game) end

-- The duel is one man against one: Freawyn stands back while it lasts ("the only law we keep"), then follows again.
local function standBack(game, back)
  local fw = find(game, "freawyn")
  if not fw then return end
  if back then
    game.pro.fwBrain = fw.def.brain
    fw.def = U.copy(fw.def); fw.def.brain = "none"; fw.target = nil
  elseif game.pro.fwBrain then
    fw.def = U.copy(fw.def); fw.def.brain = game.pro.fwBrain; game.pro.fwBrain = nil
  end
end

-- Garmund's duel: exchanges of Strike, Guard and Feint (the war board's duel rule, data/duels.lua), told in
-- popups. He gives his move away honestly, except when he speaks of the ford: then it is a lie, and a player who
-- notices can read him (mastery). Won: he yields, and the spare-or-kill choice. Lost: he spares you, and half
-- his men come anyway (a smaller company at the outer wall).
local function duelPrompt(game, st, before)
  local D, G = game.D.duels, game.G
  local gd = D.garmund
  local rng = game.rng
  -- His move, and what he says first.
  local actual, line
  if rng:chance(G.prologue_duel_ford) then
    local f = gd.ford[rng:int(1, #gd.ford)]
    if #gd.ford > 1 and f.text == st.lastFord then -- not the same line twice running
      for i, x in ipairs(gd.ford) do if x == f then f = gd.ford[i % #gd.ford + 1]; break end end
    end
    st.lastFord = f.text
    local answer, trap
    for k, m in pairs(D.moves) do if m.beats == f.looks then answer = k end end
    for k, m in pairs(D.moves) do if m.beats == answer then trap = k end end
    actual, line = trap, f.text
  else
    actual = D.order[rng:int(1, #D.order)]
    local t = gd.tells[actual]
    line = t[rng:int(1, #t)]
  end
  -- Cuthred told you: his weight goes onto his front foot before he strikes, every time. Even when he talks of
  -- the ford to fool you. (Same luck drawn either way; only what you see changes.)
  if game.pro.f.heardTell and actual == "strike" then
    line = line:find("front foot", 1, true) and line or (line .. " His weight goes onto his front foot.")
  end
  local function wounds()
    return ("You: %d of %d.   Garmund: %d of %d."):format(st.you, G.prologue_duel_wounds, st.him, G.prologue_duel_wounds)
  end
  local options = {}
  for _, k in ipairs(D.order) do
    options[#options + 1] = { label = D.moves[k].text, act = function()
      -- One draw whatever the answer, so his next words don't depend on yours: a tester planning every answer
      -- from a transcript (README, "Playtesting") meets the same Garmund it read.
      local r, said = rng:int(1, 840), nil
      if k == actual and k == "strike" then
        st.you, st.him = st.you - 1, st.him - 1; said = gd.both[r % #gd.both + 1]
      elseif D.moves[k].beats == actual then
        st.him = st.him - 1; said = gd.hit[r % #gd.hit + 1]
      elseif D.moves[actual].beats == k then
        st.you = st.you - 1; said = gd.hurt[r % #gd.hurt + 1]
      else
        said = "Steel meets steel, and you both step back."
      end
      -- Say what he really did, and why it went that way (two cheap playtests could not learn the ford's trick
      -- without it): the tells are learned in this duel, not guessed.
      local DID = { strike = "struck", guard = "guarded", feint = "feinted" }
      local why = k == actual and "The same move."
        or D.moves[k].beats == actual and ("Your %s beats his %s."):format(D.moves[k].name:lower(), D.moves[actual].name:lower())
        or ("His %s beats your %s."):format(D.moves[actual].name:lower(), D.moves[k].name:lower())
      said = k == actual and k == "strike" and (said .. " (He struck too.)") or ("%s (He %s. %s)"):format(said, DID[actual], why)
      if st.him <= 0 and st.you > 0 then
        game.pro.f.duel = "won"
        return Prologue.yielded(game)
      elseif st.you <= 0 then
        if st.him <= 0 then said = said .. " You both go down in the snow. He gets up first." end
        game.pro.f.duel, game.pro.f.spared = "lost", true
        game:msg("Garmund beat you. Half his men come north anyway.")
        return { title = "Garmund", speaker = "Garmund", portrait = FACE.garmund, text = said .. " " .. gd.lost,
          options = { { label = "Go on", act = function() return news(game) end } } }
      end
      return duelPrompt(game, st, said)
    end }
  end
  return { title = "Garmund, the duel", speaker = "Garmund", portrait = FACE.garmund,
    -- The rule on every exchange (a blind playtest guessed at it): reading him is the game, not remembering a table.
    text = (before and (before .. " ") or "") .. line .. "\n\n" .. wounds()
      .. "\nA strike beats a feint. A guard beats a strike. A feint beats a guard. When he talks of the ford, what he shows you is bait: he'll beat the move that answers it.",
    options = options }
end

local function bump4(game, other, tx, ty)
  local pro, f = game.pro, game.pro.f
  if other and other.npc == "garmund" and not pro.duel then
    game.prompt = { title = "Garmund, captain of spears", speaker = "Garmund", portrait = FACE.garmund,
      text = ("He looks at you, then at the green seal in your coat. \"I know your name, %s. I was at the ford.\" A long breath out. \"My men follow whoever beats me. It's the only law we keep.\""):format(N(game)),
      options = {
        { label = "Fight him", act = function()
          pro.duel, pro.duelOver = true, true
          objective(game, "Beat Garmund. He'll yield when he's had enough.")
          return duelPrompt(game, { you = game.G.prologue_duel_wounds, him = game.G.prologue_duel_wounds })
        end },
        { label = "Not yet" },
      } }
    return true
  end
  if other and other.npc == "sellsword" then
    game:msg("{c1}A sellsword{white}: \"Talk to Garmund.\"")
    return true
  end
  if other and other.npc == "freawyn" then game:msg("{c1}Freawyn{white}: \"We need them.\""); return true end
  return false
end

local function tick4(game)
  local pro = game.pro
  if pro.duel and not pro.duelOver then
    local g = find(game, "garmund")
    if g and g.health <= R.maxHealth(game, g) * 0.4 then
      pro.duelOver = true
      g.def = U.copy(g.def); g.def.brain = "none"
      g.faction, g.target = "neutral", nil
      standBack(game, false)
      game.prompt = yielded(game, g)
    end
  end
end

local function kill4(game, a)
  if a.npc == "garmund" and not game.pro.duelOver then -- struck down before he could yield
    game.pro.duelOver = true
    standBack(game, false)
    game.pro.f.spared = false
    game:msg("You meant to stop. Your arm didn't.")
    game.prompt = news(game)
  end
end

---------------------------------------------------------------------------
-- V. The outer wall: the crisis and climax of the whole arc. Debt, rung three: the dead lord's order.
--   inciting: the fortress, abandoned, the host at its first wall; complication: they won't follow a stranger;
--   turning point: Freawyn hands you the letter; crisis: read it or burn it; climax: hold the wall (the war
--   board); resolution: the high seat (main.lua finishPrologue).
---------------------------------------------------------------------------
setup[5] = function(game, def)
  local s = def.spots
  person(game, "ealhstan", s.ealhstan[1], s.ealhstan[2], "Old Ealhstan", "hesk", "soldier", "gold")
  person(game, "osric", s.osric[1], s.osric[2], "Osric", "tam", "soldier", "bone")
  -- Cuthred, if you didn't throw him out: he walked north behind you, and stands with the guard. His question
  -- from the inn is still open (a callback to "Where did you go?").
  local cf = game.pro.f.cuthred
  for k, g in ipairs(s.guards) do
    if k == 1 and cf ~= "thrown" then person(game, "cuthred_gate", g[1], g[2], "Cuthred", "cuthred")
    else person(game, "guard", g[1], g[2], "a guard", cast(game, "guard", k, 10 + k)) end
  end
  game:msg("No banner over the gate. Half the roofs are gone. From the north wall, horns.")
  objective(game, "Find who holds the gate.")
end

local function readOrBurn(game)
  local f = game.pro.f
  return { layout = "dialogue", title = "The letter",
    text = ("Green wax, Hrothmund's seal, and your name in an old man's hand: %s. Read it aloud and the fortress is yours, and everything coming up the pass. Or put it in the brazier. The road south is behind you, and nobody would ever know what it said."):format(N(game)),
    options = {
      { label = "Break the seal and read it aloud", act = function()
        f.read, f.burned = true, false
        return { layout = "dialogue", title = "Hrothmund's order",
          text = ("\"To %s, once of my riders. You never knew why I spared you at the ford. When you broke, the host's horsemen went after you, south, off the flank of Garmund's spears. %s men walked out of that river because you ran. I could not hang you for it, and I could not thank you either. A man who runs once may yet stand. If you are reading this, I am dead. The fortress is yours to hold. Hold it.\" Ealhstan takes off his helmet. Osric grounds his pike. Behind you, Garmund says nothing at all."):format(N(game), Prologue.fordSaved(game)),
          options = { { label = "To the wall", act = function() return "prologue_siege" end } } }
      end },
      { label = "Burn it", act = function()
        f.read, f.burned = false, true
        return { layout = "dialogue", title = "The brazier",
          text = "The wax spits and the paper curls. Nobody knows what it said, and nobody ever will. Ealhstan watches you. \"The host is at the wall. Are you staying or not?\" You stay. They'll follow you because you stayed, not because of any letter, and they'll be slower about it.",
          options = { { label = "To the wall", act = function() return "prologue_siege" end } } }
      end },
    } }
end

local function bump5(game, other)
  local pro = game.pro
  if other and other.npc == "osric" then
    game.prompt = { title = "Osric, a farmer with a pike", speaker = "Osric", portrait = FACE.osric,
      text = "\"Came up from the valley when I heard the old man was on his own. Somebody had to.\" He holds the pike like a hoe.",
      options = { { label = "Go on" } } }
    return true
  end
  if other and other.npc == "ealhstan" then
    game.prompt = { title = "Old Ealhstan, keeper of the guard", speaker = "Old Ealhstan", portrait = FACE.ealhstan,
      text = "\"Hrothmund's dead, and the host is at the first wall. I don't take orders from a man I don't know.\" He looks you up and down. \"So. The first wall. Who stands at its outer end?\"",
      options = (function()
        local function letter() -- then Freawyn and the letter, as before
          pro.stage = "letter"
          return { title = "Freawyn", speaker = "Freawyn", portrait = FACE.freawyn,
            text = "She takes the letter from your coat and puts it in your hand. \"Now. Here. Those were his words.\"",
            options = { { label = "Look at it", act = function() return readOrBurn(game) end } } }
        end
        local function answer(right, said)
          return function()
            game.pro.f.ealhstan = right
            return { title = "Old Ealhstan", speaker = "Old Ealhstan", portrait = FACE.ealhstan, text = said,
              options = { { label = "Turn to Freawyn", act = letter } } }
          end
        end
        -- Hunlaf's lesson in the inn: the strongest spears at the outer end, the vanguard.
        return {
          { label = "The strongest spears", act = answer(true, "He grunts. \"Hrothmund said that. Near word for word.\" He turns to his men. \"You heard him.\" Then, to you, lower: \"Unless you've brought something from him, it's still only words.\"") },
          { label = "The archers, to see them coming", act = answer(false, "He looks at you a long while. \"The archers.\" He doesn't say anything else. He doesn't have to. \"Unless you've brought something from him.\"") },
          { label = "Whoever's freshest", act = answer(false, "\"Whoever's freshest,\" he says, flat. \"Hunlaf used to say that, losing at pegs.\" He looks past you at Freawyn. \"Unless you've brought something from him.\"") },
        }
      end)() }
    return true
  end
  if other and other.npc == "cuthred_gate" then
    local f = game.pro.f
    if f.cuthredAnswered then game:msg("{c1}Cuthred{white} checks the edge of a borrowed spear, and doesn't look up."); return true end
    game.prompt = { title = "Cuthred, sober", speaker = "Cuthred", portrait = FACE.cuthred,
      text = f.metCuthred and 'He\'s sober, and he has a spear from somewhere. He walked north behind you the whole way. "You never answered me," he says. "At the ford. Where did you go?"'
        or 'The drunk from the Golden Hart, sober, with a spear from somewhere. He walked north behind you the whole way. "You didn\'t know me in the inn. I knew you. I was at the ford, captain. Where did you go?"',
      options = {
        { label = "I ran", act = function()
          f.cuthredAnswered = "ran"
          return { title = "Cuthred", speaker = "Cuthred", portrait = FACE.cuthred,
            text = 'He nods slowly, as if you\'d paid him something. "So did I. An hour after you."'
              .. (f.cairn and ' He looks at your hands. "Somebody put a new stone on the cairn below the inn. That you?" He doesn\'t wait for an answer.' or '')
              .. ' He takes his place on the wall.',
            options = { { label = "Go on" } } }
        end },
        { label = "Say nothing again", act = function()
          f.cuthredAnswered = "silent"
          game:msg("He waits. Then he shoulders the spear and goes up the wall stair without another word.")
        end },
      } }
    return true
  end
  if other and other.npc == "guard" then game:msg("{c1}A guard{white} looks at you, and then at Ealhstan."); return true end
  if other and other.npc == "freawyn" then game:msg("{c1}Freawyn{white}: \"Ealhstan. By the barrels.\""); return true end
  return false
end

-- The war board for the outer wall: the run's four starting captains, one wave, gentler than a siege.
function Prologue.boardOptions(game, run)
  -- Cuthred, if you didn't throw him out, stands on the wall too (and stays: data/recruits.lua cuthred).
  local f = game.pro.f
  local cuthred = f.cuthred ~= "thrown" -- he walked north behind you, unless you threw him out in the snow
  if cuthred then
    local has = false
    for _, r in ipairs(run.recruits) do if r.rid == "cuthred" then has = true end end
    if not has then run:addRecruit("cuthred") end
  end
  -- Her bow went on the croft's fire: her company shoots with borrowed bows (and starts the campaign so).
  if f.bowBurned and not run.bowNoted then
    run.bowNoted = true
    for _, r in ipairs(run.recruits) do
      if r.rid == "mirel" then r.health = math.floor(r.max * game.G.prologue_bow_burned + 0.5) end
    end
  end
  local o = run:boardOptions()
  -- Garmund and Cuthred were both at the ford: side by side, they fight harder (bible: Bonds).
  local gid
  for id, r in pairs(run.D.recruits) do if r.name == "Garmund" then gid = id end end
  if cuthred and gid and f.spared ~= false then
    o.bonds = { { a = gid, b = "cuthred", kind = "friend", why = "as at the ford" } }
  end
  local def = {}
  for k, v in pairs(o.def) do def[k] = v end
  def.waves = 1
  o.def = def
  -- The climax has to be earned: a player who only ends rounds loses it (and goes on to day 1 all the same).
  o.threat_mult = game.G.prologue_wall_threat * (game.pro.f.duel == "lost" and game.G.prologue_duel_lost or 1)
  o.teach = true
  o.label = "The outer wall"
  o.notes = { game.pro.f.duel == "lost" and "Hrothmund's handful and half of Garmund's spears. Hold the first wall."
    or "Hrothmund's handful and Garmund's spears. Hold the first wall." }
  if o.bonds then o.notes[#o.notes + 1] = "Garmund and Cuthred stood together at the ford. Put them side by side and both strike harder." end
  if f.bowBurned then o.notes[#o.notes + 1] = "Freawyn shoots with a borrowed bow." end
  -- Ealhstan, who asked you who stands at the outer end, and liked the answer: his guard stands taller.
  if f.ealhstan then
    for _, u in ipairs(o.units) do
      if run.D.recruits[u.rid] and run.D.recruits[u.rid].short == "Ealhstan" then
        local k = game.G.prologue_ealhstan_bonus
        u.health = u.health * k
        if u.max then u.max = u.max * k end
      end
    end
  end
  -- The outer wall answers the ford: Freawyn's voice again, this time on your side of the river.
  o.commentary = Prologue.wallVoice
  o.hesitant = game.pro.f.burned or nil
  return o
end

---------------------------------------------------------------------------
-- Hooks
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Legs: a chapter can run over several screens (Prologue.CHAPTERS[n].legs), walked slowly, Red Dead fashion:
-- never empty. Each screen has things to read in the world, small choices, and talk as you walk (by steps taken,
-- not by clock). Walking onto a screen's leg_exit fades to the next; the chapter's own map comes last.
---------------------------------------------------------------------------
local LEG = {}
local TALK_GAP = 5 -- steps between one walking line and the next

local function once(game, key, text)
  local said = game.pro.said
  if said[key] then return false end
  said[key] = true
  if text then game:msg(text) end
  return true
end
local function F(text) return '{c1}Freawyn{white}: "' .. text .. '"' end -- she speaks
local function T(text) return "{quiet}" .. text .. "{white}" end -- your own thoughts

-- Lines said as you walk: { at = steps, key = id, text = string or function(game) -> string or nil }.
local function walkTalk(game, lines, from) -- from: count the lines' steps from here (default: the screen's start)
  local pro = game.pro
  if pro.legSteps - (pro.lastTalk or -99) < TALK_GAP then return end
  local steps = pro.legSteps - (from or 0)
  for _, l in ipairs(lines) do
    if steps >= l.at and not pro.said[l.key] then
      pro.said[l.key] = true
      local text = l.text
      if type(text) == "function" then text = text(game) end -- (nil: nothing to say this time)
      if type(text) == "table" then game.prompt = text elseif text then game:msg(text) end
      pro.lastTalk = pro.legSteps
      return
    end
  end
end

-- I. (continued) The wood below the inn: alone, going south. Running again, and the world says so.
LEG.prologue_woods = {
  setup = function(game)
    game:msg("The snow has stopped. The trail goes south through the trees, and nobody is on it but you.")
    objective(game, "Follow the trail south.")
  end,
  talk = {
    { at = 3, key = "hand", text = T("Your hand throbs with every step. Eadwig's rag is already red.") },
    { at = 10, key = "nights", text = T("Three nights in that corner. You hadn't meant to stay one.") },
    { at = 18, key = "quiet", text = T("No birds. Snow this deep, there should be crows at least.") },
  },
  tick = function(game)
    local p, w = game.player, game.world
    if w:terrainId(p.x, p.y) == "hoofprints" and once(game, "prints") then
      game.pro.f.tracks = true
      game:msg("Hoofprints across the trail. Shod horses, twenty at least, going north. A day old, no more. Nobody rides north this winter but the host.")
    end
    walkTalk(game, LEG.prologue_woods.talk)
    if p.y >= 14 then once(game, "ahead", T("Ahead, through the trees, the old road.")) end
  end,
  bump = function(game, other, tx, ty)
    if game.world:terrainId(tx, ty) ~= "cairn" then return false end
    local f = game.pro.f
    if f.cairn ~= nil then game:msg(f.cairn and "Your stone is on the top. Snow on it already." or "The cairn. You walk on."); return true end
    game.prompt = { layout = "dialogue", title = "A cairn",
      text = "A cairn by the trail, chest high. Soldiers make these: a stone for each one who didn't come home. Somebody has kept it up. The top stones are new.",
      options = {
        { label = "Add a stone", act = function()
          f.cairn = true
          game:msg("You find a flat one under the snow and set it on the top. You don't say who it's for.")
        end },
        { label = "Walk on", act = function() f.cairn = false end },
      } }
    return true
  end,
}

-- The crossroads: a signpost, a gallows, a family going south. East is the river country: the ford.
LEG.prologue_crossroads = {
  setup = function(game, def)
    local s = def.spots
    person(game, "mother", s.mother[1], s.mother[2], "a woman with a handcart", cast(game, "mother", 1, 21))
    person(game, "boy", s.boy[1], s.boy[2], "a boy", cast(game, "boy", 1, 22))
    game:msg("The trail comes out on the old road. A signpost, and a tree that isn't a tree.")
  end,
  talk = {
    { at = 2, key = "ruts", text = T("The old road is rutted deep. Carts, hundreds of them, all going the same way. South.") },
    { at = 9, key = "shoe", text = "A child's shoe in the snow by the road, frozen to it. You leave it." },
  },
  tick = function(game)
    local p, w = game.player, game.world
    walkTalk(game, LEG.prologue_crossroads.talk)
    -- Seen in passing, as you would: the gallows, and the signpost. Walk into them for more.
    for dy = -3, 3 do for dx = -3, 3 do
      local id = w:inBounds(p.x + dx, p.y + dy) and w:terrainId(p.x + dx, p.y + dy)
      if id == "gallows" then once(game, "seeGallows", T("A gallows, beside the road. You don't look at it. You look at it.")) end
      if id == "signpost" then once(game, "seeSign", T("The signpost. Somebody has scratched out NORTH.")) end
    end end
    if p.x <= 0 and once(game, "west") then game:msg(T("West: the hill farms. There's nobody for you there.")) end
    if p.x >= 29 and once(game, "east") then game:msg(T("East: the river country. The ford. Your feet stop on their own.")) end
    if p.y >= 13 and once(game, "hear") then
      game:emit("sound", { name = "hack", volume = 0.4 })
      game:msg("Through the trees to the south: a horse screaming, and men shouting. Then the horse stops.")
    end
  end,
  bump = function(game, other, tx, ty)
    local f, id = game.pro.f, game.world:terrainId(tx, ty)
    if id == "gallows" then
      f.gallows = true
      game:msg("A gallows. The rope is frozen stiff in the shape of the last neck it held. The king's mark is burned into the post. You wore that mark once. Deserters hang.")
      return true
    end
    if id == "signpost" then
      game:msg("SOUTH: the coast, eleven days. NORTH: the pass, three. Somebody has scratched a line through NORTH.")
      return true
    end
    if id == "handcart" then
      game:msg("Everything they own, under a sheet: a pot, a chair, a grandmother's chest. The boy sits on top of it.")
      return true
    end
    if other and other.npc == "boy" then
      game:msg(f.gaveBread and "The boy has crumbs on his chin. He watches you all the way to the trees." or "The boy stares at your bandaged hand and says nothing.")
      return true
    end
    if other and other.npc == "mother" then
      if f.metMother then game:msg("{c1}The woman{white} is already pushing again. South."); return true end
      f.metMother = true
      local options = { { label = "Nod, and walk on" } }
      if (game.player.gold or 0) >= 9 and not (f.bread and not f.gaveBread) then -- no bread to give: the pennies
        table.insert(options, 1, { label = "Give her Eadwig's nine pennies", act = function()
          f.gavePennies = true
          game.player.gold = game.player.gold - 9
          game:msg("She looks at the coins a long time before she takes them. \"Nine pennies,\" she says, as if it were a field, or a cow.")
        end })
      end
      if f.bread and not f.gaveBread then
        table.insert(options, 1, { label = "Give the boy Hildeburh's bread", act = function()
          f.gaveBread = true
          game:msg("He eats it in four bites without taking his eyes off you. His mother says nothing, and then: \"Thank you.\"")
        end })
      end
      game.prompt = { layout = "dialogue", title = "Going south",
        text = "She doesn't stop pushing for long. \"You're going the right way, at least. Everyone with sense is going south. They burned Aldmere to the ground.\" The boy on the cart is staring at your hand.",
        options = options }
      return true
    end
    return false
  end,
}

-- III. The crossroads again, going north with her. The signpost still says what it said.
LEG.prologue_crossroads_north = {
  setup = function(game)
    game:msg("The crossroads again, from the other side. The family has gone on. The child's shoe is still there.")
    objective(game, "North, past the crossroads.")
  end,
  talk = {
    { at = 4, key = "xn1", text = function(game)
      return game.pro.f.gallows and ("Freawyn looks at the gallows, then at you, and walks a little faster.")
        or F("They hang them here. The ones who run. He never did. Not once, in thirty years.")
    end },
  },
  tick = function(game)
    local p, w = game.player, game.world
    walkTalk(game, LEG.prologue_crossroads_north.talk)
    for dy = -3, 3 do for dx = -3, 3 do
      if w:inBounds(p.x + dx, p.y + dy) and w:terrainId(p.x + dx, p.y + dy) == "signpost" then
        once(game, "xnSign", T("The signpost. NORTH, scratched out. You did that, once, on another post, at another crossroads."))
      end
    end end
  end,
  bump = function(game, other, tx, ty)
    local f, id = game.pro.f, game.world:terrainId(tx, ty)
    if id == "signpost" then
      if f.carved ~= nil then
        game:msg(f.carved and "NORTH, cut fresh into the post, the cuts still pale." or "NORTH, scratched out.")
        return true
      end
      game.prompt = { layout = "dialogue", title = "The signpost",
        text = "SOUTH: the coast, eleven days. NORTH: the pass, three. Somebody has scratched a line through NORTH, hard, with a knife. Your knife is in your belt.",
        options = {
          { label = "Cut NORTH back into the post", act = function()
            f.carved = true
            game:msg("It takes a while, left-handed. Freawyn watches you do it and doesn't ask.")
          end },
          { label = "Leave it", act = function() f.carved = false end },
        } }
      return true
    end
    if id == "gallows" then game:msg("The rope still hasn't moved."); return true end
    return false
  end,
}

-- III. The north track: Freawyn, wounded, talking as you walk. A stream: the ice or the long way.
LEG.prologue_track = {
  setup = function(game)
    game:msg("North, now. Freawyn walks with one hand pressed to her side. The light is going.")
    objective(game, "Find shelter north before dark.")
  end,
  talk = {
    { at = 1, key = "carved", text = function(game)
      return game.pro.f.carved and F("Somebody will see that, going south. And turn round, maybe.") or nil
    end },
    { at = 3, key = "name", text = "She tells you her name without being asked. Freawyn. " .. '"I rode for him, before he sent the riders away."' },
    { at = 9, key = "twelve", text = F("A month ago he sent us all south and kept twelve men. I asked him why those twelve. He said, 'Because they'll stay.'") },
    { at = 15, key = "tracks", text = function(game)
      return game.pro.f.tracks and F("You saw the hoofprints below the inn? Those were them, the three on the road. There are twenty more. We'll go around.")
        or F("There'll be more of them. They came over the border in the night, twenty at least.")
    end },
    { at = 21, key = "debt", text = F("He talked about you like a debt. Not yours. His.") },
    { at = 26, key = "ask", text = function(game)
      return { title = "Freawyn", speaker = "Freawyn", portrait = FACE.freawyn,
        text = "She looks at you sideways. \"What did you do, that a lord would owe you?\"",
        options = {
          { label = "Nothing. I ran.", act = function() game:msg(F("That's what he said you'd say.")) end },
          { label = "I don't know", act = function() game:msg(F("No. I don't think he did either. Not all of it.")) end },
        } }
    end },
    { at = 34, key = "bread", text = function(game)
      local f = game.pro.f
      if not f.bread or f.gaveBread then return nil end
      return { title = "Freawyn", speaker = "Freawyn", portrait = FACE.freawyn,
        text = "\"You've got bread in your coat. I can smell it.\" She tries to smile. \"Half of it, and I'll tell you something nobody else knows.\"",
        options = {
          { label = "Share it", act = function()
            f.heard = f.heard or {}; f.heard.cellar = true
            game:msg("She eats her half slowly. " .. F("The fortress has a cellar he never let anyone into. Not Ealhstan. Not me. He went down there every night with a lamp."))
          end },
          { label = "Keep it", act = function() game:msg("She doesn't ask again.") end },
        } }
    end },
  },
  tick = function(game)
    local p, w, f, def = game.player, game.world, game.pro.f, game.world.def
    walkTalk(game, LEG.prologue_track.talk)
    if p.y <= def.spots.bank + 1 then once(game, "rivers", F("Hrothmund said you'd know about rivers.") .. " She doesn't say why.") end
    local id = w:terrainId(p.x, p.y)
    if id == "ice" and once(game, "ice") then
      f.crossed = "ice"
      game:msg("The ice groans under you. Behind you, Freawyn stops at the edge. " .. F("Not with me on it.") .. " Then she comes anyway.")
    elseif id == "stepping_stones" and once(game, "stones") then
      f.crossed = "stones"
      game:msg("The stones are glazed, and the water under them is black. It takes a long time. She doesn't complain once.")
    end
    if p.y <= def.spots.across and f.crossed and once(game, "over") then
      game:msg(f.crossed == "ice" and F("You didn't even look down.") or F("The long way. He'd have liked that."))
    end
  end,
}

-- The blizzard: the snow closes in; she goes down. Carry her, or keep her walking. Then the croft.
LEG.prologue_blizzard = {
  setup = function(game)
    game:msg("The snow comes sideways. You can't see the trees ten paces off.")
  end,
  talk = {
    { at = 3, key = "keep", text = F("Keep talking. If you stop, I'll know you've gone.") },
  },
  carried = {
    { at = 2, key = "c1", text = F("My father held the pass eleven winters ago. Not the ford. The pass. He's still up there, under the second wall.") },
    { at = 8, key = "c2", text = F("Put me down if you have to. Everyone does, in the end.") },
    { at = 14, key = "c3", text = "A long while later, against your ear: " .. F("Don't, though.") },
  },
  leaning = {
    { at = 2, key = "l1", text = "You tell her about the inn. About Cuthred, and Eadwig's rag. She laughs once, and it hurts her." },
    { at = 8, key = "l2", text = F("Don't let go.") .. " You don't." },
  },
  tick = function(game)
    local p, f, pro, def = game.player, game.pro.f, game.pro, game.world.def
    if p.y <= def.spots.falter and once(game, "falter") then
      pro.falterAt = pro.legSteps
      game.prompt = { layout = "dialogue", title = "The blizzard",
        text = "Freawyn goes down on one knee in the snow and doesn't get up. Her lips are blue.",
        options = {
          { label = "Carry her", act = function()
            f.carried = true
            local fr = find(game, "freawyn")
            if fr then game.world:remove(fr) end
            game:msg("You lift her into your arms. She weighs nothing, and then everything.")
          end },
          { label = "Get her up, and keep her walking", act = function()
            f.carried = false
            game:msg("You get her arm over your shoulder. She leans on you, hard.")
          end },
        } }
      return
    end
    if pro.falterAt then -- (the lines count from where she went down)
      walkTalk(game, f.carried and LEG.prologue_blizzard.carried or LEG.prologue_blizzard.leaning, pro.falterAt)
    else
      walkTalk(game, LEG.prologue_blizzard.talk)
    end
    if p.y <= def.spots.croft then once(game, "croft", "There: a wall in the snow, and half a roof.") end
  end,
}

-- Into a screen: the map, Freawyn beside you if she's with you (and not in your arms), the walking count.
enterMap = function(game, id)
  local pro = game.pro
  local def = require("maps." .. id)
  game:enterWorld(game:makeWorld(def), def.start[1], def.start[2])
  pro.leg, pro.legSteps, pro.legPos, pro.lastTalk, pro.leaving, pro.falterAt = id, 0, nil, nil, nil, nil
  pro.said = pro.said or {}
  if pro.f.rider and pro.ch >= 3 then
    local p = game.player
    for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 } }) do
      if game.world:isFree(p, p.x + d[1], p.y + d[2]) then
        local a = game:spawn("pro_rider", p.x + d[1], p.y + d[2])
        a.npc = "freawyn"
        if pro.f.carried and id == "prologue_blizzard" then game.world:remove(a) end
        break
      end
    end
  end
end
startLeg = function(game, id)
  local L = LEG[id]
  if L then L.setup(game, game.world.def) else setup[game.pro.ch](game, game.world.def) end
  game.world.dirty = true
  game.world:refresh(game.player)
end
function Prologue.nextLeg(game)
  local pro = game.pro
  local legs = Prologue.CHAPTERS[pro.ch].legs or {}
  local nextId
  for k, id in ipairs(legs) do if id == pro.leg then nextId = legs[k + 1] end end
  if not nextId then return end
  pro.leaving = true
  game.fade = function() enterMap(game, nextId); startLeg(game, nextId) end
end
Prologue.LEG = LEG

local BUMP = { bump1, function() return false end, bump3, bump4, bump5 }
local TICK = { tick1, tick2, tick3, tick4, function() end }
local FRAME = { frame1 }

-- The inn's clock runs whether or not anyone moves (src/game.lua on_frame).
function Prologue.on_frame(game)
  if game.pro and FRAME[game.pro.ch] then FRAME[game.pro.ch](game) end
end

local function opening(game)
  local o = game.pro and game.pro.ch == 1 and game.pro.open
  return o and o.stage ~= "up" and o or nil
end
-- In the dark, a step or a key cuts it short; slumped, the first step stands him up.
function Prologue.on_move(game)
  local o = opening(game)
  -- Carrying Freawyn through the blizzard: every other step is spent shifting her weight. You feel it in the keys.
  local pro = game.pro
  if not o and pro and pro.leg == "prologue_blizzard" and pro.f.carried then
    pro.heavy = not pro.heavy
    if pro.heavy then
      if not pro.said.heavy then pro.said.heavy = true; game:msg("{quiet}Every step is two. You shift her weight and go on.{white}") end
      return true
    end
    return false
  end
  if not o then return false end
  if o.stage == "dark" then o.t, o.stage = OPEN.fade_full, "slumped" else stand(game) end
  return true
end
function Prologue.on_key(game, key)
  local o = opening(game)
  if o and o.stage == "dark" and key ~= "f2" and key ~= "f3" and key ~= "f5" then
    o.t, o.stage = OPEN.fade_full, "slumped"
    return true
  end
  return false
end
function Prologue.hudHidden(game) return opening(game) ~= nil end
-- Dressed for a scene: slumped over the inn's table until the first step stands him up (data/tiles.lua
-- captain_slumped), and carrying Freawyn through the blizzard (captain_carry).
function Prologue.figure(game, a)
  if not a.is_player then return nil end
  if opening(game) then return "captain_slumped" end
  local pro = game.pro
  return (pro and pro.leg == "prologue_blizzard" and pro.f.carried) and "captain_carry" or nil
end
-- Black, the line in the dark, the inn fading in; then, if he sits too long, a quiet word at the foot.
function Prologue.curtain(game)
  local o = opening(game)
  if not o then return nil end
  local t = o.t
  local function ramp(a, b) return U.clamp((t - a) / (b - a), 0, 1) end
  local dark = 1 - ramp(OPEN.fade_in, OPEN.fade_full)
  dark = dark * dark * (3 - 2 * dark)
  local line = ramp(OPEN.line_in, OPEN.line_full) * (1 - ramp(OPEN.line_out, OPEN.line_gone))
  return { dark = dark, line = OPEN_LINE, lineAlpha = line,
           hint = "Press any arrow key", hintAlpha = o.stage == "slumped" and 0.75 * ramp(OPEN.hint, OPEN.hint + 80) or 0 }
end

-- What you hear (main.lua placeAmbience): the inn's room and fire, quieter as you leave them; wind outside.
function Prologue.ambience(game)
  local pro, p = game.pro, game.player
  if not pro or not p then return nil end
  if pro.ch == 1 then
    if p.x >= 15 or p.y >= 10 then return { wind = 0.4, hearth = 0.04 } end
    local d = U.dist(p.x, p.y, 3, 2)
    return { room = 0.28, wind = 0.06, hearth = U.clamp(0.42 - d * 0.03, 0.1, 0.42) }
  end
  if pro.ch == 3 then return { wind = 0.6 } end
  return { wind = 0.38 }
end

function Prologue.on_bump(game, other, tx, ty)
  if not game.pro then return false end
  if other and other.npc == "freawyn_down" then
    game:msg("{c1}Freawyn{white}: \"Behind you!\"")
    return true
  end
  local L = LEG[game.pro.leg]
  if L then return L.bump and L.bump(game, other, tx, ty) or false end
  return BUMP[game.pro.ch](game, other, tx, ty)
end

function Prologue.on_tick(game)
  local pro = game.pro
  if not pro or game.prompt then return end
  local p = game.player
  local key = p.x * 4096 + p.y -- steps walked on this screen: what the walking lines count
  if pro.legPos and pro.legPos ~= key then pro.legSteps = (pro.legSteps or 0) + 1 end
  pro.legPos = key
  local def = game.world.def
  if def.leg_exit and not pro.leaving then
    for _, e in ipairs(def.leg_exit) do if p.x == e[1] and p.y == e[2] then Prologue.nextLeg(game); return end end
  end
  local L = LEG[pro.leg]
  if L then if L.tick then L.tick(game) end; return end
  TICK[pro.ch](game)
end

function Prologue.on_kill(game, a)
  if game.pro and game.pro.ch == 4 then kill4(game, a) end
end

-- Falling: the chapter starts again.
function Prologue.on_death(game)
  game.pro.retry = true
  game.fade = function()
    heal(game)
    game.mapId = nil
    Prologue.enter(game, game.pro.ch)
    game:msg("You come to. Try again.")
  end
end

function Prologue.check_victory() return false end

-- The HUD (src/render/panel.lua): the chapter, and what to do now.
function Prologue.hud(game)
  return game.pro and Prologue.CHAPTERS[game.pro.ch].title or ""
end
function Prologue.trip(game)
  if not (game.pro and game.pro.goal) then return {} end
  return { game.pro.goal }
end

-- What the campaign keeps (main.lua finishPrologue): the choices, as data.
function Prologue.results(game)
  local f = game.pro.f
  return { heard = f.heard, inn = f.inn or "paid", cuthred = f.cuthred, board = f.board, kept = f.kept == true, helped = f.helped ~= false, stayed = f.stayed ~= false, spared = f.spared ~= false,
           read = not f.burned, burned = f.burned == true, cold = f.cold == true,
           gavePennies = f.gavePennies == true, bowBurned = f.bowBurned == true, carved = f.carved == true }
end

return Prologue

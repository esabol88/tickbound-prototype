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
  intro = "Arrows move; walk into people and things to use them. F1 for help.",
}

Prologue.CHAPTERS = {
  { map = "prologue_inn", title = "I. The road south" },
  { map = "prologue_road", title = "II. The Graven road" },
  { map = "prologue_croft", title = "III. The cold night" },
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

---------------------------------------------------------------------------
-- Chapters
---------------------------------------------------------------------------
local setup = {}

-- Move to chapter n: a fade, the new place, its people, its first lines.
function Prologue.go(game, n)
  game.fade = function() Prologue.enter(game, n) end
end

function Prologue.enter(game, n)
  local ch = Prologue.CHAPTERS[n]
  local pro = game.pro
  pro.ch, pro.stage = n, nil
  if n > 1 or game.mapId ~= ch.map then
    local def = require("maps." .. ch.map)
    local w = game:makeWorld(def)
    game:enterWorld(w, def.start[1], def.start[2])
  end
  heal(game)
  -- Freawyn comes with you once you have saved her.
  if pro.f.rider and n >= 3 then
    local p = game.player
    for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 } }) do
      if game.world:isFree(p, p.x + d[1], p.y + d[2]) then
        local a = game:spawn("pro_rider", p.x + d[1], p.y + d[2])
        a.npc = "freawyn"
        break
      end
    end
  end
  game:msg("{c1}" .. ch.title .. "{white}")
  setup[n](game, game.world.def)
  game.world.dirty = true
  game.world:refresh(game.player)
end

function Prologue.on_start(game)
  game.pro = { ch = 1, name = Prologue.pendingName or "Ecgwulf", f = {}, wood = 0, moves = 0 }
  Prologue.pendingName = nil
  Prologue.enter(game, 1)
end

---------------------------------------------------------------------------
-- I. The road south: the Ox and Ember. Debt, rung one: three nights you can't pay for.
--   inciting: you leave before dawn; complication: Eadwig stands in the door, owed; turning point: he offers a
--   way to square it; crisis: work it off, or slip out the back; climax: you do one; resolution: the road.
---------------------------------------------------------------------------
setup[1] = function(game, def)
  local s = def.spots
  person(game, "innkeeper", s.innkeeper[1], s.innkeeper[2], "Eadwig", resident(game, 1))
  person(game, "drunk", s.drunk[1], s.drunk[2], "Cuthred", resident(game, 2))
  person(game, "guest", s.guest1[1], s.guest1[2], "a traveller", resident(game, 3))
  person(game, "guest", s.guest2[1], s.guest2[2], "a carter", resident(game, 4))
  game.prompt = { title = "Before dawn",
    text = ("Your name is %s, and until a week ago you were a captain in the border wars. Your resignation is folded in your coat. The war is coming south, and you mean to be well ahead of it."):format(N(game)),
    options = { { label = "Go" } } }
  objective(game, "Leave the inn by the road south.")
end

local function paid(game, how)
  local f = game.pro.f
  if f.paid then return end
  f.paid = how
  game:msg("Eadwig, from the door: \"That'll do. We're square.\"")
  local k = find(game, "innkeeper")
  local s = game.world.def.spots.innkeeper_aside
  if k and game.world:isFree(k, s[1], s[2]) then game.world:moveActor(k, s[1], s[2]); k.dx, k.dy = s[1], s[2] end
  objective(game, "Leave the inn by the road south.")
end

local function bump1(game, other, tx, ty)
  local f, world = game.pro.f, game.world
  if other and other.npc == "innkeeper" then
    if f.paid then
      game.prompt = { title = "Eadwig, the innkeeper", text = "\"Safe road. Whatever's south of here.\"", options = { { label = "Go on" } } }
      return true
    end
    game.prompt = { title = "Eadwig, the innkeeper",
      text = "He fills the doorway. \"Three nights, and you're short. I've a daughter to feed.\" He nods at the yard. \"Split me some wood, or put that drunk out in the snow, and we're square.\"",
      options = {
        { label = "I'll work it off", act = function()
          f.agreed = true
          local s = world.def.spots.innkeeper_aside
          if world:isFree(other, s[1], s[2]) then world:moveActor(other, s[1], s[2]); other.dx, other.dy = s[1], s[2] end
          objective(game, "Split three logs at the woodpile in the yard, or throw out the drunk.")
        end },
        { label = "Not now" },
      } }
    return true
  end
  if other and other.npc == "drunk" then
    game.prompt = { title = "Cuthred, very drunk",
      text = "He has a hand in a sleeping carter's coat and is singing about the war, badly.",
      options = {
        { label = "Throw him out", fade = true, act = function()
          world:remove(other)
          game:msg("You haul him out into the snow. He'll be cold; he'll live.")
          paid(game, "drunk")
        end },
        { label = "Leave him" },
      } }
    return true
  end
  if other and other.npc == "guest" then
    game:msg(("{c1}%s{white} is asleep with their head on the table."):format(U.capitalise(other.name)))
    return true
  end
  if world:terrainId(tx, ty) == "stash_wood" then
    game.pro.wood = game.pro.wood + 1
    if game.pro.wood >= 3 then
      world:setTerrain(tx, ty, "snow")
      game:msg("You split the last log and stack it by the door.")
      paid(game, "wood")
    else
      game:msg(("You split a log. (%d of 3)"):format(game.pro.wood))
    end
    return true
  end
  return false
end

local function tick1(game)
  local p, f = game.player, game.pro.f
  for _, e in ipairs(game.world.def.exit) do
    if p.x == e[1] and p.y == e[2] and not game.pro.leaving then
      game.pro.leaving = true
      f.inn = f.paid and "paid" or "slipped"
      game.prompt = { title = "The road south",
        text = f.paid and "The light comes up grey. You owe nobody anything, and the road goes south."
          or (f.agreed and "You said you'd work it off. You didn't. The road goes south, and you don't look back."
            or "You don't look back. Eadwig will be counting those three nights for a long time."),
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
  for _, o in ipairs(def.outriders) do
    local a = game:spawn(o[1], o[2], o[3], { awake = true })
    a.outrider = true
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
    game.prompt = { title = "On the road ahead",
      text = "A horse lies dead across the road. Its rider crouches behind it with an empty quiver, and three men in the host's colours close in. It isn't your fight.",
      options = {
        { label = "Help her", act = function()
          f.helped = true
          for _, a in ipairs(world.actors) do if a.outrider then a.awareness = "alert"; a.target = p end end
          objective(game, "Break the outriders. The pond is thin ice: shove (V) them onto it.")
        end },
        { label = "Keep to the trees", act = function()
          f.helped = false
          objective(game, "Get past them to the road south. (The pond is thin ice; V shoves.)")
        end },
      } }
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
    game.prompt = { title = "Freawyn", portrait = FACE.freawyn,
      text = ("She lowers the bow and looks at you a long moment. \"You're %s.\" It isn't a question. \"I've ridden two days to find you. Lord Hrothmund sent me.\" She holds up a letter sealed in green wax. \"It's for you. But not here. At the fortress. Those were his words.\""):format(N(game)),
      options = {
        { label = "Why me?", act = function()
          return { title = "Freawyn", portrait = FACE.freawyn,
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
  game.prompt = { title = "The light is going", portrait = FACE.freawyn,
    text = "Snow comes sideways off the hills. Freawyn is grey in the face. There's a croft ahead with no roof, and a cold hearth. You need a fire before dark.",
    options = { { label = "Find wood" } } }
  objective(game, "Gather three armfuls of dead wood, then light the croft's hearth.")
end

local DARK_STEPS = 140 -- steps before the light is gone

local function fireside(game)
  local f = game.pro.f
  return { title = "By the fire", portrait = FACE.freawyn,
    text = "\"He kept the fortress when everyone else rode away. Twelve men and a hall with no roof, and the host coming back.\" She watches the fire. \"He told me about you. About the ford.\"",
    options = { { label = "The ford", act = function()
      return { title = "The ford",
        text = "Eleven years ago the line broke at the river ford, and you ran. Hrothmund's riders caught you on the south road. Deserters hang. He looked at you for a long time and said: \"Not today.\" You never knew why.",
        options = { { label = "Go on", act = function()
          return { title = "The night", portrait = FACE.freawyn,
            text = "\"He's calling it in,\" she says, and then she's asleep. The track south is a mile behind you, and no one would follow.",
            options = {
              { label = "Sit with her through the night", fade = true, act = function()
                f.stayed = true
                game:msg("You feed the fire till the light comes. She wakes, and finds you there.")
                Prologue.go(game, 4)
              end },
              { label = "Slip away south while she sleeps", fade = true, act = function()
                f.stayed = false
                return { title = "The track south",
                  text = "Two miles on, the snow stops, and you see them: campfires along the southern road, hundreds, in the host's colours. The war is behind you and ahead of you. You are back at the croft before she wakes. She never knows.",
                  options = { { label = "Go on", act = function() Prologue.go(game, 4) end } } }
              end },
            } }
        end } } }
    end } } }
end

local function bump3(game, other, tx, ty)
  local world, pro = game.world, game.pro
  local id = world:terrainId(tx, ty)
  if id == "stash_wood" then
    world:setTerrain(tx, ty, "snow")
    pro.wood = pro.wood + 1
    game:msg(pro.wood >= 3 and "That's enough to last the night. Now the hearth." or ("Dead wood, dry enough. (%d of 3)"):format(pro.wood))
    return true
  end
  if id == "cold_hearth" then
    if pro.wood < 3 then game:msg(("Not enough to burn. (%d of 3)"):format(pro.wood)); return true end
    world:setTerrain(tx, ty, "campfire")
    pro.f.cold = pro.moves > DARK_STEPS
    if pro.f.cold then game:msg("You light it by feel, in the dark. Freawyn is shaking.") end
    game.prompt = fireside(game)
    return true
  end
  if other and other.npc == "freawyn" then
    game:msg("{c1}Freawyn{white}: \"Wood. Then the fire. Then we can talk.\"")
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
  for k, m in ipairs(s.men) do person(game, "sellsword", m[1], m[2], "a sellsword", resident(game, 4 + k)) end
  game:msg("{c1}Freawyn{white}: \"The fortress has twelve men. You'll need more than twelve.\"")
  objective(game, "Find who leads the sellswords.")
end

local function news(game)
  return { title = "A rider from the north",
    text = "Wynstan, one of Hrothmund's, white with cold, almost falls from his horse. \"He's dead. Three days ago. The old lord's dead.\" Freawyn looks at the letter in your coat. It is an order from a dead man now.",
    options = { { label = "Ride north", act = function() Prologue.go(game, 5) end } } }
end

local function yielded(game, g)
  local f = game.pro.f
  return { title = "Garmund yields", portrait = FACE.garmund,
    text = "He's on one knee in the snow, his spear out of reach. \"Finish it or don't. They'll follow you either way.\"",
    options = {
      { label = "Spare him", act = function()
        f.spared = true
        return { title = "Garmund", portrait = FACE.garmund,
          text = "He takes your hand and gets up. \"The ford,\" he says. \"I ran too.\" His men are already striking the tents.",
          options = { { label = "Go on", act = function() return news(game) end } } }
      end },
      { label = "Kill him", act = function()
        f.spared = false
        require("src.combat").kill(game, g, game.player)
        game:msg("His men look at the body, then at you. They'll follow. They won't forget.")
        return news(game)
      end },
    } }
end

local function bump4(game, other, tx, ty)
  local pro, f = game.pro, game.pro.f
  if other and other.npc == "garmund" and not pro.duel then
    game.prompt = { title = "Garmund, captain of spears", portrait = FACE.garmund,
      text = ("He looks at you, then at the green seal in your coat. \"I know your name, %s. I was at the ford.\" A long breath out. \"My men follow whoever beats me. It's the only law we keep.\""):format(N(game)),
      options = {
        { label = "Fight him", act = function()
          pro.duel = true
          other.def = U.copy(other.def)
          other.def.brain = "brain_normal"
          other.faction, other.awareness, other.target = "enemy", "alert", game.player
          objective(game, "Beat Garmund. He'll yield when he's had enough.")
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
      game.prompt = yielded(game, g)
    end
  end
end

local function kill4(game, a)
  if a.npc == "garmund" and not game.pro.duelOver then -- struck down before he could yield
    game.pro.duelOver = true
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
  for k, g in ipairs(s.guards) do person(game, "guard", g[1], g[2], "a guard", resident(game, 10 + k)) end
  game:msg("No banner over the gate. Half the roofs are gone. From the north wall, horns.")
  objective(game, "Find who holds the gate.")
end

local function readOrBurn(game)
  local f = game.pro.f
  return { title = "The letter",
    text = ("Green wax, Hrothmund's seal, and your name in an old man's hand: %s. Read it aloud and the fortress is yours, and everything coming up the pass. Or put it in the brazier. The road south is behind you, and nobody would ever know what it said."):format(N(game)),
    options = {
      { label = "Break the seal and read it aloud", act = function()
        f.read, f.burned = true, false
        return { title = "Hrothmund's order",
          text = ("\"To %s, once of my riders. I spared you at the ford because I believed a man who runs once may yet stand. If you are reading this, I am dead. The fortress is yours to hold. Hold it.\" Ealhstan takes off his helmet. Osric grounds his pike."):format(N(game)),
          options = { { label = "To the wall", act = function() return "prologue_siege" end } } }
      end },
      { label = "Burn it", act = function()
        f.read, f.burned = false, true
        return { title = "The brazier",
          text = "The wax spits and the paper curls. Nobody knows what it said, and nobody ever will. Ealhstan watches you. \"The host is at the wall. Are you staying or not?\" You stay. They'll follow you because you stayed, not because of any letter, and they'll be slower about it.",
          options = { { label = "To the wall", act = function() return "prologue_siege" end } } }
      end },
    } }
end

local function bump5(game, other)
  local pro = game.pro
  if other and other.npc == "osric" then
    game.prompt = { title = "Osric, a farmer with a pike", portrait = FACE.osric,
      text = "\"Came up from the valley when I heard the old man was on his own. Somebody had to.\" He holds the pike like a hoe.",
      options = { { label = "Go on" } } }
    return true
  end
  if other and other.npc == "ealhstan" then
    game.prompt = { title = "Old Ealhstan, keeper of the guard", portrait = FACE.ealhstan,
      text = "\"Hrothmund's dead, and the host is at the first wall. I don't take orders from a man I don't know.\" He looks past you at Freawyn. \"Unless you've brought something from him.\"",
      options = { { label = "Turn to Freawyn", act = function()
        pro.stage = "letter"
        return { title = "Freawyn", portrait = FACE.freawyn,
          text = "She takes the letter from your coat and puts it in your hand. \"Now. Here. Those were his words.\"",
          options = { { label = "Look at it", act = function() return readOrBurn(game) end } } }
      end } } }
    return true
  end
  if other and other.npc == "guard" then game:msg("{c1}A guard{white} looks at you, and then at Ealhstan."); return true end
  if other and other.npc == "freawyn" then game:msg("{c1}Freawyn{white}: \"Ealhstan. By the barrels.\""); return true end
  return false
end

-- The war board for the outer wall: the run's four starting captains, one wave, gentler than a siege.
function Prologue.boardOptions(game, run)
  local o = run:boardOptions()
  local def = {}
  for k, v in pairs(o.def) do def[k] = v end
  def.waves = 1
  o.def = def
  o.threat_mult = 0.6
  o.teach = true
  o.label = "The outer wall"
  o.notes = { "Hrothmund's handful and Garmund's spears. Hold the first wall." }
  o.hesitant = game.pro.f.burned or nil
  return o
end

---------------------------------------------------------------------------
-- Hooks
---------------------------------------------------------------------------
local BUMP = { bump1, function() return false end, bump3, bump4, bump5 }
local TICK = { tick1, tick2, tick3, tick4, function() end }

function Prologue.on_bump(game, other, tx, ty)
  if not game.pro then return false end
  if other and other.npc == "freawyn_down" then
    game:msg("{c1}Freawyn{white}: \"Behind you!\"")
    return true
  end
  return BUMP[game.pro.ch](game, other, tx, ty)
end

function Prologue.on_tick(game)
  if game.pro and not game.prompt then TICK[game.pro.ch](game) end
end

function Prologue.on_kill(game, a)
  if game.pro and game.pro.ch == 4 then kill4(game, a) end
end

-- Falling: the chapter starts again.
function Prologue.on_death(game)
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
  return { inn = f.inn or "paid", helped = f.helped ~= false, stayed = f.stayed ~= false, spared = f.spared ~= false,
           read = not f.burned, burned = f.burned == true, cold = f.cold == true }
end

return Prologue

-- Entry point: fixed 40 Hz simulation, input buffering, screens.
-- `love .` plays. `lovec . --test` runs the headless tests and exits with their result.
local U = require("src.util")
local Game, Render, Sound, R
local game, render, sound
local ui = { overlay = "title", aim = nil }
local acc = 0
local buffered = nil -- the last command pressed while the player could not act
local modeId = "dungeon"
local Board, board -- the war board (defense mode); nil while a tile game is on screen
local Run, run     -- a campaign: sieges and the days between them (src/run.lua); nil outside one
-- The Three Bells siege (src/bells, SCYLD-Siege-Handoff.zip): the campaign's sieges. While BellsHost.war is set the
-- board has the screen, the mouse and the keys to itself. --old-board puts the old war board (src/board.lua) back
-- in the campaign; --bells-fixture <list> seats the prototype's roster and turns unlocks on for testing (reference,
-- sella, bram, stair, flood, firelit, knocked, comma-separated).
local Bells, BellsHost
local oldBoard, bellsFixture = false, nil
local function bellsOn() return BellsHost ~= nil and BellsHost.war ~= nil end
local musterOff = false -- (the test runs and programmed playtests start the siege straight away, without the Muster)
-- (defined further down; handleResult calls it first. Before 2026-12-17 it was a nil global there, so the
-- campaign's "Man the walls" could not start a siege.)
local startSiege
local launchBells -- (continueRun, above it, puts a saved siege back on the board)

local walkPath, enemiesInSight, titleChoose -- walking by mouse, the start menu (below)
-- The start menu: each entry's key, name, one line under it, a longer description, and what it starts. The main
-- page lists the campaign, the chronicle, the tests and Quit; the tests open a page of their own (page = "tests").
-- Shortcut keys work from either page.
local SAVE = "campaign.lua" -- the campaign under way, saved each morning (src/run.lua Run:save)
local TITLE_MENU = {
  -- (2026-12-18: one game. The campaign is the keep of the Winter Market and the Great Restoration, src/keepgame.lua;
  -- its sieges are the Three Bells siege, opening on the Muster. The earlier fortress campaign, modes/fortress.lua,
  -- is off the menu and kept for its tests: key 8 still continues one.)
  { key = "c", name = "Continue", icon = "continue", sub = "Resume your campaign", heading = "Continue",
    text = { "Wake in the keep on the day you last saw, as you left it." }, act = "keep",
    show = function() return require("src.keepgame").hasSave() end },
  { key = "5", name = "Campaign", icon = "campaign", sub = "Six sieges in thirty days, and the days between", heading = "The keep in the pass",
    text = { "Wake in a ruined keep. Between sieges, repair it, find and restore what was lost, keep the market and the people, and explore below.",
             "When the host comes, muster your defenders and hold the walls until dawn. A wall it takes stays taken." },
    act = "campaign" },
  { page = "hidden", key = "8", name = "Continue the fortress", icon = "continue", sub = "The earlier campaign", heading = "Continue",
    text = { "The earlier fortress campaign, on the morning you last saw." }, act = "continue",
    show = function() return love.filesystem.getInfo(SAVE) ~= nil end },
  { page = "hidden", key = "9", name = "The earlier fortress campaign", icon = "campaign", sub = "Kept for its tests", heading = "The fortress",
    text = { "The earlier fortress campaign, from its first day." }, act = "fortress" },
  { key = "p", name = "The road to the fortress", page = "campaign", icon = "continue", sub = "The prologue: about half an hour", heading = "The road to the fortress",
    text = { "How a captain who ran from one war came to hold a fortress in the next." }, act = "prologue" },
  { key = "f", name = "Begin at the fortress", page = "campaign", icon = "campaign", sub = "Skip the prologue; you miss nothing you need", heading = "Begin at the fortress",
    text = { "Wake in the ruined keep on the first day. A campaign already under way is replaced." }, act = "keepNew" },
  { key = "b", name = "Back", page = "campaign", icon = "back", sub = "To the main menu", heading = "Back", text = { "Back to the main menu." }, act = "back" },
  -- (Erik, 2026-12-18: the menu cut to the campaign and the siege. The chronicle, the crypt, the arena, the siege on
  -- foot, the war board and the 32px room are off it; their modes are still in the game for the tests.)
  { key = "n", name = "The painted fortress", icon = "campaign", sub = "A prototype of the restoration", heading = "The painted fortress",
    text = { "Every room and yard of the fortress, from your quarters to the gaol beyond the last gate. Walk into things: that is the only way to do anything.",
             "Restore the halls one watch at a time, fit them out, and find the keep's map on the war room's table. Esc returns here." },
    act = "painted" },
  { key = "7", name = "Siege Mode", icon = "tests", sub = "The siege on its own", heading = "Hold until dawn",
    text = { "Seven rounds, six walls, the enemy captain at the head of his host. It opens on the Muster: choose your defenders and set them on the walls. Press 1 on the board to start again, 2 for every unlock, 3 to deepen the winter." },
    act = "bells" },
  -- (off the menu, kept for the tests: their keys still start them from the title)
  { page = "hidden", key = "6", name = "The Chronicle", icon = "chronicle", sub = "Every fortress held or lost", heading = "The chronicle",
    text = { "Each campaign you finish is written down: how long you held, what you rebuilt, and who fell." },
    act = "chronicle" },
  { page = "hidden", key = "1", name = "Crypt", icon = "test", sub = "Explore and fight on foot", heading = "The crypt",
    text = { "Find the iron key and clear every enemy. A test of walking, fighting, light and items." },
    act = "dungeon" },
  { page = "hidden", key = "2", name = "Arena", icon = "test", sub = "Waves until you fall", heading = "The arena",
    text = { "Wave after wave of enemies. Death ends the run." }, act = "arena" },
  { page = "hidden", key = "3", name = "Siege on foot", icon = "test", sub = "Hold two walls and a keep", heading = "The siege on foot",
    text = { "Hold two walls and the keep against three waves. Between waves, T falls back to the next wall." },
    act = "siege" },
  { page = "hidden", key = "4", name = "War board", icon = "test", sub = "One siege, wall by wall", heading = "The war board",
    text = { "The pass seen from the side: deploy your companies on six walls and fight three waves with orders and fittings." },
    act = "board" },
  { page = "hidden", key = "0", name = "Tile 32px", icon = "test", sub = "One room at 32px tile size", heading = "32px tile room",
    text = { "One keep room rendered at 32px tile size (zoom x8). Tiles are twice as large on screen; the view covers fewer of them." },
    act = "room32" },
  { key = "q", name = "Quit", icon = "quit", sub = "Close the game", heading = "Quit", text = { "Close Scyld." }, act = "quit" },
}
-- The entries on the page shown (ui.titlePage: nil for the main page, or "tests").
-- A captain who ran south at the croft (the prologue's hidden ending) changes the title screen for good: the
-- prologue's entry knows. (The chronicle lives in the save folder; see loadChronicle below.)
local function ranSouth()
  if not love.filesystem.getInfo("chronicle.lua") then return nil end
  local ok, chunk = pcall(love.filesystem.load, "chronicle.lua")
  local ok2, list = ok and chunk and pcall(chunk)
  if not ok2 or type(list) ~= "table" then return nil end
  for k = #list, 1, -1 do if list[k].ran then return list[k] end end
end
local function titlePage(page)
  ui.titlePage = page
  ui.titleMenu = {}
  local ran = page == "campaign" and ranSouth()
  for _, e in ipairs(TITLE_MENU) do
    if e.page == page and (not e.show or e.show()) then
      if ran and e.act == "prologue" then
        e = U.copy(e)
        e.name, e.sub = "The road to the fortress, again", "The fortress held without you"
        e.text = { ("They held the pass all winter, and nobody knew who led them. It was not %s."):format(ran.name or "you"),
                   "Walk the road again." }
      end
      ui.titleMenu[#ui.titleMenu + 1] = e
    end
  end
  ui.titleSel = 1
end
-- Back to the start menu: a campaign under way is saved first, so Continue is there.
local saveRunHook -- saveRun, once it is defined below
local showTitle
local startKeep
-- The keep (src/keepgame.lua) runs in this window with its own callbacks; leaving it comes back here.
startKeep = function(fresh, args)
  local Music = require("src.music"); if Music.stop then Music.stop(0.5) end
  ui.overlay, ui.prompt, ui.nameEntry = nil, nil, nil
  require("src.keepgame").start(args or (fresh and { "--fresh" } or {}), function() showTitle() end)
end
showTitle = function()
  if saveRunHook then saveRunHook() end
  if Render then Render.setZoom(4, true); Render:resize(love.graphics.getDimensions()) end -- restore zoom from room32 or any override
  titlePage(ui.titlePage)
  ui.overlay = "title"
end
local DIRKEYS = {
  up = { 0, -1 }, w = { 0, -1 }, kp8 = { 0, -1 },
  right = { 1, 0 }, d = { 1, 0 }, kp6 = { 1, 0 },
  down = { 0, 1 }, s = { 0, 1 }, kp2 = { 0, 1 },
  left = { -1, 0 }, a = { -1, 0 }, kp4 = { -1, 0 },
}

local function runTests()
  local ok, passed, text = pcall(function() return dofile("tests/run.lua") end)
  if not ok then print(passed); return false end
  return passed
end

local function newGame(mode)
  board, run = nil, nil
  modeId = mode or modeId
  game = Game.new({ mode = modeId, seed = os.time() })
  if render then render:setGame(game) else render = Render.new(game) end
  ui.overlay, ui.aim, buffered = nil, nil, nil
end

local function newBoard(opts)
  if not opts then run = nil end
  board = Board.new(opts or { seed = os.time() })
  board.inRun = opts ~= nil
  render:setBoard(board)
  ui.overlay, ui.held, ui.bw, ui.bs, ui.bf, ui.drag, ui.lastFront = nil, nil, board.lost + 1, 1, false, nil, nil
end

-- A campaign (bible: Run structure): the fortress between sieges is a tile game (modes/fortress.lua) that
-- belongs to the run; a siege is a war board built from the run.
local function newRun(name, r)
  board = nil
  run = r or Run.new({ seed = os.time() })
  if name then run.hero = run.hero or {}; run.hero.name = name end
  if run.letter == nil then run.letter = true end -- skipped the prologue: the order was read (modes/prologue.lua)
  game = Game.new({ mode = "fortress", seed = os.time(), run = run })
  modeId = "dungeon" -- R and the title's restart go back to the crypt, never to a half-built fortress
  render:setGame(game)
  ui.overlay, ui.aim, ui.prompt, ui.fade, buffered = nil, nil, nil, nil, nil
end

-- The prologue (modes/prologue.lua): the road to the fortress, five chapters, ending in a one-wave siege.
local prologueSeed -- a fixed seed for --route and --chapter, so a written playthrough replays exactly
local function startPrologue(name)
  board, run = nil, nil
  require("modes.prologue").pendingName = name
  game = Game.new({ mode = "prologue", seed = prologueSeed or os.time() })
  modeId = "dungeon"
  render:setGame(game)
  ui.overlay, ui.aim, ui.prompt, ui.fade, buffered = nil, nil, nil, nil, nil
end

-- Saving: each morning in the fortress, and when the game closes there. The save goes when the campaign ends.
local savedDay
local function saveRun()
  -- In camp; or in a campaign siege on the Three Bells board, with the orders in hand (run.battle).
  if not (run and ((run.phase == "camp" and not board) or (run.phase == "siege" and run.battle and bellsOn()))) then return end
  local ok, text = pcall(run.save, run)
  if ok then love.filesystem.write(SAVE, text); savedDay = run.day end
end
saveRunHook = saveRun
local function dropSave()
  if love.filesystem.getInfo(SAVE) then love.filesystem.remove(SAVE) end
  savedDay = nil
end
local function continueRun()
  local text = love.filesystem.read(SAVE)
  local r, why = text and Run.load(text)
  if not r then
    dropSave()
    titlePage(nil)
    return
  end
  board, run = nil, r
  game = Game.new({ mode = "fortress", seed = os.time(), run = run })
  modeId = "dungeon"
  savedDay = run.day
  render:setGame(game)
  ui.overlay, ui.aim, ui.prompt, ui.fade, buffered = nil, nil, nil, nil, nil
  if run.phase == "siege" and run.battle and not oldBoard then launchBells(run.battle) end -- back on the walls
end

-- Popups from the fortress (game.prompt) and what their choices return.
local function firstEnabled(p, from, step)
  local n = #p.options
  for k = 0, n - 1 do
    local i = ((from - 1 + k * step) % n) + 1
    if not p.options[i].disabled then return i end
  end
  return from
end
local function showPrompt(p)
  -- t0: when the words began typing out (a conversation, src/render/board.lua); the playtest bridge reads them whole.
  ui.prompt = { p = p, sel = p.sel or firstEnabled(p, 1, 1), t0 = love.timer.getTime(), full = require("src.playtest").on or nil }
  ui.overlay, ui.walk = "prompt", nil
end
local saveToChronicle -- defined below, with the chronicle
local function handleResult(result)
  if type(result) == "table" then showPrompt(result)
  elseif result == "siege" then startSiege()
  elseif result == "prologue_siege" then -- the prologue's outer wall (modes/prologue.lua): a one-wave war board
    game.pro.run = game.pro.run or Run.new({ seed = os.time() })
    newBoard(require("modes.prologue").boardOptions(game, game.pro.run))
    board.prologue = true
  elseif result == "ford" then -- the ford, eleven years ago, in the croft's firelight (modes/prologue.lua)
    newBoard(require("modes.prologue").fordOptions(game))
    board.ford = true
  elseif result == "tabletop" then -- Hunlaf's game of siege in the prologue's inn (modes/prologue.lua)
    newBoard(require("modes.prologue").tableOptions(game))
    board.tabletop = true
  elseif result == "ran_south" then -- the prologue's hidden ending (modes/prologue.lua): written down, and back to the title
    saveToChronicle({ ran = true, name = game.pro and game.pro.name })
    board, run, game = nil, nil, Game.new({ mode = "dungeon", seed = os.time() })
    if render then render.game = game end
    showTitle()
  elseif result == "newrun" then newRun()
  elseif result == "title" then saveRun(); board, run = nil, nil; showTitle() end
end
local function choose(i)
  local o = ui.prompt and ui.prompt.p.options[i]
  if not o or o.disabled then return end
  ui.prompt, ui.overlay = nil, nil
  if o.fade then ui.fade = { t = 0, act = o.act } -- fade out, act while dark, fade back in
  else handleResult(o.act and o.act()) end
end

-- Day 1 of the campaign, from the prologue as played: the captain's name, his experience, and his choices.
local function finishPrologue(held)
  local P = require("modes.prologue")
  local pro = game.pro
  local r = pro.run
  local res = P.results(game)
  r.hero = { name = pro.name }
  r:keepHero(game.player)
  r.prologue = res
  r.letter = res.read
  r.burned = res.burned or nil
  board = nil
  newRun(pro.name, r)
  -- The last frame answers the first ("You're bleeding on my floor again", alone, in the dark): the same hand,
  -- the same blood, and people around you who chose to be there. Then the game's name, for the first time.
  local who = {}
  if res.helped then who[#who + 1] = "Freawyn" end
  if res.spared then who[#who + 1] = "Garmund" end
  if res.cuthred ~= "thrown" then who[#who + 1] = "Cuthred" end -- he walked north unless thrown out
  who[#who + 1] = "Ealhstan"
  local list = #who > 1 and (table.concat(who, ", ", 1, #who - 1) .. " and " .. who[#who]) or who[1]
  -- The ford, answered: this time nobody ran (held), or Garmund shouts your name across the stones again (fell).
  local text = (held and "The vanguard falls back down the pass to wait for the rest of the host. "
        .. (res.helped and "Freawyn says it first: \"This time nobody ran.\" " or "This time nobody ran. ")
      or "The first wall did not hold. Across the stones, somebody shouts your name, the way Garmund did at the ford. This time you go back for him. You carried who you could back through the gate, and the host's vanguard, bloodied too, falls back down the pass to wait for the rest. Next time it will not stop. ")
    .. "The hall has no roof, and the high seat is cold. You sit in it anyway. Your hand has opened again. "
    .. (res.helped and "Freawyn drops a rag in your lap. \"You're bleeding on your own floor now.\" "
        or "Somebody drops a rag in your lap. Nobody says anything about the floor. ")
    .. list .. (#who > 1 and " sit down along the cold hearth, one by one, and nobody leaves." or " stays by the door.")
  if res.burned then text = text .. " Ealhstan's men watch you from the doorway. They'll come when you call. Not quickly." end
  if res.gavePennies then text = text .. " Your coat is empty. You still owe Eadwig three nights."
  elseif res.kept then text = text .. " In your coat, Eadwig's nine pennies. You still owe him three nights. You mean to pay." end
  showPrompt({ title = "The high seat", text = text, options = { { label = "Day 1", act = function()
    if require("src.playtest").on then ui.card = { t = 0 }; return end
    startKeep(true)
  end } } })
end

-- Skipped the prologue: three sentences of how you got here.
local function skipCard(name)
  showPrompt({ title = "How you got here",
    text = ("You are %s. Eleven years ago you ran from the line at the river ford, and Lord Hrothmund, who could have hanged you, let you go. Now he is dead, the fortress he kept is a ruin with a handful of men in it, and his last order gave it to you. The host is coming back up the pass."):format(name),
    options = { { label = "Day 1" } } })
end
local endBells
-- Put a siege on the Three Bells board: for the campaign, the run's siege (new, or the one saved part-way); with no
-- run, a test of the board on its own (fixture: the prototype's roster).
launchBells = function(state, standalone)
  Bells = Bells or require("src.bells.board")
  BellsHost = BellsHost or require("src.bells.host")
  BellsHost.r = standalone and {} or run
  BellsHost.test = standalone or nil
  -- the lines the run's stories set for this siege, told as it opens (src/bells/scenes.lua banner)
  BellsHost.notes = (not standalone and run.siegeNotes and run.siegeNotes[run.siege]) or nil
  BellsHost.hooks.sfx = function(name) if sound then sound:play(name) end end
  BellsHost.hooks.save = function() if not standalone then saveRun() end end
  BellsHost.hooks.after = function(result) if standalone then BellsHost.standalone = result else endBells(result) end end
  board, ui.overlay, ui.prompt = nil, nil, nil
  Bells.launch(state)
end
startSiege = function()
  if oldBoard then newBoard(run:boardOptions()); return end
  if not run.battle then
    run.battle = run:bellsState(bellsFixture)
    run.battle.muster = not musterOff or nil -- choose the defenders and their posts first (src/bells/muster.lua)
  end
  launchBells(run.battle)
end
-- muster: open on the Muster first (the test from the menu, and 1 or 2 on the board; not the test harnesses).
local function standaloneBells(all, muster)
  local W = require("src.bells.rules")
  local s = W.new(all and { sella = true, bram = true, firelit = true, stair = true, knocked = true, flood = true } or {})
  s.muster = muster and not musterOff or nil
  launchBells(s, true)
end

-- The chronicle: every fortress you held or lost, kept between games in the save folder (chronicle.lua).
local CHRONICLE = "chronicle.lua"
local function loadChronicle()
  if not love.filesystem.getInfo(CHRONICLE) then return {} end
  local ok, chunk = pcall(love.filesystem.load, CHRONICLE)
  if not ok or not chunk then return {} end
  local ok2, list = pcall(chunk)
  return (ok2 and type(list) == "table") and list or {}
end
saveToChronicle = function(entry)
  local list = loadChronicle()
  entry.when = os.date("%Y-%m-%d")
  list[#list + 1] = entry
  love.filesystem.write(CHRONICLE, "return " .. U.serialize(list) .. "\n")
end

local siegeOver
-- The Three Bells board's result, applied once: the siege leaves the save (run.battle) in the same step.
endBells = function(result)
  run.battle, run.battleVersion = nil, nil
  run:afterBells(result)
  board = nil
  siegeOver()
end
local function endSiege()
  if board.prologue then finishPrologue(board.phase == "won"); return end -- the outer wall: on to day 1, won or lost
  if board.ford then -- the flashback: back to the croft's fire, and what happened next
    -- How well you held it decides how many men the letter says walked out of the river (modes/prologue.lua).
    local killed = 0
    for _, e in ipairs(board.enemies) do if e.health <= 0 then killed = killed + 1 end end
    game.pro.f.fordKilled = killed
    board = nil
    showPrompt(require("modes.prologue").afterFord(game))
    return
  end
  if board.tabletop then -- Hunlaf's game: back to the inn
    local won = board.phase == "won"
    board = nil
    require("modes.prologue").afterTable(game, won)
    return
  end
  run:afterSiege(board)
  board = nil
  siegeOver()
end
-- After any campaign siege has changed the run: the chronicle, the save, and the way back to the fortress.
siegeOver = function()
  if run.chronicle then saveToChronicle(run.chronicle) end
  if run.phase ~= "camp" then dropSave() end
  if run.phase == "lost" then
    -- One last walk through the fortress while it burns (modes/fortress.lua).
    ui.fade = { t = 0, act = function() return game.mode.fall(game) end }
    return
  end
  if run.phase == "camp" then
    game.mode.refresh(game)
    showPrompt({ title = "The host falls back", text = ("The host draws off to lick its wounds. Scouts say it will "
      .. "return between day %d and day %d."):format(run.window[1], run.window[2]),
      options = { { label = "Rebuild", act = function() return game.mode.storyPrompt and game.mode.storyPrompt(game, "morning") end } } })
  else
    local won = run.phase == "won"
    showPrompt({ title = won and "The fortress holds" or "The fortress has fallen",
      text = (won and "The host breaks and does not come back. " or "") .. run:epitaph()
        .. " It is written in the chronicle (6 on the title screen).",
      options = { { label = "A new campaign", act = function() return "newrun" end },
                  { label = "Back to the title", act = function() return "title" end } } })
  end
end

-- Select the slot a company stands in.
local function selectUnit(u)
  if u and u.wall then ui.bw, ui.bs, ui.bf = u.wall, u.slot, u.field end
end

-- War board orders shared by keys, buttons and the mouse (bible: Defense mode > Controls).
local function sfx(name) if sound then sound:play(name) end end
-- An order the board will not take: a sound, and the reason on the board for a moment (also in the log).
local function refuse(why, prefix)
  sfx("ui_refuse")
  if board and prefix then board:msg(prefix .. why .. ".") end
  if render and render.kitToast then render:kitToast(why) end
end
-- Leaving or restarting a siege under way asks for the same key twice within 2 seconds.
local function confirmed(key, text)
  local now = love.timer.getTime()
  if ui.confirm and ui.confirm.key == key and now - ui.confirm.t < 2 then ui.confirm = nil; return true end
  ui.confirm = { key = key, t = now }
  if render and render.kitToast then render:kitToast(text, true) end
  return false
end

-- The order burned in the prologue (src/board.lua hesitant): the men are slow to follow a captain without the
-- lord's seal. Each order must be held down for HOLD_TIME before it is given; let go early and nothing happens.
local HOLD_TIME = 0.4
local HELD_ORDERS = { ability = true, ability2 = true, repair = true, fitting = true }
local boardAction
local function holdOrder(action)
  ui.hold = { action = action, t = 0, key = ui.lastInput or "mouse" }
end

boardAction = function(action, held)
  local b = board
  if b.hesitant and HELD_ORDERS[action] and not held and not render:boardBusy() then holdOrder(action); return end  if render:boardBusy() then -- a round is playing: Space goes on to the next action; Enter or Skip shows the rest
    if action == "skip" then render:skipBeats() elseif action == "go" then render:nextBeat() end
    return
  end
  if action == "end" then -- the main button once the siege is won or lost (src/render/siege.lua)
    if b.inRun then endSiege() else newBoard() end
    return
  end
  if action == "go" then
    ui.held = nil
    if b.phase == "deploy" then b:startWave() elseif b.phase == "orders" then b:endRound() end
  elseif action == "ability" or action == "ability2" then
    local here = b:unitAt(ui.bw, ui.bs, ui.bf)
    if here then
      local ok, why = b:useAbility(here, action == "ability2" and 2 or 1)
      if ok then sfx("ui_place") else refuse(why, "No order given: ") end
    end
  elseif action == "second" then
    local here = b:unitAt(ui.bw, ui.bs, ui.bf)
    if here then
      local ok, why = b:cycleSecond(here)
      if ok then sfx("ui_place") else refuse(why, "No second: ") end
    end
  elseif action == "repair" and not ui.bf then
    local ok, why = b:repair(ui.bw)
    if ok then sfx("wood") else refuse(why, "Not mended: ") end
  elseif action == "fitting" and not ui.bf then
    local ok, why = b:useFitting(ui.bw)
    if not ok then refuse(why, "Nothing used: ") end
  elseif action == "cycle_fitting" and not ui.bf then
    local ok, why = b:cycleFitting(ui.bw)
    if ok then sfx("ui_place") else refuse(why) end
  elseif action:match("^choice") and b.phase == "event" then
    b:choose(tonumber(action:sub(7)))
  elseif action:match("^challenge") and b.phase == "challenge" then -- a duelist, or 0 to refuse (bible: Duels)
    b:answerChallenge(tonumber(action:sub(10)))
    sfx("ui_place")
  elseif action:match("^duel_") and b.phase == "duel" then
    b:duelMove(action:sub(6))
  end
end

local function clampSlot() ui.bf = false; ui.bs = U.clamp(ui.bs, 1, board.walls[ui.bw].size) end

local splash -- the studio splash at launch (src/splash.lua), until it ends or is skipped
local intro  -- then the opening cutscene (src/intro.lua), until it ends on the menu or is skipped
local Music = require("src.music")
local Playtest = require("src.playtest") -- play by text (--playtest; the web page's ?playtest=1)
local ACC_MAX = 0.25 -- the most game time one frame may catch up (more under --playtest: agents' browsers run slow)

function love.mousepressed(x, y, button)
  if bellsOn() then Bells.warClick(x, y, button); return end
  if splash then splash:skip(); return end
  if intro then intro:skip(); return end
  if ui.nameEntry then return end
  ui.lastInput = "mouse"
  if ui.overlay == "title" and render and button == 1 then
    local cx, cy = render:toCanvas(x, y)
    for i, r in ipairs(render.titleRects or {}) do
      if cx >= r.x and cx <= r.x + r.w and cy >= r.y and cy <= r.y + r.h then titleChoose(i) end
    end
    return
  end
  if game and not board and not ui.overlay and not ui.fade and render and button == 1 then
    local tx, ty = render:toTile(render:toCanvas(x, y))
    local path = tx and walkPath(tx, ty)
    ui.walk = path and { path = path, i = 1, enemies = enemiesInSight() } or nil
    return
  end
  if ui.overlay == "prompt" and render and not ui.fade then
    if render:promptRevealing(ui) then ui.prompt.full = true; return end -- a click shows the rest of the words
    local cx, cy = render:toCanvas(x, y)
    for i, r in ipairs(render.promptRects or {}) do
      if cx >= r.x and cx <= r.x + r.w and cy >= r.y and cy <= r.y + r.h then choose(i); return end
    end
    -- A click outside the popup closes it, as Esc does: not if its last option does something.
    local b = render.promptBox
    if b and not (cx >= b.x and cx <= b.x + b.w and cy >= b.y and cy <= b.y + b.h) then
      local p = ui.prompt.p
      local last = p.options[#p.options]
      if not last.act and not last.fade then ui.prompt, ui.overlay = nil, nil end
    end
    return
  end
  if not (board and not ui.overlay and render) then return end
  if button == 2 then ui.held, ui.drag = nil, nil; return end -- the right button lets go of a company
  if button ~= 1 then return end
  local cx, cy = render:toCanvas(x, y)
  local p = render:boardPick(board, cx, cy)
  if not p then return end
  local busy = render:boardBusy()
  if ui.held and p.kind == "slot" and not busy then -- a company held with Enter: a click puts it there
    local held = ui.held
    ui.held = nil
    if board:unitAt(p.wall, p.slot, p.field) ~= held then
      local ok, why = board:move(held, p.wall, p.slot, p.field)
      if ok then sfx("ui_place"); selectUnit(held) else refuse(why, "Cannot move there: ") end
    end
    return
  end
  if p.kind == "button" then boardAction(p.action)
  elseif p.kind == "map" then ui.bw = p.wall; clampSlot()
  elseif p.kind == "card" then
    selectUnit(p.unit)
    if p.unit.health > 0 and not busy then ui.drag = { kind = "unit", unit = p.unit, sx = cx, sy = cy } end
  elseif p.kind == "slot" then
    ui.bw, ui.bs, ui.bf = p.wall, p.slot, p.field
    local u = board:unitAt(p.wall, p.slot, p.field)
    if u and not busy then ui.drag = { kind = "unit", unit = u, sx = cx, sy = cy } end
  elseif p.kind == "fitting" then
    ui.bw = p.wall; clampSlot()
    if board.phase == "deploy" then ui.drag = { kind = "fitting", wall = p.wall, sx = cx, sy = cy } end
  elseif p.kind == "wall" then ui.bw = p.wall; clampSlot() end
  ui.mx, ui.my = cx, cy
end

function love.mousemoved(x, y)
  if bellsOn() then return end -- the board reads the pointer itself
  if ui.overlay == "title" and render then
    local cx, cy = render:toCanvas(x, y)
    for i, r in ipairs(render.titleRects or {}) do
      if cx >= r.x and cx <= r.x + r.w and cy >= r.y and cy <= r.y + r.h then ui.titleSel = i end
    end
  end
  if render then ui.mx, ui.my = render:toCanvas(x, y) end -- always: the prologue's popups have no run or board
  if ui.overlay == "prompt" and render then
    for i, r in ipairs(render.promptRects or {}) do
      if ui.mx >= r.x and ui.mx <= r.x + r.w and ui.my >= r.y and ui.my <= r.y + r.h and not ui.prompt.p.options[i].disabled then
        ui.prompt.sel = i
      end
    end
  end
end

function love.mousereleased(x, y, button)
  if bellsOn() then return end
  if not (board and ui.drag and render) then return end
  local cx, cy = render:toCanvas(x, y)
  local d = ui.drag
  ui.drag = nil
  if math.abs(cx - d.sx) + math.abs(cy - d.sy) < 4 then return end -- a click, not a drag
  local p = render:boardPick(board, cx, cy)
  if not p or not p.wall then render.lastFocus = ui.bw; return end
  if d.kind == "unit" and p.kind == "slot" then
    local ok, why = board:move(d.unit, p.wall, p.slot, p.field)
    if ok then sfx("ui_place"); selectUnit(d.unit) elseif why ~= "already there" then refuse(why, "Cannot move there: ") end
  elseif d.kind == "fitting" and p.wall ~= d.wall then
    local ok, why = board:moveFitting(d.wall, p.wall)
    if ok then sfx("ui_place") else refuse(why) end
  end
  render.lastFocus = ui.bw -- after a drag, keep looking where it ended
end

function love.wheelmoved(dx, dy)
  if bellsOn() then Bells.warWheel(dx, dy); return end
  if board and not ui.overlay and render then render:scrollBoard(board, -(dy + dx) * 40) end
end

function love.load(args)
  -- the keep's checks (src/survey.lua) and its tuning run the keep on its own
  for _, a in ipairs(args or {}) do
    if a == "--chars48" then -- the 04G characters on a review stage (src/chars48_stage.lua)
      return require("src.chars48_stage").start(args, function() love.event.quit() end)
    end
    if a == "--painted" or a == "--painted-check" then
      return require("src.painted").start(args, function() love.event.quit() end)
    end
    if a == "--quarters" or a == "--quarters-check" or a == "--quarters-perf" then
      return require("src.quarters").start(args, function() love.event.quit() end)
    end
  end
  for _, a in ipairs(args or {}) do
    if a == "--market" or a == "--folk" or a == "--survey" or a == "--decor" or a == "--grid" or a == "--restore" or a == "--halls" or a == "--tune" then
      return require("src.keepgame").start(args)
    end
  end
  for i, a in ipairs(args or {}) do
    -- --profile <name>: saves, chronicle and settings in their own folder (scyld-<name>), never the player's.
    local prof = a:match("^%-%-profile=(.+)$") or (a == "--profile" and args[i + 1])
    if prof then love.filesystem.setIdentity("scyld-" .. prof) end
    if a == "--old-board" then oldBoard = true end
    local fx = a:match("^%-%-bells%-fixture=(.+)$") or (a == "--bells-fixture" and args[i + 1])
    if fx then
      bellsFixture = {}
      for k in fx:gmatch("[%w_]+") do bellsFixture[k] = true end
    end
  end
  for _, a in ipairs(args or {}) do
    if a == "--bot" then -- play whole campaigns headlessly (tests/bot.lua): lovec . --bot [runs] [strategy]
      local rest, on = {}, false
      for _, b in ipairs(args) do if on then rest[#rest + 1] = b end; if b == "--bot" then on = true end end
      local ok = require("tests.bot")(rest)
      love.event.quit(ok and 0 or 1)
      return
    end
    if a == "--boardlab" then -- the war board measured per kind of player (tests/boardlab.lua)
      local rest, on = {}, false
      for _, b in ipairs(args) do if on then rest[#rest + 1] = b end; if b == "--boardlab" then on = true end end
      local ok = require("tests.boardlab")(rest)
      love.event.quit(ok and 0 or 1)
      return
    end
    if a == "--test" then
      local ok = runTests()
      love.event.quit(ok and 0 or 1)
      return
    end
  end
  Game = require("src.game")
  Render = require("src.render")
  Sound = require("src.sound")
  R = require("src.rules")
  Board = require("src.board")
  Run = require("src.run")
  love.keyboard.setKeyRepeat(false)
  titlePage(nil)
  game = Game.new({ mode = "dungeon", seed = os.time() })
  render = Render.new(game)
  sound = Sound.new(game.D.sounds)
  render.sound = sound
  showTitle()
  local quiet = false -- no splash for the test runs, or when a program plays
  local playtestOn, routeFile, startChapter, transcriptFile = false, nil, nil, nil
  for i, a in ipairs(args or {}) do
    if a == "--smoke" or a == "--boardshots" or a == "--bellsplay" or a == "--bells-verify" or a == "--bells-arrows" or a == "--bells-closeup" or a == "--bells-fall" or a == "--bells-muster" or a == "--bells-winter" then quiet = true end
    if a == "--playtest" then playtestOn = true end
    -- --playtest-dir <folder> (or --playtest-dir=<folder>): the bridge's files go there, not in the save folder.
    local d = a:match("^%-%-playtest%-dir=(.+)$") or (a == "--playtest-dir" and args[i + 1])
    if d then playtestOn, Playtest.dir = true, (d:gsub("[/\\]+$", "")) end
    -- --route <file>: replay a written playthrough through the bridge and exit 0 or 1 (src/route.lua).
    if a == "--route" and args[i + 1] then playtestOn, routeFile, prologueSeed = true, args[i + 1], 41 end
    -- --chapter <n>: start the prologue at chapter n (a short playtest of one chapter).
    if a == "--transcript" and args[i + 1] then transcriptFile = args[i + 1] end
    if a == "--chapter" and tonumber(args[i + 1]) then startChapter, prologueSeed = tonumber(args[i + 1]), prologueSeed or 41 end
  end
  if playtestOn then
    quiet, ACC_MAX = true, 1.0
    io.stdout:setvbuf("no") -- each line out at once, for a program reading it
    if routeFile then require("src.route").start(routeFile, function(code) love.event.quit(code) end, transcriptFile) end
    Playtest.start()
  end
  if startChapter then
    quiet = true
    startPrologue("Wulfstan")
    -- What a player has done by then: Freawyn saved (and with you from chapter III on).
    if startChapter > 2 then game.pro.f.helped, game.pro.f.rider = true, true end
    if startChapter > 1 then require("modes.prologue").go(game, startChapter) end
  end
  musterOff = quiet or playtestOn
  if not quiet then splash = require("src.splash").new() end
  ui.playIntro = not quiet
  Music.sound = sound
  for i, a in ipairs(args or {}) do -- pictures of the war board as it plays (tests/boardshots.lua)
    if a == "--boardshots" and args[i + 1] then
      _G.render_busy = function() return render and render:boardBusy() end
      require("tests.boardshots")(function(name) if name == "board" then return board end end, args[i + 1])
    end
  end
  for i, a in ipairs(args or {}) do -- a campaign siege played through on the Three Bells board (tests/bellsplay.lua)
    if a == "--bells-closeup" and args[i + 1] then -- the board, then a close-up held at three moments (tests/bellsplay.lua)
      local get = { host = function() return BellsHost end }
      require("tests.bellsplay").closeup(function(name) return get[name] and get[name]() end,
        function(s) launchBells(s, true) end, args[i + 1])
    end
    if a == "--bells-winter" and args[i + 1] then -- the board at the winter's four stages (tests/bellsplay.lua)
      local get = { host = function() return BellsHost end }
      require("tests.bellsplay").winter(function(name) return get[name] and get[name]() end,
        function(s) launchBells(s, true) end, args[i + 1])
    end
    if a == "--bells-muster" and args[i + 1] then -- the Muster, photographed (tests/bellsplay.lua)
      local get = { host = function() return BellsHost end }
      require("tests.bellsplay").muster(function(name) return get[name] and get[name]() end,
        function(s) launchBells(s, true) end, args[i + 1])
    end
    if a == "--bells-fall" and args[i + 1] then -- a wall coming down, photographed as it falls (tests/bellsplay.lua)
      local get = { host = function() return BellsHost end }
      require("tests.bellsplay").fall(function(name) return get[name] and get[name]() end,
        function(s) launchBells(s, true) end, args[i + 1])
    end
    if a == "--bells-arrows" and args[i + 1] then -- a volley set up and photographed in flight (tests/bellsplay.lua)
      local get = { host = function() return BellsHost end }
      require("tests.bellsplay").arrows(function(name) return get[name] and get[name]() end,
        function(s) launchBells(s, true) end, args[i + 1])
    end
    if a == "--bells-verify" then -- the supplied demo's --verify, through the Tests menu's board: Space to the end
      local get = { host = function() return BellsHost end, ui = function() return ui end }
      require("tests.bellsplay").verify(function(name) return get[name] and get[name]() end, standaloneBells)
    end
    if a == "--bellsplay" and args[i + 1] then
      local get = { run = function() return run end, game = function() return game end, ui = function() return ui end,
        host = function() return BellsHost end, board = function() return board end,
        oldBoard = function() return oldBoard end, newRun = newRun, standaloneBells = standaloneBells, choose = choose, showPrompt = showPrompt,
        saveRun = saveRun, continueRun = continueRun, sound = function() return sound end }
      require("tests.bellsplay")(function(name) return get[name] and get[name]() end, args[i + 1],
        function(name) return get[name] end)
    end
  end
  for _, a in ipairs(args or {}) do -- the drawing smoke test (tests/smoke.lua): every screen, a few frames each
    if a == "--smoke" then
      require("tests.smoke")(function(name) if name == "game" then return game elseif name == "board" then return board end end)
    end
  end
end

function love.resize(w, h) if render then render:resize(w, h) end end

---------------------------------------------------------------------------
-- Commands: each returns true if it was carried out (or needs no game time).
---------------------------------------------------------------------------
local function cycleTarget()
  local p, list = game.player, {}
  for _, a in ipairs(game.world.actors) do
    if not a.dead and R.hostile(p, a) and game.world:isVisible(a.x, a.y) then list[#list + 1] = a end
  end
  table.sort(list, function(a, b) return U.dist(a.x, a.y, p.x, p.y) < U.dist(b.x, b.y, p.x, p.y) end)
  if #list == 0 then game.locked_target = nil; return end
  local idx = 1
  for i, a in ipairs(list) do if a == game.locked_target then idx = i % #list + 1 end end
  game.locked_target = list[idx]
end

local function execute(cmd)
  if cmd.kind == "move" then return game:playerMove(cmd.dx, cmd.dy)
  elseif cmd.kind == "backstep" then return game:backstep(cmd.dx, cmd.dy) or game:playerMove(cmd.dx, cmd.dy)
  elseif cmd.kind == "wait" then return game:playerWait()
  elseif cmd.kind == "power" then return game:playerAction(cmd.id, cmd.ctx)
  elseif cmd.kind == "item" then
    if not game:useItem(cmd.id) then game:msg("You have no " .. game.D.items[cmd.id].name .. "."); return true end
    return true
  end
end

-- Run a command now if the player can act; otherwise keep only the newest one.
local function command(cmd)
  if game:canAct() then execute(cmd) else buffered = cmd end
end

---------------------------------------------------------------------------
-- Walking by mouse: click a tile to walk there along the shortest known way (seen tiles only). Click a
-- person, a door or a thing and you walk up to it and bump it once. Any key, a popup or a new enemy in
-- sight stops the walk.
---------------------------------------------------------------------------
function walkPath(tx, ty)
  local W, p = game.world, game.player
  if not W:isSeen(tx, ty) or (tx == p.x and ty == p.y) then return nil end
  local function passable(x, y)
    if not W:isSeen(x, y) then return false end
    local tr = W:terrain(x, y)
    return W:canEnter(p, x, y) or tr.door == "closed"
  end
  local from, q, head = { [W:idx(p.x, p.y)] = false }, { { p.x, p.y } }, 1
  while head <= #q do
    local c = q[head]; head = head + 1
    for _, d in ipairs({ { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }) do
      local x, y = c[1] + d[1], c[2] + d[2]
      local i = W:inBounds(x, y) and W:idx(x, y)
      if i and from[i] == nil then
        local goal = x == tx and y == ty
        if goal or (passable(x, y) and not W:actorAt(x, y)) then
          from[i] = c
          if goal then
            local path, n = {}, { x, y }
            while n and not (n[1] == p.x and n[2] == p.y) do table.insert(path, 1, n); n = from[W:idx(n[1], n[2])] end
            return path
          end
          q[#q + 1] = { x, y }
        end
      end
    end
  end
end

-- Uids of the enemies in sight now (a walk stops when one appears that was not).
function enemiesInSight()
  local seen = {}
  if game.mode.peaceful then return seen end
  for _, a in ipairs(game.world.actors) do
    if not a.dead and not a.is_player and a.faction ~= game.player.faction and game.world:isVisible(a.x, a.y) then
      seen[a.uid] = true
    end
  end
  return seen
end

-- One step of the walk, when the hero can act.
local function walkStep()
  local wk, p = ui.walk, game.player
  for uid in pairs(enemiesInSight()) do if not wk.enemies[uid] then ui.walk = nil; return end end
  local n = wk.path[wk.i]
  local dx, dy = n[1] - p.x, n[2] - p.y
  if math.abs(dx) + math.abs(dy) ~= 1 then ui.walk = nil; return end
  local last = wk.i == #wk.path
  game:playerMove(dx, dy)
  if p.x == n[1] and p.y == n[2] then
    wk.i, wk.tries = wk.i + 1, 0
    if wk.i > #wk.path then ui.walk = nil end
  elseif last then ui.walk = nil -- bumped what was clicked
  else
    wk.tries = (wk.tries or 0) + 1 -- a door opens on the first bump; anything more is in the way
    if wk.tries > 1 then ui.walk = nil end
  end
end

function titleChoose(i, entry)
  local e = entry or ui.titleMenu[i]
  if not e then return end
  if i then ui.titleSel = i end
  if e.act == "tests" then titlePage("tests"); return end
  if e.act == "campaign" then titlePage("campaign"); return end
  if e.act == "keep" then startKeep(false); return end
  if e.act == "keepNew" then startKeep(true); return end
  if e.act == "prologue" or e.act == "fortress" then ui.nameEntry = { text = "", next = e.act, opened = love.timer.getTime() }; return end
  if e.act == "back" then titlePage(nil); return end
  if e.act == "painted" then -- the whole painted fortress (src/painted.lua, art request 10)
    local Music = require("src.music"); if Music.stop then Music.stop(0.5) end
    ui.overlay, ui.prompt, ui.nameEntry = nil, nil, nil
    require("src.painted").start({}, function() showTitle() end); return
  end
  if e.act == "quarters" then -- the painted upper rooms, a prototype of the restoration (src/quarters.lua)
    local Music = require("src.music"); if Music.stop then Music.stop(0.5) end
    ui.overlay, ui.prompt, ui.nameEntry = nil, nil, nil
    require("src.quarters").start({}, function() showTitle() end); return
  end
  if e.act == "run" then newRun()
  elseif e.act == "continue" then continueRun()
  elseif e.act == "chronicle" then ui.chronicle = loadChronicle(); ui.overlay = "chronicle"
  elseif e.act == "board" then newBoard()
  elseif e.act == "bells" then standaloneBells(false, true)
  elseif e.act == "quit" then love.event.quit()
  elseif e.act == "room32" then Render.setZoom(4, true); Render:resize(love.graphics.getDimensions()); newGame("room32")
  else newGame(e.act) end
end

local function heldDirection()
  for key, d in pairs(DIRKEYS) do
    if love.keyboard.isDown(key) then return d end
  end
end

---------------------------------------------------------------------------
-- The fixed-step loop
---------------------------------------------------------------------------
function love.quit() saveRun() end

-- What you hear on foot, by where you are (items 26/27 of the overnight list): wind on the roof and in the open,
-- a still room's hum in the keep, water dripping in the cellar and the delve. Levels stay low: under the steps.
local dripIn = 3
local function placeAmbience(dt)
  local wind, room, drips = 0, 0, false
  if game and game.run and not board and ui.overlay ~= "title" then
    local trip = game.trip
    if trip and trip.kind == "delve" then room, drips = 0.35, true
    elseif trip then wind = 0.3
    elseif game.mode.where and game.player then
      local where = game.mode.where(game, game.player.x, game.player.y)
      if where == "The battlements" then wind = 0.55
      elseif where == "The cellar" then room, drips = 0.3, true
      elseif where == "The keep" or where:find("^The keep,") then room, wind = 0.25, 0.04
      else wind = 0.25 end
    end
  end
  -- A mode may set its own (the prologue's inn: the room, the fire, people talking low).
  local hearth, crowd = 0, 0
  if game and not board and game.mode.ambience and ui.overlay ~= "title" then
    local a = game.mode.ambience(game) or {}
    wind, room, hearth, crowd = a.wind or 0, a.room or 0, a.hearth or 0, a.crowd or 0
  end
  sound:ambience("wind", wind); sound:ambience("room", room); sound:ambience("crowd", crowd)
  sound:ambience("hearth", hearth)
  if drips then
    dripIn = dripIn - (dt or 0)
    if dripIn <= 0 then sound:play("drip", 0, 0.6); dripIn = 1.5 + love.math.random() * 4 end
  end
end

-- What the playtest bridge (src/playtest.lua) sees and does: main.lua's own handlers, as at the keyboard.
local playtestCtx
local function playtestBusy()
  if ui.card then ui.card = nil end -- the closing card has no words to read
  if splash or intro or ui.fade or ui.hold or ui.walk or buffered then return true end
  if board then
    -- A round playing back on the war board: a program has no eyes for the beats, so show the rest at once
    -- and answer when the round is done (not one beat per Space).
    if render and render:boardBusy() then render:skipBeats(); return true end
    return false
  end
  if not game then return false end
  if game.fade or game.prompt then return true end
  return not ui.overlay and game.state == "play" and not game:canAct()
end
local function playtest()
  playtestCtx = playtestCtx or {
    busy = playtestBusy,
    key = function(k) ui.lastTap = nil; love.keypressed(k) end, -- no double taps: each step is its own
    text = function(t) if ui.nameEntry then ui.nameEntry.opened = 0 end; love.textinput(t) end,
    -- A key can replace the game (naming the captain starts a new one): the state is read from what is there now.
    refresh = function(c) c.game, c.board, c.ui, c.splash, c.intro, c.R = game, board, ui, splash, intro, R end,
  }
  playtestCtx:refresh()
  Playtest.update(playtestCtx)
end

local CARD_TIME = 6 -- seconds the closing card holds (any key after the first two ends it)
function love.update(dt)
  if bellsOn() then -- the siege board has the screen to itself
    Music.stop(1.0)
    Bells.warUpdate(dt)
    if sound then sound:update() end
    return
  end
  if BellsHost and BellsHost.standalone then -- the board's test, over: the result, then the title
    local res = BellsHost.standalone
    BellsHost.standalone, BellsHost.lastResult = nil, res
    showPrompt({ title = res.outcome, text = ("%d companies broken. %d fallen. %d walls standing."):format(res.kills, #res.dead, 7 - res.front),
      options = { { label = "Back to the title", act = function() return "title" end } } })
  end
  if ui.card then ui.card.t = ui.card.t + dt; if ui.card.t >= CARD_TIME then ui.card = nil end end
  Music.update(dt)
  if Playtest.on then playtest() end
  if splash then
    splash:update(dt)
    if splash.done then
      splash = nil
      local Intro = require("src.intro")
      if ui.playIntro and Intro.available() then intro = Intro.new() end
    end
    return
  end
  if intro then
    intro:update(dt)
    if intro.done then intro:release(); intro = nil; if render then render.titleIn = 0 end end
    return
  end
  -- The start menu has Title Loop under it; anything else fades it out.
  if ui.overlay == "title" or ui.overlay == "chronicle" then Music.play("title", 1.5) else Music.stop(1.0) end
  if not game or not render then return end
  if ui.hold and board then
    local h = ui.hold
    local down = h.key == "mouse" and love.mouse.isDown(1) or (h.key ~= "mouse" and love.keyboard.isDown(h.key))
    if not down then
      ui.hold = nil
      board:msg("The men wait to see if you mean it. (Hold the order.)")
    else
      h.t = h.t + dt
      if h.t >= HOLD_TIME then ui.hold = nil; boardAction(h.action, true) end
    end
  end
  if sound then
    if not (board and not ui.overlay) then placeAmbience(dt) end -- the war board sets its own
    sound:update()
  end
  -- A fade: out, then the chosen act runs while the screen is dark, then back in.
  if ui.fade then
    local f = ui.fade
    f.t = f.t + dt
    if f.t >= 0.4 and not f.done then
      f.done = true
      f.result = f.act and f.act()
    end
    if f.t >= 0.8 then ui.fade = nil; handleResult(f.result) end
    render:tick()
    return
  end
  if game.fade and not board then -- a fade with no popup (the fortress's stairs)
    ui.fade = { t = 0, act = game.fade }
    game.fade = nil
    return
  end
  if run and run.phase == "camp" and not board and run.day ~= savedDay then saveRun() end
  if game.prompt and not board then
    local p = game.prompt
    game.prompt = nil
    showPrompt(p)
  end
  if board and not ui.overlay then
    acc = math.min(acc + dt, ACC_MAX)
    while acc >= 1 / game.G.tick_rate do
      acc = acc - 1 / game.G.tick_rate
      -- When the fighting reaches a new wall, select it so the view follows.
      local f = board:frontWall()
      if f ~= ui.lastFront and not render:boardBusy() then
        ui.lastFront = f
        local nw = f and math.min(f, #board.walls)
        if nw and nw ~= ui.bw and not ui.held and not ui.drag then ui.bw, ui.bs, ui.bf = nw, 1, false end
      end
      -- Dragging near the edge of the view looks along the pass.
      if ui.drag and ui.mx and ui.my and ui.my > 40 then
        if ui.mx < 24 then render:scrollBoard(board, -6) elseif ui.mx > 432 and ui.mx < 456 then render:scrollBoard(board, 6) end
      end
      render:tickBoard(board, ui)
    end
    return
  end
  acc = math.min(acc + dt, ACC_MAX)
  local step = 1 / game.G.tick_rate
  while acc >= step do
    acc = acc - step
    if not ui.overlay or ui.overlay == "help" then
      if game:canAct() then
        if buffered then
          local cmd = buffered
          buffered = nil
          execute(cmd)
        elseif ui.walk and not ui.aim and not ui.overlay then
          walkStep()
        elseif not ui.aim and not ui.overlay then
          local d = heldDirection() -- hold a direction to keep walking
          if d and game.player.held_ticks and game.player.held_ticks > 6 then game:playerMove(d[1], d[2], true) end
        end
      end
      game.player.held_ticks = heldDirection() and (game.player.held_ticks or 0) + 1 or 0
      game:tick()
    else
      game.frame = game.frame + 1
      game:updateVisuals() -- a step under way finishes (the picture only), so no one walks on the spot behind a popup
    end
    render:consume(sound)
    render:tick()
    if game.state == "dead" and ui.overlay ~= "dead" then ui.overlay = "dead" end
    if game.state == "won" and ui.overlay ~= "won" then ui.overlay = "won" end
  end
end

function love.draw()
  if bellsOn() then Bells.warDraw(); return end
  if splash then splash:draw(); return end
  if intro then intro:draw(); return end
  if board and not ui.overlay then
    render:drawBoard(board, ui)
    if ui.hold then -- a held order (boardAction): a gold ring fills round the pointer, or the top of the screen
      local mx, my = love.mouse.getPosition()
      if ui.hold.key ~= "mouse" then mx, my = love.graphics.getWidth() / 2, love.graphics.getHeight() * 0.12 end
      local k, r = math.min(1, ui.hold.t / HOLD_TIME), 16
      love.graphics.setLineWidth(4)
      love.graphics.setColor(0, 0, 0, 0.6); love.graphics.circle("line", mx, my, r)
      love.graphics.setColor(0.95, 0.75, 0.38, 1)
      love.graphics.arc("line", "open", mx, my, r, -math.pi / 2, -math.pi / 2 + k * 2 * math.pi)
      love.graphics.setLineWidth(1)
      love.graphics.setColor(1, 1, 1, 1)
    end
    return
  end
  if render then render:draw(ui) end
  if ui.fade and render then render:drawFade(ui.fade.t < 0.4 and ui.fade.t / 0.4 or math.max(0, (0.8 - ui.fade.t) / 0.4)) end
  if ui.card and render then -- the end of the prologue: the name of the game, in the dark the game began in
    local t = ui.card.t
    render:drawCurtain({ dark = math.min(1, t / 0.6) * math.min(1, (CARD_TIME - t) / 0.8 + 0.001),
      line = "SCYLD", lineAlpha = math.max(0, math.min(1, (t - 0.8) / 1.2, (CARD_TIME - t) / 0.8)),
      hint = "the fortress in the pass", hintAlpha = math.max(0, math.min(1, (t - 2.2) / 1.0, (CARD_TIME - t) / 0.8)) })
  end
end

---------------------------------------------------------------------------
-- Keys
---------------------------------------------------------------------------
-- Naming the captain (the campaign's first screen): letters, a space, a hyphen or an apostrophe; Enter to begin.
function love.textinput(t)
  if bellsOn() then return end
  local e = ui.nameEntry
  if not e or love.timer.getTime() - (e.opened or 0) < 0.1 then return end -- not the key that opened it
  if t:match("^[%a %-']$") and #e.text < 18 then e.text = e.text .. t end
end
local function nameKey(key)
  local e = ui.nameEntry
  if key == "backspace" then e.text = e.text:sub(1, -2)
  elseif key == "escape" then ui.nameEntry = nil
  elseif key == "return" or key == "kpenter" then
    local name = e.text:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = "Ecgwulf" end
    name = name:gsub("^%l", string.upper)
    ui.nameEntry = nil
    if e.next == "prologue" then startPrologue(name) else newRun(name); skipCard(name) end
  end
end
function love.keypressed(key)
  if bellsOn() then
    -- the board's own test: 1 for the prototype's roster again, 2 for every unlock (as in the supplied demo)
    if BellsHost.test and (key == "1" or key == "2") then standaloneBells(key == "2", true); return end
    if BellsHost.test and key == "3" then -- (the winter's stage, for testing: the snow, and the rules that turn on it)
      BellsHost.winter = (BellsHost.winter or 1) % 4 + 1
      local z = BellsHost.war; if z and z.s then z.s.winter = BellsHost.winter end
      return
    end
    Bells.warKey(key)
    return
  end
  if splash then splash:skip(); return end
  if intro then intro:skip(); return end
  if ui.nameEntry then nameKey(key); return end
  if ui.card then if ui.card.t > 2 then ui.card.t = math.max(ui.card.t, CARD_TIME - 0.8) end; return end
  ui.lastInput = key
  ui.walk = nil -- any key stops a walk the mouse started
  if not game then return end
  if key == "f2" then render.scanlines = not render.scanlines; return end
  if key == "f5" and sound then -- sound: on, effects only, off
    local t = sound:cycleMode()
    if board then board:msg(t) elseif game then game:msg(t) end
    return
  end -- the 16 px art, or the old 8 px look
  if key == "f3" then
    render.calm = not render.calm
    game:msg(render.calm and "Calm mode on: no shake or flashes." or "Calm mode off.")
    return
  end

  if ui.fade then return end
  if ui.overlay == "prompt" then
    -- A popup: up and down choose, Enter or Space picks, 1-9 pick directly, Esc closes it.
    local p, n = ui.prompt.p, #ui.prompt.p.options
    local cards = p.layout == "cards" -- cards stand two to a row: up and down move a row, left and right a card
    local DIRS = { left = { -1, 0 }, a = { -1, 0 }, right = { 1, 0 }, d = { 1, 0 }, up = { 0, -1 }, w = { 0, -1 },
      down = { 0, 1 }, s = { 0, 1 } }
    if p.layout == "wartable" and (tonumber(key) or key == "tab") then
      -- The war table: 1-5 open a tab; Tab goes to the next one.
      local want = tonumber(key) or (p.tab % #p.tabs + 1)
      for i, o in ipairs(p.options) do if o.kind == "tab" and o.tab == want then choose(i); break end end
    elseif (p.layout == "wartable" or (render and render:isDialogue(p) and n > 1)) and DIRS[key] then
      -- The war table: the arrows go to the nearest chamber that way on the plan. A conversation's choices, two
      -- to a row: the nearest plate that way, or the next one in order when there is none.
      local dir, rects = DIRS[key], render and render.promptRects or {}
      local from = rects[ui.prompt.sel]
      if dir and from then
        local fx, fy = from.x + from.w / 2, from.y + from.h / 2
        local best, bestD
        for i, r in ipairs(rects) do
          local dx, dy = r.x + r.w / 2 - fx, r.y + r.h / 2 - fy
          local along = dx * dir[1] + dy * dir[2]
          local across = math.abs(dx * dir[2] - dy * dir[1])
          if i ~= ui.prompt.sel and not (p.layout ~= "wartable" and (p.options[i] or {}).disabled) and along > 0 and across <= along * 2 then
            local d = along + across * 2
            if not bestD or d < bestD then best, bestD = i, d end
          end
        end
        if best then ui.prompt.sel = best
        elseif p.layout ~= "wartable" then
          local fwd = dir[1] + dir[2] > 0
          ui.prompt.sel = firstEnabled(p, fwd and ui.prompt.sel % n + 1 or (ui.prompt.sel - 2) % n + 1, fwd and 1 or -1)
        end
      elseif dir then ui.prompt.sel = 1 end
    elseif cards and (key == "left" or key == "a") then ui.prompt.sel = firstEnabled(p, (ui.prompt.sel - 2) % n + 1, -1)
    elseif cards and (key == "right" or key == "d") then ui.prompt.sel = firstEnabled(p, ui.prompt.sel % n + 1, 1)
    elseif cards and (key == "up" or key == "w") then
      local to = ui.prompt.sel == n and n - 1 or ui.prompt.sel - 2
      ui.prompt.sel = firstEnabled(p, to < 1 and n or to, -1)
    elseif cards and (key == "down" or key == "s") then
      local to = ui.prompt.sel + 2
      ui.prompt.sel = firstEnabled(p, to > n and (ui.prompt.sel == n and 1 or n) or to, 1)
    elseif key == "up" or key == "w" then ui.prompt.sel = firstEnabled(p, (ui.prompt.sel - 2) % n + 1, -1)
    elseif key == "down" or key == "s" then ui.prompt.sel = firstEnabled(p, ui.prompt.sel % n + 1, 1)
    elseif (key == "return" or key == "kpenter" or key == "space") and render and render:promptRevealing(ui) then
      ui.prompt.full = true -- the words still typing out: the first press shows them all
    elseif key == "return" or key == "kpenter" or key == "space" then choose(ui.prompt.sel)
    elseif tonumber(key) then choose(tonumber(key))
    elseif key == "escape" then
      -- Esc closes a popup that has a choice doing nothing ("Not now", "Stay in the fortress"). A popup whose
      -- every choice does something (a story's choice, the end of a campaign) has to be answered.
      for _, o in ipairs(p.options) do
        if not o.act and not o.fade and not o.disabled then ui.prompt, ui.overlay = nil, nil; break end
      end
    end
    return
  end
  if board and board.inRun and not ui.overlay and (board.phase == "won" or board.phase == "lost")
     and not render:boardBusy() and key == "space" then
    endSiege()
    return
  end

  if board and not ui.overlay then
    -- War board keys (bible: Defense mode > Controls). Left goes toward the keep, right toward the enemy.
    local b = board
    if key == "left" or key == "right" then
      -- Step along every place on the pass (walkways and killing grounds) toward the keep or the enemy.
      local places = b:places()
      local i = 1
      for k, p in ipairs(places) do if p.wall == ui.bw and p.slot == ui.bs and p.field == ui.bf then i = k end end
      local p = places[U.clamp(i + (key == "left" and 1 or -1), 1, #places)]
      ui.bw, ui.bs, ui.bf = p.wall, p.slot, p.field
    elseif key == "up" or key == "down" then
      ui.bw = U.clamp(ui.bw + (key == "up" and 1 or -1), 1, #b.walls); clampSlot()
    elseif key == "return" or key == "kpenter" then
      local here = b:unitAt(ui.bw, ui.bs, ui.bf)
      if render:boardBusy() then render:skipBeats()
      elseif ui.held then
        local held = ui.held
        ui.held = nil
        if held ~= here then
          local ok, why = b:move(held, ui.bw, ui.bs, ui.bf)
          if ok then sfx("ui_place") else ui.held = held; refuse(why, "Cannot move there: ") end
        end
      elseif here then ui.held = here; sfx("ui_pick") end
    elseif key == "tab" and not ui.held and not render:boardBusy() then
      -- The next company along the pass (Shift: the one before).
      local list = {}
      for _, p in ipairs(b:places()) do if b:unitAt(p.wall, p.slot, p.field) then list[#list + 1] = p end end
      if #list > 0 then
        local i = 0
        for k, p in ipairs(list) do if p.wall == ui.bw and p.slot == ui.bs and p.field == (ui.bf or false) then i = k end end
        local back = love.keyboard.isDown("lshift", "rshift")
        local p = list[(i - 1 + (back and -1 or 1)) % #list + 1]
        if i == 0 then p = list[1] end
        ui.bw, ui.bs, ui.bf = p.wall, p.slot, p.field
        sfx("ui_tick")
      end
    elseif key == "f" and not render:boardBusy() then
      local ok, why = b:cycleFitting(ui.bw)
      if not ok then refuse(why) end
    elseif key == "o" then boardAction("fitting")
    elseif key == "m" then boardAction("repair")
    elseif key == "a" then boardAction("ability")
    elseif key == "s" then boardAction(b.phase == "deploy" and "second" or "ability2")
    elseif key == "space" then boardAction("go")
    elseif (key == "1" or key == "2" or key == "3") and b.phase == "event" then boardAction("choice" .. key)
    elseif key:match("^%d$") and b.phase == "challenge" then
      local n = tonumber(key)
      boardAction("challenge" .. ((n >= 1 and n <= #b:duelists()) and n or 0))
    elseif (key == "1" or key == "2" or key == "3") and b.phase == "duel" then
      boardAction("duel_" .. b.D.duels.order[tonumber(key)])
    elseif key == "r" then
      if not board.inRun and (b.wave == 0 or b.phase == "won" or b.phase == "lost" or confirmed("r", "R again to restart the siege")) then newBoard() end
    elseif key == "escape" and (ui.held or ui.drag) then ui.held, ui.drag = nil, nil -- let go of the company
    elseif key == "escape" and render:boardBusy() then render:skipBeats()
    elseif key == "escape" and board.tabletop and (b.phase == "won" or b.phase == "lost") then
      if not render:boardBusy() then endSiege() end -- the game is over: Esc goes on, like Space
    elseif key == "escape" and board.tabletop then -- leave Hunlaf's game half played, back to the inn
      if confirmed("escape", "Esc again to leave the game") then
        board = nil
        require("modes.prologue").afterTable(game, nil, true)
      end
    elseif key == "escape" then
      local over = b.phase == "won" or b.phase == "lost"
      if (b.wave == 0 and not b.inRun) or over or confirmed("escape", b.inRun and "Esc again to leave. The campaign is lost" or "Esc again to leave the siege") then
        board, run = nil, nil; showTitle()
      end
    end
    return
  end
  if ui.overlay == "title" then
    local n = #ui.titleMenu
    ui.titleSel = ui.titleSel or 1
    if key == "up" or key == "w" or key == "kp8" then ui.titleSel = (ui.titleSel - 2) % n + 1
    elseif key == "down" or key == "s" or key == "kp2" then ui.titleSel = ui.titleSel % n + 1
    elseif key == "return" or key == "kpenter" or key == "space" then titleChoose(ui.titleSel)
    elseif key == "escape" or key == "backspace" then if ui.titlePage then titlePage(nil) else love.event.quit() end
    else
      for _, e in ipairs(TITLE_MENU) do if e.key == key and (not e.show or e.show()) then titleChoose(nil, e) end end
    end
    return
  end
  if ui.overlay == "dead" or ui.overlay == "won" then
    if key == "r" then newGame() elseif key == "escape" then showTitle() end
    return
  end
  if ui.overlay == "chronicle" then
    if key == "escape" or key == "6" or key == "return" or key == "space" then showTitle() end
    return
  end
  if ui.overlay == "help" then
    if key == "f1" or key == "escape" then ui.overlay = nil end
    return
  end
  if ui.overlay == "inventory" then
    if key == "escape" or key == "i" then
      ui.overlay = nil
      game:closeInventory()
      return
    end
    local i = string.byte(key) and #key == 1 and string.byte(key) - 96
    local slot = i and game.player.inventory[i]
    if slot then
      local it = game.D.items[slot.id]
      if it.use then
        ui.overlay = nil
        game:closeInventory()
        command({ kind = "item", id = slot.id })
      elseif game:equip(slot.id) then
        game:msg(("You change your gear: {c1}%s{white}."):format(it.name))
      end
    end
    return
  end
  if ui.overlay == "character" then
    local attrs = { "might", "finesse", "endurance", "wits", "presence", "luck" }
    local n = tonumber(key)
    if n and attrs[n] then
      if game:raiseAttribute(attrs[n]) then game:msg(("{c1}%s{white} rises."):format(U.capitalise(attrs[n]))) end
    elseif key == "escape" or key == "c" then ui.overlay = nil end
    return
  end

  -- A mode may take a key for itself (the prologue's opening: any key cuts the dark short).
  if not board and not ui.overlay and game.mode.on_key and game.mode.on_key(game, key) then return end

  -- Aiming: F or V, then a direction.
  if ui.aim then
    local d = DIRKEYS[key]
    local id = ui.aim
    ui.aim = nil
    if d then command({ kind = "power", id = id, ctx = { dir = d, tx = game.player.x + d[1], ty = game.player.y + d[2] } })
    elseif key == "f" and id == "fire_bolt" and game.locked_target then
      command({ kind = "power", id = id, ctx = { target = game.locked_target } })
    end
    return
  end

  local d = DIRKEYS[key]
  if d then
    game.player.held_ticks = 0
    -- The deserter's flinch (Game:backstep): the same direction twice, quickly, away from an enemy close behind.
    local now = love.timer.getTime()
    local tap = ui.lastTap
    ui.lastTap = { key = key, t = now }
    if tap and tap.key == key and now - tap.t < 0.3 and game:canBackstep(d[1], d[2]) then
      ui.lastTap = nil
      command({ kind = "backstep", dx = d[1], dy = d[2] })
      return
    end
    command({ kind = "move", dx = d[1], dy = d[2] })
    return
  end
  -- A peaceful mode (the fortress) has no powers, items, sneaking or targets.
  if game.mode.peaceful and not (key == "f1" or key == "escape" or key == "r") then return end
  if key == "space" or key == "." or key == "kp5" then command({ kind = "wait" })
  elseif key == "f" then ui.aim = "fire_bolt"; game:msg("Fire bolt: choose a direction (F again: target).")
  elseif key == "v" then ui.aim = "shove"; game:msg("Shove: choose a direction.")
  elseif key == "m" then command({ kind = "power", id = "mend" })
  elseif key == "q" then command({ kind = "item", id = "healing_draught" })
  elseif key == "e" then command({ kind = "item", id = "ration" })
  elseif key == "x" then
    game.player.sneaking = not game.player.sneaking
    game:msg(game.player.sneaking and "You move quietly (half speed, quarter noise)." or "You stop sneaking.")
  elseif key == "t" then game:modeCommand("fall_back")
  elseif key == "tab" then cycleTarget()
  elseif key == "i" then ui.overlay = "inventory"
  elseif key == "c" then ui.overlay = "character"
  elseif key == "f1" then ui.overlay = "help"
  elseif key == "r" then if not run then newGame() end
  elseif key == "escape" then showTitle() end
end

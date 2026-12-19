-- A campaign siege played through on the Three Bells board, the way a player reaches it: a new campaign, the days
-- slept through in the bed until the host arrives, "Man the walls" on the morning popup, then the siege played
-- with the board's own mouse and keys. Saves and reloads part-way (orders in hand, and in the middle of a round's
-- playback), checks the result changes the run exactly once, sleeps on to the second siege, and checks it starts
-- at the first wall still standing.
--   lovec . --profile bells --bellsplay <folder>     (pictures and report.txt in <folder>; exit 0 on PASS)
-- Use a --profile: it starts its own campaign and would replace the player's save otherwise.
local M = {}
-- The supplied demo's own check (demo/main.lua --verify), through the Tests menu's board: press Space to the end;
-- the baseline loses six walls and six heroes, every unlock reaches dawn. lovec . --profile bells --bells-verify
function M.verify(GET, start)
  local drw = love.draw
  local step = "baseline"
  start(false)
  love.draw = function()
    drw()
    local h = GET("host")
    if h.war then love.keypressed("space", "space", false); return end
    local res = h.lastResult
    if not res then return end
    h.lastResult = nil
    if step == "baseline" then
      assert(res.outcome == "Lost" and res.front == 7 and #res.dead == 6, "baseline: " .. tostring(res.outcome))
      print("Baseline PASS"); step = "all"; start(true)
    else
      print("All unlocks PASS", res.outcome); love.event.quit(0)
    end
  end
end

-- A volley set up and photographed in flight: the host's bows opposite Garmund and Osric, Hrefna on the wall
-- behind with shields in her lane. lovec . --profile bells --bells-arrows <folder>
function M.arrows(GET, launch, dir)
  local W = require("src.bells.rules")
  local drw, upd = love.draw, love.update
  local s = W.new({ sella = true })
  local function foe(t, l) return { t = t, w = 1, l = l, h = W.book[t][4], limit = 1 } end
  s.foes = { [3] = foe("b", 3), [5] = foe("b", 5), [4] = foe("t", 4) }
  launch(s)
  local n, done = 0, false
  love.update = function() upd(1 / 60) end
  love.draw = function()
    drw()
    n = n + 1
    local z = GET("host").war
    if n == 3 then love.keypressed("space", "space", false) end
    if z and z.frame and z.frame.kind == "Volley" and not done then
      if z.time < 0.56 and z.time > 0.50 then
        done = true
        love.graphics.captureScreenshot(function(img)
          local f = io.open(dir .. "/volley.png", "wb"); if f then f:write(img:encode("png"):getString()); f:close() end
          print("arrows: volley.png"); love.event.quit(0)
        end)
      end
    end
    if n > 600 then print("ARROWS FAILED: no volley"); love.event.quit(1) end
  end
end

-- The board at the winter's four stages (art round 6), with Black Swerting and the companies in their own faces.
-- lovec . --profile bells --bells-winter <folder>
function M.winter(GET, launch, dir)
  local W = require("src.bells.rules")
  local drw, upd = love.draw, love.update
  local s = W.new({})
  local function foe(t, l) return { t = t, w = 1, l = l, h = W.book[t][4], limit = 1 } end
  s.foes = { [1] = foe("r", 1), [2] = foe("s", 2), [3] = foe("B", 3), [4] = foe("a", 4), [5] = foe("t", 5), [6] = foe("b", 6) }
  launch(s)
  local n, k = 0, 1
  love.update = function() upd(1 / 60) end
  love.draw = function()
    n = n + 1
    GET("host").winter = k
    drw()
    if n % 40 == 0 then
      local name = "winter-" .. k
      love.graphics.captureScreenshot(function(img)
        local f = io.open(dir .. "/" .. name .. ".png", "wb"); if f then f:write(img:encode("png"):getString()); f:close() end
      end)
      k = k + 1
      if k > 4 then GET("host").winter = nil; print("winter: 4 shots"); love.event.quit(0) end
    end
  end
end

-- The board's orders, then a company close-up held at three moments: running in, the blows, the aftermath.
-- lovec . --profile bells --bells-closeup <folder>
function M.closeup(GET, launch, dir)
  local W = require("src.bells.rules")
  local drw, upd = love.draw, love.update
  local s = W.new({})
  local function foe(t, l) return { t = t, w = 1, l = l, h = W.book[t][4], limit = 1 } end
  s.foes = { [2] = foe("s", 2), [3] = foe("a", 3), [5] = foe("t", 5), [6] = foe("b", 6) }
  launch(s)
  -- a story line, as a campaign whose stories set one would show it as the siege opens
  GET("host").war.note = require("src.bells.scenes").storyNote(s, { "The host comes at walls that are not as it was told. Its first rush goes wrong." })
  local n, shots, at = 0, { 0.35, 0.8, 1.6 }, 1
  local function shot(name, after)
    love.graphics.captureScreenshot(function(img)
      local f = io.open(dir .. "/" .. name .. ".png", "wb"); if f then f:write(img:encode("png"):getString()); f:close() end
      if after then after() end
    end)
  end
  love.update = function() upd(1 / 60) end
  love.draw = function()
    n = n + 1
    local z = GET("host").war
    if z and z.scene and at <= #shots then z.scene.t = shots[at] end
    drw()
    if n == 14 then shot("enter-1") end -- the host rising out of the horde
    if n == 22 then shot("enter-2") end
    if n == 30 then shot("enter-3") end
    if n == 38 then shot("board") end
    if n == 48 then love.keypressed("space", "space", false) end
    if z and z.scene and at <= #shots and n > 49 then
      local k = at; at = at + 1
      shot(("closeup-%d"):format(k), k == #shots and function() print("closeup: 3 shots"); love.event.quit(0) end or nil)
    end
    if n > 900 then print("CLOSEUP FAILED: no scene"); love.event.quit(1) end
  end
end

-- A wall coming down (the Outworks pack's collapse), photographed through the fall: a fall frame set up by hand.
-- lovec . --profile bells --bells-muster <folder>: the Muster screen, photographed: as it opens, the captain revealed,
-- a card hovered, a post picked up, the company scrolled (extra recruits), a card sent back, the gates closing and
-- opening on the board.
function M.muster(GET, launch, dir)
  local W = require("src.bells.rules")
  local Board = require("src.bells.board")
  local drw = love.draw
  local shots = { { "open", 0.25 }, { "reveal", 1.3 }, { "full", 2.4 }, { "hover", 2.6 }, { "move", 2.8 }, { "select", 2.9 }, { "wall3", 2.95 }, { "scroll", 3.0 },
    { "needfront", 3.1 }, { "unpick", 3.2 }, { "sheen", 3.3 }, { "wipe", 3.4 }, { "opened", 3.8 } }
  local real = love.timer.getTime
  local warp = 0
  love.timer.getTime = function() return real() + warp end
  local mx, my = 0, 0
  love.mouse.getPosition = function() return mx, my end
  local function setup(extra)
    Board.musterExtra = extra
    local s = W.new({ sella = true }); s.muster = true
    launch(s)
    return GET("host").war.muster
  end
  local m = setup(nil)
  local t0 = m.t0
  local k, n = 1, 0
  love.update = function() end
  love.draw = function()
    n = n + 1
    local sh = shots[k]
    if n == 3 then
      local name, at = sh[1], sh[2]
      local K = 1184 / 1536
      local function to(x, y) return Board.toWindow(x * K, 8.33 + y * K) end
      m = GET("host").war.muster
      if name == "scroll" then m = setup(6); m.scroll = 140; mx, my = to(948, 300) end
      warp = 0; warp = (m and m.t0 or t0) + at - real()
      if name == "hover" then mx, my = to(131 + 202 * 2 + 90, 179 + 120) end
      if name == "move" then -- Garmund dragged over the Outworks' fifth post
        mx, my = to(237 + 112 * 4 + 48, 884 + 56); m.press = { dragging = true, i = 1, what = "card", x = 0, y = 0 }
      end
      if name == "select" then m.press = nil; m.sel = 4; mx, my = to(237 + 112 * 5 + 48, 884 + 56) end
      if name == "wall3" then -- the surgeon alone on the Iron Wall, Osric on the King's Wall
        m.sel = nil; m.wall = 3
        for key, i in pairs(m.place) do if i == 5 or i == 3 then m.place[key] = nil end end
        m.place["3/4"] = 5; m.place["5/3"] = 3; mx, my = to(600, 600)
      end
      if name == "needfront" then local keep = m.place; m.place = {}; m.place["2/3"] = 5; m.need = real() + warp - 0.1; m.wall = 1; m.keep = keep end
      if name == "unpick" then if m.keep then m.place = m.keep; m.keep = nil end; mx, my = 0, 0; m.anim[2] = { "muster_card_unpick", real() + warp - 0.12 }; for key, i in pairs(m.place) do if i == 2 then m.place[key] = nil end end end
      if name == "wipe" then m.wipeAt = real() + warp - 0.45 end
      if name == "opened" then
        m.wipeAt = real() + warp - 0.7; Board.warUpdate(0.016)
        GET("host").war.openAt = real() + warp
      end
    end
    local c0 = os.clock()
    local ok, err = xpcall(drw, debug.traceback)
    if os.getenv("MUSTER_TIME") and n == 5 then print(("draw %s: %.1f ms"):format(sh[1], (os.clock() - c0) * 1000)) end
    if not ok then print(err); love.event.quit(1); love.draw = function() end; return end
    if n == 6 then
      local last = k == #shots
      local name = sh[1]
      love.graphics.captureScreenshot(function(img)
        local f = io.open(dir .. "/muster-" .. name .. ".png", "wb"); if f then f:write(img:encode("png"):getString()); f:close() end
        if last then print("muster: " .. #shots .. " shots"); love.event.quit(0) end
      end)
      k = k + 1; n = 0
      if last then love.draw = drw end
    end
  end
end

-- lovec . --profile bells --bells-fall <folder>
function M.fall(GET, launch, dir)
  local W = require("src.bells.rules")
  local Board = require("src.bells.board")
  local drw = love.draw
  local s = W.new({})
  launch(s)
  local after = W.copy(s); after.front = 2
  for _, h in ipairs(after.heroes) do if h.w < 2 then h.w = 2 end end
  local z = GET("host").war
  -- the fall of the Outworks through its six moments; then the fall of wall V, the keep coming into view behind
  -- wall VI; then the host's rally and a hero gliding to a new post (the orders after the first fall)
  local deep = W.copy(s); deep.front = 6
  for _, h in ipairs(deep.heroes) do h.w = 6 end
  local times, n, k = { 0.3, 0.9, 1.5, 2.1, 2.6, 3.1, 1.8, 3.1, "rally", "glide", "flood", "pipes", "dawn-0.7", "dawn-2.2", "dawn-3.4", "lost-1", "lost-2", "lost-3", "captain", "moved", "death-0.5", "death-2.5" }, 0, 1
  love.update = function() end
  love.draw = function()
    n = n + 1
    local tm = times[k]
    if n > 20 and type(tm) == "number" then
      local five = k >= 7
      z.frame = { kind = "fall", info = five and 5 or 1, state = five and deep or after }; z.index = 1; z.frames = { z.frame }
      z.time = Board.FALL - tm; z.shake = tm < 0.9 and 0.9 - tm or nil
    elseif n > 20 then
      z.frame, z.index, z.shake = nil, nil, nil; z.s = after; z.view = 2
      if tm == "rally" then z.rally = love.timer.getTime() - 0.75 end
      local now = love.timer.getTime()
      if tm == "flood" then
        local info = {}; for l = 1, 6 do local v = after.foes[l]; if v then info[v.w .. "/" .. l .. "/" .. v.t] = -5 end end
        z.frame = { kind = "Flood", info = info, state = after }; z.time = Board.FLOOD - 1.6
      end
      if tm == "pipes" then z.pipesAt = now - 0.3 end
      if tm:match("^death") then
        z.frame = { kind = "death", info = after.heroes[2].t, state = after }; z.index = 1; z.frames = { z.frame }
        z.time = 99; z.frameAt = now - tonumber(tm:match("[%d%.]+$"))
      end
      if tm == "moved" then
        local o = W.copy(after); o.heroes[1].moved = true; o.heroes[3].moved = true
        z.s = o; z.frames = select(2, W.resolve(o)); z.pred = W.resolve(o); z.sel = o.heroes[2]
      end
      if tm == "captain" then
        local o = W.copy(after); o.foes[4] = { t = "B", w = o.front, l = 4, h = W.book.B[4], limit = 1 }
        z.s = o; z.frames = select(2, W.resolve(o)); z.pred = W.resolve(o); z.sel = o.heroes[2]
      end
      if tm:match("^dawn") then local o = W.copy(after); o.outcome = "Dawn"; z.s = o; z.outcomeAt = now - tonumber(tm:match("[%d%.]+$")) end
      if tm:match("^lost") then local o = W.copy(after); o.outcome = "Lost"; o.front = 7; z.s = o; z.view = 6; z.outcomeAt = now - (tm == "lost-1" and 0.6 or tm == "lost-2" and 1.2 or 2.9) end
      if tm == "glide" then
        local h = after.heroes[1]; local p = z.pos and z.pos[h]
        if p then z.glide = { [h] = { p[1] + 300, p[2] - 228, love.timer.getTime() - 0.17 } } end
      end
    end
    drw()
    if n > 20 and n % 4 == 0 then
      local name = type(tm) == "number" and ((k >= 7 and "fall5-%.1f" or "fall-%.1f"):format(tm)) or tm; k = k + 1
      local last = k > #times
      love.graphics.captureScreenshot(function(img)
        local f = io.open(dir .. "/" .. name .. ".png", "wb"); if f then f:write(img:encode("png"):getString()); f:close() end
        if last then print("fall: " .. #times .. " shots"); love.event.quit(0) end
      end)
      if last then love.draw = drw end
    end
  end
end

M.play = function(GET, dir, FN)
  local W = require("src.bells.rules")
  local upd, drw = love.update, love.draw
  local waiting, n = 0, 0
  local report = {}
  local function log(s)
    print("  " .. s); report[#report + 1] = s
    local f = io.open(dir .. "/report.txt", "w"); if f then f:write(table.concat(report, "\n") .. "\n"); f:close() end
  end
  local function WAIT(f) waiting = f or 1; coroutine.yield() end
  local function KEY(k) love.keypressed(k, k, false) end
  local function SHOT(name)
    n = n + 1
    local file = ("%s/%02d-%s.png"):format(dir, n, name)
    love.graphics.captureScreenshot(function(img)
      local f = io.open(file, "wb"); if f then f:write(img:encode("png"):getString()); f:close() end
    end)
  end
  -- the board's own coordinates (src/bells/board.lua B.layout), to the window's
  local Board = require("src.bells.board")
  local function CLICK(kx, ky, b)
    local x, y = Board.toWindow(kx, ky)
    love.mousepressed(x, y, b or 1)
  end
  local function post(z, w, l) return Board.layout.xt(l), Board.layout.rowY(w - z.view) end
  local function PRESS(label) -- a button by its label
    local x, y = Board.buttonAt(label)
    if not x then error("FAILED: no button " .. label, 2) end
    CLICK(x, y)
  end
  local function check(ok, what) if not ok then error("FAILED: " .. what, 2) end end
  local function prompt() local ui = GET("ui"); return ui.overlay == "prompt" and ui.prompt and ui.prompt.p end
  local function settle() for _ = 1, 80 do if not GET("ui").fade then break end; WAIT(2) end end
  local function z() local h = GET("host"); return h and h.war end

  -- The board's forecast as a score (the reference QA's greedy player): walls, lives, the enemy's ranks.
  local function score(s)
    local p = W.resolve(s)
    local v = (p.outcome == "The captain fell" and 200 or 0) - p.front * 18 - #p.dead * 35 + p.kills * 1.8
    for _, u in ipairs(p.heroes) do v = v + u.h end
    for _, f in pairs(p.foes) do v = v - f.h * 0.35 end
    return v
  end
  -- One order a player would give, by clicking the hero then the post (only the two walls in view).
  local function bestMove(zz)
    local s = zz.s
    local best, plan = score(s), nil
    for i, u in ipairs(s.heroes) do
      if u.h > 0 and u.w <= zz.view + 1 then
        for w = s.front, math.min(6, s.front + 1) do for l = 1, 6 do
          if W.legal(s, u, w, l) then
            local alt = W.copy(s); W.move(alt, alt.heroes[i], w, l)
            local q = score(alt)
            if q > best + 0.01 then best, plan = q, { u.w, u.l, w, l } end
          end
        end end
      end
    end
    return plan
  end
  local function giveOrders(round)
    for _ = 1, 3 do
      local zz = z()
      local plan = bestMove(zz)
      if not plan then return end
      local who = W.at(zz.s, plan[1], plan[2])
      WAIT(2) -- (the board builds its posts as it draws: a click in the frame a round ends finds none)
      CLICK(post(zz, plan[1], plan[2])); WAIT(1)
      check(zz.sel == who, "clicking a hero selects them")
      CLICK(post(zz, plan[3], plan[4])); WAIT(1)
      check(W.at(z().s, plan[3], plan[4]) == who and who.moved, "clicking a lit post moves them")
      log(("round %d: %s to wall %d lane %d"):format(round, W.book[who.t][1], plan[3], plan[4]))
    end
  end
  local seen = {}
  local function playRound(tag)
    KEY("space")
    for _ = 1, 400 do
      local zz = z()
      if not zz or not zz.frame then break end
      if zz.scene then -- a set piece: a picture partway through, then Space skips it
        local kind = zz.scene.kind
        if not seen["scene-" .. kind] then
          seen["scene-" .. kind] = true
          WAIT(math.floor(zz.scene.dur * 0.55 * 60)); SHOT(tag .. "-scene-" .. kind)
          log(("%s scene: %s"):format(kind, zz.scene.head or zz.scene.line or ""))
        end
        KEY("space"); WAIT(1)
        check(not z().scene, "Space skips the set piece")
      end
      local k = zz.frame.kind
      if not seen[k] then seen[k] = true; WAIT(8); SHOT(tag .. "-" .. k) end
      if k == "death" then WAIT(4); KEY("space") else WAIT(3) end
      if zz.frame and zz.frame.kind ~= "death" then KEY("space") end
    end
  end

  -- Sleep in the bed until the host comes (the fortress's own popups), and man the walls.
  local function sleepToSiege()
    for day = 1, 60 do
      local run = GET("run")
      if z() then return end
      local p = prompt()
      if p then
        if p.title == "The host is at the walls" then
          log(("day %d: %s"):format(run.day, p.title)); SHOT("man-the-walls")
          FN("choose")(1); settle(); WAIT(4)
          if GET("oldBoard") then -- --old-board: the war board, as before
            check(GET("board") ~= nil and not z(), "--old-board: Man the walls opens the old war board")
            SHOT("old-board"); return "old"
          end
          check(z() ~= nil, "Man the walls opens the Three Bells board")
          return
        end
        FN("choose")(1); settle(); WAIT(2)
      else
        FN("showPrompt")(require("modes.fortress").bedPrompt(GET("game"))); WAIT(2)
        FN("choose")(1); settle(); WAIT(2)
      end
    end
    error("FAILED: the host never came")
  end

  local function script()
    WAIT(5)
    FN("newRun")("Tester"); WAIT(3)
    local run = GET("run")
    run.letter = true
    while prompt() do FN("choose")(1); settle(); WAIT(2) end
    local names = {}
    for _, r in ipairs(run.recruits) do names[#names + 1] = r.rid end
    log("campaign started: recruits " .. table.concat(names, ", "))

    -- Siege 1 -------------------------------------------------------------------------------------------
    if sleepToSiege() == "old" then log("--old-board: the campaign's siege is the old war board"); log("PASS"); return end
    run = GET("run")
    local zz = z()
    local heroes = {}
    for _, u in ipairs(zz.s.heroes) do heroes[#heroes + 1] = ("%s(%s) w%d l%d"):format(W.book[u.t][1], u.rid, u.w, u.l) end
    log("siege 1 on the board, front " .. zz.s.front .. ": " .. table.concat(heroes, ", "))
    for _, u in ipairs(zz.s.heroes) do
      check(u.rid == nil or run:recruitById(u.rid), "every hero is a recruit in the fortress") -- (nil: a --bells-fixture hero)
    end
    check(run.battle == zz.s, "the siege is the run's (run.battle)")
    SHOT("s1-orders")
    -- move, then undo (Z): the hero goes back
    do
      local g = zz.s.heroes[1]
      local w0, l0 = g.w, g.l
      for l = 1, 6 do
        if W.legal(zz.s, g, w0, l) then
          CLICK(post(zz, w0, l0)); WAIT(1); CLICK(post(zz, w0, l)); WAIT(1)
          check(g.w == w0 and g.l == l, "a move by mouse"); KEY("z"); WAIT(1)
          local back = W.at(z().s, w0, l0)
          check(back and back.t == g.t, "Z undoes it"); log("move and undo by mouse: ok")
          break
        end
      end
    end
    PRESS("Preview"); WAIT(2); check(z().peek, "Preview shows the hits"); SHOT("s1-preview"); KEY("tab")
    -- the card: select a hero, it tells what this round holds for them
    do
      local g = z().s.heroes[1]
      CLICK(post(z(), g.w, g.l)); WAIT(3); SHOT("s1-card"); KEY("escape"); WAIT(1)
    end
    -- looking along the walls: up a wall, a wall's number, back to the fighting
    do
      local front = z().s.front
      KEY("up"); WAIT(2); check(z().view == front + 1, "up looks a wall back")
      KEY("down"); WAIT(2); check(z().view == front, "down comes back")
      PRESS("wall 4"); WAIT(2); check(z().view == 4, "a wall's tile shows it"); SHOT("s1-wall4")
      PRESS("Back to the fighting"); WAIT(2); check(z().view == front, "Back to the fighting")
      log("wall navigation (keys, wall tiles, back to the fighting): ok")
    end
    -- a smaller window: the board scales, and clicks still land on the posts
    do
      local w0, h0 = love.graphics.getDimensions()
      love.window.updateMode(960, 600); love.resize(960, 600); WAIT(3); SHOT("s1-small-window")
      local g = z().s.heroes[1]
      CLICK(post(z(), g.w, g.l)); WAIT(1); check(z().sel == g, "a click in the smaller window"); KEY("escape")
      love.window.updateMode(w0, h0); love.resize(w0, h0); WAIT(3)
      log("resize: the board scales and takes clicks: ok")
    end
    local round, resumed, midReload = 0, false, false
    while not z().s.outcome do
      round = round + 1
      zz = z()
      check(zz.s.turn == round, "round " .. round)
      giveOrders(round)
      WAIT(3); SHOT(("s1-r%d-orders"):format(round)) -- the orders as given: skulls by anyone the forecast loses
      if z().s.bell and round == 2 then -- the pipes, by their button: the host shifts a lane
        WAIT(2); PRESS("Pipes"); WAIT(2); check(not z().s.bell, "the pipes, once"); log("pipes button: ok"); SHOT("s1-pipes")
      end
      if z().s.flood and round == 4 then -- the flood chain, by its button
        WAIT(2); PRESS("Flood   −5"); WAIT(2); check(z().s.release, "the flood primed"); log("flood button: ok")
      end
      if round == 2 and not resumed then
        -- quit with orders in hand, continue: the same siege, the same orders
        local s0 = W.copy(z().s)
        FN("saveRun")(); FN("continueRun")(); WAIT(3)
        local z2 = z()
        check(z2 and z2.s.turn == s0.turn and z2.s.front == s0.front, "continue: back on the walls, same round")
        for i, u in ipairs(s0.heroes) do
          check(z2.s.heroes[i].w == u.w and z2.s.heroes[i].l == u.l and z2.s.heroes[i].h == u.h and z2.s.heroes[i].moved == u.moved,
            "continue: the orders in hand")
        end
        resumed = true; log("save and continue with orders in hand: ok"); SHOT("s1-continued")
      end
      if round == 3 and not midReload then
        -- quit part-way through the round's playback: continue resolves it again from the orders
        local expected = W.resolve(z().s)
        KEY("space"); WAIT(2); KEY("space"); WAIT(2)
        check(z().frame ~= nil, "a round under way")
        FN("continueRun")(); WAIT(3)
        check(z().frame == nil and z().s.turn == 3, "continue: the orders from before the round")
        playRound("s1")
        local s = z().s
        check(s.turn == expected.turn and s.front == expected.front and #s.dead == #expected.dead, "the round plays out the same")
        midReload = true; log("quit during playback, continue, the same round again: ok")
      else
        playRound("s1")
      end
      zz = z()
      if zz then log(("after round %d: front %d, dead %d, kills %d"):format(round, zz.s.front, #zz.s.dead, zz.s.kills)) end
      if round > 9 then error("FAILED: the siege did not end") end
    end
    local result = z().s
    WAIT(10); SHOT("s1-result")
    log(("siege 1: %s, front %d, %d fallen (%s), %d broken"):format(result.outcome, result.front, #result.dead,
      table.concat(result.dead, " "), result.kills))
    -- quit with the result on screen: it is applied once, after continuing
    local fallenBefore, lostBefore, siegeBefore = #run.fallen, run.lost, run.siege
    FN("saveRun")(); FN("continueRun")(); WAIT(3)
    check(z() and z().s.outcome == result.outcome, "continue: the result again, not yet applied")
    check(#GET("run").fallen == fallenBefore, "not applied before the button")
    KEY("space"); WAIT(4); settle(); WAIT(4)
    run = GET("run")
    check(not z() and run.battle == nil, "the board closes and the siege leaves the save")
    local deadHeroes = 0
    for _, u in ipairs(result.heroes) do
      if u.h <= 0 and u.rid then deadHeroes = deadHeroes + 1; check(not run:recruitById(u.rid), u.rid .. " is dead in the run") end
    end
    check(#run.fallen == fallenBefore + deadHeroes, "each fallen hero cut into the stone once")
    check(run.lost == math.max(lostBefore, math.min(result.front - 1, #run.def.walls - 1)), "lost walls: front - 1")
    log(("applied: fallen %d -> %d, walls lost %d -> %d, phase %s, siege %d -> %d"):format(fallenBefore, #run.fallen,
      lostBefore, run.lost, run.phase, siegeBefore, run.siege))
    SHOT("s1-after")
    if run.phase ~= "camp" then log("the campaign ended in siege 1 (" .. run.phase .. ")"); log("PASS"); return end
    -- reload after the result: nothing applied twice
    while prompt() do FN("choose")(1); settle(); WAIT(2) end
    FN("saveRun")(); FN("continueRun")(); WAIT(3)
    run = GET("run")
    check(#run.fallen == fallenBefore + deadHeroes and run.battle == nil and not z(), "reload after the result: applied once")
    log("reload after the result: applied once: ok")

    -- Siege 2: the walls lost stay lost ---------------------------------------------------------------
    while prompt() do FN("choose")(1); settle(); WAIT(2) end
    sleepToSiege()
    zz = z(); run = GET("run")
    check(zz.s.front == run.lost + 1, "siege 2 starts at the first wall still standing")
    for _, u in ipairs(zz.s.heroes) do check(u.w >= zz.s.front, "heroes stand on standing walls") end
    log(("siege 2 on the board, front %d (walls lost %d), %d heroes"):format(zz.s.front, run.lost, #zz.s.heroes))
    SHOT("s2-orders")
    round = 0
    while z() and not z().s.outcome do round = round + 1; giveOrders(round); playRound("s2"); if round > 9 then break end end
    if z() then
      log(("siege 2: %s, front %d, %d fallen"):format(z().s.outcome, z().s.front, #z().s.dead)); SHOT("s2-result")
      KEY("space"); WAIT(4); settle(); WAIT(4); SHOT("s2-after")
      log(("after siege 2: phase %s, walls lost %d, fallen %d"):format(GET("run").phase, GET("run").lost, #GET("run").fallen))
    end
    log("PASS")
  end

  local co = coroutine.create(script)
  love.update = function() upd(1 / 60) end
  love.draw = function()
    drw()
    if waiting > 0 then waiting = waiting - 1; return end
    if coroutine.status(co) == "dead" then print(("bellsplay: %d pictures in %s"):format(n, dir)); love.event.quit(0); return end
    local ok, err = coroutine.resume(co)
    if not ok then log(tostring(err)); print("BELLSPLAY FAILED"); love.event.quit(1) end
  end
end

return setmetatable(M, { __call = function(_, ...) return M.play(...) end })

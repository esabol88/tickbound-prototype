-- The drawing smoke test: `lovec . --smoke`. The headless tests (tests/run.lua) never draw, so a mistake in the
-- renderer only shows when someone plays. This opens the real game, walks it through every screen a few frames
-- each (the title, the test modes, the campaign's fortress and its popups, beyond the gates, the war board from a
-- run), and quits with 1 at the first error, 0 if everything drew.
return function(GET)
  local upd, drw = love.update, love.draw
  local waiting, failed = 0, false
  local function KEY(k) love.keypressed(k, k, false); if love.keyreleased then love.keyreleased(k, k) end end
  local function WAIT(n) waiting = n or 1; coroutine.yield() end
  local steps = 0
  local function step(name) steps = steps + 1; print("  smoke  " .. name) end
  -- Leave a war board under way: Esc skips a round playing, then asks again before it leaves (main.lua).
  local function LEAVE() for _ = 1, 4 do if not GET("board") then return end; KEY("escape"); WAIT(3) end end

  local function script()
    step("title"); WAIT(5)
    for _, k in ipairs({ "1", "2", "3" }) do
      -- Esc on the title quits the game, so each mode is left with Esc from inside it (back to the title).
      step("test mode " .. k); KEY(k); WAIT(10)
      for _ = 1, 5 do KEY("right"); WAIT(2) end
      KEY("f1"); WAIT(3); KEY("f1"); WAIT(3)
      KEY("escape"); WAIT(3)
    end
    step("war board"); KEY("4"); WAIT(10)
    for _ = 1, 6 do KEY("space"); WAIT(30) end
    LEAVE()
    -- The prologue (modes/prologue.lua): name the captain, each chapter, then the outer wall's war board.
    -- Enter with no name (the stand-in name), then the mouse over the first popup: the prologue has no run.
    step("prologue"); KEY("5"); WAIT(3); KEY("p"); WAIT(3); KEY("return"); WAIT(10)
    love.mousemoved(400, 300, 5, 5); WAIT(2); love.mousemoved(640, 360, 5, 5); WAIT(2)
    KEY("return"); WAIT(3)
    local pg = GET("game")
    local P = require("modes.prologue")
    -- The inn: the line in the dark (drawn above), cut short; slumped; the first step stands him up. Then
    -- Hunlaf's game on the war board, left half played with Esc, and his word about it.
    step("the inn"); WAIT(5); KEY("right"); WAIT(10); KEY("right"); WAIT(5)
    step("Hunlaf's game")
    pg.prompt = { title = "Hunlaf", options = { { label = "Take the walls", act = function() return "tabletop" end } } }
    WAIT(3); KEY("return"); WAIT(10); KEY("space"); WAIT(20); LEAVE(); WAIT(2); KEY("return"); WAIT(3)
    -- Each chapter, and each screen of the chapters that run over several (P.nextLeg). Esc only where a popup
    -- is open: with none, it goes to the title, and Esc on the title quits.
    local function closePopup() if pg.prompt then KEY("escape"); WAIT(3) end end
    for n = 2, 5 do
      step("prologue chapter " .. n); pg.pro.f.rider = true; P.enter(pg, n); WAIT(8); closePopup()
      for _, k in ipairs({ "down", "up", "left", "right" }) do KEY(k); WAIT(2) end
      for _ = 2, #(P.CHAPTERS[n].legs or {}) do
        P.nextLeg(pg); WAIT(40); step("  " .. tostring(pg.pro.leg)); closePopup()
        for _, k in ipairs({ "down", "up" }) do KEY(k); WAIT(2) end
      end
    end
    step("the outer wall"); pg.pro.f.burned = true
    pg.prompt = { title = "To the wall", options = { { label = "To the wall", act = function() return "prologue_siege" end } } }
    WAIT(3); KEY("return"); WAIT(10)
    for _ = 1, 3 do KEY("a"); WAIT(5); KEY("space"); WAIT(20) end
    LEAVE()
    step("campaign"); KEY("5"); WAIT(3); KEY("f"); WAIT(3); KEY("return"); WAIT(15); KEY("escape"); WAIT(3)
    local g = GET("game")
    local F = require("modes.fortress")
    local function show(name, p) step(name); g.prompt = p; WAIT(8); KEY("escape"); WAIT(3) end
    KEY("f1"); WAIT(5); KEY("escape"); WAIT(3)
    show("lookout", F.lookout(g))
    show("war table", F.warTable(g))
    for _, a in ipairs(g.world.actors) do
      if a.rid then step("captain " .. a.rid); F.on_bump(g, a, a.x, a.y); WAIT(8); KEY("escape"); WAIT(3); break end
    end
    step("walk"); for _, k in ipairs({ "down", "down", "left", "left", "up", "right" }) do KEY(k); WAIT(2) end
    local X = require("modes.expedition")
    for _, road in ipairs({ "north", "south" }) do
      step("beyond the " .. road .. " gate"); X.leave(g, road); WAIT(10)
      for _ = 1, 3 do X.cross(g, require("src.expedition").ROADS[road].forward); WAIT(70) end
      KEY("f1"); WAIT(3); KEY("f1"); WAIT(3)
      X.home(g, "safe"); WAIT(10)
    end
    step("the delve"); X.delve(g); WAIT(10); X.toFloor(g, 2, "down"); WAIT(10); X.toFloor(g, 3, "down"); WAIT(10)
    KEY("f1"); WAIT(3); KEY("f1"); WAIT(3)
    X.home(g, "safe"); WAIT(10)
    step("days"); g.run:endDay(); WAIT(5); g.run:endDay(); WAIT(5)
    step("siege from the run")
    g.run.arrival = g.run.day + 1
    g.run:endDay(); WAIT(10)
    for _ = 1, 4 do KEY("space"); WAIT(20) end
  end

  local co = coroutine.create(script)
  local function fail(err)
    if failed then return end
    failed = true
    print("SMOKE FAILED: " .. tostring(err))
    love.event.quit(1)
  end
  love.errorhandler = function(msg) print("SMOKE FAILED: " .. tostring(msg) .. "\n" .. debug.traceback()); return nil end
  love.update = function() local ok, err = xpcall(function() upd(1 / 60) end, debug.traceback); if not ok then fail(err) end end
  love.draw = function()
    local ok, err = xpcall(drw, debug.traceback)
    if not ok then fail(err); return end
    if failed then return end
    if waiting > 0 then waiting = waiting - 1; return end
    if coroutine.status(co) == "dead" then print(("smoke: %d screens drew without an error"):format(steps)); love.event.quit(0); return end
    local ok2, err2 = coroutine.resume(co)
    if not ok2 then fail(err2) end
  end
end

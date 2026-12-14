-- Pictures of the war board as it plays: `lovec . --boardshots <folder>`. The playtest bridge skips a round's
-- playback (a program has no eyes for it), so this opens the war board test, starts the wave, and for a few
-- rounds saves a screenshot every so many frames while the round plays, and one of each command phase. For
-- looking at, not for passing: it exits 0 when it has taken them.
return function(GET, dir)
  local upd, drw = love.update, love.draw
  local waiting = 0
  local n = 0
  local function KEY(k) love.keypressed(k, k, false); if love.keyreleased then love.keyreleased(k, k) end end
  local function WAIT(f) waiting = f or 1; coroutine.yield() end
  local function SHOT(name)
    n = n + 1
    local file = ("%s/%02d-%s.png"):format(dir, n, name)
    love.graphics.captureScreenshot(function(img)
      local f = io.open(file, "wb")
      if f then f:write(img:encode("png"):getString()); f:close() end
    end)
    print("  shot " .. file)
  end
  local function script()
    WAIT(5); KEY("t"); WAIT(3); KEY("4"); WAIT(20)
    SHOT("deploy")
    KEY("space"); WAIT(40)
    local b = GET("board")
    if b and b.phase == "challenge" then KEY("0"); WAIT(40) end
    -- The pointer: kit pixels (1600 x 900) to the window's.
    local HD = require("src.render.hd")
    local function at(kx, ky) return HD.toWin(kx, ky) end
    local function point(kx, ky) local x, y = at(kx, ky); love.mousemoved(x, y, 0, 0) end
    for round = 1, 3 do
      while _G.render_busy and _G.render_busy() do WAIT(10) end
      WAIT(10)
      SHOT(("r%d-orders"):format(round))
      if round == 2 then
        point(1360, 470); WAIT(6); SHOT("r2-point-order")
        point(590, 610); WAIT(6); SHOT("r2-point-band")
        local x, y = at(414, 380); love.mousepressed(x, y, 1); WAIT(2)
        point(330, 380); WAIT(6); SHOT("r2-drag")
        local x2, y2 = at(308, 380); love.mousereleased(x2, y2, 1); WAIT(6)
        point(800, 880); WAIT(6); SHOT("r2-after-drag")
      end
      KEY("space") -- fight
      for k = 1, 12 do
        WAIT(22)
        SHOT(("r%d-play%02d"):format(round, k))
        b = GET("board")
        if not (b and _G.render_busy and _G.render_busy()) then break end
      end
      b = GET("board")
      if not b or b.phase ~= "orders" then break end
    end
  end
  local co = coroutine.create(script)
  love.update = function() upd(1 / 60) end
  love.draw = function()
    drw()
    if waiting > 0 then waiting = waiting - 1; return end
    if coroutine.status(co) == "dead" then print(("boardshots: %d pictures in %s"):format(n, dir)); love.event.quit(0); return end
    local ok, err = coroutine.resume(co)
    if not ok then print("BOARDSHOTS FAILED: " .. tostring(err)); love.event.quit(1) end
  end
end

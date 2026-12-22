-- Scripted screen tours for the audit. "screens" is tests/smoke.lua's walk through the game with a picture at
-- each step; "front" is the splash, the opening film and the title's pages.
return function(mode)
  local load0 = love.load
  love.load = function(args)
    load0(args)
    if mode == "screens" then
      local src = assert(love.filesystem.read("tests/smoke.lua"))
      local function swap(a, b) local i, j = src:find(a, 1, true); assert(i, "smoke.lua changed: " .. a); src = src:sub(1, i - 1) .. b .. src:sub(j + 1) end
      swap('local function WAIT(n) waiting = n or 1; coroutine.yield() end', [[
  local label, count, shoot = "start", 0, false
  local function WAIT(n)
    waiting = shoot and math.max(n or 1, 90) or (n or 1); coroutine.yield()
    if shoot then
      shoot = false; count = count + 1
      love.graphics.captureScreenshot(string.format("%02d_%s.png", count, (label:gsub("[^%w]+", "_"))))
      waiting = 1; coroutine.yield()
    end
  end]])
      swap('local function step(name) steps = steps + 1; print("  smoke  " .. name) end',
        'local function step(name) steps = steps + 1; label = name; shoot = true; print("  tour  " .. name) end')
      -- the real game table comes from the running game
      local game, board
      local i = 1
      while true do
        local n, v = debug.getupvalue(load0, i); if not n then break end
        if n == "game" then game = i elseif n == "board" then board = i end
        i = i + 1
      end
      local function GET(name)
        local idx = name == "game" and game or board
        if idx then local _, v = debug.getupvalue(load0, idx); return v end
      end
      assert(loadstring(src, "tests/smoke.lua"))()(GET)
    elseif mode == "front" then
      local upd, n = love.update, 0
      local function key(k) love.keypressed(k, k, false) end
      local plan = {
        [40] = "shot:01_splash", [150] = "shot:02_splash_late", [160] = "key:space", [220] = "shot:03_intro_film",
        [500] = "shot:04_intro_film_later", [510] = "key:space", [700] = "shot:05_title",
        [710] = "key:down", [760] = "shot:06_title_second_entry", [770] = "key:5", [850] = "shot:07_campaign_page",
        [860] = "key:p", [950] = "shot:08_name_entry", [960] = "key:escape", [1000] = "key:b",
        [1040] = "key:6", [1120] = "shot:09_chronicle", [1130] = "key:escape", [1180] = "key:0",
        [1300] = "shot:10_tile32_room", [1310] = "key:escape", [1360] = "key:7", [1600] = "shot:11_siege_mode",
        [1610] = "quit",
      }
      love.update = function(dt)
        upd(1 / 60); n = n + 1
        local a = plan[n]
        if a == "quit" then love.event.quit(0)
        elseif a then
          local verb, arg = a:match("^(%a+):(.+)$")
          if verb == "shot" then love.graphics.captureScreenshot(arg .. ".png") else key(arg) end
        end
      end
    end
  end
end

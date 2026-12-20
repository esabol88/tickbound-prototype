function love.conf(t)
  t.identity = "scyld"
  -- The keep's checks (src/survey.lua) run in their own save folder, never in the campaign's.
  for _, a in ipairs(arg or {}) do
    if a == "--market" or a == "--folk" or a == "--survey" or a == "--decor" or a == "--grid" or a == "--restore" or a == "--halls" or a == "--quarters-check" or a == "--quarters-perf" or a == "--painted-check" then t.identity = "market_qa" end
  end
  t.version = "11.4"
  t.console = false
  t.window.title = "Scyld (prototype)"
  t.window.width = 1280
  t.window.height = 720
  t.window.resizable = true
  t.window.minwidth = 640
  t.window.minheight = 360
  t.window.vsync = 1
  t.modules.joystick = true -- gamepads walk the painted rooms (src/quarters.lua)
  t.modules.physics = false
  -- video stays on: the opening cutscene (src/intro.lua) is an Ogg Theora film
end

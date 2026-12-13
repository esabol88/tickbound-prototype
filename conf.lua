function love.conf(t)
  t.identity = "scyld"
  t.version = "11.4"
  t.console = false
  t.window.title = "Scyld (prototype)"
  t.window.width = 1280
  t.window.height = 720
  t.window.resizable = true
  t.window.minwidth = 640
  t.window.minheight = 360
  t.window.vsync = 1
  t.modules.joystick = false
  t.modules.physics = false
  -- video stays on: the opening cutscene (src/intro.lua) is an Ogg Theora film
end

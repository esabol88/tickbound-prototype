function love.conf(t)
 t.identity="scyld_restoration_1"
 for _,a in ipairs(arg or {}) do if a=="--market" or a=="--folk" or a=="--survey" or a=="--decor" or a=="--grid" or a=="--restore" then t.identity="market_qa" end end
 t.window.title="SCYLD   /   The Great Restoration";t.window.width=1280;t.window.height=720;t.window.resizable=true;t.window.minwidth=900;t.window.minheight=540
 t.version="11.4";t.modules.joystick=false;t.modules.physics=false
end
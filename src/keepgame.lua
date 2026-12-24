-- The keep: the campaign of the Winter Market and the Great Restoration (RESTORATION.md, MARKET.md, PEOPLE.md).
-- It runs in the same window as the title menu. K.start installs its own LOVE callbacks; K.leave puts the title's
-- back. Its saves are keep.lua in the game's save folder. Its checks (--survey, --restore, ...) start it directly.
local K={}
local saved
-- Where a campaign from the separate builds may be waiting, to carry on here the first time: the Great
-- Restoration's, then the Winter Market's. Those saves are only read, never changed.
local function carried()
 local base=love.filesystem.getAppdataDirectory()
 for _,id in ipairs({"scyld_restoration_1","scyld_market_1"}) do
  for _,dir in ipairs({base.."/"..id,base.."/LOVE/"..id}) do
   local f=io.open(dir.."/keep.lua","rb")
   if f then local text=f:read("*a");f:close();if text and #text>0 then return text end end
  end
 end
end
function K.hasSave() return love.filesystem.getInfo("keep.lua")~=nil or carried()~=nil end
function K.leave()
 if not saved then return end
 local H=package.loaded["src.home"];if H and H.save and not H.qa then pcall(H.save) end
 for k,v in pairs(saved) do love[k]=v or nil end;saved=nil
 if K.back then K.back() end
end
function K.start(args,back)
 K.back=back
 saved={}
 for _,k in ipairs({"load","update","draw","keypressed","mousepressed","mousereleased","mousemoved","wheelmoved","textinput","resize","quit","errorhandler"}) do saved[k]=love[k] or false end
local H=require("src.home")
local B=require("src.campaign")(H)
local D=H.D
local R=require("src.renew");R.setup(H)
local P=require("src.life")(H)
local M=require("src.market")(H)
require("src.halls")(H)
require("src.joining")(H)
require("src.keepmap")(H)
require("src.hallpanel")(H)
require("src.hud8")(H)
require("src.halls8")(H)
require("src.moments8")(H)
require("src.silver").fold(H)
local BK=require("src.barracks_e01h");BK.setup(H);H.barracks=BK
local U=require("src.util")
local L=love.graphics
local qa,view
local dirs={up=1,w=1,right=2,d=2,down=3,s=3,left=4,a=4}
local err=love.errorhandler
function love.errorhandler(e)
 if not qa then return err(e) end
 local s=debug.traceback(tostring(e));print(s);love.filesystem.append("report.txt",s.."\n");return function()return 1 end
end
local function load(args)
 for _,a in ipairs(args) do if a=="--tune" then qa=true;return require("src.trials").run() end; if a=="--market" then H.onlyMarket=true;qa=true end; if a=="--folk" then H.onlyFolk=true;qa=true end; if a=="--decor" then H.onlyArt=true;qa=true end; if a=="--survey" then qa=true end;if a=="--grid" then qa=true;H.onlyGrid=true end;if a=="--restore" then qa=true;H.onlyRestore=true end;if a=="--halls" then qa=true;H.onlyHalls=true end end
 H.qa=qa
 -- A keep check saves and starts fresh campaigns: it must never run in the player's save folder (conf.lua lists
 -- the check flags that switch to market_qa; a flag missing there once overwrote a campaign).
 if qa and love.filesystem.getIdentity()~="market_qa" then error("keep checks run only in market_qa: add the flag to conf.lua") end
 -- A new campaign (--fresh: Begin at the fortress, or the prologue's end) replaces the keep's save. Otherwise the
 -- first time, a campaign from the separate Great Restoration or Winter Market build carries on here (src/renew.lua
 -- converts a Winter Market one); those builds' own saves are never changed.
 local fresh=false;for _,a in ipairs(args) do if a=="--fresh" then fresh=true end end
 H.carried=nil
 if not qa and not fresh and not love.filesystem.getInfo("keep.lua") then
  local text=carried();if text then love.filesystem.write("keep.lua",text);H.carried=true end
 end
 H.new(not qa and not fresh)
 if fresh and not qa then H.save() end
 if H.carried then H.toast="Your campaign from the separate build carries on here.";H.untilTime=H.time+6 end
 H.sound=require("src.sound").new(H.g.D.sounds)
 view=require('src.render').new(H.g);H.render=view;R.load(view);H.paintRooms(view);if BK.on() then view.hiDraw=BK.draw end;view.sound=H.sound;B.sound=H.sound
 view.drawPanel=function()end;view.drawText=function()end
 require("src.houseview")(H)
 if H.onlyGrid then return require("tools.grid")(H) end
 if qa then require("src.survey")(H) end
end
function love.quit()if not qa then H.save() end end
function love.resize(w,h) if view then view:resize(w,h) end end
function love.wheelmoved(dx,dy) if B.war then B.warWheel(dx,dy) end end
love.mousereleased=nil;love.mousemoved=nil;love.textinput=nil
-- The painted rooms (art round 5, art/keep5): the citadel, the inner town and the upper floor whole, and the
-- roof, cistern and drill yard. Not the walls or the beacon: the fortress walls keep their own look. Not the
-- drying loft: it is laid out as the game runs (src/home.lua), so the painting cannot match it.
local PAINTED={"citadel","town","upper","roof","cellar","drill"}
function H.paintRooms(v)
 local ok,K=pcall(require,"art.keep5.keep5");if not ok then return end
 local okm,m=pcall(K.configure);if not okm then return end
 local list={}
 for _,k in ipairs(PAINTED) do
  local r=m.layout.rooms[k]
  if r then list[#list+1]={path="art/keep5/rooms/"..k.."/base.png",x=r.origin[1],y=r.origin[2],w=r.size[1],h=r.size[2],name=k} end
 end
 v.paintedRooms=list;v.paintedFor=nil
end
function H.path(tx,ty)
 local g=H.g;local w,p=g.world,g.player
 if not w:inBounds(tx,ty) or not w:isSeen(tx,ty) then return {} end
 local seen={[w:idx(p.x,p.y)]=false};local q={{p.x,p.y}};local j=1
 while q[j] do local b=q[j];j=j+1
  for _,v in ipairs(U.DIRS) do
   local x,y=b[1]+v[1],b[2]+v[2];local i=w:idx(x,y)
   if seen[i]==nil and w:inBounds(x,y) then
    if x==tx and y==ty then
     local route={{x,y}}
     while b and (b[1]~=p.x or b[2]~=p.y) do table.insert(route,1,b);b=seen[w:idx(unpack(b))] end
     return route
    end
    if not H.objects[i] and w:isSeen(x,y) and (w:isFree(p,x,y) or w:terrain(x,y).door=="closed") then
     seen[i]=b;q[#q+1]={x,y}
    end
   end
  end
 end
 return {}
end
function H.ride(d)
 local l=H.level
 if d==1 or d==3 then
  local v=d-2;local dest=l+v
  if l==4 and v==1 or l==5 and v==-1 then dest=4.5 elseif l==4.5 then dest=v==1 and 5 or 4 end
  H.level=math.max(1,math.min(H.maxLift(),dest));H.fx("creak");return
 end
 if l==4.5 and d~=4 or l~=4.5 and d~=2 then return end
 if l==7 and H.r.front>1 then H.toast="That landing is lost.";return end
 local a=D.lift[l] or {148,100};local w,p=H.g.world,H.g.player
 for _,v in ipairs({{0,1},{-1,0},{1,0},{0,-1}}) do
  local x,y=a[1]+v[1],a[2]+v[2]
  if w:isFree(p,x,y) and not H.objects[w:idx(x,y)] then H.level=nil;H.jump(x,y);return end
 end
end
function H.step(dx,dy)
 local g=H.g;local p=g.player;local w=g.world;local x,y=p.x+dx,p.y+dy
 local o=H.objects[w:idx(x,y)]
 if o then return H.use(o) end
 if w:terrainId(x,y)=="door_closed" then H.r.doors=H.r.doors or {};H.r.doors[x..","..y]={x,y};w:setTerrain(x,y,"door_open");w:refresh(p);H.fx("door") end
 if w:isFree(p,x,y) then g:playerMove(dx,dy) else H.queue={} end
end
function love.keypressed(k)
 if B.war then return B.warKey(k) elseif H.r.below then return B.key(k) end
 H.held=nil;H.queue={}
 local t=H.dialog;local d=dirs[k]
 if H.edit then return R.key(k) end
 if H.ledger then return R.ledgerKey(k) end
 if H.keepmap and not t then return H.keepmapView.key(k) end
 if t then
  if k=="return" or k=="space" then H.choose(t.sel)
  elseif k=="escape" and not H.r.await then H.dialog=nil
  elseif tonumber(k) then H.choose(tonumber(k))
  elseif d then t.sel=(t.sel-1+((d==1 or d==4) and -1 or 1))%#t.options+1 end
 elseif H.map then H.map=nil
 elseif H.level then if d then H.ride(d) end
 elseif k=="r" then R.open()
 elseif k=="l" then R.openLedger()
 elseif k=="m" or k=="k" then H.keepmapView.open() -- (the keep map, art round 8)
 elseif k=="p" then H.map=true
 elseif k=="space" or k=="t" then H.use({key="wait"})
 elseif k=="escape" or k=="f1" then H.help()
 elseif d then H.held=k;H.once=d end
end
function H.help()
 H.say("The Great Restoration","Walk with WASD, arrows or clicks. Walk into people and objects to interact. M opens the keep map: every hall, its tier and its next step. P opens the floor plan. Space opens the watch menu and defence report. Esc opens this guide.\n\nWalking costs nothing. R or right-click previews nearby restorations. L opens the ledger of everything you have found. Walking across a restoration is always free. A gold hammer marks a job that takes a watch. Survive ten sieges in 48 days.",{{"Continue"},{"Plan",function()H.map=true end},{"Title",function()H.dialog=nil;K.leave()end},{"Restart",H.restart}})
end
function love.mousepressed(x,y,b)
 if B.war then return B.warClick(x,y,b) elseif H.r.below then return B.click(x,y,b) end
 H.queue={};H.held=nil;H.once=nil
 if H.edit then if b==2 then H.edit=nil elseif not H.click(x,y,b) then R.click(x,y) end;return end
 if H.ledger then if not H.click(x,y,b) and b==2 then H.ledger=nil end;return end
 if H.keepmap and not H.dialog then if not H.click(x,y,b) and b==2 then H.keepmap=nil end;return end
 if H.click(x,y,b) or H.dialog or H.level or H.map then return end
 local x,y=view:toTile(view:toCanvas(x,y))
 if x then if b==2 then R.open(R.near(x,y)) else H.queue=H.path(x,y) end end
end
local acc,scan=0,0
function love.update(dt)
 if B.war then return B.warUpdate(dt) elseif H.r.below then return B.update(dt) end
 H.time=H.time+dt;H.fade=math.max(0,(H.fade or 0)-dt)
 local g=H.g
 if H.edit or H.map or H.dialog or H.level or H.ledger or H.keepmap then return end
 P.update(dt)
 scan=scan-dt;if scan<=0 then scan=.3;R.scan() end
 acc=math.min(.23,acc+dt)
 local step=1/g.G.tick_rate
 while acc>=step do
  acc=acc-step
  if g:canAct() and not H.dialog and not H.level then
   local d=H.once or H.held and love.keyboard.isDown(H.held) and dirs[H.held]
   H.once=nil
   if d then H.step(unpack(U.DIRS[d]))
   elseif #H.queue>0 then
    local a=table.remove(H.queue,1);local dx,dy=a[1]-g.player.x,a[2]-g.player.y
    if math.abs(dx)+math.abs(dy)==1 then H.step(dx,dy) else H.queue={} end
   end
  end
  g:tick();view:consume(H.sound);view:tick()
 end
end
function love.draw()
 if B.war then return B.warDraw() elseif H.r.below then return B.draw() end
 L.clear(.035,.04,.063);view:draw({});H.paint()
end
 load(args or {})
end
return K

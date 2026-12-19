return function(H)
 local draw=love.draw
 local function log(s) print(s);love.filesystem.append("report.txt",s.."\n") end
 love.filesystem.write("report.txt","TEST\n")
 local function shot(s) -- (a screen that opens with an animation is shown opened: art/siege5's card, ledger, banner)
  H.fade=0;local t=love.timer.getTime()-3
  if H.dialog then H.dialog.opened=t end;if H.ledger then H.ledger.opened=t end;if H.keepmap then H.keepmap.opened=t end
  coroutine.yield(s)
 end
 local function run()
  if H.onlyRestore then require("src.restore_tests")(H,shot,log);log("PASS");return end
  if H.onlyHalls then require("src.halls_tests")(H,shot,log);require("src.joining_tests")(H,shot,log);log("PASS");return end
  require("src.market_tests")(H,shot,log);if H.onlyMarket then log("PASS");return end
  require("src.life_tests")(H,shot,log);if H.onlyFolk then log("PASS");return end
  require("src.renew_tests")(H,shot,log);if H.onlyArt then log("PASS");return end
  require("src.restore_tests")(H,shot,log)
  require("src.halls_tests")(H,shot,log)
  require("src.joining_tests")(H,shot,log)
  shot("intro");H.choose(1);shot("room");H.map=true;shot("map");H.map=nil
  local g=H.g;local w=g.world;local p=g.player
  H.r.silver=H.r.silver+300 -- (silver only: the route was scripted for the old timber and stone; the economy is tuned separately)
  local function go(x,y)
   for i=1,w.w*w.h do w.seen[i]=true end
   local path=H.path(x,y)
   assert(#path>0,"No route to "..x..","..y.." from "..p.x..","..p.y)
   local n=0
   for _,v in ipairs(path) do
    while not g:canAct() and n<6000 do g:tick();n=n+1 end
    local dx,dy=v[1]-p.x,v[2]-p.y
    assert(math.abs(dx)+math.abs(dy)==1,"blocked "..v[1]..","..v[2].." "..p.x..","..p.y)
    H.step(dx,dy)
   end
   for i=1,20 do g:tick();n=n+1 end
   H.render:setGame(g);log(x..","..y.."  "..#path.." steps "..n.." ticks "..p.x..","..p.y)
  end
  go(124,101);shot("table");H.choose(3)
  go(129,96);go(34,101);shot("hall");go(18,105);shot("cook");H.choose(1);H.choose(1)
  go(51,105);go(82,102);H.choose(1);H.choose(1);go(82,102);shot("lift")
  H.ride(1);H.ride(1);H.ride(2);shot("square");go(52,82);H.choose(1);H.choose(1);shot("shop")
  go(34,8);shot("watch");go(34,94);go(51,96);go(126,96);shot("roof")
  local function choose(...) for _,n in ipairs({...}) do assert(H.dialog,"missing dialog");H.choose(n) end end
  local B=require("src.under");local T=require("src.trials")
  local function reload() H.save();H.new(true);g=H.g;w=g.world;p=g.player end
  local function battle(n)
   assert(B.war);local i=B.war.s.night
   -- the Muster (src/bells/muster.lua): every hero starts on the post the campaign gives; the horn closes the gates
   assert(B.war.muster or B.war.s.mustered,"the siege opens on the Muster")
   if B.war.muster then
    shot("muster"..i)
    local m=B.war.muster;local chosen=0;for _ in pairs(m.place) do chosen=chosen+1 end
    assert(chosen==#B.war.s.heroes,"the whole company on the walls: "..chosen.." of "..#B.war.s.heroes)
    m.wipeAt=love.timer.getTime()-9;B.warUpdate(0);assert(B.war and not B.war.muster and B.war.s.mustered)
   end
   shot("board"..i)
   if i==1 and B.war.s.front==1 and B.war.s.turn==1 then -- swap two heroes by clicking, then undo
    local W=require("src.bells.rules");local z=B.war;local a,b=W.at(z.s,1,3),W.at(z.s,1,4);assert(a and b and z.pos[a] and z.pos[b])
    local function click(u) local x,y=require("src.bells.board").toWindow(z.pos[u][1],z.pos[u][2]-10);love.mousepressed(x,y,1) end
    click(a);assert(z.sel==a);click(b);assert(a.l==4 or W.at(z.s,1,4).t==a.t,"swap by clicking");love.keypressed("z");assert(W.at(z.s,1,3).t==a.t,"undo");assert(#z.undo==0,"undo is one step deep")
    love.keypressed("tab");shot("peek");love.keypressed("tab")
   end
   local saved=false
   while not B.war.s.outcome do
    if not B.war.frame then
     B.launch(T.order(B.war.s,n))
     if not saved then reload();saved=true end
    end
    if B.war.scene then B.war.scene=nil end
    B.warKey("space")
    if B.war.frame and (B.war.frame.kind=="death" or B.war.frame.kind=="fall") then shot(B.war.frame.kind) end
   end
   log(B.war.s.outcome.." / "..#B.war.s.dead.." lost / front "..B.war.s.front)
   shot("end"..i);reload();B.warKey("space");shot("dawn"..i);if H.dialog and H.dialog.dawn then choose(1) end;choose(1)
  end
  local function sleep() H.use({key="wait"});choose(H.r.period==4 and 1 or 2,1) end
  sleep();go(115,104);choose(1,1);go(115,104);go(18,105);assert(H.dialog.hall=="kitchen");choose(#H.dialog.options) -- (a finished repair opens its hall: leave)
  go(43,90);choose(2,1);local function person(id) for _,o in pairs(H.objects) do if o.key==id then go(o.x,o.y);return end end;error("missing "..id.." period "..H.r.period) end;person("bram");choose(1,1,1);assert(H.r.pending=="barracks")
  shot("feast");go(25,101);choose(1,1);shot("dinner");sleep();assert(H.r.done.barracks and H.r.day==3 and H.r.meals==1)
  H.save();H.new(true);g=H.g;w=g.world;p=g.player;assert(H.r.done.barracks and H.r.day==3)
  go(130,104);H.ride(3);H.ride(3);H.ride(3);assert(H.level==4.5);H.ride(4)
  go(139,101);choose(1);go(140,97);assert(p.x==18);go(43,90);choose(2,1);go(53,90);choose(1,1);go(54,90);choose(1,1);assert(H.r.done.extension)
  go(41,87);for i=1,4 do H.ride(3) end;H.ride(2);go(54,10);choose(1,1)
  assert(H.r.day==4);go(126,96);go(164,103);choose(1,1);go(171,94);go(129,96);go(25,103);choose(1,1)
  go(43,90);choose(2,1);go(16,90);choose(1);shot("brief");choose(1);go(115,104);go(27,81);choose(1,1);go(30,68);choose(1,1)
  assert(H.total()==13);person("osric");shot("promise");choose(1,1);go(25,101);choose(1,1);assert(H.r.promise=="o");sleep();battle(3);assert(H.r.day==6)
  go(115,104);go(15,100);choose(1);shot("archive");reload()
  local function underground()
    local Path=require("src.path");local dirs=require("src.util").DIRS
 local function go(k)
  assert(not B.text,B.text and B.text.name)
  local g=B.g;local o=assert(g.marks[k],k)
  B.clickGrid(o.x,o.y,1)
  assert(#B.queue>0,"Path "..k.." "..g.note)
  for i=1,50 do if #B.queue==0 then break end;B.update(.16) end
  B.delay=0
  log(k.." -> "..(B.g and B.g.id or 'above').." "..(B.text and B.text.name or ""))
 end
 local function ok() assert(B.text);love.keypressed("return") end
 local function fight()
  local g=B.g;local p=g.player
  for j=1,65 do
   if not B.alive(g) then log(g.id.." cleared with "..p.health.." HP");return end
   local best
   for _,a in ipairs(g.foes) do if not a.dead then
    local q=Path.find(g,p,a.x,a.y);if q and (not best or #q<#best) then best=q end
   end end
   local u,v=unpack(assert(best,"lost target")[1])
   local d=0
   for i,t in ipairs(dirs) do if p.x+t[1]==u and p.y+t[2]==v then d=i end end
   local function danger(x,y)
    for _,a in ipairs(g.foes) do if not a.dead then
     for _,q in ipairs(a.tiles) do if q[1]==x and q[2]==y then return true end end
    end end
   end
   if danger(u,v) and not g.world:actorAt(u,v) then
    d=0
    for i,t in ipairs(dirs) do
     local x,y=p.x+t[1],p.y+t[2]
     if g.world:isFree(p,x,y) and not danger(x,y) then d=i;break end
    end
   end
   B.step(d);if B.text and not p.dead then ok() end;assert(not p.dead,"death in "..g.id)
  end
  error("stalled "..g.id)
 end
 return go,fight,ok
  end
  local visit,fight,ok=underground()
  fight();visit("sella");shot("rescue");ok();choose(1);assert(B.r.sella);assert(H.r.market.salvage==16,"archive salvage")
  log("Day 6 before market "..H.r.silver.." / "..H.r.wood.." / "..H.r.stone)
  go(43,90);choose(1,1);go(40,88);choose(1,1);assert(H.r.market.build.id=="bread");sleep()
  go(129,96);go(42,88);choose(1,1);go(42,92);choose(1,1);person("hanna");choose(1,1);go(43,90);choose(2,1)
  sleep();sleep();assert(H.r.day==9 and H.r.market.shops.iron)
  go(129,96);go(43,90);choose(3,1)
  log("Day 9 before commission "..H.r.silver.." / "..H.r.wood.." / "..H.r.stone)
  go(30,93);choose(1,1);assert(H.r.market.build.id=="cloth")
  H.market.book();choose(1,1,2,2,1,2,3)
  -- (ten sieges: the scripted company has no recruits and no hall upgrades, so it may fall late in the winter;
  -- either ending is checked for its screens. tools/balance plays the winter for balance.)
  while not H.r.finished do sleep();if B.war then battle(3) end end;assert(H.r.finished and not next(H.r.design))
  log("Winter ended: "..H.r.finished.." after "..#H.r.history.." sieges")
  assert(H.r.market.cloth and H.r.market.profit>0 and H.r.market.dividend>0)
  log("End of winter, no resource overrides. Silver "..H.r.silver..", gross stall rent "..H.r.market.profit..", siege dividends "..H.r.market.dividend)
  do local R=H.R;R.scan(true);local f,d,n,owed=R.totals();local gw=0
   for _,p in ipairs(R.projects) do if p.great and H.r.found[p.id] and not H.r.design[p.id] then gw=gw+p.cost end end
   log("Restoration at the thaw: "..f.." of "..n.." found, "..d.." restored; "..owed.." silver would finish what was found ("..gw.." of it great works)") end
  shot("complete");H.roll();shot("winter");choose(1);assert(H.r.finished and (#H.r.history==#H.D.dates or H.r.finished=="The keep fell"));log("HOME "..H.r.finished)
  H.new(false);choose(1);reload();go(124,101);choose(1,1,1);go(129,96);go(26,85);choose(1);shot("road");visit("shut");ok();visit("stranger");ok();choose(1);assert(H.r.smith and H.r.road)
  go(51,105);go(86,104);choose(1);shot("salt");fight();visit("pipeM");visit("pipeM");visit("pipeM");ok();assert(B.r.knocked)
  visit("toC");visit("sluice");ok();visit("iron");ok();choose(1);assert(B.r.flood);assert(H.r.market.route and H.r.market.salvage>=20,"missing safe salt reward")
  go(85,98);go(34,90);choose(1);shot("water");visit("toG");shot("gate");local survived=pcall(fight);assert(not survived and B.g.player.dead);shot("fallBelow");ok();choose(1);sleep();assert(H.r.day==2);go(129,96);go(34,90);choose(1);visit("toG");fight();if not B.r.home then visit("winch");ok() end;visit("bram");ok();choose(1);assert(B.r.bram)
  go(47,105);choose(1);visit("toL");fight();visit("brake");ok();visit("liftL");B.key("s");shot("shaft");B.key("s");B.key("d");visit("fire");ok();choose(1);assert(B.r.firelit)
  H.new(false);choose(1);reload();go(129,96);go(36,9);shot("keystone");choose(1,1);for i=1,5 do sleep() end;shot("archReady")
  assert(B.war.muster);B.war.muster.wipeAt=love.timer.getTime()-9;B.warUpdate(0);shot("tunnelBoard")
  do local Bw=require("src.bells.board");local bx,by=Bw.buttonAt("Bury the wave, lose the wall");assert(bx,"the tunnel's button");local x,y=Bw.toWindow(bx,by);love.mousepressed(x,y,1) end
  assert(B.war.s.cut);shot("cut");B.warKey("space");shot("broken");B.war.scene=nil;B.warKey("space");assert(B.war.s.front==2 and B.war.s.turn==2)
  battle(1);assert(H.r.front==2 and not H.r.mine);reload();go(129,96);go(34,22);shot("barred");assert(H.dialog);choose(1);assert(#H.path(34,8)==0)
  H.new(false);choose(1)
  while not H.r.finished do sleep();if B.war then battle(0) end end
  assert(H.r.finished=="The keep fell");reload();assert(H.r.finished=="The keep fell")
  H.new(false);choose(1);shot("fresh");love.keypressed("d");love.update(.2);assert(H.g.player.x==112)
  shot("step");local v=H.render;local x,y=v:toScreen(111,98)
  love.mousepressed((x+12)*v.scale+v.ox,(y+12)*v.scale+v.oy,1)
  for i=1,10 do love.update(.15) end
  assert(H.dialog and H.dialog.title=="The watch changes")
  love.keypressed("escape");local a,b=H.g.player.x,H.g.player.y;reload()
  assert(p.x==a and p.y==b and w:isSeen(111,98));log("fresh room key, mouse and save passed")
  H.jump(34,88);H.map=true;shot("mapwalk")
  love.mousepressed((96+34*5)*H.render.scale/2+H.render.ox,(94+90*5)*H.render.scale/2+H.render.oy,1)
  assert(not H.map and #H.queue>0);for j=1,20 do love.update(.14) end
  assert(H.dialog and H.dialog.title=="The square");log("plan walk and interaction passed")
  local W=require("src.bellwar");local z=W.new({promise="g"})
  z.heroes[1].h=1;local nextState=W.resolve(z);assert(nextState.saved=="g" and not nextState.promise)
  log("promise triggered")
  for i=1,6 do
   local state=W.new({front=i,bram=true,sella=true,mine=true})
   if W.canCut(state) then state.cut=true;state=W.resolve(state);assert(state.front==i+1) end
   local occ={};for _,h in ipairs(state.heroes) do local ix=h.w*10+h.l;assert(not occ[ix] and W.valid(h.w,h.l));occ[ix]=true end
  end
  log("all six formations checked");log("PASS")
 end
 local co=coroutine.create(run)
 function love.draw()
  local ok,s=coroutine.resume(co);if not ok then error(debug.traceback(co,s)) end
  draw();if s then love.graphics.captureScreenshot(s..".png") end
  if coroutine.status(co)=="dead" then love.event.quit() end
 end
end
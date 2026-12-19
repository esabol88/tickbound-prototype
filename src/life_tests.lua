return function(H,shot,log)
 local P=H.life
 local function get(k)
  for _,o in pairs(H.objects) do if o.key==k then return o end end
  error("missing "..k)
 end
 local function use(k) H.dialog=nil;H.use(get(k)) end
 local function wait() love.keypressed("space");H.choose(1);H.choose(1) end
 local function pass() for i=1,75 do love.update(.125) end end
 local function walk(x,y)
  local w,p=H.g.world,H.g.player
  for j=1,w.w*w.h do w.seen[j]=true end
  H.queue=H.path(x,y);assert(#H.queue>0,"no way to "..x..","..y)
  for i=1,250 do love.update(.12);if #H.queue==0 then break end end
  assert(#H.queue==0);for i=1,3 do love.update(.12) end
 end
 H.new(false);H.choose(1)
 walk(129,96);walk(26,101);assert(H.g.player.x==26 and H.g.player.y==101)
 wait();wait();assert(H.r.period==3);shot("evening")
 use("osric");shot("supper");H.dialog=nil
 wait();assert(H.r.period==4)
 log("At night Osric starts at "..get("osric").x..","..get("osric").y)
 assert(P.walking("osric"),"no path to library")
 for i=1,14 do love.update(.125) end
 shot("walking");pass()
 assert(not P.walking("osric") and get("osric").x==19,"failed to arrive")
 walk(19,102);shot("library");walk(19,101);shot("lesson")
 assert(H.dialog.reply and H.dialog.actor=="osric")
 H.choose(1);assert(H.r.life.help.reading);H.choose(1);H.save();H.new(true)
 assert(H.r.life.help.reading and H.r.life.days.reading==1)
 H.r.dead.e=true;H.refresh();assert(not P.actors.old)
 use("osric");shot("loss");local first=H.dialog.body;use("osric");assert(first~=H.dialog.body)
 H.tick("Dawn",true);assert(H.r.life.days.reading==2)
 H.new(false);H.choose(1);H.jump(26,101);wait();wait();wait()
 local function trace()
  local p=H.g.player;local positions={}
  for i=1,75 do
   love.update(.125);local o=get("osric")
   assert(o.x~=p.x or o.y~=p.y)
   if i%3==0 then positions[#positions+1]=o.x..","..o.y end
  end
  log("Path around "..p.x..","..p.y.." "..table.concat(positions," "))
 end
 H.jump(24,100);trace();assert(P.walking("osric"))
 H.jump(24,102);pass();assert(not P.walking("osric"),"blocked doorway not resumed")
 log("PASS evening, walk, physical interaction, help, reload, grief, solo progress")
 H.new(false);H.choose(1)
 for i=1,3 do H.tick("Dawn",true);H.choose(1) end
 H.r.period=4;H.refresh();H.jump(19,102);use("old");assert(P.complete("reading"))
 H.choose(1);walk(16,97);assert(H.g.player.y==81);walk(26,79);assert(H.g.player.y==98)
 log("PASS final clue immediately opens both shelf routes before dawn")
 H.new(false);H.choose(1)
 local r=H.r;local u=H.g.run.under
 for _,key in ipairs({"range","forge","workshop","garden","infirmary","lift","drill_yard"}) do r.done[key]=1 end
 u.sella=true;u.bram=true;r.smith=true
 for n=1,4 do
  r.period=n;H.refresh()
  for _,s in ipairs(P.threads) do if s.watch==n then
   for _,k in ipairs({s.a,s.b}) do
    local w=H.g.world;local o=get(k)
    if s.id=="signals" then H.jump(82,103) elseif s.id=="salve" then H.jump(167,96) else H.jump(34,91) end
    for j=1,w.w*w.h do w.seen[j]=true end
    assert(#H.path(o.x,o.y)>0,"no way to visit "..k)
    H.jump(o.x,o.y+1);use(k)
    assert(H.dialog and H.dialog.reply,k.." missing meeting")
    if k==s.a then shot(s.id) end
    log(k.." at "..o.x..","..o.y.." in "..H.place(o.x,o.y))
   end
  end end
 end
 for i=1,4 do H.tick("Dawn",true);H.choose(1) end
 for _,s in ipairs(P.threads) do assert(P.complete(s.id),s.id) end
 local function reachable(k,x,y)
  local w=H.g.world;H.jump(x,y)
  for i=1,w.w*w.h do w.seen[i]=true end
  local o=get(k);local path=H.path(o.x,o.y)
  assert(#path>0,"No approach to "..k)
  log("Approach to "..k.." in "..#path.." steps")
 end
 for _,key in ipairs({"readNorth","readSouth","outward","ointment","steel","range","yard"}) do reachable(key,34,91) end
 r.done.chapel=5;H.refresh();reachable("readSouth",34,91)
 for front=1,6 do
  r.front=front;H.refresh();reachable("homeward",34,91)
 end
 r.front=1;H.refresh()
 H.jump(16,98);H.step(0,-1);assert(H.g.player.y==81);shot("chapel")
 use("readSouth");assert(H.g.player.y==98)
 use("outward");assert(H.g.player.y==H.g.world.def.walls[r.front]+3)
 use("homeward");assert(H.g.player.y==90)
 u.hp=1;use("ointment");assert(u.hp==6);use("ointment");assert(u.hp==6)
 use("steel");local arm=u.arm;H.choose(1);assert(u.arm~=arm)
 use("chest");H.choose(1);assert(H.level==2);H.level=nil
 use("yard");local silver=r.silver;H.choose(#H.dialog.options-1);H.choose(1);assert(r.silver==silver+6,"the balance sells offcuts")
 r.period=4;H.refresh();reachable("range",34,91);use("range");H.choose(1);assert(r.fed)
 r.dead.e=true;H.refresh();use("book");assert(H.dialog.body:find("Ealhstan"));shot("register")
 H.save();H.new(true);assert(H.r.life.found.bread and H.r.life.found.steel)
 log("PASS seven independent projects, real rewards, persistence")
 -- art round 5: the residents wear their own figures, and by day at their trade play their two work poses
 H.new(false);H.choose(1);r=H.r;r.done.workshop=true;r.done.forge=true;r.done.lift=true;r.period=1;H.refresh()
 local bram=H.life.actors.bram;assert(bram and bram.def.tile=="keep5_bram","Bram wears his own figure")
 assert(bram.workTile=="keep5_bramw" and H.life.actors.hild.workTile and H.life.actors.pell.workTile,"at their trade by day")
 assert(not H.life.actors.garm.workTile,"Garmund has no trade by day")
 H.jump(bram.x-2,bram.y);pass();shot("working")
 r.period=3;H.refresh();assert(not H.life.actors.bram or not H.life.actors.bram.workTile,"no work in the evening")
 log("PASS residents in their own figures; work poses at their trade by day")
 H.new(false)
end

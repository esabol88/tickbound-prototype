local D=require("data.home")
local Game=require("src.game")
local Run=require("src.run")
local F=require("modes.fortress")
local H={D=D,time=0}
local r,g,p,w
local function say(title,body,options)
 H.queue={};H.held=nil;H.dialog={title=title,body=body,options=options or {{"Continue"}},sel=1}
end
H.say=say
function H.choose(i)
 local d=H.dialog;local o=d and d.options[i]
 if o then H.dialog=nil;if o[2] then o[2]() end end
end
local function fx(k) if H.sound then H.sound:play(k,0,.55) end end
H.fx=fx
local function jump(x,y)
 if w:actorAt(x,y) and w:actorAt(x,y)~=p then
  for _,d in ipairs(require("src.util").DIRS) do local a,b=x+d[1],y+d[2];if w:isFree(p,a,b) and not H.objects[w:idx(a,b)] then x,y=a,b;break end end
 end
 w:moveActor(p,x,y);p.dx=x;p.dy=y;p.fx=x;p.fy=y;p.move_fraction=1
 w:refresh(p);H.queue={};H.held=nil;H.fade=.4
 if H.render then H.render:setGame(g) end
end
H.jump=jump
function H.place(x,y)
 if x>133 and x<152 then return "The drying loft" end
 if x>=108 and x<=132 then return x<119 and "Your quarters" or "War room" end
 for _,a in ipairs(w.def.keep_rooms) do if x>=a[2] and y>=a[3] and x<=a[4] and y<=a[5] then return a[1] end end
 for k,t in pairs(w.def.rooms) do local a=t.rect;if x>=a[1] and y>=a[2] and x<=a[3] and y<=a[4] then return w.game.run.D.rooms[k].name end end
 return F.where(g,x,y)
end
function H.refresh()
 for i=#w.actors,1,-1 do local a=w.actors[i];if a~=p then w:remove(a) end end
 for k in pairs(w.def.rooms) do if r.done[k] then g.run.rooms[k]=1 end end
 F.applyRooms(g)
 for _,v in pairs(r.doors or {}) do w:setTerrain(v[1],v[2],"door_open") end
 local function set(x,y,k) w:setTerrain(x,y,k) end
 local function obj(x,y,k,label,id)
  if id then set(x,y,id) end
  H.objects[w:idx(x,y)]={key=k,label=label,x=x,y=y}
 end
 H.objects={}
 for _,a in ipairs(D.stops) do for n=0,1 do obj(a[1]+n,a[2],"go","To "..H.place(a[3],a[4]));H.objects[w:idx(a[1]+n,a[2])].to={a[3],a[4]} end end
 for _,k in ipairs(D.order) do
  local t=D.jobs[k]
  if k~="extension" or r.done.forge then obj(t[1],t[2],k,t[3]) end
 end
 if H.barracks then H.barracks.refresh(w,obj,D.jobs.barracks) end
 for x=123,125 do obj(x,101,"report","War table") end
 for y=97,98 do obj(111,y,"bed","Sleep until dawn") end
 for x=17,19 do obj(x,105,"range","Kitchen range") end
 obj(34,90,"well","Town well")
 obj(43,90,"yard","Supply cart","cart")
 obj(18,100,"book","House register")
 obj(109,101,"chest","Your travelling chest")
 obj(117,97,"flame","Your hearth",r.lit and "brazier" or "cold_hearth")
 obj(115,104,"stair","Back stair",r.done.stair and "stairs_down" or "heap")
 if r.done.stair then set(20,104,"door_open");set(20,105,"floor") end
 obj(21,102,"stair","Back stair",r.done.stair and "stairs_up" or "bookcase_toppled")
 obj(25,103,"bench","West table",r.done.bench and "long_table" or "table_broken")
 if r.done.bench then set(26,104,"floor") end
 for _,x in ipairs({25,43}) do for y=99,103 do if x~=25 or y~=103 then obj(x,y,"meal","Long table") end end end
 for i,t in ipairs(D.lift) do
  if i<=H.maxLift() then
   obj(t[1],t[2],"lift","Great lift",r.done.lift and "stairs_up" or "workbench")
   H.objects[w:idx(t[1],t[2])].level=i
  end
 end
 if r.done.forge then obj(54,90,"extension","Cable drum","workbench") end
 if r.done.range then set(18,105,"oven") end
 if r.done.watchtower then set(54,10,"brazier") end
 obj(164,103,"garden","Roof garden",r.done.garden and "grass" or "crate")
 if r.done.garden then for x=161,167 do set(x,104,r.day>r.done.garden and "weeds" or "grass") end end
 for x=137,149 do for y=96,104 do set(x,y,(x==137 or x==149 or y==96 or y==104) and "wall" or "floor") end end
 for x=138,148,2 do set(x,97,"barrels") end
 obj(148,100,"loft","Lift cage","stairs_down")
 obj(139,101,"dry","Seasoned beams",r.loft and "chest_open" or "crate")
 obj(140,97,"hatch","Laundry chute","stairs_down")
 for _,t in ipairs({{48,97,"rack","weapon_rack"},{41,102,"pillar","pillar"},{24,104,"lamp","brazier"},{43,106,"arms","weapon_rack"}}) do
  obj(t[1],t[2],t[3],r[t[3]] and "Repaired" or "Set right",r[t[3]] and t[4] or nil)
 end
 H.decorate(obj,set);H.life.decorate(obj,set);H.life.begin();H.market.decorate(obj);H.R.decorate(obj);H.halls.decorate(obj,set);H.joining.decorate(obj)
 for _,t in ipairs(D.people) do if H.present(t[1]) then
  local key=t[1];local pos=t[r.period+3]
  -- working: by day, at their trade, a resident plays their two work poses while they stand (art round 5)
  local working=false
  if r.period<=2 then
   working=true
   if key=="hanna" and r.design.herbs and r.period==2 then pos={16,106}
   elseif key=="hal" and r.design.sky then pos={162,97}
   elseif key=="old" and r.design.atlas then pos={19,99}
   elseif key=="bram" and r.pending then pos=D.jobs[r.pending]
   elseif key=="bram" and r.done.workshop then pos={51,82}
   elseif key=="wenna" and r.done.infirmary then pos={17,91}
   elseif key=="hild" and r.done.forge then pos={51,90}
   elseif key=="osric" and r.done.drill_yard and r.front<=5 and r.period==2 then pos={31,69}
   else working=(key=="pell" and r.done.lift) or (key=="rusk" and r.done.garden) or (key=="hanna" and r.done.range and r.period==1) end
  elseif r.period==4 and r.done.barracks and (key=="bram" or key=="osric" or key=="garm") then pos=({bram={13,82},osric={17,83},garm={19,81}})[key] end
  if r.period==4 and r.design.hearth and (key=="garm" or key=="osric") then pos={key=="garm" and 26 or 28,98} end
  if r.period==3 and not r.done.range and key=="hanna" then pos={17,106} end
  pos=H.life.position(key,pos)
  for _,d in ipairs({{0,0},{1,0},{-1,0},{0,1},{0,-1},{1,1},{-1,-1},{2,0},{-2,0},{0,2},{0,-2}}) do
   local x,y=pos[1]+d[1],pos[2]+d[2]
   if w:isFree(p,x,y) and not H.objects[w:idx(x,y)] and w:terrain(x,y).door=="none" then
    local a=g:spawn("hero",x,y);a.def=require("src.util").copy(a.def);a.def.tile=g.D.tiles.keep5 and g.D.tiles.keep5[key] or "resident"..t[3];a.workTile=working and g.D.tiles.keep5work and g.D.tiles.keep5work[key] or nil;a.name=t[2];a.resident=true;H.life.actors[key]=a
    obj(x,y,key,t[2]);break
   end
  end
 end
 end
 if not w:canEnter(p,p.x,p.y) or H.objects[w:idx(p.x,p.y)] then
  for _,d in ipairs(require("src.util").DIRS) do local x,y=p.x+d[1],p.y+d[2];if w:isFree(p,x,y) and not H.objects[w:idx(x,y)] then jump(x,y);break end end
 end
 H.life.arrange();w:refresh(p)
end
function H.save()
 if H.sync then H.sync() end
 for i in pairs(w.seen) do if w.seen[i] then r.chart[i]=true end end
 r.x=p.x;r.y=p.y;r.level=H.level
 assert(love.filesystem.write("keep.lua",g.run:save()))
end
function H.new(load)
 local run=load and love.filesystem.getInfo("keep.lua") and Run.load((love.filesystem.read("keep.lua"))) or Run.new{seed=254}
 r=run.house or {day=1,period=1,done={},wood=5,stone=3,meals=0,visits={}}
 H.r=r;run.house=r;r.chart=r.chart or {}
 g=Game.new{mode="fortress",run=run};H.g=g;p=g.player;w=g.world
 H.init();H.R.init(r);H.life.init();H.market.init();H.halls.init();H.joining.init()
 H.queue={};H.dialog=nil;H.level=r.level;H.map=false;H.once=nil;H.held=nil;H.toast=nil
 for i in pairs(r.chart) do w.seen[i]=true end
 jump(r.x or 111,r.y or 99);H.refresh()
 H.resume()
 H.R.scan(true)
 if not r.x then say("The first frost","The night watch slept on the floor again. Rain has come through the barracks roof and the kitchen range is cold.\n\nThe first siege comes on day five. Go east to the war room and take the far stairs. North of the great hall, look for the coin sign by the supply cart. Wulfstan needs a hand.\n\nOsric slips away after supper. If you’re in the great hall, see where he goes.\n\nM for the plan. Space for orders. R to restore a carpet.",{{"Get up"}}) end
end
function H.total()
 local n=0;for k in pairs(r.design) do n=n+1 end;for k in pairs(r.done) do n=n+1 end;for k in pairs(r.market.shops) do n=n+1 end;return n+(r.market.cloth and 1 or 0)
end
local function tick(note,sleep)
 if r.finished then return H.roll() end
 if (r.period==4 or sleep) and H.tonight() and not r.returning then return H.muster(note) end
 r.returning=nil
 if r.period==4 or sleep then
  r.day=r.day+1;r.period=1;jump(111,99);fx("wake")
  if r.pending then r.done[r.pending]=r.day;note=note.."\nBram finished the "..D.jobs[r.pending][3]:lower()..".";r.pending=nil end
  if r.done.workshop then r.silver=r.silver+6;note=note.."\nBram sold a beam to the masons: 6 silver." end
  H.life.dawn();note=note..H.R.dawn()..H.market.dawn()..H.halls.dawn()..H.joining.dawn()
 else r.period=r.period+1;H.advance=true end
 note=H.changed(note)
 g.run.day=r.day;g.run.watch=r.period-1;H.refresh();H.save()
  say("Day "..r.day.."   /   "..D.hours[r.period],note..(r.period==1 and ("\n\n"..D.days[r.day]) or ""))
end
H.tick=tick
local function work(k,delegate)
 local t=D.jobs[k]
 if r.done[k] then local h=H.halls.ofJob(k);if h and not delegate then return H.halls.open(h.id) end;return say(t[3],D.perks[k] or t[7]) end
 if r.pending==k then return say(t[3],"Bram’s tools are here. He’ll be done by morning.") end
 if r.finished then return H.roll() end
 local price=t.price or 0
 local enough=r.silver>=price
 local opts={}
 if enough then opts[1]={delegate and "Assign until dawn" or "Work one period",function()
  r.silver=r.silver-price;fx("wood")
  if delegate then r.pending=k;H.refresh();H.save();say("Bram","Leave it with me. You’ll see it in the morning.")
  else r.done[k]=r.day;tick(t[7]) end
 end} end
 table.insert(opts,{"Leave it"})
 say(t[3],t[6]..(D.perks[k] and "\n"..D.perks[k] or "").."\n\n"..price.." silver for the materials"..(enough and "" or "\nThe cart east of the well pays for work."),opts)
end
H.work=work
local function dinner()
 if not r.done.range then return say("Empty bowls","Hanna needs a working fire. The kitchen is southwest of the hall.") end
 if r.period~=3 then return say("Long table","Supper at dusk. The captain’s place is on the west side.") end
 if r.finished then return end
 local stories={"Garmund sets out a bowl for a man who died on the road up. Nobody moves it.","Pell draws a line across the table in spilled ale. Four stops down, he taps the other side of the line. Then wipes it away.","Osric laughs so hard he splits his lip. Wenna stitches him up without leaving her seat.","Hanna serves the heel to you. She’s been keeping it under a cloth all day.","Halfway through supper every man rises. You start to stand. They make you sit back down."}
 say("Supper",r.done.bench and (r.guest and "Your guest is waiting." or "Speak to a defender before eating to save them a seat. They can survive one killing blow next siege.") or "Half the men are eating on the steps. The broken table won’t bear any weight.",{{"Stay until night",function()r.meals=r.meals+1;if r.design.choir then r.silver=r.silver+8;H.song() end;r.fed=true;r.promise=r.guest or r.promise;r.guest=nil;tick(H.story(stories[r.meals])..(r.design.choir and "\nThe musicians leave 8 silver for the house." or "")) end},{"Later"}})
end
function H.use(o)
 H.queue={};H.held=nil
 if o.fromSouth and p.y<=o.y then return end
 local k=o.key;fx("ui_pick")
 if k=="clue" and not r.await then return H.R.clue(o) end
 if k=="hall" and o.hall then return H.halls.open(o.hall) end
 if k=="joiner" and o.recruit then return H.joining.open(o.recruit) end
 if H.handle(o) then return end
 if o.to then fx("door");return jump(unpack(o.to)) end
 if k=="lift" and r.done.lift or k=="loft" then H.level=o.level or 4.5;fx("creak");return end
 if k=="lift" and o.level~=5 then return say("A slack cable","The drum is in the cellar. Take the stairs at the southeast end of the hall.") end
 if k=="stair" and r.done.stair then if p.x>100 then jump(21,103) else jump(115,103) end;return end
 if k=="bench" and r.done.bench or k=="meal" then return dinner() end
 if k=="garden" and r.done.garden and r.day>r.done.garden then return say("Rosemary","The old man was up before you. He put a sprig of it on every pillow.") end
 if D.jobs[k] then return work(k) end
 if k=="well" then return say("The square","Barracks and sickroom to the west. Workshop and forge to the east. The road north passes through all six walls.") end
 if k=="dry" then if r.loft then return say("The drying loft","A neat pile of shavings.") end;r.loft=true;r.silver=r.silver+24;H.refresh();return say("The drying loft","Under the folded sheets, four beams of perfectly dry oak. The masons pay 24 silver for them. A chute runs down to the kitchen.") end
 if k=="hatch" then return jump(18,106) end
 if k=="bed" or k=="wait" then
  if r.finished then return H.restart() end
  local options={}
  if r.period<4 and k=="wait" then table.insert(options,{"Next period",function() tick("The shadow of the keep moves across the square.") end}) end
  table.insert(options,{H.tonight() and "Go to battle" or "Sleep",function()tick("The sentries change at dawn.",true)end});table.insert(options,{"Defence report",H.report});table.insert(options,{"Market book",H.market.book});table.insert(options,{"Stay"})
  return say("The watch changes",H.banner().."\n\nWalking and talking take no time. Sleeping ends the day. The last job of a siege day brings the horde.",options)
 end
 if k=="flame" then r.lit=not r.lit;H.refresh();fx("fire");return end
 if k=="chest" then return say("Travelling chest","A dry shirt. A bent spoon. The keys to every door in the place, according to the man who handed them to you.") end
 if k=="book" then return say("The household register",H.total().." improvements made. "..r.meals.." evenings at table.\n\nIn the margin someone has written, ‘No more washing sent by lift. Use the chute.’") end
 if k=="yard" then
  if r.finished then return say("First snow","The road has closed.") end
  return say("The supply cart","One period to unload a wagon. The war table can send a crew for a smaller load while you work.",{{"Haul timber   /   12 silver",function()r.silver=r.silver+12;tick("The beams are in the masons' shed. Twelve silver.")end},{"Haul stone   /   12 silver",function()r.silver=r.silver+12;tick("You unload the ashlar for the masons. Twelve silver.")end},{"Drive to the pass   /   12 silver",function()r.silver=r.silver+12;tick("You drive a load to the pass. Twelve silver for the return journey.")end},{"Later"}})
 end
 if k=="bram" and r.done.workshop and not r.finished then
  if r.pending then return say("Bram","I’ll have the "..D.jobs[r.pending][3].." ready by morning.") end
  local opts={}
  for _,id in ipairs({"barracks","bench","stair","drill_yard","garden","infirmary"}) do if r.day<H.lastDay() and not (id=="drill_yard" and r.front>5) and not r.done[id] and #opts<3 then local job=id;table.insert(opts,{D.jobs[id][3],function()work(job,true)end}) end end
  table.insert(opts,{"Later"})
  return say("Bram",r.day==H.lastDay() and "I can’t finish another job before they get here." or "One job by morning. Just leave me the materials. I’ll cut you another beam every dawn.",opts)
 end
 for _,t in ipairs(D.people) do if t[1]==k then
  local line=t[8]
  if k=="old" and r.design.atlas then line="I found the old scale. Every inch is a day on foot. See here, where the road goes right through the chapel?"
  elseif k=="hal" and r.design.sky then line="You can see their campfires from the roof. There are more behind them. And more behind those."
  elseif k=="hanna" and r.design.choir then line="I taught them that one. They’ll tell you their grandfathers knew it, but I made the last verse up."
  elseif k=="osric" and r.design.king and r.day-r.placed.king>=2 then line="Those two lights are mine. I want them to see that carpet from the door."
  elseif r.done.range and k=="hanna" then line="Supper at dusk. Left-hand table. Don’t make me come looking for you."
  elseif k=="hild" and r.done.forge then line="The drum beside the fire is ready when you are."
  elseif k=="wenna" and r.done.infirmary then line="I had six men asleep in here before the mattresses came."
  elseif k=="osric" and r.done.barracks then line="Dry socks. I’d forgotten how that felt." end
  return say(t[2],line)
 end end
 if not r[k] then return say("Set right","Three silver to restore this fixture. No time passes.",{{r.silver>=3 and "Pay 3 silver" or "Short of silver",function()if r.silver>=3 then r.silver=r.silver-3;r[k]=true;fx("wood");H.refresh();H.save() end end},{"Leave"}}) else H.toast="Still standing." end;H.untilTime=H.time+2
end
function H.restart()say("Start over?","Replace this campaign with a fresh first morning?",{{"New start",function()H.new(false);H.save() end},{"Cancel"}}) end
return H
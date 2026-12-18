return function(H)
local data=require("data.neighbours")
local D=H.D
local people,threads=data.folk,data.stories
local P={threads=threads,people=people,byId={},members={}}
H.life=P
local r,u,l
for _,t in ipairs(D.people) do P.members[t[1]]=t end
for _,s in ipairs(threads) do P.byId[s.id]=s;P.byId[s.a]=s;P.byId[s.b]=s end
local function name(k)return P.members[k][2] end
local function dead(k)return r.dead[D.roster[k]] end
local function partner(k) local s=P.byId[k];return s.a==k and s.b or s.a end
local function count(s)return l.days[s.id] or 0 end
local function complete(id)local s=P.byId[id];return count(s)>=s.goal end
P.complete=complete
local function enabled(id)
 if id=="reading" then return true end
 if id=="casting" then return r.done.workshop and r.done.forge end
 if id=="bread" then return r.smith and r.done.range end
 if id=="salve" then return r.done.garden and r.done.infirmary end
 if id=="relief" then return r.done.drill_yard and r.front<=5 end
 if id=="signals" then return r.done.lift end
 if id=="steel" then return u.sella and u.bram end
end
local function together(s)
 return enabled(s.id) and H.present(s.a) and H.present(s.b) and not (s.id=="casting" and r.pending)
end
function P.init()
 r=H.r;u=H.g.run.under
 r.life=r.life or {days={},help={},grief={},heard={},found={}}
 l=r.life;P.actors={};P.delay=.3;P.cue={}
end
function P.dawn()
 for _,s in ipairs(threads) do
  if enabled(s.id) and not complete(s.id) then
   local n=count(s)
   if not dead(s.a) and not dead(s.b) then
    l.days[s.id]=math.min(s.goal,n+1)
   elseif n>0 and (not dead(s.a) or not dead(s.b)) and r.day%2==0 then
    l.days[s.id]=n+1
   end
  end
 end
end
local function meeting(k)
 local s=P.byId[k]
 return r.period==s.watch and together(s) and (not complete(s.id) or r.day%3~=0 or s.id=="reading")
end
function P.position(k,pos)
 local s=P.byId[k]
 if meeting(k) or (r.period==s.watch and enabled(s.id) and dead(partner(k))) then return s.spots[s.a==k and 1 or 2] end
 if r.period==4 then
  if k=="cuth" and not dead("garm") then return r.done.barracks and {18,82} or {36,98} end
  if k=="archer" and u.bram and not dead("axe") then return {17,81} end
  if k=="hal" and not r.design.sky then return {124,102} end
  if k=="hild" and r.done.workshop then return {50,83} end
  if k=="asta" and r.done.range then return {17,108} end
 end
 if k=="osric" and r.period==1 and r.day>4 and r.design.king then return {32,100} end
 if k=="rusk" and r.period==1 and r.done.garden then return {165,102} end
 return pos
end
local helps={
 reading={"Lend your reading lamp","Look, I can see the little strokes now."},
 casting={"Hold the mould steady","Two more fingers and we’d have had the whole hand. Lift it by the handle."},
 bread={"Lend your cloak for the test","Still warm. You can have your cloak back. Mind the butter."},
 salve={"Let them try it on your palm","It stings while you can smell it. There. Try making a fist."},
 relief={"Run the last stretch","You’ve got it. The short steps, two at a time."},
 signals={"Tap back on the chain","All the way to the chest, clear as a bell."},
 steel={"Turn the grinding wheel","Slower. Slower. There, that’s a fine edge."}
}
function P.talk(o)
 local k=o.key;local s=P.byId[k]
 if not s or not H.dialog then return end
 local d=H.dialog;local f=people[k];local other=partner(k);local i=s.a==k and 1 or 2
 local original=d.body;local service=d.options;local title=d.title;d.actor=k;d.title=name(k)
 local work=({bram="Discuss repairs",hild="Ask about the walls",rusk="Ask about the wounded"})[k]
 if work and (#service>1 or k=="hild" and r.done.forge or k=="bram" and r.pending) and meeting(k) then
  d.options={{work,function() H.say(title,original,service);H.dialog.actor=k end},{"Leave them to it"}}
 end
 if dead(other) then
  d.body=l.grief[k] and f[5] or f[4];l.grief[k]=true
 elseif meeting(k) and not P.walking(k) and not P.walking(other) then
  -- The last conversation can give directions. Make the discovery usable immediately.
  if count(s)==s.goal-1 then l.days[s.id]=s.goal;H.refresh();H.save() end
  local lines=s.talk[math.min(s.goal,count(s)+1)]
  d.actor=s.a;d.body=lines[1];d.reply={s.b,lines[2]}
  if not l.help[s.id] and not complete(s.id) and not r.finished then
   local h=helps[s.id]
   table.insert(d.options,#d.options,{h[1],function()
    l.help[s.id]=true;l.days[s.id]=count(s)+1
    H.fx("wood");H.refresh();H.save()
    H.say(name(k),h[2]..(complete(s.id) and "\n\n"..s.result[i] or ""));H.dialog.actor=k
   end})
  elseif complete(s.id) then
   if l.heard[s.id] then d.actor=k;d.body=s.result[i];d.reply=nil end
   l.heard[s.id]=true
  end
 elseif complete(s.id) and not l.found[s.id] then d.body=s.result[i]
 elseif k=="old" and r.design.folio and r.period==2 then d.body=f[3]
 elseif k=="osric" and (r.period==3 or P.walking(k)) then
  d.body=complete("reading") and "I read the menu to them tonight. Hanna made me leave out the bit about the rat." or "After supper I go to the library. Don’t tell Garmund. He thinks I’m courting someone."
 elseif k=="old" and r.period==1 then d.body="After supper I teach in the library. One student. He’s always the first to arrive."
 elseif k=="hanna" and r.period==1 and not r.smith then d.body=f[2]
 elseif r.period==3 and r.design.choir and k=="hanna" then d.body="Hear that? My mother sang it while she was cutting the bread. They’ve got the last verse wrong."
 elseif (r.period==4 or r.day%3==2) and not enabled(s.id) then d.body=f[3]
 elseif (r.period==2 or r.day%3==1) and not complete(s.id) then d.body=f[2]
 end
 if #d.options>1 and d.body~=original then
  if r.period==3 and r.done.bench and r.done.range and D.roster[k] then
   d.body=d.body.."\n\nShare supper to protect one guest from a killing blow."
  elseif work and d.options==service then d.body=d.body.."\n\n"..original end
 end
 if #d.options>1 and d.options[#d.options][1]=="Continue" then d.options[#d.options][1]="Leave them to it" end
end
function P.decorate(obj,set)
 if complete("reading") then
  obj(16,97,"readNorth","Chalk letters","bookcase")
  obj(26,79,"readSouth","Chalk letters","bookcase")
 end
 if complete("salve") then obj(12,89,"ointment","Clean dressing","keep_books") end
 if complete("steel") then obj(49,97,"steel","Weapons","weapon_rack") end
 if complete("relief") and r.front<=6 then
  obj(31,91,"outward","Relief patrol","weapon_rack")
  obj(32,H.g.world.def.walls[r.front]+3,"homeward","Return patrol","weapon_rack")
 end
end
local function jump(x,y)
 local p,w=H.g.player,H.g.world
 for _,d in ipairs({{0,0},{1,0},{-1,0},{0,1},{0,-1},{1,1}}) do
  local a,b=x+d[1],y+d[2]
  if w:isFree(p,a,b) and not H.objects[w:idx(a,b)] then H.jump(a,b);H.fx("door");return end
 end
 H.say("Occupied","Someone’s on the landing. Try again in a moment.")
end
function P.handle(o)
 local k=o.key
 if k=="book" and complete("reading") and next(r.dead) then
  local names={}
  for _,v in ipairs(D.people) do if dead(v[1]) then names[#names+1]=v[2] end end
  local ink=dead("osric") and "A space the size of a thumb between every letter of Osric’s name." or "Osric has copied the names into the book. You can still see the pencil lines he ruled to keep them straight."
  H.say("The household register",ink.."\n\n"..table.concat(names,"   ·   ").."\n\n"..H.total().." improvements made. "..r.meals.." evenings at table.");return true
 end
 if k=="readNorth" or k=="readSouth" then
  l.found.reading=true
  if k=="readNorth" then jump(26,81) else jump(16,98) end
  return true
 end
 if r.finished then return false end
 if k=="outward" or k=="homeward" then
  l.found.relief=true
  if k=="homeward" then jump(31,90) else jump(34,H.g.world.def.walls[r.front]+3) end
  return true
 end
 if k=="ointment" then
  l.found.salve=true
  if l.bandage==r.day then H.say("A folded cloth","The jar has been washed and put upside down to dry.")
  elseif u.hp>=10 then H.say("A folded cloth","One dressing a day. Come back with a wound from below.")
  else l.bandage=r.day;u.hp=math.min(10,u.hp+5);H.save();H.say("Clean dressing","It smells like the roof after rain.\n\nYou have "..u.hp.." / 10 health for the next expedition.") end
  return true
 end
 if k=="steel" then
  local list={};local names=require("data.underkeep").weapons
  for i,label in ipairs(names) do if i~=u.arm then
   local arm=i
   table.insert(list,{label,function()
    for key,value in pairs(u.weapons) do if value==arm then u.weapons[key]=u.arm;break end end
    u.arm=arm;l.found.steel=true;H.save();H.fx("wood");H.say(label,require("modes.stride").arms[arm][2])
   end})
  end end
  table.insert(list,{"Leave"})
  H.say("The stair tower","You carry the "..names[u.arm]:lower()..". Trade it here before your next descent.",list);return true
 end
 if k=="range" and complete("bread") and r.period==4 and l.soup~=r.day and not r.fed then
  H.say("The late bowl","One covered bowl left for the night watch. Eating here gives the company the supper recovery. There’s no time to invite a guest.",{{"Eat in the kitchen",function()
   l.soup=r.day;l.found.bread=true;r.fed=true;H.save();H.say("Warm bread","Under the pot, a stone still warm enough to hurt.")
  end},{"Leave"}});return true
 end
 if k=="chest" and complete("signals") then
  H.say("A brass pull","You tug it. Three knocks answer from inside the wall.",{{"Call the lift",function()l.found.signals=true;H.level=2;H.fx("creak")end},{"Close"}});return true
 end
 return false
end
function P.cart(d)
 if not complete("casting") or r.finished or l.trade==r.day then return end
 table.insert(d.options,#d.options,{"Use the balance",function()
  local function swap(from,to)
   if r[from]<2 then return H.say("Short weight","You need two "..from..".") end
   l.trade=r.day;l.found.casting=true;r[from]=r[from]-2;r[to]=r[to]+2;H.save();H.say("Even weight","Two "..to.." in your hands. No time lost.")
  end
  H.say("The new balance","One exchange a day. Timber and stone trade at equal weight.",{{"2 timber for 2 stone",function()swap("wood","stone") end},{"2 stone for 2 timber",function()swap("stone","wood") end},{"Cancel"}})
 end})
end
local dirs=require("src.util").DIRS
function P.begin()
 P.prev=P.actors;P.actors={};P.goals={}
end
function P.walking(k) return P.goals[k]~=nil end
local function move(a,x,y,warp)
 local w=H.g.world;local i=w:idx(a.x,a.y);local o=H.objects[i]
 H.objects[i]=nil;o.x=x;o.y=y;H.objects[w:idx(x,y)]=o
 if warp then a.fx=x;a.fy=y;a.dx=x;a.dy=y;a.move_fraction=1
 else
  a.fx=a.x;a.fy=a.y;a.move_fraction=0
  a.facing=x<a.x and 4 or x>a.x and 2 or y<a.y and 1 or 3
 end
 w:moveActor(a,x,y)
end
local function route(a,x,y,goal)
 local w=H.g.world
 local q={{x,y}};local seen={[w:idx(x,y)]=true}
 for i=1,550 do
  local b=q[i];if not b then break end
  for _,d in ipairs(dirs) do
   local xx,yy=b[1]+d[1],b[2]+d[2];local j=w:idx(xx,yy)
   if xx==goal[1] and yy==goal[2] and (w:isFree(a,xx,yy) or a.x==xx and a.y==yy) and (not H.objects[j] or a.x==xx and a.y==yy) then return b[3] or {xx,yy} end
   if not seen[j] and w:inBounds(xx,yy) and not H.objects[j] and (w:isFree(a,xx,yy) or w:terrainId(xx,yy)=="door_closed") then
    seen[j]=true;q[#q+1]={xx,yy,b[3] or {xx,yy}}
   end
  end
 end
end
local function face()
 for _,s in ipairs(threads) do
  local a,b=P.actors[s.a],P.actors[s.b]
  if a and b and meeting(s.a) and not P.walking(s.a) and not P.walking(s.b) then
   a.facing=a.x>b.x and 4 or 2;b.facing=6-a.facing
  end
 end
end
function P.arrange()
 local w,p=H.g.world,H.g.player
 if H.advance then
  for _,s in ipairs(threads) do
   if r.period==s.watch then
    for _,k in ipairs({s.a,s.b}) do
     local a,b=P.actors[k],P.prev[k]
     if a and b and (meeting(k) or dead(partner(k))) then
      local x,y=b.x,b.y;local goal={a.x,a.y}
      if math.abs(p.x-x)+math.abs(p.y-y)<22 and math.abs(a.x-x)+math.abs(a.y-y)<23 and w:isFree(a,x,y) and not H.objects[w:idx(x,y)] and route(a,x,y,goal) then
       move(a,x,y,true);P.goals[k]=goal
      end
     end
    end
   end
  end
 end
 H.advance=nil;P.prev=nil;P.delay=.55;face()
end
local function listen()
 if H.toast and (H.untilTime or 0)>H.time then return end
 local p,w=H.g.player,H.g.world
 for _,s in ipairs(threads) do
  local a=P.actors[s.a];local done=complete(s.id)
  local key=s.id..(done and "done" or "start")
  if a and not P.cue[key] and meeting(s.a) and (not done or not l.found[s.id]) and math.abs(p.x-a.x)+math.abs(p.y-a.y)<=5 and w:isVisible(a.x,a.y) then
   H.toast=name(s.a).."    /    "..data.sounds[s.id][done and 2 or 1]
   P.cue[key]=true;H.untilTime=H.time+4;return
  end
 end
end
function P.update(dt)
 listen()
 if not next(P.goals) or #H.queue>0 then return end
 P.delay=P.delay-dt;if P.delay>0 then return end;P.delay=.27
 local w=H.g.world
 for k,goal in pairs(P.goals) do
  local a=P.actors[k];local d=route(a,a.x,a.y,goal)
  if d then
   local x,y=unpack(d)
   if w:terrainId(x,y)=="door_closed" then
    r.doors=r.doors or {};r.doors[x..","..y]={x,y};w:setTerrain(x,y,"door_open");w:refresh(H.g.player);H.fx("door")
   end
   move(a,x,y)
   if x==goal[1] and y==goal[2] then P.goals[k]=nil;face() end
  elseif math.abs(a.x-goal[1])+math.abs(a.y-goal[2])<=1 then P.goals[k]=nil;face() end
 end
end
function P.art(w,view,art)
 local function draw(x,y,id)
  if not w.occ[w:idx(x,y)] and w:isVisible(x,y) then local a,b=view:toScreen(x,y);art(id,a+4,b+4,.75) end
 end
 if r.period==4 and (P.actors.osric or P.actors.old) then
  draw(18,100,171);if l.help.reading then draw(19,100,179) end
 end
 if complete("reading") then draw(16,97,169);draw(26,79,169) end
 if complete("steel") then draw(49,97,168) end
 if complete("relief") then draw(31,91,167) end
 if complete("salve") then draw(12,89,172) end
end
local base=H.use
function H.use(o)
 if P.handle(o) then H.queue={};H.held=nil;return end
 base(o)
 if people[o.key] then P.talk(o) elseif o.key=="yard" and H.dialog then P.cart(H.dialog) end
end
return P
end

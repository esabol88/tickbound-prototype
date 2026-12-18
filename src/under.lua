local D=require('data.underkeep')
local W=require('src.world')
local U=require('src.util')
local Path=require('src.path')
local M=require('modes.stride')
local B={mode=1}
function B.sfx(k,vol,pitch) if B.sound then B.sound:play(k,0,vol or .7,pitch) end end
B.shaft={"K","G","L","I","F"}
local function state(run)
 run.under=run.under or {hp=10,arm=1,weapons={axe=2,spear=3,sword=1},memory={},bag={},seen={},took={},visited={},turn=0}
 return run.under
end
B.state=state
local function recentre(g,x,y)
 local w,p=g.world,g.player
 if not w:isFree(p,x,y) and w:actorAt(x,y)~=p then
  local distance=999
  for i=1,w.w-2 do for j=1,w.h-2 do
   local d=math.abs(i-x)+math.abs(j-y)
   if d<distance and w:isFree(p,i,j) then distance=d;p.rx=i;p.ry=j end
  end end
  x,y=p.rx,p.ry
 end
 w:moveActor(p,x,y);p.dx=x;p.dy=y;p.fx=x;p.fy=y;p.move_fraction=1
end
B.recentre=recentre
local function message(text,name,options)
 B.text={line=text,name=name or D.rooms[B.g.id][1],options=options or {{"Continue"}},sel=1}
 B.queue={};B.held=nil
end
B.message=message
function B.choose(i)
 local t=B.text;local o=t and t.options[i]
 if o then B.text=nil;if o[2] then o[2]() end end
end
function B.sync()
 if not B.g then return end
 local g,r=B.g,B.r
 local list={}
 for i,a in ipairs(g.foes) do list[i]={a.x,a.y,a.health,a.rest or 0} end
 list.lure=g.lure;list.knocks=g.knocks;list.lastPipe=g.lastPipe
 r.memory[g.id]=list;r.hp=g.player.health;r.turn=g.turn
 r.loc={g.id,g.player.x,g.player.y,g.player.facing};r.shaft=B.level
end
local function alive(g)
 for _,a in ipairs(g.foes) do if not a.dead then return true end end
 return false
end
B.alive=alive
local function fill(g)
 local w=g.world;local r=B.r;g.pool={}
 if g.id=="C" or g.id=="L" then
  local wet=g.id=="C" and not r.flow or g.id=="L" and r.flow
  for x=6,10 do for y=1,9 do
   if (g.id=="C" and y<7) or (g.id=="L" and y~=5 and y>=2) then
    g.pool[w:idx(x,y)]=wet and "wet" or "dry"
    w:setTerrain(x,y,wet and "wall" or "floor")
   end
  end end
 end
end
local function enter(id,x,y,fromSave)
 if B.run and B.run.house and B.run.house.market then
  local m=B.run.house.market;m.expedition=m.expedition or {};m.expedition[id]=true
 end
 local r=B.r;local room=D.rooms[id]
 if not fromSave then
  B.sync()
 end
 local g=M.new(1,r.arm);g.under=true;g.id=id;g.foes={};g.turn=r.turn;g.props={};g.objects={};g.marks={};g.events={};g.kills=0
 local rows={};for i=1,11 do rows[i]=(i==1 or i==11) and string.rep("#",17) or "#...............#" end
 local w=W.new(g,{name=room[1],rows=table.concat(rows,"\n"),legend={["#"]="wall",["."]="floor"},ambient_light=1})
 g.world=w;B.g=g;B.level=nil;B.queue={};B.held=nil;B.pin=nil;B.delay=0;B.arrival=.28
 local p=g.player;p.health=r.hp;p.facing=3
 local function block(x,y,art) w:setTerrain(x,y,"wall");g.props[w:idx(x,y)]=art end
 local function obj(x,y,k,label,to)
  local o={x=x,y=y,key=k,label=label,to=to};g.objects[w:idx(x,y)]=o;w:setTerrain(x,y,"wall");g.marks[k]=o
 end
 fill(g)
 for _,f in ipairs(room[4]) do block(unpack(f)) end
 for _,t in ipairs(room[5]) do
  local k=t[3]
  if D.names[k] and (r[k] or B.run:recruitById(k)) then
   if k=="bram" and r.home then block(t[1],t[2],37) end
  else obj(unpack(t)) end
 end
 for _,s in ipairs(D.links) do
  local i,j
  if s[1]==id then i=1;j=4 elseif s[4]==id then i=4;j=1 end
  if i then
   local dest=s[j];local desc=r.seen[dest] and D.rooms[dest][1] or "Passage"
   if s[7] and not r.gate then desc="Iron grille" end
   obj(s[i+1],s[i+2],"to"..dest,desc,{dest,math.max(1,math.min(15,s[j+1])),math.max(1,math.min(9,s[j+2])),s[7]})
  end
 end
 if B.decorate then B.decorate(g,obj,block) end
 if id=="F" then
  for i=6,10 do for j=1,4 do if j<4 or i~=8 then block(i,j,223) end end end
  if r.flue then obj(14,5,"chimney","Flue ladder") end
 end
 if id=="G" and r.home then obj(5,8,"rest","Watch fire");obj(10,2,"guard","The watch") end
 local old=r.memory[id]
 if old then g.lure=old.lure;g.knocks=old.knocks;g.lastPipe=old.lastPipe end
 for i,f in ipairs(room[3]) do
  local a=old and old[i];local hp=a and a[3] or M.foes[f[1]][3]
  local ax,ay=a and a[1] or f[2],a and a[2] or f[3]
  if hp==0 then g.foes[i]={dead=true,health=0,x=ax,y=ay,k=f[1]}
  else
   if not w:isFree(p,ax,ay) then
    local minDist=math.huge
    local sx,sy=ax,ay
    for u=1,15 do for v=1,9 do
     local dist=math.abs(sx-u)+math.abs(sy-v)
     if dist<minDist and w:isFree(p,u,v) then ax,ay,minDist=u,v,dist end
    end end
   end
   local v=g:spawn(M.foes[f[1]][2],ax,ay,{awake=true});v.k=f[1];v.health=hp;v.rest=a and a[4]>0 and a[4] or nil;v.poise=0;g.foes[i]=v
  end
 end
 w:add(p,-1,-1);recentre(g,x,y);g.note=not r.seen[id] and room[2] or ""
 if id=="L" and r.flow then g.note="The whole bridge is trembling. The wheel is trying to turn." end
 if id=="G" and r.home then g.note="Someone has mended the beds. The room smells of stew." end
 if id=="G" and r.knocked and not r.home then g.note="The chain is swaying. Black handprints go all the way up the wall." end
 r.seen[id]=true;M.forecast(g);B.sync()
end
B.enter=enter
function B.claim()
 local g,r=B.g,B.r
 if g.id=="G" and not alive(g) and r.gate and not r.home then
  r.home=true
  local x,y=g.player.x,g.player.y
  enter("G",x,y,true)
  message("The first man through is carrying a blanket. By the time you get the gate all the way up, two more have come through with a bench.\n\nThe buried gate is part of the keep. Its fire will restore your health.","The watch returns")
 end
end
local function use(o)
 local g,r=B.g,B.r;local k=o.key
 if o.to then
  if o.to[4] and not r.gate then return message("Through the bars you see a chain wound round an oak drum. The handle is on the guardhouse side.","The iron grille") end
  B.sfx("door",.55);return enter(o.to[1],o.to[2],o.to[3])
 end
 if r.weapons[k] then
  local arm=r.weapons[k]
  if arm==r.arm then return message("A weapon like the one in your hand. You leave it where it is.") end
  return message(M.arms[arm][2].." Your "..D.weapons[r.arm]:lower().." will stay on this rack.",D.weapons[arm],{{"Exchange weapons",function()
   r.arm,r.weapons[k]=arm,r.arm;g.arm=arm;g.note=D.weapons[arm].." equipped." end},{"Keep walking"}})
 end
 if k=="sluice" then
  if r.power then return message("The wheel pulls too hard to turn the handle back.") end
  return message(r.flow and "The water runs under the bridge. The well above is bone dry." or "Cut into the rim, a bucket and a wheel. The handle points to the bucket.","The spill wheel",{{r.flow and "Refill the well" or "Feed the wheel",function()
   B.sfx("slosh");r.flow=not r.flow;fill(g);B.pulse=1;g.note=r.flow and "The water sinks. A chain rattles under the square." or "The water climbs the rungs."
  end},{"Leave it"}})
 end
 if k=="winch" then
  if r.gate then return message("The gate is up. Through the arch, the old kitchens.") end
  B.sfx("creak");r.gate=true;g.marks.toK.label="Old kitchens";g.note="The grille rises. A light in the kitchens.";B.pulse=1;B.claim();return
 end
 if k=="brake" then
  if r.power then return message("The cable runs all the way to the kitchens.") end
  if not r.flow then return message("You prise the brake shoe away. Nothing. The riverbed is dry.") end
  B.sfx("heavy");r.power=true;B.pulse=1;return message("The wheel jerks once. Every chain in the room snaps taut. Somewhere overhead, crockery falls and breaks.","The mountain moves")
 end
 if k:sub(1,4)=="lift" then
  if not r.power then return message("An iron cage hangs on a slack chain. A brass plate reads  KITCHENS  ·  GATE  ·  WHEEL  ·  FIRES.","The hoist") end
  for i,v in ipairs(B.shaft) do if v==g.id then B.level=i end end
  B.queue={};B.held=nil;B.sync();return
 end
 if k=="guard" then return message("I used to walk half a day to get here. Now the cook throws a boot if I leave the gate open.","Gate watch") end
 if k:sub(1,4)=="pipe" then
  B.sfx("pipe_knock");B.pulse=1
  local echo=g.marks[({pipeM="pipeS",pipeS="pipeM",pipeG="pipeN",pipeN="pipeG"})[k]] or o
  if alive(g) then g.lure={x=echo.x,y=echo.y,life=7} end
  if alive(g) then g.note="A blow on the pipe. They turn toward the sound." else
   g.knocks=(g.lastPipe==k and g.knocks or 0)+1;g.lastPipe=k
   if g.id=="S" and not r.knocked then
    if g.knocks==3 then
     r.gate=true;r.knocked=true;B.sfx("creak",1,.68)
     return message("On the third knock the chain begins to run. The iron grille in the kitchens rattles up. You can call through the pipes to turn the Horde during battle.\n\nSomething on the other end puts its mouth to the pipe and says, very distinctly, ‘Hurry.’","The speaking pipe")
    end
    if g.knocks==1 then B.sfx("pipe_reply",1);g.note="You knock once. Three sharp knocks answer from the other end."
    else g.note="You knock twice. Something takes hold of a chain." end
    return
   end
   B.sfx("pipe_reply",1);r.calls=(r.calls or 0)+1
   message(r.calls==1 and "You strike the pipe once.\n\nThree knocks answer from below." or g.id=="F" and "You knock. Something knocks back.\n\nThis time it comes from above." or "Through the wall, three knocks. Then the scrape of an iron shoe.","The speaking pipe")
  end
  return
 end
 if k=="key" then r.key=true;r.flue=true;return message("It runs through the floor. You lean your weight on it. The draught below reverses. A ladder drops behind the furnace.","The red rope") end
 if k=="book" then return message("A list of night wages. Fifty-six men to tend the fire. The final column has room for fifty-six marks.\n\nEvery week, the same thumbprint. Once.","The last pay sheet") end
 local text={pot="Someone has scratched a game into the copper. Beneath it, in a child's hand, ‘Knock on the pipes when the dogs come.’",ledger="Four landings were paid for. Five sets of hinges. The fifth was hung on the opposite side.",dial="A child in a bucket goes up. An old man on a wheel goes down.",sign="Run the river under the bridge. Lift the brake on the west bank."}
 message(text[k] or "",o.label)
end
B.use=use
return B

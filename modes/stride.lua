local Game=require("src.game")
local Path=require("src.path")
local dirs=require("src.util").DIRS
local M={id="stride",map="stride"}
M.foes={
 s={"Deserter","host_axeman",4,2,"Cuts the tile in front of him. Then recovers.","people16/ruk",16},
 p={"Turncoat","host_spearman",4,3,"Thrusts through two tiles in a line, even through allies.","people16/corran",16},
 h={"Hound","bog_hound",2,2,"Lunges up to three tiles. Stops at the first body.","beasts16/bog_hound",16},
 a={"Poacher","host_bowman",2,2,"Shoots down a clear row or column. The first body takes the arrow.","people16/dell",16},
 b={"Gaoler","host_axeman",6,4,"Sweeps a wide arc two tiles deep. His blows can kill allies.","roster32/57",32}
}
M.arms={{"Sword","Hit every adjacent foe when you strike."},{"Hammer","Knock foes back to cancel attacks. Blocked targets take 2 extra damage."},{"Spear","Step onto an empty tile to stab one tile farther."}}
M.rooms={
 {"The stair","Let him commit. Step aside, then strike.",{2,4},{{"s",7,4}},{{5,2},{5,6},{8,2},{8,6}}},
 {"The kennels","A hound commits to a straight line.",{3,4},{{"h",8,4},{"p",8,2}},{{6,2},{6,6},{4,1},{4,7}}},
 {"The gallery","A door takes one turn to open. Make them share a line.",{2,4},{{"a",10,4},{"s",7,3},{"h",9,6}},{{4,1},{4,2},{4,3},{4,5},{4,6},{4,7},{8,2},{8,6}},{{4,4}}},
 {"The charcoal pit","The brute will hit his own men. Give him a reason.",{3,5},{{"b",6,5},{"p",3,2},{"s",8,4}},{{5,3},{7,6},{8,2},{2,3},{4,6},{9,5}}},
 {"The narrow gate","Three enemies. Can you leave without a scratch?",{4,4},{{"b",6,4},{"a",4,1},{"p",4,6}},{{3,3},{3,5},{5,2},{6,6},{7,3},{8,5},{2,4},{9,2},{9,6}}}
}
local function face(x,y) return x>0 and 2 or x<0 and 4 or y<0 and 1 or 3 end
local function plan(g,a)
 local w,p=g.world,g.lure or g.player
 local x,y=p.x-a.x,p.y-a.y
 local d=math.abs(x)+math.abs(y)
 local k=a.k
 a.tiles={};a.next=nil
 if a.rest then a.act="Rest "..a.rest;return end
 local line=x==0 or y==0
 local reach=({s=1,p=2,h=3,a=16,b=2})[k]
 local function tile(tx,ty)
  if not w:canEnter(a,tx,ty) then return false end
  a.tiles[#a.tiles+1]={tx,ty};return true
 end
 if (line and d<=reach) or (k=="b" and d<=3 and math.max(math.abs(x),math.abs(y))<=2) then
  a.facing=math.abs(x)>=math.abs(y) and face(x,0) or face(0,y)
  local dx,dy=unpack(dirs[a.facing])
  for i=1,reach do
   local u,v=a.x+i*dx,a.y+i*dy
   if not tile(u,v) then break end
   if k=="b" then tile(u+dy,v-dx);tile(u-dy,v+dx) end
   if (k=="a" or k=="h") and w:actorAt(u,v) and w:actorAt(u,v)~=p then break end
  end
  if #a.tiles>0 then
   for _,t in ipairs(a.tiles) do if t[1]==p.x and t[2]==p.y then a.act=({s="Cut",b="Sweep",p="Thrust",h="Lunge",a="Shoot"})[k];return end end
  end
  a.tiles={}
 end
 local path=Path.find(g,a,p.x,p.y)
 local q=path and path[1]
 a.act="Hold"
 if q and w:isFree(a,q[1],q[2]) then a.next=q;a.facing=face(q[1]-a.x,q[2]-a.y);a.act="Move" end
end
local function forecast(g)
 local seen={}
 for _,a in ipairs(g.foes) do if not a.dead then
  plan(g,a)
  if a.next then local j=g.world:idx(unpack(a.next));if seen[j] then a.next=nil;a.act="Hold" else seen[j]=true end end
 end end
end
M.forecast=forecast
function M.new(n,weapon)
 local g=Game.new{mode="stride",seed=99,data=M.cache}
 M.cache=g.D
 local r=M.rooms[n];g.n=n;g.arm=weapon;g.turn=0;g.foes={};g.events={};g.note=r[2];g.kills=0;g.friendly=0
 local w,p=g.world,g.player
 p.health=10;p.poise=0;p.k="k";p.facing=2
 w:moveActor(p,unpack(r[3]))
 for _,t in ipairs(r[5]) do w:setTerrain(t[1],t[2],"wall") end
 for _,t in ipairs(r[6] or {}) do w:setTerrain(t[1],t[2],"door_closed") end
 for _,t in ipairs(r[4]) do
  local def=M.foes[t[1]];local a=g:spawn(def[2],t[2],t[3],{awake=true});a.k=t[1];a.health=def[3];a.poise=0;g.foes[#g.foes+1]=a
 end
 forecast(g);return g
end
function M.step(g,dir)
 if g.over then return false end
 local w,p=g.world,g.player
 local dx,dy=unpack(dirs[dir] or {0,0})
 local x,y=p.x+dx,p.y+dy
 local door=w:terrainId(x,y)=="door_closed"
 if not door and not w:canEnter(p,x,y) then return false end
 g.turn=g.turn+1;g.events={};g.changed=false;g.note=dir==0 and "You hold your ground." or "You advance."
 local notes={}
 local function name(a) return a==p and "You" or M.foes[a.k][1] end
 local function hurt(a,d,source)
  if not a or a.dead then return end
  a.health=math.max(0,a.health-d)
  g.events[#g.events+1]={a.x,a.y,d};g.changed=true
  if source~=p and a~=p then g.friendly=g.friendly+1 end
  if a.health==0 then
   a.dead=true;w:remove(a)
   if a~=p then g.kills=g.kills+1 end
  end
  notes[#notes+1]=name(source).." > "..name(a).."  -"..d..(a.dead and "  fallen" or "")
 end
 if dir~=0 then
  p.facing=dir
  local target=w:actorAt(x,y)
  if door then w:setTerrain(x,y,"door_open");g.note="The gate opens.";g.changed=true
  elseif target then
   hurt(target,2,p)
   if g.arm==1 then
    for _,v in ipairs(dirs) do local a=w:actorAt(p.x+v[1],p.y+v[2]);if a and a~=target then hurt(a,2,p) end end
   elseif g.arm==2 and not target.dead then
    if w:isFree(target,x+dx,y+dy) then w:moveActor(target,x+dx,y+dy);target.skip=true
    else hurt(target,2,p) end
   end
  else
   w:moveActor(p,x,y)
   if g.arm==3 then hurt(w:actorAt(x+dx,y+dy),2,p) end
  end
 end
 -- Fixed telegraphs. Strikes precede enemy steps. A slain attacker loses its turn.
 for _,a in ipairs(g.foes) do
  if not a.dead and not a.skip and #a.tiles>0 then
   local land
   for _,t in ipairs(a.tiles) do
    local b=w:actorAt(unpack(t))
    if b then hurt(b,M.foes[a.k][4],a);if a.k=="h" or a.k=="a" then break end
    elseif a.k=="h" then land=t end
   end
   if land then w:moveActor(a,unpack(land)) end
   a.rest=({s=2,b=3,p=2,h=1,a=1})[a.k];g.changed=true
  else a.rest=a.rest and a.rest>1 and a.rest-1 or nil end
 end
 for _,a in ipairs(g.foes) do
  if not a.dead and not a.skip and a.next and w:isFree(a,unpack(a.next)) then w:moveActor(a,unpack(a.next)) end
  a.skip=nil
 end
 if g.lure then g.lure.life=g.lure.life-1;if g.lure.life<=0 then g.lure=nil end end
 if #notes>0 then g.note=table.concat(notes,"    ") elseif g.changed and not door then g.note="The blow finds empty air." end
 g.over=p.dead and "Fallen" or not g.under and g.kills==#g.foes and "Clear" or nil
 if not g.over then forecast(g) end
 return true
end
return M

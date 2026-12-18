local B=require('src.under')
local M=require('modes.stride')
local D=require('data.underkeep')
local Path=require('src.path')
local U=require('src.util')
local keys={w=1,up=1,d=2,right=2,s=3,down=3,a=4,left=4,space=0}
function B.ride(d)
 local l=B.level;B.held=nil;B.queue={}
 if d==1 or d==3 then
  B.level=math.max(1,math.min(#B.shaft,l+d-2));B.sfx("creak",.6,d==1 and 1.1 or .8)
 elseif d==(l==4 and 4 or 2) then
  local id=B.shaft[l];local pos=({K={2,5},G={8,8},L={8,2},F={8,8},I={8,8}})[id]
  B.enter(id,pos[1],pos[2])
 end
 B.sync()
end
function B.step(d)
 if B.text then return end
 if B.level then return B.ride(d) end
 local g=B.g;local p=g.player;local w=g.world
 local dx,dy=unpack(U.DIRS[d] or {0,0});local x,y=p.x+dx,p.y+dy
 local o=g.objects[w:idx(x,y)]
 if o then
  B.queue={};B.held=nil;p.facing=d
  if o.key:sub(1,4)=="pipe" and B.alive(g) then
   B.use(o);d=0
  elseif B.alive(g) and (o.key=="brake" or o.key=="winch" or o.key=="axe" or o.key=="spear") then
   g.note="They are too close. Get the room clear first.";return
  else B.use(o);B.sync();return end
 end
 if not o then g.knocks=nil;g.lastPipe=nil end
 local old={}
 for _,a in ipairs(w.actors) do old[a]={a.x,a.y} end
 local ok=M.step(g,d)
 if not ok then
  B.queue={};B.held=nil
  if g.pool[w:idx(x,y)]=="wet" then g.note="Too deep. The current pulls south." end
  return
 end
 if #g.events>0 then
  B.sfx(g.events[1][1]==p.x and g.events[1][2]==p.y and "hurt" or g.arm==2 and "heavy" or "hit")
 elseif o and g.lure then g.note="The far pipe rings. They turn toward it."
 elseif g.changed then B.sfx("miss",.53)
 elseif d~=0 then B.sfx("step",.38) end
 B.delay=.123
 for _,a in ipairs(w.actors) do a.fx,a.fy=unpack(old[a]);a.move_fraction=0 end
 if g.changed or B.alive(g) then B.held=nil end
 for _,a in ipairs(g.foes) do if not a.dead and #a.tiles>0 then B.queue={};B.held=nil end end
 if g.changed or g.over then B.queue={} end
 if p.dead then
  B.message("The flagstones are cold against your cheek. Hands close around your ankles. Somebody is dragging you toward the stairs.","The light goes out",{{"Wake at the keep",function()B.finish("fall")end}})
 else B.sync();B.claim() end
end
function B.clickGrid(x,y,button)
 local g=B.g;local w,p=g.world,g.player;B.held=nil;B.queue={}
 if not w:inBounds(x,y) then return end
 if button==2 then B.pin=w:actorAt(x,y);return end
 if x==p.x and y==p.y then return B.step(0) end
 local o=g.objects[w:idx(x,y)]
 if not o and not w:canEnter(p,x,y) then g.note="You cannot pass there.";return end
 if o and o.key=="well" and not B.r.flow then g.note="The well stair is under water.";return end
 local path=Path.find(g,p,x,y)
 if not path then g.note="No clear path.";return end
 for _,q in ipairs(path) do
  if w:actorAt(unpack(q)) and (q[1]~=x or q[2]~=y) then break end
  B.queue[#B.queue+1]=q
 end
end
function B.key(k)
 B.queue={};B.held=nil
 if B.text then
  if k=="return" or k=="space" then B.choose(B.text.sel)
  elseif k=="up" or k=="w" or k=="down" or k=="s" then B.text.sel=B.text.sel%#B.text.options+1
  elseif k=="escape" then B.choose(#B.text.options)
  elseif tonumber(k) then B.choose(tonumber(k)) end
  return
 end
 if k=="h" then return B.returnHome() end
 if k=="tab" then B.mode=B.mode%3+1;return end
 if k=="escape" or k=="f1" then return B.help() end
 local d=keys[k]
 if d then B.held=d~=0 and k or nil;B.repeatTime=.31;B.step(d) end
end
function B.update(dt)
 B.clock=(B.clock or 0)+dt;B.delay=math.max(0,B.delay-dt);B.arrival=math.max(0,B.arrival-dt);B.pulse=math.max(0,(B.pulse or 0)-dt)
 if B.text or B.level then return end
 local g=B.g;g.frame=math.floor(B.clock*60)
 if B.held then
  B.repeatTime=B.repeatTime-dt
  if not love.keyboard.isDown(B.held) then B.held=nil
  elseif B.repeatTime<=0 then B.repeatTime=.13;B.step(keys[B.held]);return end
 end
 if B.delay<=0 and #B.queue>0 then
  local q=table.remove(B.queue,1)
  for i,v in ipairs(U.DIRS) do if g.player.x+v[1]==q[1] and g.player.y+v[2]==q[2] then B.step(i);break end end
 end
end
return B

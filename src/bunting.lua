-- Decorations are canvas-space only. They never enter terrain or occupancy.
local L=love.graphics
local F={}
local function rect(x,y,w,h,c)
 L.setColor(tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255)
 L.rectangle("fill",math.floor(x+.5),math.floor(y+.5),w,h)
end
function F.draw(c,x,y,n)
 L.push("all");L.translate(math.floor(x),math.floor(y));L.scale(n,n)
 rect(-7,0,15,2,"422525");rect(-7,0,15,1,"d5a160")
 rect(-5,1,11,12,c[2]);rect(-4,1,9,11,c[3])
 for j=0,4 do rect(-5+j,13+j,11-2*j,1,c[2]) end
 for j,line in ipairs(c[5]) do
  for i=1,7 do if line:sub(i,i)=="1" then rect(i-4,j+1,1,1,c[4]) end end
 end
 rect(-4,11,9,1,c[4]);rect(0,17,1,2,"f5c065")
 L.pop()
end
local function wire(view,w,c,l,y,r,night)
 local x,b=view:toScreen(l,y)
 if b<0 or b>380 or x>660 or x+(r-l)*32<0 then return end
 local n=(r-l)*32
 local function height(i) return b-5+math.floor(10*math.sin(i*math.pi/n)) end
 for i=0,n,2 do
  if w:isVisible(l+math.floor(i/32),y) then
   local h=height(i);local a=x+i+16
   rect(a,h,2,1,"773c2c")
   if i%16==0 then
    if i%64==0 then
     if night then
      L.setBlendMode("add")
      for d=1,7 do L.setColor(.98,.58,.14,.05);L.circle("fill",a,h+5,d*2) end
      L.setBlendMode("alpha")
     end
     rect(a-3,h+1,7,8,"563426");rect(a-2,h+2,5,6,"f7ae4a");rect(a-1,h+3,3,4,"fff1ae")
    else
     local tint=i%32==0 and c[4] or c[3]
     for j=0,5 do rect(a-5+j,h+1+j*2,11-2*j,2,tint) end
    end
   end
  end
 end
end
function F.square(c,view,w,r)
 wire(view,w,c,28,87,40,r.period>=3)
 wire(view,w,c,26,98,42,r.period>=3)
 for _,v in ipairs({{28,88},{40,88},{42,88},{42,92},{26,97},{42,97}}) do
  if w:isVisible(v[1],v[2]) then local x,y=view:toScreen(v[1],v[2]);F.draw(c,x+4,y+2,1) end
 end
 for i=r.front,6 do
  local y=w.def.walls[i]
  for _,x in ipairs({32,36}) do
   if w:isVisible(x,y) then local a,b=view:toScreen(x,y);F.draw(c,a+16,b-10,2) end
  end
 end
end
return F

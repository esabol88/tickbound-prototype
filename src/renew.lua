local P=require("data.renew")
local L=love.graphics
local R={projects=P}
local byCell={}
local H,atlas,shader
local swatches={{"Madder","ba4036",.69,.11,.08},{"Woad","538bba",.05,.29,.52},{"Pine","59aa86",.03,.36,.23}}
local materials={inlay={"Brass","Moonstone","Jade"},strip={"Brass","Moonstone","Jade"},rosette={"Brass","Moonstone","Jade"},flowers={"Winter rose","Blue flax","Snowdrop"},shelf={"Chronicles","Surveys","Herbals"},bed={"Madder","Woad","Teal"},rack={"Swords","Armour","Spears"},coffer={"Oak","Gilt","Iron"},store={"Oak casks","Crates","Barrels"},lamp={"Amber","Ice","Verdigris"},
 trophy={"Crossed blades","Round shield","Kite shield"},painting={"In oils","In tempera","In ink"},desk={"Plain oak","Scribe’s desk","Map table"},
 lectern={"Oak","Walnut","Ash"},stool={"Oak","Walnut","Ash"},cauldron={"Iron","Copper","Bronze"},bunk={"Madder","Woad","Pine"},dummy={"Straw","Sacking","Leather"}}
local quads={}
local function art(n,x,y,scale)
 local q=quads[n]
 if not q then q=L.newQuad((n%16)*32,math.floor(n/16)*32,32,32,atlas:getDimensions());quads[n]=q end
 L.draw(atlas,q,x,y,0,scale or 1)
end
local function tint(i)
 local c=swatches[i];L.setColor(c[3],c[4],c[5])
end
local function glow(x,y,i)
 L.setShader();L.setBlendMode("add")
 for j=1,12 do L.setColor(i==1 and 1 or .3,i==3 and .95 or .54,i==2 and 1 or .25,.025);L.circle("fill",x,y,j*4) end
 L.setBlendMode("alpha")
end
local function tile(t,i,x,y,a,b)
 local k=t.kind
 local dx,dy=x-t.x,y-t.y
 local h,w=t.h,t.w
 local row=dy==0 and 0 or dy==h-1 and 2 or 1
 local col=dx==0 and 0 or dx==w-1 and 2 or 1
 L.setColor(1,1,1)
 if k=="rug" or k=="flag" or k=="hanging" or k=="bed" or k=="seat" or k=="gallery" or k=="bunk" then
  L.setShader(shader);local s=swatches[i];shader:send("dye",{s[3],s[4],s[5]})
 end
 if k=="rug" then art(182+row*3+col,a,b)
 elseif k=="hanging" then art(194+dx*2,a,b)
 elseif k=="flag" then art(200,a,b)
 elseif k=="bed" then art(dy==0 and 48 or 49,a,b)
 elseif k=="seat" then art(2,a,b-32);art(18,a,b)
 elseif k=="glass" or k=="gallery" then
  if k=="gallery" and dx%2==0 then art(0,a,b-32);art(16,a,b)
  else
   art(206,a,b);L.setShader();tint(i)
   for c=-1,1 do L.rectangle("fill",a+14+c*5,b+12+math.abs(c)*3,4,13-math.abs(c)*3) end
   L.setColor(1,.87,.54);L.rectangle("fill",a+15,b+14,2,10);L.rectangle("fill",a+10,b+18,12,2)
   glow(a+16,b+18,i)
  end
 elseif k=="lamp" or k=="hearth" then
  if k=="hearth" then art(222,a,b) else art(202,a,b) end
  glow(a+16,b+15,i);L.setColor(1,.9,.54);L.circle("fill",a+16,b+16,1.6+.5*math.sin(H.time*6))
 elseif k=="shelf" then art(212+(i+dx-1)%3,a,b)
 elseif k=="store" then art(({52,55,54})[i],a,b)
 elseif k=="coffer" then art(({55,58,60})[i],a,b)
 elseif k=="rack" then art(({38,40,38})[(i+dx-1)%3+1],a,b)
 elseif k=="trophy" then art(({203,204,203})[i],a,b)
 elseif k=="painting" then art(({33,34,35})[i],a,b)
 elseif k=="desk" then art(({61,62,61})[i],a,b)
 elseif k=="lectern" then art(41,a,b)
 elseif k=="stool" then art(37,a,b)
 elseif k=="cauldron" then art(205,a,b)
 elseif k=="dummy" then art(63,a,b)
 elseif k=="bunk" then art(60,a,b)
 elseif k=="music" then
  art(({201,200,202})[(i+dx-1)%3+1],a,b);art(179,a+6,b+15,.62)
 elseif k=="flowers" or k=="herbs" then
  local v=k=="herbs"
  if v then L.setColor(.6,.39,.21);L.rectangle("fill",a,b+6,32,2) end
  for j=1,7 do
   local x1=a+2+j*3;local y1=b+(v and 8 or 24);local sign=v and 1 or -1;local top=y1+sign*(6+(j*13+dx*3)%10)
   L.setColor(.16,.38,.16);L.rectangle("fill",x1,math.min(y1,top),2,math.abs(y1-top));L.setColor(.5,.64,.19);L.rectangle("fill",x1-2,top-sign*4,5,2)
   tint(i);L.rectangle("fill",x1-1,top-2,4,4);L.setColor(i==1 and 1 or .75,.78,i==1 and .38 or 1);L.rectangle("fill",x1,top-2,2,2)
  end
 else
  local function dot(x1,y1,n) L.rectangle("fill",a+x1,b+y1,n,n) end
  local metals={{.9,.63,.25},{.65,.8,.9},{.43,.82,.6}}
  local function gold(alpha) local m=metals[i];L.setColor(m[1],m[2],m[3],alpha or 1) end
  L.setColor(.07,.05,.09,.24);L.rectangle("fill",a+1,b+1,30,30)
  if k=="strip" then
   L.setColor(.12,.08,.08,.78);L.rectangle("fill",a,b+9,32,14)
   gold(.83);L.rectangle("fill",a,b+9,32,1);L.rectangle("fill",a,b+22,32,1)
   for j=0,31 do
    local z=math.floor(math.sin(j*math.pi/8)*3.8)
    gold(.82);dot(j,15+z,2);gold(.52);dot(j,15-z,1)
   end
  else
   local function diamond(rad)
    for j=-rad,rad do local k1=rad-math.abs(j);dot(16+j,16+k1,1);dot(16+j,16-k1,1) end
   end
   if k=="rosette" or (dx+dy)%2==0 then
    gold(.85);diamond(11);gold(.5);diamond(13)
    for j=0,7 do local c,s=math.cos(j*math.pi/4),math.sin(j*math.pi/4)
     gold(.79);for v=3,7 do dot(15+math.floor(c*v+.5),15+math.floor(s*v+.5),v==5 and 3 or 2) end
    end
    gold(1);dot(15,15,3);tint(i);dot(16,16,1)
   else
    gold(.8);diamond(4);gold(.48);diamond(6)
    for j=0,3 do dot(4+j*8,4,1);dot(4+j*8,28,1);dot(4,4+j*8,1);dot(28,4+j*8,1) end
   end
   gold(.55)
   if dx==0 then L.rectangle("fill",a+1,b,1,32) end
   if dx==w-1 then L.rectangle("fill",a+30,b,1,32) end
   if dy==0 then L.rectangle("fill",a,b+1,32,1) end
   if dy==h-1 then L.rectangle("fill",a,b+30,32,1) end
  end
 end
end
-- The Great Restoration (RESTORATION.md): which projects the captain has found, which are lost with a wall,
-- and what the great works do.
local function needMet(p) return not p.need or H.r.done[p.need] end
function R.lost(p) return p.zone and (H.r.front or 1)>p.zone end
function R.ready(p) return needMet(p) and not R.lost(p) end
function R.found(p) return H.r.found[p.id] end
-- A restoration that is fitted, standing and in a working room.
function R.has(id) local p=P[id];return p and H.r.design[id] and R.ready(p) and true or false end
function R.recovery() return (R.has("stove") and 1 or 0)+(R.has("apothecary") and 2 or 0)+(R.has("cistern") and 1 or 0) end
-- Crews: one, or two with the masons' lodge. The dyer's and the shops' work takes a crew too (src/market.lua).
function R.busy()
 local r=H.r;local list={}
 for _,b in pairs({r.build or false,r.build2 or false,r.market and r.market.build or false}) do if b then list[#list+1]=b end end
 if #list>=(R.has("lodge") and 2 or 1) then table.sort(list,function(a,b)return a.day<b.day end);return list[1] end
end
local function regionOf(p) return P.regions[p.region] end
local function counts(g)
 local f,d,n=0,0,#g.projects
 for _,p in ipairs(g.projects) do if H.r.found[p.id] then f=f+1 end;if H.r.design[p.id] then d=d+1 end end
 return f,d,n
end
R.counts=counts
local function announce(list)
 local p=list[1];local g=regionOf(p);local f,_,n=counts(g)
 local places={};local k=0;for _,v in ipairs(list) do if not places[v.region] then places[v.region]=true;k=k+1 end end
 if #list==1 then R.toast("Found   /   "..p.name.."   ·   "..g.name.." "..f.." of "..n)
 elseif k==1 then R.toast("Found "..#list.." restorations   ·   "..g.name.." "..f.." of "..n)
 else R.toast("Found "..#list.." restorations in "..k.." places   ·   L   Ledger") end
 H.fx("pickup")
end
-- Sight: a project is found the first time one of its tiles is seen (and its room is repaired, and its wall stands).
function R.scan(silent)
 local r=H.r;local w=H.g.world;local new={}
 for _,p in ipairs(P) do
  if not r.found[p.id] and R.ready(p) then
   local ok=false
   if p.find=="sight" then
    for y=p.y,p.y+p.h-1 do for x=p.x,p.x+p.w-1 do if not ok and w:isSeen(x,y) then ok=true end end end
   elseif p.find=="held" then ok=(r.held or 0)>=p.held end
   if ok then r.found[p.id]=r.day;new[#new+1]=p end
  end
 end
 if #new>0 and not silent then announce(new) end
 return new
end
-- Clues: walk into one to find its great work.
function R.decorate(obj)
 for _,p in ipairs(P) do
  if p.clue and not H.r.found[p.id] and R.ready(p) then
   local c=p.clue;obj(c[1],c[2],"clue",c[3]);H.objects[H.g.world:idx(c[1],c[2])].project=p.id
  end
 end
end
local function costText(p,gap)
 gap=gap or "   ·   "
 return p.cost.." silver"..(p.wood>0 and gap..p.wood.." timber" or "")..(p.stone>0 and gap..p.stone.." stone" or "")..(p.nights>0 and gap..p.nights..(p.nights==1 and " night" or " nights") or "")
end
R.costText=costText
function R.clue(o)
 local p=P[o.project];local c=p.clue
 H.r.found[p.id]=H.r.day;H.refresh();H.save();H.fx("pickup")
 H.say(c[4],c[5].."\n\n"..p.name.."   /   "..costText(p).."\n"..(p.effect or p.note or ""),{{"Look at it now",function()R.open(p) end},{"Later"}})
end
local function style(p) return H.edit and H.edit.p==p and H.edit.i or H.r.design[p.id] end
-- Shown on the map and drawn: found or not, a fitted project in a working room on a standing wall.
local function shown(p) return R.ready(p) end
function R.draw(view)
 local w=H.g.world
 L.push("all");L.setShader()
 for _,p in ipairs(P) do
  local i=style(p)
  if i and shown(p) then
   for y=p.y,p.y+p.h-1 do for x=p.x,p.x+p.w-1 do
    if w:isVisible(x,y) or w:isSeen(x,y) then
     local a,b=view:toScreen(x,y)
     if a>-40 and a<650 and b>-48 and b<400 then
      L.setShader();tile(p,i,x,y,a,b)
     end
    end
   end end
  end
 end
 L.setShader()
 local r=H.r
 -- clues: an old sheet of paper, catching the light
 for _,o in pairs(H.objects) do
  if o.key=="clue" and w:isVisible(o.x,o.y) then
   local a,b=view:toScreen(o.x,o.y);local t=H.time*2.2+o.x
   L.setColor(1,1,1);art(169,a+5,b+6+math.sin(t)*1.2,.68)
   L.setBlendMode("add");L.setColor(1,.85,.5,.18+.12*math.sin(t*1.7));L.circle("fill",a+16,b+16,10);L.setBlendMode("alpha")
   local g=(t*.7)%3
   if g<1 then L.setColor(1,.95,.75,math.sin(g*math.pi)*.9);L.rectangle("fill",a+20,b+9,1,5);L.rectangle("fill",a+18,b+11,5,1) end
  end
 end
 L.setColor(1,1,1)
 H.life.art(w,view,art);H.market.art(w,view,art)
 for _,gift in ipairs({{"king",2,32,99,179},{"king",2,36,99,179},{"folio",1,19,101,171},{"atlas",1,21,99,170},{"herbs",2,16,106,52},{"moon",2,125,98,179},{"home",3,115,102,172},{"choir",1,42,97,169},{"snow",2,169,100,179}}) do
  local k,n,x,y,id=unpack(gift)
  if r.placed[k] and r.day-r.placed[k]>=n and w:isVisible(x,y) then
   local a,b=view:toScreen(x,y);art(id,a+5,b+4,.72)
  end
 end
 if r.design.hearth and r.day>(r.placed.hearth or r.day) then
  L.setColor(1,1,1)
  for _,v in ipairs({{26,97,37},{26,98,179}}) do if w:isVisible(v[1],v[2]) then local a,b=view:toScreen(v[1],v[2]);art(v[3],a+4,b+4,.75) end end
 end
 L.pop()
end
function R.setup(home)
 H=home;H.R=R
 for _,p in ipairs(P) do
  for x=p.x,p.x+p.w-1 do for y=p.y,p.y+p.h-1 do local n=x*1000+y;assert(not byCell[n],p.id);byCell[n]=p end end
 end
end
function R.load(view)
 atlas=L.newImage("art/env32/Furnishings.png");atlas:setFilter("nearest","nearest")
 shader=L.newShader([[
 extern vec3 dye;
 vec4 effect(vec4 col,Image tex,vec2 uv,vec2 screen){
  vec4 c=Texel(tex,uv);
  float red=smoothstep(.06,.20,c.r-c.g*1.9);
  float blue=smoothstep(.07,.18,c.b-c.r);
  c.rgb=mix(c.rgb,dye*(max(c.r,c.b)*1.37),max(red,blue));
  return c*col;
 }
 ]])
 view.houseArt=R.draw
end
function R.init(r)
 r.design=r.design or {};r.placed=r.placed or {};r.silver=r.silver or 45;H.edit=nil;H.ledger=nil
 -- (a save from before the Great Restoration: what was fitted was found; what was seen is found, quietly)
 r.found=r.found or {};for k in pairs(r.design) do if P[k] then r.found[k]=r.found[k] or r.placed[k] or r.day end end
 if r.build then r.found[r.build.key]=r.found[r.build.key] or r.day end
end
function R.near(x,y)return byCell[x*1000+y] end
local function anchor(p)
 local a,b=H.g.player.x,H.g.player.y
 local best,dist
 for y=p.y,p.y+p.h-1 do for x=p.x,p.x+p.w-1 do
  local u,v=H.render:toScreen(x,y);u=u*2+32;v=v*2+32
  if u>15 and u<1265 and v>12 and v<699 and H.g.world:isVisible(x,y) then
   local d=math.abs(a-x)+math.abs(b-y)
   if not dist or d<dist then best={u,v};dist=d end
  end
 end end
 return best,dist
end
function R.toast(s)H.toast=s;H.untilTime=H.time+3 end
local function selectProject(p)
 local v=H.r.design[p.id]
 H.edit.p=p;H.edit.i=v or 1;H.edit.message=nil
end
function R.open(p)
 R.scan()
 local list={};local a=math.huge;local near
 for _,v in ipairs(P) do local point,d
  if H.r.found[v.id] and R.ready(v) then point,d=anchor(v) end
  if point then list[#list+1]=v;if d<a then near=v;a=d end end
 end
 if not near then R.toast("Nothing here to restore yet. The ledger (L) lists what you have found.");return end
 H.queue={};H.once=nil;H.held=nil;H.edit={list=list}
 selectProject(p and H.r.found[p.id] and R.ready(p) and anchor(p) and p or near)
end
local function price(p)
 if H.r.design[p.id] then return H.r.market.cloth and 0 or math.ceil(p.cost/3),0,0,0 end
 return p.cost,p.wood,p.stone,p.nights
end
local function check(p)
 local r=H.r
 local s,w,t,d=price(p)
 if r.finished then return "Winter has ended." end
 if r.design[p.id]==H.edit.i then return "Already fitted" end
 if R.lost(p) then return "Lost with the wall" end
 if d>0 and R.busy() then return "Crew busy until day "..R.busy().day end
 if d>0 and r.day+d>30 then return "Too late in winter" end
 if r.silver<s or r.wood<w or r.stone<t then return "Short of materials" end
end
function R.buy()
 local e=H.edit;local p=e.p;local r=H.r
 local s,w,t,d=price(p)
 local problem=check(p)
 if problem then e.message=problem;return end
 r.silver=r.silver-s;r.wood=r.wood-w;r.stone=r.stone-t
 H.edit=nil;H.fx("wood")
 if d>0 then
  local b={key=p.id,day=r.day+d,style=e.i}
  if r.build then r.build2=b else r.build=b end
  H.tick(p.name.." will be ready at dawn on day "..b.day..".")
 else
  r.design[p.id]=e.i;r.placed[p.id]=r.placed[p.id] or r.day;H.save();R.toast(p.name.."   /   "..s.." silver")
 end
end
function R.key(k)
 local e=H.edit
 if k=="escape" or k=="r" then H.edit=nil
 elseif k=="return" or k=="space" then R.buy()
 elseif k=="a" or k=="left" or k=="right" or k=="d" then e.i=(e.i+((k=="a" or k=="left") and 1 or 0))%3+1;e.message=nil
 elseif k=="up" or k=="w" or k=="s" or k=="down" or k=="tab" then
  for j,v in ipairs(e.list) do if e.p==v then selectProject(e.list[(j+((k=="up" or k=="w") and -2 or 0))%#e.list+1]);break end end
 end
end
function R.panel(panel,text,rect,button)
 local e=H.edit;local p=e.p;local r=H.r
 local a=anchor(p)
 if not a then H.edit=nil;return end
 local y=a[2]>385 and 14 or 530
 local gold,mint,grey="ffcc82","8bdfbf","c6c9d4"
 for _,v in ipairs(e.list) do
  local point=anchor(v)
  if point then
   local u,b=unpack(point)
   local c=v==p and gold or r.design[v.id] and mint or grey
   if v==p then
    local x1,y1=H.render:toScreen(v.x,v.y)
    rect(x1*2+1,y1*2+1,v.w*64-2,v.h*64-2,c,1,true)
   end
   if b<y-14 or b>y+190 then
    if v~=p then button(r.design[v.id] and "*" or "+",u-15,b-15,30,30,function()selectProject(v) end,false) end
   end
  end
 end
 panel(15,y,1250,176)
 text(p.name,38,y+12,26,gold,535)
 local s,w,t,d=price(p)
 local cost=s.." silver"..(w>0 and "   ·   "..w.." timber" or "")..(t>0 and "   ·   "..t.." stone" or "")
 text(cost.."   /   "..(d>0 and "1 watch + "..d.." nights" or "Instant"),39,y+54,18,mint,540)
 text(p.great and not r.design[p.id] and ("Great work.   "..p.effect) or p.note or "Decorative work. Change the finish later for a third of the price.",39,y+85,17,p.great and gold or grey,518)
 text("Up / down   Browse      Left / right   Style      Esc   Cancel",39,y+143,16,grey,536)
 text("Preview     /     "..r.silver.." silver     "..r.wood.." timber     "..r.stone.." stone",595,y+16,19,grey,637)
 for i=1,3 do local x=595+(i-1)*213
  button((materials[p.kind] or {})[i] or swatches[i][1],x,y+51,204,44,function()e.i=i;e.message=nil end,e.i==i)
  rect(x+11,y+66,12,12,swatches[i][2]);if r.design[p.id]==i then rect(x+40,y+91,126,2,mint) end
 end
 button("Cancel",595,y+110,204,46,function()H.edit=nil end)
 local issue=check(p)
 button(issue or (d>0 and "Commission" or "Fit").."   /   "..s.." silver    Enter",808,y+110,417,46,R.buy,not issue)
end
function R.click(x,y)
 local a,b=H.render:toTile(H.render:toCanvas(x,y))
 if a then local p=R.near(a,b);if p and H.r.found[p.id] and R.ready(p) and anchor(p) then selectProject(p) end end
end
function R.dawn()
 local r=H.r;local memo=""
 for _,slot in ipairs({"build","build2"}) do
  local b=r[slot]
  if b and r.day>=b.day then
   local k=b.key;r.design[k]=b.style;r.placed[k]=r.day;r.found[k]=r.found[k] or r.day;r[slot]=nil
   memo=memo.."\nFinished   /   "..P[k].name..(P[k].great and ("\n"..P[k].effect) or "")
  end
 end
 if not r.build and r.build2 then r.build=r.build2;r.build2=nil end
 if r.design.hearth then r.wood=r.wood+1 end
 local income=6+(r.design.sky and 4 or 0)
 r.silver=r.silver+income
 return memo.."\nThe steward left "..income.." silver."
end
-- The ledger (L): every region, what has been found there, what is done, and where to look next.
local wings={}
for _,g in ipairs(P.regions) do
 if wings[#wings]~=g.wing then wings[#wings+1]=g.wing end
 local x0,y0,x1,y1=math.huge,math.huge,-math.huge,-math.huge
 for _,p in ipairs(g.projects) do x0=math.min(x0,p.x);y0=math.min(y0,p.y);x1=math.max(x1,p.x+p.w-1);y1=math.max(y1,p.y+p.h-1) end
 g.box={x0-2,y0-2,x1+2,y1+2}
end
local wall={glass=true,flag=true,hanging=true,hearth=true,music=true,gallery=true,herbs=true,trophy=true,painting=true}
R.wall=wall
function R.hint(p)
 local g=regionOf(p)
 if R.lost(p) then return "Lost with wall "..p.zone end
 if p.find=="held" then return p.hint end
 if not needMet(p) then return "Repair the "..H.D.jobs[p.need][3]:lower().." first" end
 if R.has("oldPlans") then
  if p.hint then return p.hint end
  local b=g.box;local cx=(b[1]+b[3])/2;local m=p.x+(p.w-1)/2
  local side=m<cx-2 and "west side" or m>cx+2 and "east side" or "middle"
  return (wall[p.kind] and "On the north wall, " or "On the floor, ")..side
 end
 return p.find=="clue" and "Look for a sign of it" or "Not yet seen"
end
function R.openLedger()
 local p=H.g.player;local sel=1
 for i,g in ipairs(P.regions) do local b=g.box;if p.x>=b[1] and p.x<=b[3] and p.y>=b[2] and p.y<=b[4] then sel=i end end
 H.queue={};H.once=nil;H.held=nil;R.scan();H.ledger={sel=sel}
end
function R.ledgerKey(k)
 local l=H.ledger;local n=#P.regions
 if k=="escape" or k=="l" or k=="return" then H.ledger=nil
 elseif k=="up" or k=="w" then l.sel=(l.sel-2)%n+1
 elseif k=="down" or k=="s" or k=="tab" then l.sel=l.sel%n+1 end
end
function R.totals()
 local f,d,owed=0,0,0
 for _,p in ipairs(P) do
  if H.r.found[p.id] then f=f+1;if not H.r.design[p.id] and R.ready(p) then owed=owed+p.cost end end
  if H.r.design[p.id] then d=d+1 end
 end
 return f,d,#P,owed
end
function R.ledger(panel,text,rect,button)
 local r=H.r;local l=H.ledger;local gold,mint,grey,white,red="ffcc82","8bdfbf","9aa3b4","fff3df","e8826b"
 local v=H.render;local mx,my=love.mouse.getPosition();mx=(mx-v.ox)/(v.scale/2);my=(my-v.oy)/(v.scale/2)
 rect(0,0,1280,720,"05070d",.6)
 panel(40,22,1200,676)
 text("The Great Restoration",70,40,30,gold)
 local f,d,n,owed=R.totals()
 text(f.." of "..n.." found     ·     "..d.." restored     ·     "..owed.." silver to finish what you have found",520,52,17,grey,690,"right")
 local y=98
 for _,wing in ipairs(wings) do
  text(wing:upper(),66,y,13,grey);y=y+17
  for i,g in ipairs(P.regions) do if g.wing==wing then
   local gf,gd,gn=counts(g)
   button("",62,y,352,20,function()l.sel=i end,l.sel==i)
   text(g.name,76,y,16,l.sel==i and gold or (gf>0 and white or grey),220)
   text(gf.." / "..gn,282,y,16,gd==gn and mint or grey,120,"right")
   if gd>0 then rect(66,y+3,3,14,mint,.4+.6*gd/gn) end
   y=y+21
  end end
  y=y+5
 end
 local g=P.regions[l.sel]
 local gf,gd,gn=counts(g)
 text(g.name,444,96,26,gold,500)
 local status=g.wing
 if g.need and not r.done[g.need] then status=status.."     ·     a ruin until the "..H.D.jobs[g.need][3]:lower().." is repaired" end
 if g.zone and R.lost({zone=g.zone}) then status=status.."     ·     behind a fallen wall" end
 text(status,446,134,16,grey,420)
 text(gf.." found     ·     "..gd.." restored     ·     "..(gn-gf).." to find",760,134,16,grey,450,"right")
 local hover
 y=166
 for _,p in ipairs(g.projects) do
  local found,done=r.found[p.id],r.design[p.id]
  local building=(r.build and r.build.key==p.id) and r.build or (r.build2 and r.build2.key==p.id) and r.build2
  local c=R.lost(p) and red or done and mint or building and gold or found and white or grey
  rect(450,y+5,9,9,c,found and 1 or .5,not found)
  if my>=y and my<y+20 and mx>=444 and mx<1210 then hover=p;rect(444,y-1,766,21,"ffffff",.05) end
  if found or R.has("oldPlans") then
   text(p.name..(p.great and "   ·   great work" or ""),470,y,16,p.great and (found and gold or "b89a6e") or (found and white or grey),380)
  else text("Not yet found",470,y,16,grey,380) end
  local st
  if R.lost(p) then st="Lost with wall "..p.zone
  elseif done then st="Restored   ·   "..((materials[p.kind] or {})[done] or swatches[done][1])
  elseif building then st="Ready at dawn, day "..building.day
  elseif found then st=costText(p,"  ·  ")
  else st=R.hint(p) end
  text(st,850,y,15,c,356,"right")
  y=y+21
 end
 rect(444,648,766,1,"485265")
 local p=hover
 if p then
  local show=r.found[p.id] or R.has("oldPlans")
  text(show and (p.great and p.effect or p.note or "Decorative work. Change the finish later for a third of the price.") or "Explore to find it.",446,656,16,p.great and show and gold or grey,766)
 else text("Up / down   Region          Point at a line for more          Esc or L   Close",446,656,16,grey,766) end
 local busy={}
 for _,b in ipairs({r.build or false,r.build2 or false}) do if b then busy[#busy+1]=P[b.key].name.."  ·  day "..b.day end end
 text(#busy>0 and table.concat(busy,"\n") or (R.has("lodge") and "Both crews are idle." or "The crew is idle."),66,646,15,#busy>0 and gold or grey,350)
end
return R

local B=require('src.below_input')
local D=require('data.underkeep')
local L=love.graphics
local M,Path,Render,U,game,view
local img,fonts,quads,buttons={},{},{},{}
local scale,ox,oy=1,0,0
local mode,selected,queue,delay,clock,inspect,auto,record=1,nil,{},0,0,nil,false,{}
local bg="10141e";local cream="f3e8d4";local gold="ffcf84";local grey="b8bfce";local red="ff907b";local mint="90d9c0"
local function tint(h,a) L.setColor(tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255,a or 1) end
local function rect(x,y,w,h,c,a,edge) tint(c,a);L.rectangle(edge and "line" or "fill",x,y,w,h,3,3) end
local function label(s,x,y,f,c,width,align)
 tint(c or cream);L.setFont(fonts[f or 17]);if width then L.printf(s,x,y,width,align or "left") else L.print(s,x,y) end
end
local function tile(path,n,x,y,size,cell,flip)
 cell=cell or 32
 if not img[path] then img[path]=L.newImage("art/"..path..".png");img[path]:setFilter("nearest","nearest") end
 local im=img[path];local cols=im:getWidth()/cell;local key=path..":"..n
 quads[key]=quads[key] or L.newQuad(n%cols*cell,math.floor(n/cols)*cell,cell,cell,im:getDimensions())
 tint("ffffff");L.draw(im,quads[key],x+(flip and size or 0),y,0,(flip and -1 or 1)*size/cell,size/cell)
end
local function xy(x,y)return 24+x*64,54+y*64 end
local function cell(x,y)return math.floor((x-24)/64),math.floor((y-54)/64) end
local function mouse()local x,y=love.mouse.getPosition();return (x-ox)/scale,(y-oy)/scale end
local function button(s,x,y,w,h,fn,on)
 local u,v=mouse();local over=u>=x and u<x+w and v>=y and v<y+h
 rect(x,y,w,h,on and "55371f" or over and "303749" or "1b2230")
 rect(x+.5,y+.5,w-1,h-1,(over or on) and gold or "4c5364",1,true)
 label(s,x,y+(h-21)/2,17,on and gold or cream,w,"center")
 buttons[#buttons+1]={x,y,w,h,fn}
end

M=require('modes.stride');U=require('src.util');Render=require('src.render')
local C48=require("src.chars48")
local function drawUnit(a)
 local p=a.is_player;local def=M.foes[a.k];local cellsize=p and 32 or def[7]
 local file=p and "hero/captain32" or def[6]
 local t={file,0,0,size=cellsize,layout=a.k=="b" and "roster" or nil}
 local f=1-delay/.125
 a.move_fraction=(a.fx==a.x and a.fy==a.y) and 1 or f
 local frame,flip=view:heroTile(t,a)
 local x,y=xy(U.lerp(a.fx,a.x,f),U.lerp(a.fy,a.y,f));x,y=math.floor(x),math.floor(y)
 tint("090913",.7);L.ellipse("fill",x+32,y+52,26,9)
 local ready=not p and #a.tiles>0 and not game.over
 tint(p and mint or ready and gold or a.rest and grey or red);L.setLineWidth(2);L.ellipse("line",x+32,y+52,25,9);L.setLineWidth(1)
 local size=a.k=="b" and 78 or a.k=="h" and 52 or 62
 if p and C48.has("Captain") then -- the 04G captain, at his own pixels (no scale of 62 to 48)
  local side=(a.facing==1 and "up") or (a.facing==2 and "right") or (a.facing==4 and "left") or "down"
  tint("ffffff");C48.walk("Captain",side,a.move_fraction<1 and 1-math.min(1,delay/.125) or nil,x+32,y+54,1)
 else tile(file,frame[3]*(t.layout and 6 or 7)+frame[2],x+32-size/2,y+54-size,size,cellsize,flip)
 end
 if not p then
  local top=y+(a.k=="b" and -18 or -5)
  rect(x+10,top,44,7,"100f1b");rect(x+12,top+2,40*a.health/def[3],3,red)
  if ready or a.rest then
   local s=ready and "!" or tostring(a.rest)
   rect(x+47,top,17,19,ready and "7f3023" or "20293c");label(s,x+47,top,15,ready and gold or grey,17,"center")
  end
 end
end

local F="env32/Furnishings";local T="env32/World";local tileNames={I="Landing",K="Kitchen",G="Gate",L="Wheel",F="Fires"}
local function init()
 L.setDefaultFilter("nearest","nearest")
 for _,f in ipairs({15,17,19,22,27,33}) do
  fonts[f]=L.newFont("art/fonts/"..(f>=27 and "Cinzel-Bold" or "AtkinsonHyperlegible-Bold")..".ttf",f)
  fonts[f]:setFilter("linear","linear")
 end
 local data=love.image.newImageData(128,128)
 data:mapPixel(function(x,y)local t=math.max(0,1-math.sqrt((x-64)^2+(y-64)^2)/64);return 1,1,1,t*t end)
 img.glow=L.newImage(data);img.glow:setFilter("linear","linear")
end
local function glow(x,y,s,c,a)
 L.setBlendMode("add");tint(c,a);L.draw(img.glow,x-s,y-s,0,s/64);L.setBlendMode("alpha")
end
local function light(x,y)
 tile(T,0,x,y-51,64);tile(T,16,x,y+13,64)
end
local function pin(x,y,text,col)
 local w=fonts[17]:getWidth(text)+22;local u=math.min(1104-w,math.max(28,x+32-w/2));local v=math.max(57,y-20)
 rect(u,v,w,24,"0c101b",.95);rect(u,v,w,24,"836637",.85,true);label(text,u,v+1,17,col or gold,w,"center")
end
local function tag(o)
 local r=B.r
 if r.weapons[o.key] then return D.weapons[r.weapons[o.key]] end
 return o.label
end
local function object(o)
 local x,y=xy(o.x,o.y);local k=o.key;local r=B.r
 if k:sub(1,4)=="wall" then
  local i=tonumber(k:sub(5));local lost=r.result and r.result.front>i
  tile(T,lost and 93 or 82,x,y,64);rect(x+13,y+11,38,34,lost and "53222b" or "171826",.9)
  label(lost and "X" or tostring(i),x,y+14,22,lost and red or gold,64,"center")
 elseif k:sub(1,3)=="man" then
  local t=k:sub(4);local dead=false
  if r.result then for _,a in ipairs(r.result.dead) do if a==t then dead=true end end end
  if dead then tile(F,37,x,y,64)
  else tile("people16/"..({g="aldo",o="tam",k="hesk",d="hanna",m="bram",c="mirel",e="hild",f="sella"})[t],0,x,y-6,64,16) end
 elseif k=="table" then tile(F,216,x,y,64);tile(F,41,x,y-15,64)
 elseif k=="stranger" then tile("people16/host_spearman",0,x,y,64,16)
 elseif k=="heat" then tile(T,139,x,y,64)
 elseif k=="rope" or k=="shut" then tile(F,77,x,y,64)
 elseif k=="inside" then tile(T,81,x,y,64);glow(x+26,y+22,99,gold,.54)
 elseif k=="west" or k=="east" or k=="south" or k=="shortcut" or k=="back" or k=="climb" then tile(T,93,x,y,64)
 elseif o.to then
  if o.to[4] and not r.gate then tile(T,82,x,y,64) else
   rect(x,y,64,64,"080915");tile(T,93,x,y,64)
   local dx,dy=o.x==0 and -1 or o.x==16 and 1 or 0,o.y==0 and -1 or o.y==10 and 1 or 0
   local u,v=x+32,y+32
   tint(gold);L.polygon("fill",u+dx*12,v+dy*12,u-6*dx+dy*10,v-6*dy+dx*10,u-6*dx-dy*10,v-6*dy-dx*10)
  end
 elseif k=="bram" or k=="sella" then tile("people16/"..k,0,x,y-5,64,16)
 elseif k=="guard" then tile("roster/57",0,x,y-5,64)
 elseif k=="rest" then tile(T,139,x,y,64)
 elseif k=="chimney" then tile(T,93,x,y,64);glow(x+32,y+16,82,gold,.7)
 elseif k=="well" then tile(T,92,x,y,64)
 elseif k:sub(1,4)=="lift" then
  rect(x,y-16,64,80,"0a0b11");tile(T,94,x,y,64)
  for n=0,5 do rect(x+5+n*10,y-13,3,56,"7a6554") end
  rect(x+2,y-14,60,5,"c2a76d")
  if r.power then glow(x+32,y+26,93,"95faf1",.52) end
 elseif k=="sluice" or k=="brake" or k=="winch" then
  tile(F,77,x,y,64);tint("f6cf86");L.setLineWidth(4);L.circle("line",x+32,y+31,19);L.line(x+13,y+31,x+51,y+31);L.line(x+32,y+12,x+32,y+50);L.setLineWidth(1)
 elseif k=="fire" then
  for i=-2,2 do tile(T,102,x+i*64,y-64,64);tile(T,104+i%2,x+i*64,y,64);glow(x+i*64+32,y+2,212,"ff7423",.58) end
 elseif k=="wood" then tile(T,141,x,y,64)
 elseif k:sub(1,4)=="pipe" then
  rect(x+17,y,26,58,"754032");rect(x+21,y,14,58,"cb7242");rect(x+22,y,6,58,"e0904a")
  for _,j in ipairs({4,44}) do rect(x+10,y+j,39,8,"f7b868") end
  tint("ffba6c");L.circle("fill",x+31,y+28,15);tint("34121b");L.circle("fill",x+31,y+28,10)
 elseif r.weapons[k] then tile(F,37,x,y,64);tile(T,({109,110,108})[r.weapons[k]],x,y-20,64)
 elseif k=="cellar" then tile(T,81,x,y,64)
 elseif D.loot[k] then tile(F,r.took[k] and 221 or 220,x,y,64)
 else tile(F,({hearth=(r.firelit or r.flue) and 222 or 223,library=212,pot=205,ledger=41,dial=67,sign=68,book=41,key=201})[k] or 37,x,y,64) end
end
local function room()
 local g,r=game,B.r;local w=g.world;local t=B.clock or 0
 local cold=g.id=="C" or g.id=="L"
 local mx,my=mouse();local tx,ty=cell(mx,my)
 local h=w:actorAt(tx,ty)
 inspect=h and not h.is_player and h or B.pin
 if inspect and (inspect.dead or inspect.is_player) then inspect=nil end
 local hover=w:inBounds(tx,ty) and g.objects[w:idx(tx,ty)]
 for y=0,10 do for x=0,16 do
  local u,v=xy(x,y);local j=w:idx(x,y);local seed=(x*17+y*29+x*y*3)%47
  if x==0 or x==16 or y==0 or y==10 then
   tile("env32/Walls",((y==0 or y==10) and 10 or 5)+16*(seed%8),u,v,64)
   rect(u,v,64,64,"050718",.31)
  elseif g.pool[j]=="wet" then
   tile(T,66,u,v,64);rect(u,v,64,64,"092341",.42)
   for n=1,3 do local k=(n*17+seed+t*19)%62;rect(u+(seed*n)%41,v+k,13,1,"a3fffc",.4) end
  else
   tile("env32/Flagstones",seed%16,u,v,64)
   if seed%8==0 then tile("env32/Weathering",8+seed%6,u,v,64) end
   rect(u,v,64,64,cold and "0b233b" or "190f20",.35)
   if g.pool[j]=="dry" then rect(u,v,64,64,"191725",.54) end
   if g.id=="L" and y==5 and x>=6 and x<=10 then
    for i=0,3 do rect(u+i*16,v,15,64,i%2==1 and "755039" or "865e41") end
    for _,dy in ipairs({6,52}) do rect(u,v+dy,64,5,"302633");rect(u+10,v+dy,4,4,gold) end
   end
   if (g.id=="A" or g.id=="T") and x>5 and x<11 then tile(F,x==6 and 185 or x==10 and 187 or 186,u,v,64);rect(u,v,64,64,"191527",.53) end
   if g.id=="S" and (y==5 or x==8) then for i=1,12 do rect(u+(i*13+seed)%61,v+(i*31*seed)%61,3,2,"cdcfc8",.36) end end
   if g.id=="F" and y<=4 and x>=6 and x<=10 then rect(u,v,64,64,"261626",.8) end
  end
 end end
 for j,n in pairs(g.props) do local u,v=xy((j-1)%17,math.floor((j-1)/17))
  rect(u+6,v+38,55,29,"0a0713",.5)
  if n==0 then tile(F,0,u,v-50,64);tile(F,16,u,v+14,64) else tile(F,n,u,v,64) end
 end
 for _,o in pairs(g.objects) do object(o) end
 if g.id=="L" then
  local x,y=xy(8,3);x=x+32;y=y+20
  L.push();L.translate(x,y);if r.power then L.rotate(.45*t) end
  for _,z in ipairs({{18,"2c191a"},{10,"a16f40"},{3,"e6a662"}}) do
   tint(z[2]);L.setLineWidth(z[1]);L.circle("line",0,0,72);for i=1,4 do L.rotate(math.pi/4);L.line(-82,0,82,0) end
  end
  tint("4a3941");L.circle("fill",0,0,20);tint(gold);L.circle("line",0,0,18);L.setLineWidth(1);L.pop()
 end
 rect(24,54,1088,704,"070d1e",.25)
 for _,xx in ipairs({0,16}) do for _,yy in ipairs({2,8}) do local x,y=xy(xx,yy);light(x,y);glow(x+32,y+2,227+8*math.sin(t*6+yy+xx),cold and "f99442" or "ff952c",.53) end end
 for _,o in pairs(g.objects) do if not o.to then local x,y=xy(o.x,o.y);glow(x+32,y+24,95,"ffbe5a",.18) end end
 if g.lure and B.alive(g) then
  local a,b=xy(g.lure.x,g.lure.y)
  for i=1,2 do local z=(t*1.3+i*.5)%1;tint(gold,1-z);L.circle("line",a+32,b+30,19+z*45) end
 end
 local px,py=xy(g.player.x,g.player.y);glow(px+32,py+26,231,"ffcb8f",.22)
 if B.pulse and B.pulse>0 then glow(px+32,py+30,380*(1-B.pulse),"ffe2ae",B.pulse*.24) end
 for _,a in ipairs(g.foes) do if not a.dead then
  if B.mode==1 or B.mode==2 and inspect==a then
   for _,q in ipairs(a.tiles) do local x,y=xy(unpack(q));rect(x+2,y+2,60,60,"cf4024",.36);rect(x+3,y+3,58,58,red,.9,true) end
  end
  if inspect==a and a.next then local u,v=xy(unpack(a.next));rect(u+17,v+17,30,30,gold,.9,true) end
 end end
 if w:inBounds(tx,ty) and (hover or w:canEnter(g.player,tx,ty)) then local x,y=xy(tx,ty);rect(x+2,y+2,60,60,cream,.55,true) end
 for _,q in ipairs(B.queue) do local u,v=xy(unpack(q));rect(u+30,v+30,5,5,gold) end
 for _,a in ipairs(w.actors) do drawUnit(a) end
 for _,o in pairs(g.objects) do
  local x,y=xy(o.x,o.y);local near=math.abs(g.player.x-o.x)+math.abs(g.player.y-o.y)<=1
  if (g.id=="T" and (o.key=="table" or o.key=="west" or o.key=="east" or o.key=="south" or o.key=="inside" or o.key=="shortcut")) or near or hover==o or o.key=="bram" or o.key=="sella" or (o.to and o.to[4] and not r.gate) or D.top[o.key] or (o.key=="liftK" and r.power) then
   pin(x,o.y==0 and y+25 or y,tag(o),near and cream or gold)
  elseif o.key:sub(1,4)~="wall" and not o.to and not r.took[o.key] then
   local z=y+6+math.sin(t*2+o.x)*2;tint(gold,.8);L.polygon("fill",x+32,z-5,x+35,z,x+32,z+5,x+29,z)
  end
 end
 if delay>0 then for _,q in ipairs(g.events) do local x,y=xy(q[1],q[2]);rect(x,y,64,64,"ffae79",delay*2) end end
end
local function shaft()
 local t=B.clock or 0
 for i=0,16 do for j=0,10 do local x,y=xy(i,j);tile("env32/Walls",10+16*((i*j+3*i+j)%8),x,y,64);rect(x,y,64,64,"060916",.74) end end
 rect(440,54,256,704,"050710")
 for _,x in ipairs({454,472,662,680}) do for i=0,43 do rect(x,54+i*16,8,13,"6f5e51");rect(x+3,56+i*16,3,10,"17131d") end end
 for i,k in ipairs(B.shaft) do
  local y=85+(i-1)*132
  local left=i==4
  local x=left and 312 or 696
  if not left or B.r.seen.I then
   rect(x,y,128,76,"151623");tile(T,81,x+32,y+3,64)
   label(tileNames[k] or "?",left and 145 or 845,y+27,19,i==B.level and gold or grey,150,left and "right" or "left")
  else
   rect(394,y+8,46,65,"060911");rect(396,y+60,44,2,gold,.56)
   glow(410,y+62,70,"fa9433",.4)
  end
  if i==B.level then
   rect(442,y+68,252,14,"bf884e");rect(442,y+78,252,9,"583826")
   glow(565,y+25,245,"ff9f41",.4);if C48.has("Captain") then tint("ffffff");C48.walk("Captain","down",nil,569,y+67,2) else tile("hero/captain32",14,531,y-7,76) end
   if not left or B.r.seen.I then button("Step off",left and 300 or 698,y+14,128,47,function()B.ride(left and 4 or 2)end,true) end
  end
 end
 button("Up   W",180,170,128,42,function()B.ride(1)end)
 button("Down   S",180,236,128,42,function()B.ride(3)end)
end
local function hud()
 local r,g,p=B.r,game,game.player
 label("SCYLD",25,7,27,gold);label("THE UNDERKEEP",157,16,17,grey)
 label(B.level and "The cage" or D.rooms[g.id][1],338,9,27,cream,500,"center")
 label("Day "..B.run.day.."    /    One watch below",820,16,17,gold,291,"right")
 rect(1128,54,196,704,"191f2d");rect(1128,54,196,704,"453d40",1,true)
 label(B.run.hero and B.run.hero.name or "Wulf",1143,70,22,cream,162)
 label(p.health.." / 10 HP",1143,110,19,mint)
 for i=1,10 do rect(1143+(i-1)*16,142,14,7,i<=p.health and mint or "3a3f50") end
 label(D.weapons[g.arm].."   /   2 damage",1143,174,17,gold)
 label(M.arms[g.arm][2],1143,203,15,grey,166)
 rect(1143,293,164,1,"48404b")
 if inspect and not B.level then
  local d=M.foes[inspect.k];label(d[1],1143,316,19,gold)
  label(inspect.health.." HP  /  "..d[4].." damage",1143,347,17,cream)
  label("Next   "..inspect.act,1143,386,17,#inspect.tiles>0 and red or mint)
  label(d[5],1143,421,17,grey,165)
 else
  label("Expedition",1143,316,19,gold)
  local list={r.prize or "Find one prize or bring someone home."}
  label(#list>0 and table.concat(list,"\n") or "None yet",1143,350,17,cream,167)
  label(B.level and "Use up and down to move. Walk sideways to step off." or B.alive(g) and "Hover over a foe. An exclamation means it strikes after your move." or "Bump to interact. A gold glint marks something to try.",1143,430,17,grey,165)
 end
 if not B.level and not B.alive(g) then button(g.id=="T" and "War table    H" or "Return    H",1142,581,168,42,B.returnHome)
 elseif not B.level then button("Wait    Space",1142,581,168,42,function() B.key("space") end)
 button(({"All threats","Inspect only","Cues only"})[B.mode],1142,634,168,42,function()B.key("tab")end)
 end
 button("Help    Esc",1142,687,168,42,B.help)
 label(B.level and "The ropes hum in the shaft." or g.note~="" and g.note or "Walk with WASD, arrows or a click. Bump to attack.",25,770,17,cream,1290)
end
local function dialog(t)
 buttons={};rect(0,0,1344,806,"020615",.61)
 local _,lines=fonts[19]:getWrap(t.line,620)
 local h=172+#lines*24;local y=403-h/2
 rect(330,y,684,h,"171c2a");rect(330,y,684,h,"b68a53",1,true);rect(335,y+5,674,h-10,"584838",1,true)
 label(t.name,362,y+22,27,gold);label(t.line,362,y+75,19,cream,620)
 local width=610/#t.options
 for i,o in ipairs(t.options) do button(o[1],364+(i-1)*(width+6),y+h-69,width,44,function()if B.text==t then B.choose(i) end end,t.sel==i) end
end
function B.draw()
 if not fonts[17] then init() end
 game=B.g;view=setmetatable({game=game},Render);delay=B.delay
 local width,height=L.getDimensions();scale=math.min(width/1344,height/806);ox=(width-1344*scale)/2;oy=(height-806*scale)/2
 L.push("all");L.origin();L.setCanvas();L.setShader();L.setScissor();L.clear(.035,.045,.066);L.translate(ox,oy);L.scale(scale)
 buttons={};rect(0,0,1344,806,bg)
 if B.level then shaft() else room() end
 hud()
 if B.text then dialog(B.text) end
 L.pop()
end
function B.click(x,y,b)
 x,y=(x-ox)/scale,(y-oy)/scale
 for _,v in ipairs(buttons) do if x>=v[1] and x<v[1]+v[3] and y>=v[2] and y<v[2]+v[4] then buttons={};v[5]();return end end
 if B.text then return end
 if B.level then
  if x>295 and x<825 and math.abs(y-(121+(B.level-1)*132))<54 then B.ride(x<440 and 4 or 2) end
  return
 end
 local tx,ty=cell(x,y);B.clickGrid(tx,ty,b)
end
return B

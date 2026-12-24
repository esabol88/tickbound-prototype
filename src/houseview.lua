return function(H)
local D=H.D;local L=love.graphics
local gold,white,grey,mint,dark="f7c67e","fff3df","bbc3d0","88dcc1","101521"
local f,buttons={},{}
local scale,ox,oy=1,0,0
local function color(c,a)L.setColor(tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5),16)/255,a or 1)end
local function rect(x,y,w,h,c,a,e)color(c,a);L.rectangle(e and "line" or "fill",x,y,w,h,4,4)end
local function text(t,x,y,n,c,w,align)
 if not f[n] then f[n]=L.newFont("art/fonts/"..(n>=26 and "Cinzel-Bold" or "AtkinsonHyperlegible-Bold")..".ttf",n);f[n]:setFilter("linear","linear") end
 color(c);L.setFont(f[n]);L.printf(t,x,y,w or 460,align or "left")
end
local function pos(x,y)return (x-ox)/scale,(y-oy)/scale end
local function panel(x,y,w,h)
 rect(x,y,w,h,dark,.97);rect(x+.5,y+.5,w-1,h-1,"84694d",.9,true)
end
local function button(t,x,y,w,h,fn,on,bare)
 local a,b=pos(love.mouse.getPosition());local over=a>x and a<x+w and b>y and b<y+h
 if bare then buttons[#buttons+1]={x,y,w,h,fn};return over end -- a place to click, drawn by its caller
 rect(x,y,w,h,on and "533a26" or over and "303c4c" or "1c2331",.98)
 rect(x+.5,y+.5,w-1,h-1,(on or over) and gold or "49516a",1,true)
 text(t,x+4,y+(h-22)/2,18,on and gold or white,w-8,"center");buttons[#buttons+1]={x,y,w,h,fn}
end
local function plan()
 local p,r=H.g.player,H.r
 panel(65,33,1150,654);text("The mountain keep",102,62,30,gold);text("Day "..r.day.."     /     "..D.hours[r.period],702,72,19,grey,464,"right")
 local map=H.g.world
 for y=5,110 do for x=5,63 do
  local id=map:terrainId(x,y);local c=({wall="796753",cobbles="746853",door_closed=gold,door_open=gold,well=mint,grass="34514a",floor="4c5365",heap="cb855b"})[id] or "333e4e"
  if id~="rock" then color(c);L.rectangle("fill",94+x*5,92+y*5,5,5) end
 end end
 for i,y in ipairs(map.def.walls) do text("Wall "..i,422,84+y*5,16,grey) end
 for i=1,r.front-1 do color("d65c41");L.rectangle("fill",120,92+map.def.walls[i]*5,290,5) end
 for _,k in ipairs(D.order) do
  local t=D.jobs[k]
  if t[1]<70 and not r.finished and not r.done[k] and k~="extension" and t[2]>(map.def.walls[r.front] or 0) then
   local x,y=96+t[1]*5,94+t[2]*5
   color("151923");L.circle("fill",x,y,7)
   color(map:isSeen(t[1],t[2]) and gold or grey);L.circle("fill",x,y,4)
  end
 end
 buttons[#buttons+1]={118,117,300,537,function()
  local x,y=H.tapX,H.tapY;x=math.floor((x-94)/5);y=math.floor((y-92)/5)
  for _,k in ipairs(D.order) do local t=D.jobs[k];if not r.done[k] and math.abs(t[1]-x)<=1 and math.abs(t[2]-y)<=1 then x=t[1];y=t[2];break end end
  H.queue=H.path(x,y)
  if #H.queue==0 then H.noRoute=H.time+2 else H.map=nil end
 end}
 text((H.noRoute or 0)>H.time and "No known route on this floor." or "Click explored ground to walk there.",104,651,16,mint,403)
 if p.x<70 then color(mint);L.circle("fill",96+p.x*5,94+p.y*5,5) end
 for _,s in ipairs({{40,88},{42,88},{28,88},{42,92}}) do color(gold);L.rectangle("fill",94+s[1]*5,92+s[2]*5,5,5) end
 text("The watch road",545,131,23,white)
 text("East of the outer gate, the beacon. Look for the keystone at the first standing gate. Drill between walls five and six.",545,170,18,grey,587)
 text("Town square",545,244,23,white)
 text("West of the well     Barracks and infirmary\nEast of the well      Market, supply cart, workshop and forge\nNorth of the well   Chapel and bakehouse",545,281,18,grey,600)
 text("The citadel",545,393,23,white)
 text("Great hall     West door to the library. Kitchen to the southwest.\nEast wing     North stair to your quarters. South stair to cellar.\nUpper floor     Bedroom west, war room east. Twin stairs north of the table lead up to the roof and down to the hall.",545,428,18,grey,598)
 text("You are here    /    "..H.place(p.x,p.y),545,586,19,mint,425)
 button("Close   P",988,571,157,50,function()H.map=nil end)
end
local walls=L.newImage("art/env32/Walls.png");local hero=L.newImage("art/hero/captain32.png")
local function lift()
 rect(0,0,1280,720,"0d1019")
 for y=0,11 do for x=0,19 do
  color("ffffff");L.draw(walls,L.newQuad(320,32*((x*y+4)%7),32,32,walls:getDimensions()),x*64,y*64,0,2)
 end end
 rect(0,0,1280,720,"05091a",.77);rect(512,0,256,720,"080811")
 for _,x in ipairs({524,549,730,755}) do for j=0,43 do rect(x,j*17,7,15,"846650") end end
 text("The great lift",62,53,30,gold)
 text("Up and down to travel. Step sideways to leave the cage.",65,113,19,grey,316)
 local function at(i)return 85+(i-1)*88 end
 local y=at(H.level)
 rect(518,y+26,244,14,"ac7749");rect(518,y+38,244,7,"65432f")
 color("ffffff")
 local C48=require("src.chars48")
 if C48.has("Captain") then C48.walk("Captain","down",nil,640,y+27,2) else L.draw(hero,L.newQuad(0,64,32,32,hero:getDimensions()),604,y-43,0,2.25) end
 for i=1,H.maxLift() do
  local v=at(i);rect(768,v+27,146,10,"76604c")
  if H.level==i then button("Step off",778,v-22,137,44,function()H.ride(2)end,true) end
  text(D.lift[i][3],930,v-11,21,H.level==i and gold or grey)
 end
 rect(445,at(4.5)+26,67,4,gold,.86)
 if H.level==4.5 then buttons[#buttons+1]={360,at(4.5)-32,152,75,function()H.ride(4)end} end
 button("Up    W",64,242,194,50,function()H.ride(1)end)
 button("Down    S",64,304,194,50,function()H.ride(3)end)
end
local portraits={}
local function conversation(t)
 local lines={{t.actor,t.body}}
 if t.reply then lines[2]=t.reply end
 local h=36+51*#t.options
 for _,v in ipairs(lines) do
  local _,wrap=f[20]:getWrap(v[2],628)
  v[3]=math.max(122,62+#wrap*(f[20]:getHeight()+1));h=h+v[3]
 end
 local top=math.floor(math.min(664-h,(720-h)*.72))
 panel(232,top,816,h);local y=top+12
 for i,v in ipairs(lines) do
  local k=v[1];local m=H.life.members[k];local c=i==1 and gold or mint
  if not portraits[k] then
   -- a resident's painted portrait (art round 5, art/keep5/people/<id>/portrait.png, 512 px), else the figure's face
   local painted="art/keep5/people/"..k.."/portrait.png"
   if love.filesystem.getInfo(painted) then
    local im=L.newImage(painted,{mipmaps=true});im:setFilter("linear","linear");im:setMipmapFilter("linear")
    portraits[k]={im,L.newQuad(0,0,512,512,512,512),96/512}
   else
    local im=L.newImage("art/roster/"..m[3]..".png");im:setFilter("nearest","nearest")
    portraits[k]={im,L.newQuad(0,0,32,32,im:getDimensions()),3}
   end
  end
  if i==2 then rect(256,y-2,765,1,"485265") end
  rect(254,y+10,98,98,"232837");rect(254,y+10,98,98,c,.5,true)
  L.setColor(1,1,1);L.draw(portraits[k][1],portraits[k][2],255,y+11,0,portraits[k][3],portraits[k][3])
  text(m[2],375,y+9,24,c,635)
  text(H.life.people[k][1],375,y+14,17,grey,640,"right")
  text(v[2],375,y+46,20,white,628)
  y=y+v[3]
 end
 for i,o in ipairs(t.options) do button(o[1],256,y+51*(i-1),768,44,function()H.choose(i)end,t.sel==i) end
end
local function market(t)
 local spec=t.market;local accent=spec.colour;local x,w=244,792
 local _,lines=f[20]:getWrap(t.body,724)
 local extra=math.max(80,#lines*(f[20]:getHeight()+1)+18)
 local h=150+extra+51*#t.options;local y=math.floor((720-h)/2)
 panel(x,y,w,h)
 rect(x+1,y+1,w-2,99,"29212a")
 rect(x+1,y+1,w-2,3,accent)
 if spec.who then
  rect(x+25,y+13,78,78,"171825");rect(x+25,y+13,78,78,accent,.6,true)
  H.market.portrait(spec.who,x+24,y+10,2.5)
 else
  rect(x+26,y+18,72,68,"161723")
  for i=0,5 do rect(x+28+i*11,y+23,11,18,i%2==1 and "ba5043" or "efd29f") end
  rect(x+32,y+42,4,33,gold);rect(x+85,y+42,4,33,gold);rect(x+32,y+65,57,10,"976042")
  rect(x+42,y+45,35,15,"4d3630");text("S",x+42,y+43,16,gold,35,"center")
 end
 text(t.title,x+122,y+13,27,white,608)
 text(spec.kicker,x+123,y+57,18,accent,622)
 text(t.body,x+34,y+115,20,white,724)
 local start=y+111+extra
 for i,o in ipairs(t.options) do button(o[1],x+31,start+(i-1)*51,w-62,43,function()H.choose(i)end,t.sel==i) end
 local r=H.r
 text(r.silver.." silver",x+30,y+h-34,17,grey,w-60,"left")
 text("Day "..r.day.."    /    "..D.hours[r.period],x+30,y+h-34,17,grey,w-60,"right")
end
-- Art round 5 (art/siege5, Pack A's screens; not its wall art): a siege's painted card behind its brief, the
-- thaw or the fall behind the roll of honour, and the dawn report after a siege.
local S5ok,S5=pcall(require,"art.siege5.siege5");if not S5ok then S5=nil end
-- sieges 6-9 (art round 8, art/siege8): their cards and banners, drawn by the same helper
local S8ok,S8=pcall(require,"art.siege8.siege8");local S8F=S8ok and S8.configure().frames or nil;if not S8ok then S8=nil end
local smoothed={}
local function s5(id,age,x,y,k,hold)
 local P=(S8F and S8F[id]) and S8 or S5
 local i=P.frame(id,age,hold);if not i then return end
 local im,q=P.cell(id,i)
 if not smoothed[im] then im:setFilter("linear","linear");smoothed[im]=true end
 local p=P.spec(id).pivot;L.draw(im,q,x,y,0,k,k,p[1],p[2])
end
local function boxed(t,x,y,w,maxh)
 local _,lines=f[20]:getWrap(t.body,w-56)
 local start=86+math.max(1,#lines)*(f[20]:getHeight()+2)
 local h=start+20+#t.options*51
 y=y-h
 panel(x,y,w,h)
 text(t.title,x+28,y+20,29,gold,w-56)
 text(t.body,x+28,y+74,20,white,w-56)
 for i,o in ipairs(t.options) do button(o[1],x+28,y+start+51*(i-1),w-56,44,function()H.choose(i)end,t.sel==i) end
end
local function pictured(t)
 local now=love.timer.getTime();t.opened=t.opened or now
 local age=now-t.opened
 local k,x0=720/1024,(1280-1536*720/1024)/2
 local open=t.picture:match("^card_") and age<12/18 and S5.frame("card_open",age)
 if not (open and open<5) then -- under the frost from its fifth frame on
  rect(0,0,1280,720,"030613",1);color("ffffff")
  s5(t.picture,0,x0,0,k)
  if t.picture=="end_thaw" then s5("end_thaw_meltwater",age,x0,0,k)
  elseif t.picture=="end_fell" then s5("end_fell_smoke",age,x0,0,k)
  else s5("card_riders",age,x0+1070*k,788*k,k) end
  s5("card_frame",0,x0,0,k)
  boxed(t,x0+40*k,700,t.picture=="end_fell" and 560 or 660)
 end
 if open then color("ffffff");s5("card_open",age,x0,0,k) end
end
local DAWN={"companiesBroken","wallsLost","dead","silver","promiseKept","bannerEarned"}
local function dawn(t)
 local d=t.dawn;local now=love.timer.getTime();t.opened=t.opened or now
 local k=0.9;local px,py=(1280-1100*k)/2,(720-640*k)/2
 color("ffffff");s5("dawn_report",0,px,py,k)
 text(t.title,px+50*k,py+48*k,29,gold,700*k)
 local row=0
 for _,v in ipairs(d.rows) do
  local rx,ry=px+50*k,py+(137+70*row)*k
  color("ffffff");L.push();L.translate(rx,ry);L.scale(723*k/1000,k);s5("dawn_row",0,0,0,1);L.pop()
  local im,q=S5.cell("dawn_icon",v[1]);color("ffffff");L.draw(im,q,rx+8*k,ry+4*k,0,k,k)
  text(v[2],rx+68*k,ry+14*k,20,white,630*k)
  row=row+1
 end
 if d.banner then color("ffffff");s5(d.banner,now-t.opened,px+803*k,py+146*k,k,true) end
 local by=py+(137+70*math.max(row,4))*k+18
 for i,o in ipairs(t.options) do button(o[1],px+50*k,by+51*(i-1),723*k,44,function()H.choose(i)end,t.sel==i) end
end
local function dialog(t)
 buttons={};rect(0,0,1280,720,"030613",.62)
 if not f[20] then f[20]=L.newFont("art/fonts/AtkinsonHyperlegible-Bold.ttf",20) end
 if t.market then return market(t) end
 if t.hall and H.hallPanel then return H.hallPanel(t,text,rect,button) end
 if t.joiner and H.joinCard then return H.joinCard(t,text,rect,button) end -- (art round 8, src/moments8.lua) -- (art round 8, src/hallpanel.lua)
 if t.actor then return conversation(t) end
 if S5 and t.picture then return pictured(t) end
 if S5 and t.dawn then return dawn(t) end
 local _,lines=f[20]:getWrap(t.body,655)
 local start=110+math.max(2,#lines)*(f[20]:getHeight()+2)
 local h=start+24+#t.options*51;local y=(720-h)/2
 panel(268,y,744,h)
 text(t.title,310,y+24,29,gold,669)
 text(t.body,311,y+83,20,white,655)
 for i,o in ipairs(t.options) do button(o[1],310,y+start+51*(i-1),660,44,function()H.choose(i)end,t.sel==i) end
end
function H.paint()
 local r,g=H.r,H.g;local p=g.player;local view=H.render
 scale=view.scale/2;ox=view.ox;oy=view.oy
 L.push("all");L.origin();L.translate(ox,oy);L.scale(scale);buttons={}
 if H.level then lift()
 elseif H.map then plan()
 elseif H.edit then H.R.panel(panel,text,rect,button)
 elseif H.ledger then H.R.ledger(panel,text,rect,button)
 elseif H.keepmap and not H.dialog then H.keepmapView.draw(panel,text,rect,button)
 else
  local sun=({"f7d799","ffc67b","ed7934","243877"})[r.period]
  rect(0,0,1280,720,sun,({.025,.04,.11,.24})[r.period])
  local tx,ty=view:toTile(view:toCanvas(love.mouse.getPosition()))
  local target
  for _,o in pairs(H.objects) do
   local x,y=view:toScreen(o.x,o.y);x=x*2+32;y=y*2+32
   if x>0 and x<1280 and y>0 and y<720 and g.world:isVisible(o.x,o.y) and not (o.fromSouth and p.y<=o.y) then
    if tx==o.x and ty==o.y then target=o
    elseif not target and math.abs(o.x-p.x)+math.abs(o.y-p.y)==1 then target=o end
    if o.key=="lift" then
     rect(x-23,y-27,46,50,"181522",.91)
     for j=-2,2 do rect(x+j*10-2,y-29,4,53,r.done.lift and gold or "986540") end
     rect(x-26,y-31,52,5,gold)
    end
    local task=D.jobs[o.key]
    if (o.key=="arch" and not r.mine or task and task[1]==o.x and task[2]==o.y and not r.done[o.key]) and not r.finished then
     L.push();L.translate(x+19,y-23);L.rotate(.65);color("1c1512");L.rectangle("fill",-5,-8,10,21);L.rectangle("fill",-12,-12,24,12)
     color(r.pending==o.key and mint or gold);L.rectangle("fill",-2,-4,4,14);L.rectangle("fill",-9,-9,18,6);L.pop()
    end
    if o.key=="meal" and r.done.range and r.period==3 then
     local id=({[25]={"e","o","g","d","k"},[43]={"c","f","m"}})[o.x][o.y-98]
     if id and r.dead[id] then
      -- the light Hanna puts at a fallen hero's place (art round 5, memorial_candle), else a plain candle
      local ok,K=pcall(require,"art.keep5.keep5")
      if not (ok and pcall(function() L.setColor(1,1,1);K.draw("memorial_candle",H.time,x-32,y-40,2,2) end)) then
       color("f8dfa6");L.rectangle("fill",x-4,y-4,8,15);color("ffa246");L.circle("fill",x,y-8,4)
      end
     else color("deb87c");L.circle("fill",x,y,10);color("7b391f");L.circle("fill",x,y,7) end end
   end
  end
  if target then
   local x,y=view:toScreen(target.x,target.y)
   local c=math.min(1050,math.max(10,x*2-75))
   panel(c,math.max(65,y*2-40),215,33);text(target.label,c,math.max(65,y*2-40)+5,17,gold,215,"center")
  end
  if H.hud8 then -- (art round 8, src/hud8.lua)
   local hint
   if H.toast and (H.untilTime or 0)>H.time then hint={H.toast}
   elseif H.market.hint() then hint={H.market.hint()}
   elseif r.build then hint={H.R.projects[r.build.key].name.."  /  ready day "..r.build.day..(r.build2 and ("     "..H.R.projects[r.build2.key].name.."  /  ready day "..r.build2.day) or "")}
   elseif r.pending then hint={"Bram    /    "..D.jobs[r.pending][3].." by dawn",gold} end
   H.hud8(text,button,hint)
  else
  panel(16,14,313,64);text("Day "..r.day.."     /     "..D.hours[r.period],32,21,20,gold)
  text(H.place(p.x,p.y),32,47,17,white,290)
  panel(343,14,472,46);text(H.banner(),348,25,18,r.period==4 and gold or white,462,"center")
  panel(826,14,438,47)
  -- the keep's own icons (art round 5, keep_icon 4-6: silver, timber, stone) beside each count
  local ok,K=pcall(require,"art.keep5.keep5")
  if ok and pcall(K.spec,"keep_icon") then
   for i,v in ipairs({{4,r.silver,"silver"}}) do
    local x=842+(i-1)*144;L.setColor(1,1,1);K.draw("keep_icon",v[1],x,22,1,1)
    text(v[2].." "..v[3],x+36,26,18,white,104)
   end
  else text(r.silver.." silver",830,26,18,white,430,"center") end
  button("Ledger   L",660,657,110,45,function()H.R.openLedger()end)
  button("Restore   R",777,657,145,45,function()H.R.open()end)
  button("Map   M",929,657,102,45,function()H.keepmapView.open() end)
  button("Time",1039,657,102,45,function()H.use({key="wait"}) end)
  button("Help",1149,657,112,45,H.help)
  if H.toast and (H.untilTime or 0)>H.time then panel(23,651,616,50);text(H.toast,45,665,18,mint,572)
  elseif H.market.hint() then text(H.market.hint(),25,666,18,mint,620)
  elseif r.build then text(H.R.projects[r.build.key].name.."     /     Ready day "..r.build.day..(r.build2 and ("\n"..H.R.projects[r.build2.key].name.."     /     Ready day "..r.build2.day) or ""),25,r.build2 and 655 or 666,18,mint,620)
  elseif r.pending then text("Bram    /    "..D.jobs[r.pending][3].." by dawn",27,667,18,gold) end
  end
  if H.fade>0 then rect(0,0,1280,720,dark,H.fade*1.8) end
 end
 if H.dialog then dialog(H.dialog) end
 if H.rankMoment and H.rankDraw then H.rankDraw(text) end -- the rank banner (src/moments8.lua)
 L.pop()
end
function H.click(x,y,b)
 local a,c=pos(x,y);H.tapX=a;H.tapY=c
 for _,v in ipairs(buttons) do if a>=v[1] and a<v[1]+v[3] and c>=v[2] and c<v[2]+v[4] then buttons={};v[5]();return true end end
 return false
end
end
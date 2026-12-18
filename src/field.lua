local W=require("src.bellwar")
local B=require("src.under")
local L=love.graphics
local gold="ffcf83";local white="f7ead4";local mint="82e4c5";local red="ff9683";local grey="bdc7d7";local dark="101421"
local img,fonts,buttons={},{},{}
local sc,ox,oy=1,0,0
local function col(s,a)L.setColor(tonumber(s:sub(1,2),16)/255,tonumber(s:sub(3,4),16)/255,tonumber(s:sub(5),16)/255,a or 1) end
local function box(x,y,w,h,c,a,e)col(c,a);L.rectangle(e and "line" or "fill",x,y,w,h,4,4) end
local function text(t,x,y,n,c,w,a)
 if not fonts[n] then fonts[n]=L.newFont("art/fonts/"..(n>=25 and "Cinzel-Bold" or "AtkinsonHyperlegible-Bold")..".ttf",n);fonts[n]:setFilter("linear","linear") end
 L.setFont(fonts[n]);col(c or white);L.printf(t,x,y,w or 300,a or "left")
end
local function pic(name)
 if not img[name] then img[name]=L.newImage("art/bells/"..name..".png");img[name]:setFilter("linear","linear") end
 return img[name]
end
local function face(t,x,y,d)
 local n=W.book[t][2];col("ffffff")
 if n<=5 then
  local im=pic("faces");local q=L.newQuad(n%3*512+3,math.floor(n/3)*512+3,506,506,im:getDimensions())
  L.draw(im,q,x,y,0,d/506)
 else
  local im=pic(({"06","42","07","35","13","70","39","71","72"})[n-5])
  L.draw(im,x,y,0,d/im:getWidth(),d/im:getHeight())
 end
end
local function coords(x,y)return (x-ox)/sc,(y-oy)/sc end
local function hot(x,y,w,h)local u,v=coords(love.mouse.getPosition());return u>=x and u<x+w and v>=y and v<y+h end
local function button(s,x,y,w,h,f,on)
 local over=hot(x,y,w,h)
 box(x,y,w,h,on and "62401e" or over and "344153" or "1c2535")
 box(x,y,w,h,on and gold or over and mint or "586277",1,true)
 text(s,x,y+(h-22)/2,18,on and gold or white,w,"center")
 buttons[#buttons+1]={x,y,w,h,f}
end
local function refresh(z)
 z.pred,z.frames=W.resolve(z.s)
 B.r.battle=z.s
end
function B.launch(s)
 B.text=nil;B.war={s=s,view=s.front,undo={}}
 if not s.outcome then refresh(B.war) end
end
local function change(z)
 table.insert(z.undo,W.copy(z.s));z.sel=nil;z.peek=nil;z.notice=nil
end
local function undo(z)
 if #z.undo>0 then z.s=table.remove(z.undo) end
 z.sel=nil;z.peek=nil;z.notice=nil;refresh(z)
end
local function choose(z,w,l)
 local s=z.s;local u=W.at(s,w,l)
 if z.sel and W.legal(s,z.sel,w,l) then
  local a=z.sel;change(z);W.move(s,a,w,l);refresh(z);B.sfx("ui_place")
 elseif z.sel==u then z.sel=nil;z.notice=nil
 elseif u then z.sel=u;z.notice=nil;B.sfx("ui_pick")
 else z.notice="That post is out of reach." end
end
local function advance(z)
 z.index=z.index+1;local f=z.frames[z.index]
 if f then
  z.frame=f;z.time=f.kind=="death" and 99 or f.kind=="fall" and 1.3 or .75
  B.sfx(({Clash="clash",Flank="hit",Volley="bow",Recovery="heal",Flood="slosh",death="death",fall="broken"})[f.kind] or "step")
 else
  z.frame=nil;z.index=nil;z.s=z.pred;B.r.battle=z.s;z.view=z.s.front;z.undo={};B.checkpoint()
  buttons={};if not z.s.outcome then refresh(z) else B.sfx(z.s.outcome=="Lost" and "horn_lost" or "horn_won") end
 end
end
local function play(z)
 if z.frame then return advance(z) end
 if z.s.outcome then buttons={};return B.after(z.s) end
 z.sel=nil;z.peek=nil;z.notice=nil;z.index=0;advance(z)
end
function B.warUpdate(dt)
 local z=B.war
 if z.frame and z.frame.kind~="death" then z.time=z.time-dt;if z.time<=0 then advance(z) end end
end
function B.warKey(k)
 local z=B.war
 if k=="space" or k=="return" then return play(z) end
 if z.frame or z.s.outcome then return end
 if k=="escape" then z.sel=nil;z.notice=nil;z.help=nil
 elseif k=="z" then undo(z)
 elseif k=="tab" then z.peek=not z.peek
 elseif k=="up" or k=="w" then z.view=math.min(6,z.view+1)
 elseif k=="down" or k=="s" then z.view=math.max(z.s.front,z.view-1) end
end
function B.warClick(x,y,b)
 local z=B.war
 if z.frame then return advance(z) end
 if b==2 then if not z.s.outcome then undo(z) end;return end
 x,y=coords(x,y)
 for _,v in ipairs(buttons) do if x>=v[1] and x<v[1]+v[3] and y>=v[2] and y<v[2]+v[4] then v[5]();return end end
end
local function token(z,s,u,x,y,isEnemy,diff)
 local f=z.frame
 if f and type(f.info)=="table" then
  diff=f.info[u.w.."/"..u.l.."/"..u.t]
  local phase=math.min(1,(.75-z.time)*2.9)
  if f.kind=="Clash" and u.w==s.front then y=y+(isEnemy and -1 or 1)*math.sin(phase*math.pi)*39 end
  if diff and diff~=0 then x=x+math.sin(phase*math.pi*4)*(1-phase)*9 end
 end
 local a=z.sel==u
 local c=(a or s.promise==u.t) and gold or isEnemy and red or mint
 box(x-47,y-49,94,94,isEnemy and "531f26" or "153f46")
 face(u.t,x-45,y-47,90);L.setLineWidth(a and 4 or 2);box(x-46,y-48,92,92,c,1,true);L.setLineWidth(1)
 box(x-68,y-73,136,25,dark,.97);text(W.book[u.t][1],x-68,y-72,17,c,136,"center")
 box(x-47,y+43,94,29,"10131d");text(W.power(s,u).." ATK",x-47,y+48,15,gold,47,"center");text(u.h.." HP",x,y+48,15,mint,47,"center")
 if diff and diff~=0 then
  if f then box(x-46,y-48,92,92,diff<0 and "e45137" or mint,math.max(0,z.time-.36)) end
  box(x+22,y-37,46,27,"111420");text((diff>0 and "+" or "")..diff,x+22,y-36,19,diff<0 and red or mint,46,"center")
 end
 if u.h==0 then box(x-46,y-48,92,92,"120914",.7);text("×",x-30,y-32,42,red,60,"center") end
 if s.promise==u.t then box(x+30,y+27,16,16,gold) end
 if u.moved then box(x-49,y-49,14,14,gold) end
end
local function xt(i)return 142+(i-1)*148 end
local function board(z,s)
 local f=z.frame;local view=f and math.min(6,s.front) or math.min(6,z.view)
 local slide=f and f.kind=="fall" and 235*math.min(1,z.time/1.3) or 0
 local bg=pic("walls");col("ffffff");L.draw(bg,0,66+slide,0,1024/bg:getWidth(),740/bg:getHeight())
 box(0,65,1024,741,"040a19",.22)
 local inspected
 for d=0,1 do
  local w=view+d;local y=409-d*244+slide
  if w<=6 then
   box(22,y-90,980,180,"0c1324",.18)

   if w>=s.front and B.standard then B.standard(37,y-64,3) end
    text(tostring(w),5,y-22,32,gold,64,"center")
   for l=1,6 do if W.valid(w,l) then
    local x=xt(l);local u=W.at(s,w,l);if not u and f and type(f.info)=="table" then for _,a in ipairs(s.heroes) do if a.w==w and a.l==l and f.info[w.."/"..l.."/"..a.t] then u=a end end end;local over=hot(x-65,y-72,130,144)
    local ready=z.sel and W.legal(s,z.sel,w,l)
    box(x-60,y-73,120,146,ready and "20695f" or "101a2a",ready and .75 or .4)
    box(x-60,y-73,120,146,ready and mint or "8896ac",over and 1 or .54,true)
    if not f and not s.outcome then buttons[#buttons+1]={x-65,y-72,130,144,function()choose(z,w,l)end} end
    if u then
     if over then inspected=u end
     local diff
     if z.peek and not f then for _,a in ipairs(z.pred.heroes) do if a.t==u.t then diff=a.h-u.h end end end
     token(z,s,u,x,y,false,diff)
    else text(ready and "+" or "·",x-30,y-18,28,ready and mint or grey,60,"center") end
   end end
  end
 end
 if view==s.front then
  for l=1,6 do local v=s.foes[l]
   if v and (v.h>0 or f and type(f.info)=="table" and f.info[v.w.."/"..l.."/"..v.t]) then
    local x=xt(l);local diff
    if z.peek and not f then
     diff=0;for _,p in ipairs(z.frames) do if p.kind=="fall" then break end;if type(p.info)=="table" then diff=diff+(p.info[v.w.."/"..l.."/"..v.t] or 0) end end
    end
    token(z,s,v,x,641,true,diff)
    if hot(x-65,559,130,155) then inspected=v end
   end
  end
 else
  button("Back to the fighting",344,602,336,55,function()z.view=s.front end)
 end
 box(0,0,1344,65,dark)
 text("SCYLD",20,13,28,gold)
 text("Round "..s.turn.." / "..s.rounds,166,19,21,white)
 text(W.walls[math.min(6,view)],349,14,26,white,420,"center")
 text("WALLS",795,22,16,grey)
 for i=1,6 do
  if i<s.front then text("×",852+(i-1)*28,17,21,red,26,"center")
  else button(tostring(i),852+(i-1)*28,14,26,36,function()z.view=i end,view==i) end
 end
 box(0,742,1024,64,dark,.94)
 text(f and "Space or click to advance" or z.notice or (z.sel and (z.sel.moved and "Already moved. Undo to change orders." or "Choose a lit post to move or swap. Click the portrait again to cancel.") or "Select a hero, then a post. Each hero moves once. Hover to inspect."),18,760,19,white,984,"center")
 return inspected or z.sel
end
local function panel(z,s,u)
 box(1024,65,320,741,"141a28");text("Hold until dawn",1035,17,21,gold,298,"center")
 text(s.rounds==7 and "Hold 7 rounds or kill Black Swerting." or "Hold for "..s.rounds.." rounds. The survivors fight again.",1048,84,19,white,272)
 if u then
  text(W.book[u.t][1],1048,158,24,gold,274);text(W.book[u.t][5]..(s.promise==u.t and " Survives one killing blow." or ""),1048,196,18,white,268)
 else
  text("Orders",1048,158,21,gold)
  text(s.stair and "West stair open. Move between any walls, even after retreating." or "Move one wall at a time. A hero who retreats cannot return to the wall left behind.",1048,195,18,grey,270)
 end
 text(s.turn==1 and (s.guard or s.drill) and ((s.drill and "Drill +1 ATK   " or "")..(s.guard and "Brace −1 DMG" or "")) or s.fire and "Hot walls   +1 HP in reserve" or "Front rank fights nearest foe.",1048,304,17,mint,270)
 box(1048,343,267,1,"495267")
 local doomed={}
 for i,h in ipairs(s.heroes) do if h.h>0 and z.pred.heroes[i].h==0 then table.insert(doomed,W.book[h.t][1]) end end
 text("Forecast",1048,357,20,gold)
 text(s.cut and "Wall lost. All defenders escape." or (#doomed==0 and "No deaths" or "Fall   "..table.concat(doomed,", "))..(z.pred.front>s.front and "\nWalls lost   "..(z.pred.front-s.front) or ""),1048,388,17,#doomed>0 and red or mint,272)
 if W.canCut(s) then button(s.cut and "Cancel retreat" or "Bury wave   /   lose wall",1046,437,276,40,function()change(z);s.cut=not s.cut;s.release=nil;refresh(z) end,s.cut) end
 if s.flood and not s.cut then button(s.release and "Flood primed   /   cancel" or "Flood all enemies   −3 HP",1046,483,276,40,function()change(z);s.release=not s.release;refresh(z) end,s.release) end
 if s.bell and not s.cut then button("Pipes   /   shift Horde right",1046,531,276,40,function()
  change(z);local lo,hi=unpack(W.span[s.front]);local old=s.foes;s.foes={}
  for l=lo,hi do local v=old[l];if v then v.l=l==hi and lo or l+1;s.foes[v.l]=v end end
  s.bell=nil;B.sfx("pipe_reply");refresh(z)
 end) end
 button("Undo   Z",1046,587,134,45,function()undo(z)end)
 button("Hits   Tab",1188,587,134,45,function()z.peek=not z.peek end,z.peek)
 button("Fight     Space",1046,647,276,62,function()play(z)end,true)
 text("Click a wall number to inspect it.\nRight-click to undo.",1047,726,16,grey,273)
end
function B.warDraw()
 local z=B.war;local f=z.frame;local s=f and f.state or z.s
 local w,h=L.getDimensions();sc=math.min(w/1344,h/806);ox=(w-1344*sc)/2;oy=(h-806*sc)/2
 L.push("all");L.origin();L.clear(.035,.045,.066);L.translate(ox,oy);L.scale(sc);buttons={}
 local u=board(z,s)
 if not f and not s.outcome then panel(z,s,u)
 else
  buttons={}
  if f and f.kind=="Flood" then box(0,548,1024,184,"328fc8",.32) end
  if f and f.kind~="death" and f.kind~="fall" then
   text(f.kind,1043,304,27,gold,280,"center")
   text("Click to advance",1043,360,17,grey,280,"center")
  else
   box(0,0,1344,806,"030711",.67);box(198,249,948,308,dark);box(198,249,948,308,gold,1,true)
   if f and f.kind=="death" then
    local b=W.book[f.info];face(f.info,231,285,232);text(b[1],501,291,30,gold,600)
    text(b[6],501,360,24,white,580);text("Click to continue",501,487,18,grey)
   elseif f then
    text(s.front>f.info+1 and "The line breaks" or W.walls[f.info]..(f.info==1 and " have fallen" or " has fallen"),223,350,32,red,900,"center")
    text(s.front<=6 and "Fall back to "..W.walls[s.front] or "The gate gives way",223,425,21,white,900,"center")
   else
    text(s.outcome=="The captain fell" and "Black Swerting falls" or s.outcome,224,298,31,gold,900,"center")
    text(s.kills.." companies broken      /      "..#s.dead.." fallen      /      "..(7-s.front).." walls standing",224,373,20,white,900,"center")
    button(s.outcome=="Lost" and "See the last roll" or "Walk the keep at dawn",479,448,386,59,function()play(z)end,true)
   end
  end
 end
 L.pop()
end
return B
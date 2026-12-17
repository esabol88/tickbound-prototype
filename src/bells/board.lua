-- The siege board (SCYLD-Siege-Handoff.zip demo/src/field.lua, the behaviour of record): the portrait board, two
-- walls in view, orders with prediction and undo, the round played back frame by frame, walls falling and the
-- portrait-left death lines. Laid out since 2026-12-17 after Erik's example UI: full width with no side panel, the
-- walls as a row of tiles along the foot (one the forecast loses outlined in red), a bar with the orders' buttons
-- (Undo, Preview, End turn), the goal in the header, a skull by anyone the forecast says will fall, a card for the unit selected or
-- under the pointer, and arrows in flight in a volley. Kept as supplied but for its requires; one call, B.saved(), after the
-- orders change and after a round, so the host can save the siege (src/bells/host.lua); the flood toggle and
-- the pipes, moved as they were into the rules (W.toggleFlood, W.knock) so the tests can reach them; and the set
-- pieces (src/bells/scenes.lua, scenebook.lua): a close-up or a champions' clash before a frame that matters, the
-- round's line between the walls. They only show what the frame holds, and Space or a click skips them.
local W=require("src.bells.rules")
local B=require("src.bells.host")
local S=require("src.bells.scenes")
local SB=require("src.bells.scenebook")
local L=love.graphics
local gold="ffcf83";local white="f7ead4";local mint="82e4c5";local red="ff9683";local grey="bdc7d7";local dark="101421"
local img,fonts,buttons={},{},{}
local sc,ox,oy=1,0,0
-- The board's own space (Erik, 2026-12-17, after his example UI): the battlefield at full width, 1184 x 806 (the
-- walls picture's own shape at the board's height), with no side panel. Header 0-65, field 66-742 with the wall
-- rows along its foot, the bar 742-806: the hint and the orders' buttons. CW, CH and the lane/row helpers are
-- exported for the tests (B.layout).
local CW,CH=1184,806
local EY=600 -- the host's row (feet of its tokens' frames at EY+72)
local ROMAN={"I","II","III","IV","V","VI"}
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
-- A portrait, d across at (x, y). lookRight: true or false turns it to look that way (the painted portraits look
-- one way or the other: src/bells/scenebook.lua LOOKS_RIGHT); nil draws it as painted, as the board does. Only the
-- champions' clash turns them to face each other (Erik, 2026-12-17: it matters only hero against champion).
local function face(t,x,y,d,lookRight)
 local n=W.book[t][2];col("ffffff")
 local flip=lookRight~=nil and ((SB.LOOKS_RIGHT[t] or false)~=lookRight)
 if n<=5 then
  local im=pic("faces");local q=L.newQuad(n%3*512+3,math.floor(n/3)*512+3,506,506,im:getDimensions())
  local k=d/506
  if flip then L.draw(im,q,x+d,y,0,-k,k) else L.draw(im,q,x,y,0,k,k) end
 else
  local im=pic(({"06","42","07","35","13","70","39","71","72"})[n-5])
  local kx,ky=d/im:getWidth(),d/im:getHeight()
  if flip then L.draw(im,x+d,y,0,-kx,ky) else L.draw(im,x,y,0,kx,ky) end
 end
end
local D={box=box,text=text,col=col} -- for the set pieces (src/bells/scenebook.lua)
local function coords(x,y)return (x-ox)/sc,(y-oy)/sc end
local function hot(x,y,w,h)local u,v=coords(love.mouse.getPosition());return u>=x and u<x+w and v>=y and v<y+h end
local function button(s,x,y,w,h,f,on)
 local over=hot(x,y,w,h)
 box(x,y,w,h,on and "62401e" or over and "344153" or "1c2535")
 box(x,y,w,h,on and gold or over and mint or "586277",1,true)
 text(s,x,y+(h-22)/2,18,on and gold or white,w,"center")
 buttons[#buttons+1]={x,y,w,h,f,label=s}
end
-- A sword and a heart, the attack and health on a portrait's chip: the game's own 16 px interface icons
-- (art/ui16/icons.png: the sword at 0,1 8x7, the heart at 16,1 7x7), at 3x with nearest-neighbour, top-left at (x, y).
local ICONS,QSWORD,QHEART
local function icon(q,x,y)
 if not ICONS then
  ICONS=L.newImage("art/ui16/icons.png");ICONS:setFilter("nearest","nearest")
  QSWORD=L.newQuad(0,1,8,7,ICONS:getDimensions());QHEART=L.newQuad(16,1,7,7,ICONS:getDimensions())
 end
 col("ffffff");L.draw(ICONS,q=="sword" and QSWORD or QHEART,math.floor(x),math.floor(y),0,3,3)
end
local function sword(x,y) icon("sword",x,y) end
local function heart(x,y) icon("heart",x,y) end
-- A skull, centred at (x, y), s across: beside a portrait the forecast says will fall this round.
local function skull(x,y,s)
 col("120914",.9);L.circle("fill",x,y,s*.66)
 col("efe6d2");L.circle("fill",x,y-s*.08,s*.46);L.rectangle("fill",x-s*.27,y+s*.12,s*.54,s*.3,2,2)
 col("120914");L.circle("fill",x-s*.18,y-s*.06,s*.13);L.circle("fill",x+s*.18,y-s*.06,s*.13)
 L.polygon("fill",x,y+s*.08,x-s*.05,y+s*.18,x+s*.05,y+s*.18)
 for i=-1,1 do L.rectangle("fill",x+i*s*.12-s*.02,y+s*.28,s*.04,s*.12) end
end
local function refresh(z)
 z.pred,z.frames=W.resolve(z.s)
 B.r.battle=z.s;B.saved()
end
-- The host's new ranks rise out of the horde into their posts, lane by lane, overshooting a little and settling
-- (Erik, 2026-12-17: kinetic, not over the top). survivors: the ranks still standing from the round before.
local function enter(z,survivors)
 local pool={}
 for _,v in pairs(survivors or {}) do if v.h>0 then local k=v.t..":"..v.h;pool[k]=(pool[k] or 0)+1 end end
 z.enter={};local k,now=0,love.timer.getTime()
 for l=1,6 do local v=z.s.foes[l]
  if v then
   local key=v.t..":"..v.h
   if (pool[key] or 0)>0 then pool[key]=pool[key]-1 else z.enter[v]=now+.25+k*.09;k=k+1 end
  end
 end
 if k>0 then B.sfx("tramp") end
end
function B.launch(s)
 B.text=nil;B.war={s=s,view=s.front,undo={},cine={}}
 refresh(B.war)
 if not s.outcome then
  B.sfx("horn_start") -- (the horn as the round's host comes up)
  enter(B.war,nil)
  B.war.note=S.storyNote(s,B.notes) -- only what the board can't show: the campaign's lines for this siege
 end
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
 elseif z.sel then z.notice="That post is out of reach." end
end
local function advance(z)
 z.index=z.index+1;local f=z.frames[z.index]
 if f then
  z.frame=f;z.time=f.kind=="death" and 99 or f.kind=="fall" and 1.3 or .75
  local cut=S.pick(z.cine,f,z.s.turn) -- a set piece before this frame, if it is a moment that matters
  if cut then cut.t=0;z.scene=cut;B.sfx(cut.kind=="champion" and "edge" or "tramp") end
  B.sfx(({Clash="clash",Flank="hit",Volley="bow",Recovery="heal",Flood="slosh",death="death",fall="broken"})[f.kind] or "step")
 else
  z.frame=nil;z.index=nil;z.s=z.pred;B.r.battle=z.s;B.saved();z.view=z.s.front;z.undo={}
  local last=z.frames[#z.frames]
  buttons={};if not z.s.outcome then refresh(z);B.sfx("horn_start");enter(z,last and last.state.foes) else B.sfx(z.s.outcome=="Lost" and "horn_lost" or "horn_won") end
 end
end
local function play(z)
 if z.frame then return advance(z) end
 if z.s.outcome then buttons={};return B.after(z.s) end
 z.sel=nil;z.peek=nil;z.notice=nil;z.note=nil;z.index=0;advance(z)
end
function B.warUpdate(dt)
 local z=B.war
 if z.note then z.note.t=z.note.t+dt;if z.note.t>=z.note.dur then z.note=nil end end
 if z.scene then z.scene.t=z.scene.t+dt;if z.scene.t>=z.scene.dur then z.scene=nil end;return end
 if z.frame and z.frame.kind~="death" then z.time=z.time-dt;if z.time<=0 then advance(z) end end
end
function B.warKey(k)
 local z=B.war
 if z.scene and (k=="space" or k=="return" or k=="escape") then z.scene=nil;return end -- skip the set piece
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
 if z.scene then z.scene=nil;return end
 if z.frame then return advance(z) end
 if b==2 then if not z.s.outcome then undo(z) end;return end
 x,y=coords(x,y)
 for _,v in ipairs(buttons) do if x>=v[1] and x<v[1]+v[3] and y>=v[2] and y<v[2]+v[4] then v[5]();return end end
end
local function token(z,s,u,x,y,isEnemy,diff,doomed)
 local f=z.frame
 if f and type(f.info)=="table" then
  diff=f.info[u.w.."/"..u.l.."/"..u.t]
  local phase=math.min(1,(.75-z.time)*2.9)
  if f.kind=="Clash" and u.w==s.front then y=y+(isEnemy and -1 or 1)*math.sin(phase*math.pi)*39 end
  if diff and diff~=0 then x=x+math.sin(phase*math.pi*4)*(1-phase)*9 end
 end
 z.pos=z.pos or {};z.pos[u]={x,y}
 -- rising out of the horde (enter): from below, a little past the post, then settling; a puff where it lands
 local rise=z.enter and z.enter[u]
 if rise then
  local p=(love.timer.getTime()-rise)/.5
  if p>=1 then z.enter[u]=nil
  else
   p=math.max(0,p)
   local q=p-1;local e=1+2.3*q*q*q+1.3*q*q -- ease out, with a small overshoot
   if p>.55 then local r=(p-.55)/.45;col("cbb89a",.35*(1-r));L.ellipse("fill",x,y+74,30+r*44,6+r*6) end
   y=y+(1-e)*190
   L.push();L.translate(x,y);local k=.86+.14*math.min(1,e);L.scale(k,k);L.translate(-x,-y)
  end
 end
 local a=z.sel==u
 local c=a and gold or isEnemy and red or mint
 box(x-47,y-49,94,94,isEnemy and "531f26" or "153f46")
 face(u.t,x-45,y-47,90);L.setLineWidth(a and 4 or 2);box(x-46,y-48,92,92,c,1,true);L.setLineWidth(1)
 -- attack and health as a sword and a heart (no name plate: the card names them)
 box(x-47,y+43,94,29,"10131d",.92)
 sword(x-43,y+47);text(tostring(W.power(s,u)),x-19,y+47,17,white,18,"center")
 col("3a3f50");L.rectangle("fill",x-1,y+49,2,17)
 heart(x+5,y+47);text(tostring(u.h),x+26,y+47,17,white,20,"center")
 if diff and diff~=0 then
  if f then box(x-46,y-48,92,92,diff<0 and "e45137" or mint,math.max(0,z.time-.36)) end
  box(x+22,y-37,46,27,"111420");text((diff>0 and "+" or "")..diff,x+22,y-36,19,diff<0 and red or mint,46,"center")
 end
 if u.h==0 then box(x-46,y-48,92,92,"120914",.7);text("×",x-30,y-32,42,red,60,"center") end
 if u.moved then box(x-49,y-49,14,14,gold) end
 if doomed then skull(x-62,y+8,26) end -- (beside the portrait, clear of the moved marker at its corner)
 if rise and z.enter[u] then L.pop() end
end
local function xt(i)return 222+(i-1)*148 end
-- The host behind its front rank: rows of silhouettes along the foot of the field, swaying, spear points and a
-- few banners above them, darker and larger toward the viewer. Only for show: there are always more of them.
local HORDE
local function horde(slide)
 if not HORDE then
  HORDE={};local seed=7
  local function rnd() seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end
  for row=1,4 do
   local k=.55+row*.18
   for x=-10,CW+10,17*k do
    HORDE[#HORDE+1]={x=x+rnd()*10*k,y=650+row*30+rnd()*6,k=k,row=row,ph=rnd()*6.28,spear=rnd()<.75,flag=rnd()<.05,lean=(rnd()-.5)*.25}
   end
  end
 end
 local t=love.timer.getTime()
 for _,m in ipairs(HORDE) do
  local k,y=m.k,m.y+slide+math.sin(t*1.7+m.ph)*1.6*m.k
  local x=m.x+math.sin(t*.6+m.ph)*1.5
  local shade=.03+.02*(4-m.row)
  L.setColor(shade,shade*1.1,shade*1.8,.62+.09*m.row)
  if m.spear then
   local a=m.lean+math.sin(t*1.1+m.ph)*.05
   local tx,ty=x+5*k+math.sin(a)*46*k,y-14*k-math.cos(a)*46*k
   L.setLineWidth(1.6*k);L.line(x+5*k,y-6*k,tx,ty);L.setLineWidth(1)
   L.polygon("fill",tx,ty-6*k,tx-2.2*k,ty+1*k,tx+2.2*k,ty+1*k)
  end
  if m.flag then
   local px,py=x-4*k,y-62*k
   L.setLineWidth(2*k);L.line(px,y-6*k,px,py);L.setLineWidth(1)
   local wv=math.sin(t*3+m.ph)*3*k
   L.setColor(.25,.05,.06,.75);L.polygon("fill",px,py,px+18*k,py+4*k+wv,px,py+12*k)
   L.setColor(shade,shade*1.1,shade*1.8,.62+.09*m.row)
  end
  L.circle("fill",x,y-14*k,5.2*k)
  L.polygon("fill",x-9*k,y-6*k,x+9*k,y-6*k,x+12*k,y+40*k,x-12*k,y+40*k)
 end
 -- the near edge fades to night
 for i=0,5 do L.setColor(.02,.025,.05,.12+.08*i);L.rectangle("fill",0,CH-40+i*8,CW,8) end
end
local function rowY(d)return 409-d*244 end
B.layout={CW=CW,CH=CH,EY=EY,xt=xt,rowY=rowY,tile=function(i)return 24+(i-1)*114,748,104,48 end}
-- Arrows in a volley: the host's bows at the hero opposite; Hrefna's down her lane from wherever she stands. Two
-- arrows a shooter, a beat apart, each on a bowed path, turned along its flight, with a short streak behind it and
-- a puff where it lands on the edge of the target's portrait.
local function arrow(x,y,dx,dy)
 local nx,ny=-dy,dx
 local tx,ty=x-dx*30,y-dy*30 -- the tail
 col("120914",.65);L.setLineWidth(5);L.line(tx,ty,x+dx*6,y+dy*6)
 col("b58a55");L.setLineWidth(2.5);L.line(tx,ty,x+dx*4,y+dy*4)
 col("120914",.7);L.polygon("fill",x+dx*16,y+dy*16,x+dx*2+nx*6,y+dy*2+ny*6,x+dx*2-nx*6,y+dy*2-ny*6)
 col("e9edf2");L.polygon("fill",x+dx*13,y+dy*13,x+dx*3+nx*4,y+dy*3+ny*4,x+dx*3-nx*4,y+dy*3-ny*4)
 col("f3efe4");L.setLineWidth(2)
 L.line(tx+dx*9,ty+dy*9,tx-dx*1+nx*5,ty-dy*1+ny*5);L.line(tx+dx*9,ty+dy*9,tx-dx*1-nx*5,ty-dy*1-ny*5)
 L.setLineWidth(1)
end
local function arrows(z,s,view)
 local f=z.frame
 if not (f and f.kind=="Volley" and type(f.info)=="table") then return end
 local p=math.max(0,(.75-z.time)/.55)
 local shots={}
 for key,d in pairs(f.info) do if d<0 then
  local w,l,t=key:match("^(%d+)/(%d+)/(.+)$");w,l=tonumber(w),tonumber(l)
  if S.HEROES[t] then shots[#shots+1]={xt(l),EY-52,xt(l),rowY(w-view)+44,l}
  else
   for _,h in ipairs(s.heroes) do if h.t=="f" and h.l==l and h.h>0 then shots[#shots+1]={xt(l),rowY(h.w-view)+44,xt(l),EY-52,l} end end
  end
 end end
 for _,sh in ipairs(shots) do for k=0,1 do
  local ax,ay=sh[1]+(k==0 and -14 or 12),sh[2]
  local bx,by=sh[3]+(k==0 and -10 or 14),sh[4]
  local ex,ey=bx-ax,by-ay;local len=math.sqrt(ex*ex+ey*ey)
  local px,py=-ey/len,ex/len
  local bow=(sh[5]%2==0 and 1 or -1)*(k==0 and 46 or 30)
  local function at(q) local b=bow*math.sin(q*math.pi);return ax+ex*q+px*b,ay+ey*q+py*b end
  local q=(p-k*.18)/.72
  if q>0 and q<1 then
   for j=1,6 do -- the streak
    local q0,q1=math.max(0,q-j*.035),math.max(0,q-(j-1)*.035)
    local x0,y0=at(q0);local x1,y1=at(q1)
    col("f6e7c8",.22*(1-j/7));L.setLineWidth(3);L.line(x0,y0,x1,y1)
   end
   L.setLineWidth(1)
   local x,y=at(q)
   local x2,y2=at(math.min(1,q+.01))
   local dx,dy=x2-x,y2-y;local n=math.sqrt(dx*dx+dy*dy);if n>0 then dx,dy=dx/n,dy/n else dx,dy=ex/len,ey/len end
   arrow(x,y,dx,dy)
  elseif q>=1 and q<1.3 then -- the hit
   local r=(q-1)/.3
   col("f6e7c8",.7*(1-r));L.circle("line",bx,by,6+r*16)
   col("e45137",.5*(1-r));L.circle("fill",bx,by,4*(1-r)+2)
  end
 end end
end
-- What the forecast does to each unit this round: heroes by the predicted end of the round, the host's ranks by
-- what lands on them before a wall falls (as the Tab preview counts it).
local function forecast(z,s)
 local hp,doom={},{}
 for i,h in ipairs(s.heroes) do local ph=z.pred.heroes[i];if h.h>0 and ph then hp[h]=ph.h;doom[h]=ph.h==0 end end
 for l=1,6 do local v=s.foes[l]
  if v and v.h>0 then
   local diff=0
   for _,p in ipairs(z.frames) do if p.kind=="fall" then break end;if type(p.info)=="table" then diff=diff+(p.info[v.w.."/"..l.."/"..v.t] or 0) end end
   hp[v]=math.max(0,v.h+diff);doom[v]=v.h+diff<=0
  end
 end
 return hp,doom
end
local function board(z,s)
 local f=z.frame;local view=f and math.min(6,s.front) or math.min(6,z.view)
 local slide=f and f.kind=="fall" and 235*math.min(1,z.time/1.3) or 0
 local bg=pic("walls");col("ffffff");L.draw(bg,0,66+slide,0,CW/bg:getWidth(),740/bg:getHeight())
 box(0,65,CW,741,"040a19",.22)
 if view==s.front then horde(slide) end
 local orders=not f and not s.outcome
 local hp,doom={},{}
 if orders then hp,doom=forecast(z,s) end
 local inspected
 for d=0,1 do
  local w=view+d;local y=rowY(d)+slide
  if w<=6 then
   box(22,y-90,CW-44,180,"0c1324",.18)
   for l=1,6 do if W.valid(w,l) then
    local x=xt(l);local u=W.at(s,w,l);if not u and f and type(f.info)=="table" then for _,a in ipairs(s.heroes) do if a.w==w and a.l==l and f.info[w.."/"..l.."/"..a.t] then u=a end end end;local over=hot(x-65,y-72,130,144)
    -- a post shows only while a hero is being placed, and only where they can go (Erik: let the art breathe)
    local ready=z.sel and W.legal(s,z.sel,w,l)
    if ready then
     box(x-56,y-56,112,140,"20695f",.6)
     box(x-56,y-56,112,140,mint,over and 1 or .6,true)
    end
    if orders then buttons[#buttons+1]={x-65,y-72,130,144,function()choose(z,w,l)end} end
    if u then
     if over then inspected=u end
     local diff
     if z.peek and not f then for _,a in ipairs(z.pred.heroes) do if a.t==u.t then diff=a.h-u.h end end end
     token(z,s,u,x,y,false,diff,doom[u])
    elseif ready then text("+",x-30,y-18,28,mint,60,"center") end
   end end
  end
 end
 if view==s.front then
  for l=1,6 do local v=s.foes[l]
   if v and (v.h>0 or f and type(f.info)=="table" and f.info[v.w.."/"..l.."/"..v.t]) then
    local x=xt(l);local diff
    if z.peek and not f then diff=(hp[v] or v.h)-v.h end
    token(z,s,v,x,EY,true,diff,doom[v])
    if hot(x-65,EY-82,130,155) then inspected=v end
   end
  end
 elseif orders then
  button("Back to the fighting",CW/2-168,560,336,52,function()z.view=s.front end)
 end
 arrows(z,s,view)
 -- the walls, along the foot of the field, while orders are given: lost, the front, the one in view; a diamond
 -- for each hero on it
 for i=1,orders and 6 or 0 do
  local x,y,w,h=B.layout.tile(i)
  local lost=i<s.front
  local front=i==math.min(6,s.front)
  local here=i==view
  local falling=orders and not lost and i<z.pred.front -- the forecast loses this wall this round
  box(x,y,w,h,lost and "0a0c14" or front and "3a2a14" or "141a28",.94)
  L.setLineWidth(front and 3 or 2)
  box(x,y,w,h,lost and "3a3f50" or front and gold or here and mint or "586277",1,true);L.setLineWidth(1)
  if falling then L.setLineWidth(2);box(x-4,y-4,w+8,h+8,red,.9,true);L.setLineWidth(1) end
  if front then col(gold);L.polygon("fill",x+w/2,y-8,x+w/2+6,y-2,x+w/2,y+4,x+w/2-6,y-2) end
  text(ROMAN[i],x,y+1,25,lost and "3a3f50" or front and gold or here and mint or grey,w,"center")
  if lost then text("×",x+w-24,y+3,24,"6a3038",24,"center")
  else
   local n=0;for _,u in ipairs(s.heroes) do if u.h>0 and u.w==i then n=n+1 end end
   for k=1,n do local dx=x+w/2+(k-(n+1)/2)*11;col(front and gold or mint);L.polygon("fill",dx,y+34,dx+4,y+38,dx,y+42,dx-4,y+38) end
   if orders and i>=s.front then buttons[#buttons+1]={x,y,w,h,function()z.view=i end,label="wall "..i} end
  end
 end
 box(0,0,CW,65,dark)
 text("Round "..s.turn.." / 7",24,19,21,white)
 text(W.walls[math.min(6,view)],CW/2-210,14,26,white,420,"center")
 -- the goal, in the header's right corner (Erik: good context, out of the way)
 text("Hold until dawn",CW-380,9,18,gold,360,"right")
 text("7 rounds, or kill Black Swerting",CW-380,34,15,grey,360,"right")
 return inspected or z.sel
end
-- The card for a unit selected or under the pointer: who, what they do, where they stand, what this round holds.
local function card(z,s,u)
 local p=z.pos and z.pos[u];if not p then return end
 local hp=select(1,forecast(z,s))
 local b=W.book[u.t];local enemy=s.foes[u.l]==u
 local lines={}
 local function add(t,c)lines[#lines+1]={t,c or grey} end
 if not enemy then
  add("On "..W.walls[u.w])
  if u.moved then add("Has moved this round.")
  elseif s.stair then add("West stair: may move to any wall.")
  else
   add("May move one wall at a time.")
   if (u.limit or 1)>s.front then add("Cannot return before "..W.walls[u.limit]..".") end
  end
  if s.fire and u.w>s.front then add("In reserve: +2 HP a round (hot walls).",mint) end
 end
 local after=hp[u]
 if after then
  if after<=0 then add(enemy and "Broken this round." or "Falls this round.",enemy and mint or red)
  elseif after<u.h then add(("Takes %d this round."):format(u.h-after),enemy and mint or red)
  elseif after>u.h then add(("Recovers %d this round."):format(after-u.h),mint)
  else add("Untouched this round.") end
 end
 local w,h=340,128+#lines*22
 local x=p[1]+70;if x+w>CW-8 then x=p[1]-70-w end
 local y=math.max(72,math.min(742-h-8,p[2]-h/2))
 box(x,y,w,h,"0c1020",.97);box(x,y,w,h,enemy and red or mint,1,true)
 face(u.t,x+12,y+12,70);box(x+12,y+12,70,70,enemy and red or mint,1,true)
 text(b[1],x+96,y+12,25,gold,w-104)
 text(W.power(s,u).." ATK      "..u.h.." / "..b[4].." HP",x+96,y+52,17,white,w-104)
 text(b[5],x+12,y+92,16,white,w-24)
 for i,ln in ipairs(lines) do text(ln[1],x+12,y+104+i*22,15,ln[2],w-24) end
end
-- The orders' buttons, a small cluster in the bottom-right corner over the art (no bar: Erik, 2026-12-17). Above
-- them, the flood and the pipes when there are any; above those, a word: what the round is doing, or why an order
-- was refused.
local function corner(z,s,f)
 local word
 if not f and not s.outcome then word=z.notice or (z.sel and z.sel.moved and "Already moved. Undo to change orders.") end
 local y=CH-56
 if not f and not s.outcome then
  local x=CW-14
  local function right(label,w,fn,on,yy) x=x-w;button(label,x,yy or y,w,42,fn,on);x=x-8 end
  right("End turn",128,function()play(z)end,true)
  right("Preview",104,function()z.peek=not z.peek end,z.peek)
  right("Undo",84,function()undo(z)end)
  if s.flood or s.bell then
   x=CW-14
   if s.bell then right("Pipes",96,function()change(z);W.knock(s);B.sfx("pipe_reply");refresh(z)end,nil,y-50) end
   if s.flood then right(s.release and "Flood primed" or "Flood   −5",140,function()change(z);W.toggleFlood(s);refresh(z)end,s.release,y-50) end
   y=y-50
  end
 end
 if word then
  local tw=fonts[17] and fonts[17]:getWidth(word) or #word*8
  box(CW-14-tw-24,y-40,tw+24,30,"0b0d18",.85);text(word,CW-14-tw-12,y-35,17,f and gold or white,tw+4,"left")
 end
end
function B.warDraw()
 local z=B.war;local f=z.frame;local s=f and f.state or z.s
 local w,h=L.getDimensions();sc=math.min(w/CW,h/CH);ox=(w-CW*sc)/2;oy=(h-CH*sc)/2
 L.push("all");L.origin();L.clear(.035,.045,.066);L.translate(ox,oy);L.scale(sc);buttons={}
 local u=board(z,s)
 if f and f.kind=="Flood" then box(0,512,CW,184,"328fc8",.32) end
 corner(z,s,f)
 if not f and not s.outcome then
  if z.note then SB.note(z.note,D) end
  if u then card(z,s,u) end
 elseif f and f.kind~="death" and f.kind~="fall" then
  -- (the round plays: the bar says what)
 else
  buttons={}
  local X=CW/2-474
  box(0,0,CW,CH,"030711",.67);box(X,249,948,308,dark);box(X,249,948,308,gold,1,true)
  if f and f.kind=="death" then
   local b=W.book[f.info];face(f.info,X+33,285,232);text(b[1],X+303,291,30,gold,600)
   text(b[6],X+303,360,24,white,580)
  elseif f then
   text(s.front>f.info+1 and "The line breaks" or W.walls[f.info].." has fallen",X+25,350,32,red,900,"center")
   text(s.front<=6 and "Fall back to "..W.walls[s.front] or "The gate gives way",X+25,425,21,white,900,"center")
  else
   text(s.outcome=="The captain fell" and "Black Swerting falls" or s.outcome,X+26,298,31,gold,900,"center")
   text(s.kills.." companies broken      /      "..#s.dead.." fallen      /      "..(7-s.front).." walls standing",X+26,373,20,white,900,"center")
   button("Walk the keep at dawn",CW/2-193,448,386,59,function()play(z)end,true)
  end
 end
 if z.scene then SB.draw(z.scene,D) end
 L.pop()
end
-- (tests) the centre of a button by its label, in the board's space; and the board's space to the window's
function B.buttonAt(label)
 for _,v in ipairs(buttons) do if v.label==label then return v[1]+v[3]/2,v[2]+v[4]/2 end end
end
function B.toWindow(x,y) return ox+x*sc,oy+y*sc end
return B

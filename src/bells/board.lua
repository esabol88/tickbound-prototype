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
local Sc=require("src.bells.scenery") -- the battlefield and its weather (Erik's Outworks pack)
local A=require("src.bells.siege_art") -- the second art pack (art/siege2: its INTEGRATION.md)
local WA=require("art.siege3.watch") -- the third: the seven watches, the lettering, the numbers (art/siege3)
local MA=require("art.siege4.muster") -- the fourth: the Muster (src/bells/muster.lua) and the weapon icons
local Mu -- (src/bells/muster.lua, required on first use: it needs the board's helpers)
local okS7,S7=pcall(require,"art.siege7.siege7") -- the Unsung's legend border (art round 7)
if not okS7 then S7=nil end
local smooth7={}
-- An Unsung's token: border, portrait, gem and sigil at three quarters, 96 across (Dunnmaw 192); false if none.
local function legendToken(t,fx,fy,alpha)
 local id=S7 and W.book[t] and W.book[t].unsung;if not id then return false end
 local wd=W.book[t].posts==2
 local p="portrait_"..id..(wd and "_wide" or "")
 if not smooth7[p] then local im=S7.cell(p,0);im:setFilter("linear","linear");smooth7[p]=true end
 local G=love.graphics -- (this sits above the board's own L)
 G.push();G.translate(fx,fy);G.scale(.75,.75);G.setColor(1,1,1,alpha or 1)
 S7.legend(id,"token",0,0,love.timer.getTime(),nil,nil,wd)
 G.pop();return true
end
B.S7=S7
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
-- Lettering: Cinzel for titles (25 px up), Atkinson Hyperlegible below (Erik: back from the pack's pixel faces; only
-- the damage numbers keep the third pack's drawn digits).
local function face_of(n)
 if not fonts[n] then fonts[n]=L.newFont("art/fonts/"..(n>=25 and "Cinzel-Bold" or "AtkinsonHyperlegible-Bold")..".ttf",n);fonts[n]:setFilter("linear","linear") end
 return fonts[n]
end
local function text(t,x,y,n,c,w,a)
 L.setFont(face_of(n));col(c or white);L.printf(t,x,y,w or 300,a or "left")
end
local function wrap(t,n,w) local f=face_of(n);local _,lines=f:getWrap(t,w);return lines,f:getHeight()*1.0+2 end
local function pic(name)
 if not img[name] then img[name]=L.newImage("art/bells/"..name..".png");img[name]:setFilter("linear","linear") end
 return img[name]
end
-- A portrait, d across at (x, y). lookRight: true or false turns it to look that way (the painted portraits look
-- one way or the other: src/bells/scenebook.lua LOOKS_RIGHT); nil draws it as painted, as the board does. Only the
-- champions' clash turns them to face each other (Erik, 2026-12-17: it matters only hero against champion).
local F6=require("src.bells.faces6") -- art round 6: the companies' own faces, Black Swerting's
local S6=F6.pack
-- The winter's stage for a siege (art round 6): the keep's six sieges across the winter, 1 2 2 3 4 4; Siege Mode
-- picks its own (B.winter, the 3 key).
function B.winterOf(s)
 if B.winter then return B.winter end
 return W.winterOf(s) -- (the rules' own: Cuthwulf's bees sleep in the deepest cold)
end
local function face(t,x,y,d,lookRight,alpha)
 local n=W.book[t][2];col("ffffff",alpha)
 local flip=lookRight~=nil and ((SB.LOOKS_RIGHT[t] or false)~=lookRight)
 if F6.draw(t,x,y,d,flip,alpha) then return end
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
local D={box=box,text=text,col=col,face_of=function(n) return face_of(n) end,S7=S7} -- for the set pieces (src/bells/scenebook.lua)
local function coords(x,y)return (x-ox)/sc,(y-oy)/sc end
local function hot(x,y,w,h)local u,v=coords(love.mouse.getPosition());return u>=x and u<x+w and v>=y and v<y+h end
-- The sword, heart and skull: the Outworks pack's 32 px masters (art/outworks/icons), drawn size across at (x, y).
local function icon(name,x,y,size,a)
 local im=Sc.image("icons/"..name..".png");if not im then return end
 L.setColor(1,1,1,a or 1);L.draw(im,math.floor(x+.5),math.floor(y+.5),0,size/32,size/32)
end
-- A skull, centred at (x, y), s across, beating slowly: beside a portrait the forecast says will fall this round.
local function skull(x,y,s)
 local k=1+.08*math.max(0,math.sin(love.timer.getTime()*4.2))
 icon("skull",x-s*k/2,y-s*k/2,s*k)
end
-- One of the pack's plates (art/outworks/ui) at any size: its bevelled corners kept, the rest stretched.
local slices={}
local function plate(name,x,y,w,h,a)
 local im=Sc.image("ui/"..name..".png");if not im then return false end
 local iw,ih=im:getDimensions();local c=10;local k=math.min(1,h/ih*1.4)
 if not slices[name] then
  local q={};local xs={0,c,iw-c,iw};local ys={0,c,ih-c,ih}
  for j=1,3 do for i=1,3 do q[#q+1]={L.newQuad(xs[i],ys[j],xs[i+1]-xs[i],ys[j+1]-ys[j],iw,ih),i,j} end end
  slices[name]=q
 end
 local cw=c*k;local xs={x,x+cw,x+w-cw};local ws={cw,w-2*cw,cw};local ys={y,y+cw,y+h-cw};local hs={cw,h-2*cw,cw}
 local sw={c,iw-2*c,c};local sh={c,ih-2*c,c}
 L.setColor(1,1,1,a or 1)
 for _,q in ipairs(slices[name]) do L.draw(im,q[1],xs[q[2]],ys[q[3]],0,ws[q[2]]/sw[q[2]],hs[q[3]]/sh[q[3]]) end
 return true
end
-- The ash burning through a portrait, smoothly: the pack's 12 frames at 12 a second, each fading into the next, and
-- fading out as the last frame comes (Erik: it hung on the last frames). a: the opacity, s: the scale, at (x, y).
local function ash(age,x,y,s,a)
 if age<0 then return end
 local p=age*12;local i=math.min(11,math.floor(p));local k=i<11 and p-i or 0
 local fade=(a or 1)*math.max(0,1-math.max(0,age-.8)/.45)
 if fade<=0 then return end
 local r,g,b=L.getColor()
 local im,q=A.cell("portrait_ash",i)
 L.setColor(r,g,b,fade*(1-k));L.draw(im,q,x,y,0,s,s,54,54)
 if k>0 then local im2,q2=A.cell("portrait_ash",i+1);L.setColor(r,g,b,fade*k);L.draw(im2,q2,x,y,0,s,s,54,54) end
end
-- The board in grey, for a portrait that has fallen.
local GREY
local function greyscale(on)
 if on then
  GREY=GREY or L.newShader("vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc){ vec4 p=Texel(t,uv)*c; float g=dot(p.rgb,vec3(.3,.59,.11))*.8; return vec4(g,g,g*1.05,p.a); }")
  L.setShader(GREY)
 else L.setShader() end
end
local function button(s,x,y,w,h,f,on)
 local over=hot(x,y,w,h)
 if not plate(on and "end_turn" or "undo",x,y,w,h) then
  box(x,y,w,h,on and "62401e" or over and "344153" or "1c2535")
  box(x,y,w,h,on and gold or over and mint or "586277",1,true)
 end
 if over then box(x+2,y+2,w-4,h-4,"ffffff",.08) end
 text(s,x,y+(h-22)/2,18,on and gold or white,w,"center")
 buttons[#buttons+1]={x,y,w,h,f,label=s}
end
-- Walls falling one after another (no one holding the next): the resolver gives one fall for the lot; the board plays
-- each wall's fall in turn, the later ones at twice the pace (Erik: only the last walls were seen to go).
local function cascade(frames)
 local out={}
 for _,f in ipairs(frames) do
  if f.kind=="fall" and f.state.front>f.info+1 then
   local last=f.state.front-1
   for w=f.info,last do
    local st=f.state
    if w<last then
     st=W.copy(f.state);st.front=w+1;st.outcome=nil
     for _,v in pairs(st.foes) do v.w=st.front end
    end
    out[#out+1]={kind="fall",info=w,state=st,hits=f.hits,cascade=w>f.info,chain=true}
   end
  else out[#out+1]=f end
 end
 return out
end
local function refresh(z)
 z.pred,z.frames=W.resolve(z.s)
 z.frames=cascade(z.frames)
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
 if k>0 then B.sfx("tramp");z.rally=now+.2 end
end
local WARM={"slash_1","slash_2","slash_3","impact_1","impact_2","heavy_hit","blood_1","blood_2","volley_arrow","volley_trail",
 "volley_thunk","heal_glow","portrait_ash","portrait_matte","target_attack_body","target_attack_head","target_attack_tail",
 "target_attack_ranged","target_threat_body","target_threat_head","target_threat_tail","target_threat_ranged","target_lethal_body",
 "target_lethal_head","target_lethal_tail","target_lethal_ranged","splash_1","splash_2","splash_3"}
function B.launch(s)
 B.text=nil;B.war={s=s,view=s.front,undo={},cine={}}
 if s.muster then -- a new siege: choose the defenders and their posts first (src/bells/muster.lua)
  Mu=Mu or require("src.bells.muster")
  B.war.muster=Mu.new(s,{face=face,text=text,col=col,box=box,icon=icon,greyscale=greyscale,coords=coords,face_of=face_of,
   sfx=function(n) B.sfx(n) end,extra=B.musterExtra})
  return
 end
 for _,n in ipairs(WARM) do pcall(A.cell,n,0) end
 WA.reset()
 if s.flood or s.release then for _,n in ipairs({"flood_surge","flood_churn","flood_drain"}) do pcall(A.cell,n,0) end end
 if s.bell then pcall(A.cell,"pipes_echo",0) end
 refresh(B.war)
 if not s.outcome then
  B.sfx("horn_start") -- (the horn as the round's host comes up)
  enter(B.war,nil)
  B.war.note=S.storyNote(s,B.notes) -- only what the board can't show: the campaign's lines for this siege
 end
end
-- Undo is one step deep within a round: each order replaces what undo would restore, so the last order can be
-- taken back (and the next one, and the next), but never an order before it.
local function change(z)
 z.undo={W.copy(z.s)};z.sel=nil;z.peek=nil;z.notice=nil
end
local function undo(z)
 if #z.undo>0 then z.s=table.remove(z.undo) end
 z.pipesAt=nil
 z.sel=nil;z.peek=nil;z.notice=nil;refresh(z)
end
local function choose(z,w,l)
 local s=z.s;local u=W.at(s,w,l)
 if z.sel and W.legal(s,z.sel,w,l) then
  local a=z.sel;local from=z.pos and z.pos[a]
  change(z);W.move(s,a,w,l);refresh(z);B.sfx("ui_place")
  if from then z.glide=z.glide or {};z.glide[a]={from[1],from[2],love.timer.getTime()} end
 elseif z.sel==u then z.sel=nil;z.notice=nil
 elseif u then z.sel=u;z.notice=nil;B.sfx("ui_pick")
 elseif z.sel then z.notice="That post is out of reach." end
end
local function advance(z)
 z.index=z.index+1;local f=z.frames[z.index]
 if f then
  z.frame=f;z.time=f.kind=="death" and 99 or f.kind=="fall" and B.FALL or f.kind=="Flood" and B.FLOOD or .75
  z.frameAt=love.timer.getTime() -- (the death waits for input: its ash runs on this clock, not the frozen countdown)
  z.stop=(f.kind=="Clash" or f.kind=="Flank" or f.kind=="Volley") and .085 or nil -- a beat's hit stop as the blows land
  if f.kind=="fall" then z.shake=.9 end
  local cut=S.pick(z.cine,f,z.s.turn) -- a set piece before this frame, if it is a moment that matters
  if cut then cut.t=0;cut.round=z.s.turn;z.scene=cut;B.sfx(cut.kind=="champion" and "edge" or "tramp") end
  B.sfx(({Clash="clash",Flank="hit",Volley="bow",Recovery="heal",Flood="slosh",death="death",fall="broken"})[f.kind] or "step")
 else
  z.frame=nil;z.index=nil;z.s=z.pred;B.r.battle=z.s;B.saved();z.view=z.s.front;z.undo={}
  local last=z.frames[#z.frames]
  buttons={};if not z.s.outcome then refresh(z);B.sfx("horn_start");enter(z,last and last.state.foes) else z.outcomeAt=love.timer.getTime();B.sfx(z.s.outcome=="Lost" and "horn_lost" or "horn_won") end
 end
end
local function play(z)
 if z.frame then return advance(z) end
 if z.s.outcome then buttons={};A.clear();return B.after(z.s) end
 z.sel=nil;z.peek=nil;z.notice=nil;z.note=nil;z.index=0;advance(z)
end
-- The fall of a wall, in seconds: the pack's 20 frames at 10 a second, the view easing back a wall as it settles,
-- then the word of it.
B.FALL=3.2;B.LOSTWALL=2.2 -- (on a loss: the wall's crumble, then the gate)
-- The flood, in seconds: the surge (1.2), the churn (1.0), the drain (1.0) (art/siege2 INTEGRATION.md 1).
B.FLOOD=3.2
function B.warUpdate(dt)
 local z=B.war
 if z.muster then
  Mu.update(z.muster,dt)
  local m=z.muster
  if m.wipeAt and love.timer.getTime()-m.wipeAt>=Mu.WIPE then -- the gates are shut: the siege opens behind them
   B.launch(Mu.commit(m));B.war.openAt=love.timer.getTime()
   B.hooks_save()
  end
  return
 end
 -- the host's rally: a beat of the drum and a wave of raised weapons, every so often while orders are given
 local now=love.timer.getTime()
 if not z.frame and not z.s.outcome and not z.scene then
  z.nextRally=z.nextRally or now+7
  if now>=z.nextRally then z.rally=now;z.nextRally=now+11+math.random()*5;B.sfx("drum") end
 end
 local goal=Sc.DAWN[math.max(1,math.min(7,(z.frame and z.frame.state or z.s).turn or 1))]
 z.dawn=z.dawn or goal;z.dawn=z.dawn+(goal-z.dawn)*math.min(1,dt/1.65*3)
 if z.shake then z.shake=z.shake-dt;if z.shake<=0 then z.shake=nil end end
 if z.stop then z.stop=z.stop-dt;if z.stop>0 then return end;z.stop=nil end
 if z.note then z.note.t=z.note.t+dt;if z.note.t>=z.note.dur then z.note=nil end end
 if z.scene then z.scene.t=z.scene.t+dt;if z.scene.t>=z.scene.dur then z.scene=nil end;return end
 if z.frame and z.frame.kind~="death" then z.time=z.time-dt*(z.frame.cascade and 2 or 1);if z.time<=0 then advance(z) end end
end
function B.warKey(k)
 local z=B.war
 if z.muster then return Mu.key(z.muster,k) end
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
 if z.muster then local u,v=coords(x,y);return Mu.click(z.muster,u,v,b) end
 if z.scene then z.scene=nil;return end
 if z.frame then return advance(z) end
 if b==2 then if not z.s.outcome then undo(z) end;return end
 x,y=coords(x,y)
 for _,v in ipairs(buttons) do if x>=v[1] and x<v[1]+v[3] and y>=v[2] and y<v[2]+v[4] then v[5]();return end end
end
-- A unit on the board: its portrait in the pack's frame, the sword and heart below it. A selected hero bobs; one
-- who has fallen goes grey and sheds ash.
-- The enemy captain's frame: gilded, with a warm glow breathing behind it and a crown over it, so he reads at a
-- glance as the one to kill (Erik, 2026-12-17).
local function captain(fx,fy)
 local t=love.timer.getTime();local k=.5+.5*math.sin(t*2.4)
 local glow=Sc.image("fx/glow.png")
 if glow then L.setBlendMode("add");L.setColor(1,.7,.3,.22+.14*k);L.draw(glow,fx+48,fy+50,0,1.25,1.4,96,96);L.setBlendMode("alpha") end
 L.setLineWidth(4);col("3a2408");L.rectangle("line",fx-2,fy-2,100,124,5,5)
 L.setLineWidth(2);col("f3c766");L.rectangle("line",fx-2,fy-2,100,124,5,5)
 col("fff0b8",.55+.45*k);L.setLineWidth(1);L.rectangle("line",fx+1,fy+1,94,118,4,4)
 for _,c in ipairs({{fx-2,fy-2},{fx+98,fy-2},{fx-2,fy+122},{fx+98,fy+122}}) do -- studs at the corners
  col("3a2408");L.polygon("fill",c[1],c[2]-6,c[1]+6,c[2],c[1],c[2]+6,c[1]-6,c[2])
  col("f3c766");L.polygon("fill",c[1],c[2]-4,c[1]+4,c[2],c[1],c[2]+4,c[1]-4,c[2])
 end
 -- the crown, over the top edge (art/siege3 watch_crown, glinting)
 L.setColor(1,1,1,1);WA.draw("watch_crown",t,fx+48,fy+4,1)
 L.setLineWidth(1)
end
-- The flood's crest reaches a lane this long after the surge begins (left to right).
local function crest(x) return .12*math.floor((x/Sc.K+90)/200) end
-- The Unsung's effects (art/siege7 board): a blow of theirs where it lands (the hawk's stoop, the headsman's
-- stroke, Dunnmaw's maul, Hrothmund refusing to fall), and what hangs over the host while they stand (the hawk on
-- Æsc's shoulder, the swarm or the sleeping bees, the bell's ring, the host's kin holding back from Ulfkell).
local FX={hawk="hawk_strike",execute="execute",maul="maul",unbending="unbending",swarm="swarm"}
local ADD={unbending=true,bell_ring=true}
local function fx7(id,age,x,y,a)
 if ADD[id] then L.setBlendMode("add","alphamultiply") end
 L.setColor(1,1,1,a or 1);S7.draw(id,age,x,y)
 L.setBlendMode("alpha","alphamultiply");L.setColor(1,1,1,1)
end
function B.unsungFx(z,s,u,x,y,isEnemy,f,tt)
 local now=love.timer.getTime()
 if f and type(f.hits)=="table" and tt then -- a blow being shown: its effect on whoever it lands on
  local key=u.w.."/"..u.l.."/"..u.t
  for _,h in ipairs(f.hits) do if h.fx and h.to==key and FX[h.fx] then fx7(FX[h.fx],.75-tt,x,y-11) end end
 end
 if f then return end -- (the lasting signs only while orders are given)
 local k=W.kind(u)
 if not isEnemy then
  if k=="hawk" and u.h>0 then fx7("hawk_perch",now,x+36,y-52) end
  if k=="swarm" and u.h>0 and W.winterOf(s)>=4 then fx7("swarm_sleep",0,x,y-30,.9) end
  return
 end
 if u.h<=0 then return end
 for _,h in ipairs(s.heroes) do if h.h>0 and math.abs(h.l-u.l)<=1 then
  local hk=W.kind(h)
  if hk=="swarm" and h.w<=s.front+1 and W.winterOf(s)<4 then fx7("swarm",now+u.l*.3,x,y-30,.8) end
  if hk=="ghost" then fx7("bell_ring",(now+h.l*.7)%2.4,x,y-11,.55) end
  if hk=="kinslayer" and s.turn==1 and h.w==s.front and h.l==u.l then fx7("hesitate",(now%1.6),x,y-70) end
 end end
end
local function token(z,s,u,x,y,isEnemy,diff,doomed)
 local f=z.frame
 -- the frame's clock for this card: .75 down to 0 as for any blow; in a flood, from the crest reaching its lane
 local tt=z.time
 if f and f.kind=="Flood" then tt=.75-math.max(0,math.min(.75,(B.FLOOD-z.time)-crest(x)-.25)) end
 if f and type(f.info)=="table" then
  diff=f.info[u.w.."/"..u.l.."/"..u.t]
  local phase=math.min(1,(.75-tt)*2.9)
  if f.kind=="Clash" and u.w==s.front then y=y+(isEnemy and -1 or 1)*math.sin(phase*math.pi)*39 end
  if diff and diff~=0 then x=x+math.sin(phase*math.pi*4)*(1-phase)*9 end
 end
 z.pos=z.pos or {};z.pos[u]={x,y}
 -- a hero just ordered to a new post glides there, a little arc, and lands in a puff of dust
 local g=z.glide and z.glide[u]
 if g then
  local p=(love.timer.getTime()-g[3])/.34
  if p>=1.6 then z.glide[u]=nil
  else
   if p>.85 then local r=math.min(1,(p-.85)/.75);local dust=Sc.image("fx/dust.png")
    if dust then L.setColor(1,1,1,.8*(1-r));L.draw(dust,Sc.dustCell(math.min(7,math.floor(r*8))),x,y+70,0,.9,.7,64,89) end
   end
   if p<1 then local e=1-(1-p)^3;x=g[1]+(x-g[1])*e;y=g[2]+(y-g[2])*e-math.sin(p*math.pi)*22 end
  end
 end
 -- rising out of the horde (enter): from below, a little past the post, then settling; a puff where it lands
 local rise=z.enter and z.enter[u]
 if rise then
  local p=(love.timer.getTime()-rise)/.5
  if p>=1 then z.enter[u]=nil
  elseif p<0 then return -- (still in the horde, waiting its turn)
  else
   p=math.max(0,p)
   local q=p-1;local e=1+2.3*q*q*q+1.3*q*q -- ease out, with a small overshoot
   if p>.55 then local r=(p-.55)/.45;col("cbb89a",.35*(1-r));L.ellipse("fill",x,y+74,30+r*44,6+r*6) end
   y=y+(1-e)*190
   L.push();L.translate(x,y);local k=.86+.14*math.min(1,e);L.scale(k,k);L.translate(-x,-y)
  end
 end
 local a=z.sel==u
 if a then y=y-3-2*math.sin(love.timer.getTime()*3.4) end
 local fx,fy=x-48,y-58 -- the frame, 96 x 120 (the pack's 128 x 160 at three quarters)
 local dead=u.h==0
 local legendary=not isEnemy and S7 and W.book[u.t].unsung
 if legendary then
  greyscale(dead);legendToken(u.t,(u.wide and x-96 or fx),fy-4);greyscale(false)
  if u.wide then fx=x-48 end
 else
 box(fx+4,fy+4,88,86,isEnemy and "531f26" or "153f46")
 greyscale(dead);face(u.t,fx+5,fy+4,86);greyscale(false)
 end
 -- the blow's art between the portrait and its frame (INTEGRATION.md 2, 7, 9)
 if f and diff and diff~=0 then
  local age=.75-tt;local cx,cy=x,y-11
  local n=(u.l+(s.turn or 1))%3+1
  L.setColor(1,1,1,1)
  if diff>0 then A.draw("heal_glow",age,x,y+2,.75)
  elseif f.kind=="Clash" or f.kind=="Flank" then
   A.draw("slash_"..n,age,cx,cy,.75)
   if dead then A.draw("heavy_hit",age-.09,cx,cy,.75) else A.draw("impact_"..(n%2+1),age-.09,cx,cy,.75) end
   if diff<=-5 and n==1 then A.draw("blood_"..((u.l%2)+1),age-.1,cx,cy+6,.75) end
  elseif dead and f.kind~="Flood" then A.draw("heavy_hit",age,cx,cy,.75) end
  if dead then L.setColor(1,1,1,1);ash(age-.1,fx+48,fy+47,86/108) end
 end
 if f and f.kind=="Flood" and diff and diff<0 then L.setColor(1,1,1,1);A.draw("splash_"..(u.l%3+1),(B.FLOOD-z.time)-crest(x),x,EY+16,.83) end
 local fr=Sc.image(isEnemy and "ui/frame_enemy.png" or "ui/frame_ally.png")
 if legendary then box(fx+2,fy+90,92,28,"0b1431",.9);L.setLineWidth(1.5);box(fx+2,fy+90,92,28,"b4c2d9",.8,true);L.setLineWidth(1) -- (the stats' plate under a legend)
 elseif fr then L.setColor(1,1,1,1);L.draw(fr,fx,fy,0,.75,.75) else box(fx,fy,96,120,isEnemy and red or mint,1,true) end
 if u.t=="B" then captain(fx,fy) end
 if a then L.setLineWidth(3);box(fx+1,fy+1,94,88,gold,1,true);L.setLineWidth(1) end
 -- attack and health as the pack's sword and heart (no name plate: the card names them)
 -- the unit's own weapon (art/siege4 muster_weapon: axes for axemen, spears for spearmen), rimmed teal or red
 local wp=MA.spec("muster_weapon") and MA.manifest()
 local bw=W.book[u.t].weapon
 local im,q=MA.cell(isEnemy and "muster_weapon_enemy" or "muster_weapon_ally",wp.weapons.byUnit[u.t] or (type(bw)=="number" and bw) or wp.weapons.fallback)
 if type(bw)=="string" and F6.pack then local ok,i2,q2=pcall(F6.pack.cell,"weapon_"..bw,isEnemy and 1 or 0);if ok then im,q=i2,q2 end end
 if legendary then im,q=S7.cell("weapon_"..W.book[u.t].unsung,0) end
 L.setColor(1,1,1,1);L.draw(im,q,fx+3,fy+92,0,24/32,24/32)
 text(tostring(W.power(s,u)),fx+26,fy+93,17,white,24,"center")
 icon("heart",fx+50,fy+92,24);text(tostring(u.h),fx+73,fy+93,17,white,24,"center")
 if S7 then B.unsungFx(z,s,u,x,y,isEnemy,f,tt) end
 if diff and diff~=0 then
  local c=diff<0 and red or mint
  if f then -- the blow: a flash on the portrait, the number popping and floating up
   box(fx+4,fy+4,88,86,diff<0 and "e45137" or mint,math.max(0,tt-.36)*.6)
   local age=.75-tt;local p=math.min(1,age/.6)
   WA.number(diff,isEnemy,false,x+36,y-44-p*20,age,1-math.max(0,p-.75)*2)
  else WA.number(diff,isEnemy,false,x+36,y-46,nil,1) end
 end
 if dead then -- ash drifting up off the fallen
  local t=love.timer.getTime();local ash=Sc.image("fx/ash.png")
  if ash then for i=1,7 do local p=(t*.45+i*.143)%1;L.setColor(.75,.72,.7,math.sin(p*math.pi)*.8)
   L.draw(ash,fx+10+((i*37)%76)+math.sin(t*1.3+i)*5,fy+86-p*80,0,1,1) end end
 end
 if u.moved and not z.frame and not s.outcome then box(fx,fy,96,120,"070a14",.42) end -- (moved this round: done until the next)
 if doomed then skull(x-64,y-10,28) end -- (beside the portrait, clear of the moved marker at its corner)
 if rise and z.enter[u] then L.pop() end
end
local function xt(i)return 222+(i-1)*148 end
local function rowY(d)return 409-d*228 end -- (the pack's 296 between walls, at its scale)
B.layout={CW=CW,CH=CH,EY=EY,xt=xt,rowY=rowY,tile=function(i)return 24+(i-1)*114,748,104,48 end}
-- Arrows in a volley: the host's bows at the hero opposite; Hrefna's down her lane from wherever she stands. Two
-- arrows a shooter, a beat apart, each on a bowed path, turned along its flight, with a short streak behind it and
-- a puff where it lands on the edge of the target's portrait.
-- One arrow in flight: the pack's arrow turned along its path (its pivot at the tip), the trail behind the shaft.
local function arrow(x,y,dx,dy)
 local r=math.atan2(dy,dx)
 L.setColor(1,1,1,1)
 A.draw("volley_trail",love.timer.getTime(),x-dx*34,y-dy*34,.8,.8,r)
 A.draw("volley_arrow",0,x,y,.8,.8,r)
end
local function arrows(z,s,view)
 local f=z.frame
 if not (f and f.kind=="Volley" and type(f.info)=="table") then return end
 local p=math.max(0,(.75-z.time)/.55)
 local shots={}
 for key,d in pairs(f.info) do if d<0 then
  local w,l,t=key:match("^(%d+)/(%d+)/(.+)$");w,l=tonumber(w),tonumber(l)
  if S.HEROES[t] or (W.book[t] and #t>1) then -- (from the bow that shot, which may stand in another lane: rules.lua's bows)
   local fl=l
   for _,h in ipairs(f.hits or {}) do local bl=h.to==key and h.from and h.from:match("^%d+/(%d+)/b$");if bl then fl=tonumber(bl) end end
   shots[#shots+1]={xt(fl),EY-52,xt(l),rowY(w-view)+44,l}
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
  elseif q>=1 then -- the thunk where it lands, along the last of its path (it runs out its 0.26 s)
   local x0,y0=at(.98);local x1,y1=at(1)
   L.setColor(1,1,1,1);A.draw("volley_thunk",(q-1)*.72*.55,x1,y1,.8,.8,math.atan2(y1-y0,x1-x0))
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
-- The watch of the night a round falls in: the siege on its own has seven rounds, one a watch; the keep's shorter
-- sieges spread theirs over the same night, so the last round is always dawn.
local function watch(s,t)
 local n=s.rounds or #W.wavesOf(s)
 if n>=7 or n<=1 then return math.max(1,math.min(7,t or 1)) end
 return math.max(1,math.min(7,1+math.floor(((t or 1)-1)*6/(n-1)+.5)))
end
local function board(z,s)
 local f=z.frame;local view=f and math.min(6,s.front) or math.min(6,z.view)
 -- a wall falling: its collapse plays where it stood (a row below the new front), then the view eases back a wall
 local fall=f and f.kind=="fall" and (B.FALL-z.time)
 -- the last wall: no wall behind it to ease back to, so it comes down where it stands, in front of the keep, and
 -- stays down (the loss does not raise it to bring it down again)
 local last=fall and f.info>=6
 local slide=0
 if fall and not last then local q=math.max(0,math.min(1,(fall-1.6)/1.0));slide=-(rowY(0)-rowY(1))*(1-q*q*(3-2*q)) end
 local t=love.timer.getTime();local dawn=z.dawn or 0
 local lost=not f and s.outcome=="Lost" and (function() z.outcomeAt=z.outcomeAt or t;return t-z.outcomeAt end)()
 Sc.round=watch(s,(f and f.state or s).turn)
 Sc.ground(CW,CH)
 -- the winter deepening (art round 6, art/siege6): four stages by siege, on their own layers over the walls
 local st=S6 and B.winterOf(s)
 if st and z.winter~=st then z.winter=st;S6.useStage(st) end
 local function sky(layer)
  if not st or (layer=="wind" and st<3) then return end
  local id=(layer=="frost" or layer=="wind") and layer.."_"..st or "fall_"..st.."_"..layer
  local sp=S6.spec(id);local k=Sc.K*(sp.scale or 1)
  L.setColor(1,1,1,1);S6.draw(id,t,0,CH-1024*Sc.K,k)
 end
 sky("far")
 if view>=5 then -- the keep behind the innermost wall, when it is near; on a loss, its gate giving way
  local topVI=Sc.wallTop(rowY(6-view)+slide);Sc.keep(topVI)
  -- (on a loss, only once the wall before it is down: Erik, the gate went first)
  if lost and lost>=B.LOSTWALL then L.setColor(1,1,1,1);A.draw("gate_breach",lost-B.LOSTWALL,768*Sc.K,topVI+122*Sc.K,Sc.K,Sc.K,0,true) end
 end
 local won=not f and (s.outcome=="Dawn" or s.outcome=="The captain fell")
 for d=1,0,-1 do local w=view+d
  -- on a loss the wall the heroes held comes down (the same crumble as a fall), before the gate gives way
  local state=d==0 and lost and "ruin" or nil
  if last and d==0 then state=fall<2 and {collapse=fall/2} or "ruin" end
  if w<=6 then Sc.wall(Sc.wallTop(rowY(d)+slide),d==1 and "rear" or "front",t,w,dawn,state)
   if st and not state then L.setColor(1,1,1,1);S6.drift(st,w,0,Sc.wallTop(rowY(d)+slide),Sc.K) end -- (no snow over a ruin)
  end
  if d==1 then Sc.fog(Sc.wallTop(rowY(0)+slide),t,1,CW) end
 end
 if fall and not last then Sc.wall(Sc.wallTop(rowY(-1)+slide),"front",t,f.info,dawn,fall<2 and {collapse=fall/2} or "ruin") end
 if view==math.min(6,s.front) then -- (on a loss, the host stays at the last wall as the gate goes)
  local lift=0
  if z.enter and next(z.enter) then lift=6 end
  if fall then lift=lift+14*math.sin(math.min(1,fall/2.6)*math.pi) end
  local age=z.rally and t-z.rally
  sky("mid")
  Sc.horde(Sc.wallTop(rowY(0)),t,lift,CW,age and age>=0 and age<2.6 and age or nil)
 end
 Sc.fog(Sc.wallTop(rowY(0)+slide),t,2,CW);Sc.fog(Sc.wallTop(rowY(0)+slide),t,3,CW)
 if st then sky("wind");sky("near");sky("frost") else Sc.snow(t,0,65,CW,CH-65) end
 WA.clock(watch(s,(f and f.state or s).turn),t);L.setColor(1,1,1,1);WA.grade(0,65,CW,CH-65) -- the watch's light
 if f and f.kind=="Flood" then -- the surge, the churn, the drain, behind the host's cards
  local age=B.FLOOD-z.time;L.setColor(1,1,1,1)
  if age<1.2 then A.draw("flood_surge",age,0,512,Sc.K)
  elseif age<2.2 then A.draw("flood_churn",age-1.2,0,512,Sc.K)
  else L.setColor(1,1,1,math.min(1,(B.FLOOD-age)/.3+.0));A.draw("flood_drain",age-2.2,0,512,Sc.K,Sc.K,0,true) end
 end
 if won then -- dawn on the field itself: no sky in a view looking down; the light comes in low across the walls
  z.outcomeAt=z.outcomeAt or t
  local k=math.min(1,(t-z.outcomeAt)/1.0)
  L.setBlendMode("add");L.setColor(1,.66,.32,.2*k);L.rectangle("fill",0,65,CW,CH-65)
  L.setColor(1,.85,.6,.8*k);A.draw("victory_rays",t-z.outcomeAt,40,230,Sc.K*1.6,Sc.K*1.6,-.3,true)
  L.setBlendMode("alpha")
 end
 if z.pipesAt then L.setColor(1,1,1,1);if not A.draw("pipes_echo",love.timer.getTime()-z.pipesAt,592,rowY(0),Sc.K) then z.pipesAt=nil end end
 local orders=not f and not s.outcome
 z.pos={}
 local hp,doom={},{}
 if orders then hp,doom=forecast(z,s) end
 local inspected
 for d=0,1 do
  local w=view+d;local y=rowY(d)+slide
  if w<=6 then
   for l=1,6 do if W.valid(w,l) then
    local x=xt(l);local u=W.at(s,w,l);if u and u.wide then if u.l==l then x=(xt(l)+xt(l+1))/2 else u=nil end end;if not u and f and type(f.info)=="table" then for _,a in ipairs(s.heroes) do if a.w==w and a.l==l and f.info[w.."/"..l.."/"..a.t] then u=a end end end;local over=hot(x-65,y-72,130,144)
    -- a post shows only while a hero is being placed, and only where they can go (Erik: let the art breathe)
    local ready=z.sel and W.legal(s,z.sel,w,l)
    if ready then -- a faint blue open square (Erik preferred it to the pack's standards, banners.png)
     box(x-51,y-61,102,126,"20695f",over and .5 or .3)
     L.setLineWidth(2);box(x-51,y-61,102,126,mint,over and 1 or .55,true);L.setLineWidth(1)
    end
    if orders then buttons[#buttons+1]={x-65,y-72,130,144,function()choose(z,w,l)end} end
    if u then
     if over then inspected=u end
     local diff
     if z.peek and not f then for _,a in ipairs(z.pred.heroes) do if a.t==u.t then diff=a.h-u.h end end end
     token(z,s,u,x,y,false,diff,doom[u])
    end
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
 if fall then Sc.breachDust(Sc.wallTop(rowY(last and 0 or -1)+slide),fall,CW) end
 -- the walls, along the foot of the field, while orders are given: lost, the front, the one in view; a diamond
 -- for each hero on it
 for i=1,orders and 6 or 0 do
  local x,y,w,h=B.layout.tile(i)
  local lost=i<s.front
  local front=i==math.min(6,s.front)
  local here=i==view
  local falling=orders and not lost and i<z.pred.front -- the forecast loses this wall this round
  if not plate(front and "selected" or "slot",x,y,w,h,lost and .55 or 1) then
   box(x,y,w,h,lost and "0a0c14" or front and "3a2a14" or "141a28",.94)
   L.setLineWidth(front and 3 or 2)
   box(x,y,w,h,lost and "3a3f50" or front and gold or here and mint or "586277",1,true);L.setLineWidth(1)
  end
  if here and not front then L.setLineWidth(2);box(x+1,y+1,w-2,h-2,mint,.9,true);L.setLineWidth(1) end
  if falling then L.setLineWidth(2);box(x-4,y-4,w+8,h+8,red,.9,true);L.setLineWidth(1) end
  if front then col(gold);L.polygon("fill",x+w/2,y-8,x+w/2+6,y-2,x+w/2,y+4,x+w/2-6,y-2) end
  -- the numeral set by its capitals, clear of the plate's top edge (Erik: they sat too high): centred in the plate,
  -- or in the part above the heroes' pips when there are some
  local pips=false;for _,u in ipairs(s.heroes) do if u.h>0 and u.w==i then pips=true end end
  local nf=face_of(22);local cap=22*.7
  local top=pips and y+(32-cap)/2+1 or y+(h-cap)/2
  text(ROMAN[i],x,top-(nf:getAscent()-cap),22,lost and "3a3f50" or front and gold or here and mint or grey,w,"center")
  if lost then text("×",x+w-24,y+3,24,"6a3038",24,"center")
  else
   local n=0;for _,u in ipairs(s.heroes) do if u.h>0 and u.w==i then n=n+1 end end
   for k=1,n do local dx=x+w/2+(k-(n+1)/2)*11;col(front and gold or mint);L.polygon("fill",dx,y+34,dx+4,y+38,dx,y+42,dx-4,y+38) end
   if orders and i>=s.front then buttons[#buttons+1]={x,y,w,h,function()z.view=i end,label="wall "..i} end
  end
 end
 -- the header: the watch's tracker (moon to sun), the wall's name, the goal (art/siege3)
 -- the header: the watch's plate and tracker (moon to sun), the wall's name, the goal (art/siege3; Cinzel lettering)
 L.setColor(1,1,1,1);WA.draw("watch_header",0,0,0,CW/1536,65/64)
 local tim,tq=WA.cell("watch_track",(WA.round or 1)-1);L.draw(tim,tq,18,12,0,.94,1)
 WA.draw("watch_goal",0,834,4)
 text(W.walls[math.min(6,view)],CW/2-190,13,27,gold,380,"center")
 if S6 and W.armour then -- the wall's shelter beside its name (art round 6): 0, 1 or 2 from every blow
  local nw=face_of(27):getWidth(W.walls[math.min(6,view)])
  L.setColor(1,1,1,1);S6.draw("shelter",W.armour[math.min(6,view)] or 0,CW/2+nw/2+10,16,1.25)
 end
 text("Hold until dawn",838,7,18,gold,332,"center")
 text(((z.s.rounds or 7)==7 and "7 rounds, or kill the enemy captain" or z.s.rounds.." rounds"),838,31,15,grey,332,"center")
 return inspected or z.sel
end
-- Targeting (INTEGRATION.md 4): for the unit selected or under the pointer, an arrow to each unit it will strike this
-- round (gold) and from each that will strike it (red); bright with a skull where the blow kills; dashed for bows.
-- From the resolver's own record of who struck whom (rules.lua strike: frame.hits), up to the first wall to fall.
local subq={}
local function strip(name,f,c)
 local key=name..f..":"..c
 if not subq[key] then
  local im,q=A.cell(name,f);local qx,qy=q:getViewport()
  subq[key]={im,L.newQuad(qx+c,qy,2,24,im:getDimensions())}
 end
 return subq[key][1],subq[key][2]
end
local function bezier(p,t)
 local u=1-t
 return u*u*p[1]+2*u*t*p[3]+t*t*p[5],u*u*p[2]+2*u*t*p[4]+t*t*p[6]
end
local function inside(x,y,r) return x>r[1] and x<r[1]+r[3] and y>r[2] and y<r[2]+r[4] end
local function pointer(set,ranged,ax,ay,bx,by,bow)
 -- a quadratic curve, trimmed to the outside of both cards (their lower 28 px, the stats, kept clear)
 local dx,dy=bx-ax,by-ay;local len=math.sqrt(dx*dx+dy*dy);if len<1 then return end
 local nx,ny=-dy/len,dx/len
 local p={ax,ay,(ax+bx)/2+nx*len*.18*bow,(ay+by)/2+ny*len*.18*bow,bx,by}
 local ra,rb={ax-74,ay-68,148,144},{bx-74,by-68,148,144} -- (the whole card, its stats included, and a margin)
 local t0,t1=0,1
 for i=0,80 do local x,y=bezier(p,i/80);if not inside(x,y,ra) then t0=i/80;break end end
 for i=80,0,-1 do local x,y=bezier(p,i/80);if not inside(x,y,rb) then t1=i/80;break end end
 if t1<=t0 then return end
 local pts,acc={},0
 local px,py=bezier(p,t0)
 for i=0,48 do local x,y=bezier(p,t0+(t1-t0)*i/48);acc=acc+math.sqrt((x-px)^2+(y-py)^2);pts[#pts+1]={x,y,acc};px,py=x,y end
 local total=acc;local k=.72;local fr=math.floor(love.timer.getTime()*12)%8
 local body="target_"..set..(ranged and "_ranged" or "_body")
 local function at(d)
  for i=2,#pts do if pts[i][3]>=d then local a,b=pts[i-1],pts[i];local q=(d-a[3])/math.max(.001,b[3]-a[3])
   return a[1]+(b[1]-a[1])*q,a[2]+(b[2]-a[2])*q,math.atan2(b[2]-a[2],b[1]-a[1]) end end
  local a,b=pts[#pts-1],pts[#pts];return b[1],b[2],math.atan2(b[2]-a[2],b[1]-a[1])
 end
 L.setColor(1,1,1,1)
 local stop=total-26*k
 local d=6*k
 while d<stop do
  local x,y,r=at(d);local c=math.floor(((d/k)%32)/2)*2
  local im,q=strip(body,fr,31-c<0 and 0 or c)
  L.draw(im,q,x,y,r,k*1.05,k,0,12)
  d=d+2*k
 end
 local x,y,r=at(0);A.draw("target_"..set.."_tail",love.timer.getTime(),x,y,k,k,r)
 x,y,r=at(total);A.draw("target_"..set.."_head",love.timer.getTime(),x,y,k,k,r)
end
local function targets(z,s,u)
 if not (z.frames and z.pos and z.pos[u]) then return end
 local key=u.w.."/"..u.l.."/"..u.t
 local units={};for _,h in ipairs(s.heroes) do units[h.w.."/"..h.l.."/"..h.t]=h end
 for l=1,6 do local v=s.foes[l];if v then units[v.w.."/"..l.."/"..v.t]=v end end
 local list,seen={},{}
 for _,fr in ipairs(z.frames) do
  if fr.kind=="fall" then break end
  for _,h in ipairs(fr.hits or {}) do
   if h.n<0 and h.from and (h.from==key or h.to==key) and h.from~=h.to then
    local id=h.from..">"..h.to..">"..(fr.kind=="Volley" and "r" or "m")
    local e=seen[id]
    if not e then e={from=h.from,to=h.to,ranged=fr.kind=="Volley",out=h.from==key};seen[id]=e;list[#list+1]=e end
    e.lethal=e.lethal or h.lethal
   end
  end
 end
 for _,e in ipairs(list) do
  local a,b=units[e.from],units[e.to]
  local pa,pb=a and z.pos[a],b and z.pos[b]
  if pa and pb then
   local ax,ay,bx,by=pa[1],pa[2]-10,pb[1],pb[2]-10
   if math.abs(ax-bx)<4 then local o=e.out and -22 or 22;ax,bx=ax+o,bx+o end -- (same lane: out on the left, in on the right)
   pointer(e.lethal and "lethal" or e.out and "attack" or "threat",e.ranged,ax,ay,bx,by,e.out and 1 or -1)
  end
 end
end
-- The card for a unit selected or under the pointer: who, what they do, where they stand, what this round holds.
local function card(z,s,u)
 -- only what the board can't show (Erik, 2026-12-17, minimize2.png): the name and what they do; a line more only
 -- when a rule binds this one unusually (the arrows show the round's blows, the card its numbers and its wall)
 local p=z.pos and z.pos[u];if not p then return end
 local b=W.book[u.t];local enemy=s.foes[u.l]==u
 local extra
 if not enemy then
  if not s.stair and not u.moved and (u.limit or 1)>s.front then extra="Cannot return before "..W.walls[u.limit].."."
  elseif s.fire and u.w>s.front then extra="In reserve: +"..(s.keep and 1 or 2).." HP a round (hot walls)." end
  if s.promise==u.t then extra=(extra and extra.."\n" or "").."The promise: survives one killing blow." end
  if s.drill and s.turn<=(s.drill2 and 2 or 1) then extra=(extra and extra.."\n" or "").."Drilled: +1 attack this round." end
  local ar=W.armour and W.armour[u.w] or 0 -- (the wall's shelter: a rule the board shows nowhere else)
  if ar>0 then extra=(extra and extra.."\n" or "")..W.walls[u.w].." takes "..ar.." from every blow." end
 end
 local w=300
 local ab,lh=wrap(b[5],16,w-28);local ex,eh=wrap(extra or "",15,w-28)
 local h=50+#ab*lh+(extra and 8+#ex*eh or 0)+12
 local x=p[1]+62;if x+w>CW-8 then x=p[1]-62-w end
 local y=math.max(72,math.min(742-h-8,p[2]-58))
 L.setColor(1,1,1,1);A.panel(enemy and "hover_host" or "hover_panel",x,y,w,h)
 text(b[1],x+14,y+10,25,gold,w-28)
 text(b[5],x+14,y+46,16,white,w-28)
 if extra then text(extra,x+14,y+54+#ab*lh,15,mint,w-28) end
end
-- The orders' buttons, a small cluster in the bottom-right corner over the art (no bar: Erik, 2026-12-17). Above
-- them, the flood and the pipes when there are any; above those, a word: what the round is doing, or why an order
-- was refused.
local function corner(z,s,f)
 local word
 if not f and not s.outcome then word=z.notice or (z.sel and z.sel.moved and "Already moved this round.") end
 local y=CH-56
 if not f and not s.outcome then
  local x=CW-14
  local function right(label,w,fn,on,yy) x=x-w;button(label,x,yy or y,w,42,fn,on);x=x-8 end
  right("End turn",128,function()play(z)end,true)
  right("Preview",104,function()z.peek=not z.peek end,z.peek)
  if S6 and #z.undo==0 then -- nothing to take back this round (art round 6's spent plate)
   x=x-84;L.setColor(1,1,1,1);S6.draw("undo_spent",0,x,y,84/104,42/64);text("Undo",x,y+10,18,"8c93a8",84,"center");x=x-8
  else right("Undo",84,function()undo(z)end) end
  if s.flood or s.bell or W.canCut(s) then
   x=CW-14
   -- the tunnel (the keep's campaign): bury this round's wave and give up the wall, everyone falling back alive
   if W.canCut(s) then right(s.cut and "Cancel the retreat" or "Bury the wave, lose the wall",s.cut and 190 or 250,function()change(z);s.cut=not s.cut;s.release=nil;refresh(z)end,s.cut,y-50) end
   if s.bell and not s.cut then right("Pipes",96,function()change(z);W.knock(s);B.sfx("pipe_reply");refresh(z);z.pipesAt=love.timer.getTime() end,nil,y-50) end
   if s.flood and not s.cut then right(s.release and "Flood primed" or "Flood   −"..(s.keep and 3 or 5),140,function()change(z);W.toggleFlood(s);refresh(z)end,s.release,y-50) end
   y=y-50
  end
 end
 if word then
  local tw=face_of(17):getWidth(word)
  box(CW-14-tw-24,y-40,tw+24,30,"0b0d18",.85);text(word,CW-14-tw-12,y-35,17,f and gold or white,tw+4,"left")
 end
end
-- A fallen hero's portrait burning away (INTEGRATION.md 7): the portrait masked by the matte's alpha, then the
-- ash over it, held on its last cell.
local MATTE,canvas
local function ashen(t,x,y,d,age)
 canvas=canvas or L.newCanvas(232,232)
 MATTE=MATTE or L.newShader("vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc){ return vec4(1.0,1.0,1.0,Texel(t,uv).a); }")
 L.push("all");L.setCanvas(canvas);L.origin();L.clear(0,0,0,0);L.setScissor()
 face(t,0,0,232)
 L.setBlendMode("multiply","premultiplied");L.setShader(MATTE);L.setColor(1,1,1,1)
 A.draw("portrait_matte",age,116,116,232/108,232/108,0,true)
 L.pop()
 L.setColor(1,1,1,1);L.draw(canvas,x,y)
 -- the char fades once the burn is done (no square left behind), and a grey ghost of them comes back, faintly
 local ghost=math.max(0,math.min(1,(age-1.0)/.8))
 if ghost>0 then greyscale(true);face(t,x,y,232,nil,.32*ghost);greyscale(false) end
 L.setColor(1,1,1,1);ash(age,x+116,y+116,232/108)
end
function B.warDraw()
 local z=B.war;local f=z.frame;local s=f and f.state or z.s
 local w,h=L.getDimensions();sc=math.min(w/CW,h/CH);ox=(w-CW*sc)/2;oy=(h-CH*sc)/2
 L.push("all");L.origin();L.clear(.035,.045,.066);L.translate(ox,oy);L.scale(sc);buttons={}
 L.setScissor(ox,oy,CW*sc,CH*sc)
 if z.muster then Mu.draw(z.muster);L.setScissor();L.pop();return end
 if z.shake then local a=7*z.shake;local t=love.timer.getTime();L.translate(math.sin(t*61)*a,math.cos(t*47)*a*.6) end
 local u=board(z,s)
 corner(z,s,f)
 if not f and not s.outcome then
  if z.note then SB.note(z.note,D) end
  if u then targets(z,s,u);card(z,s,u) end
 elseif f and f.kind~="death" and f.kind~="fall" then
  -- (the round plays: the bar says what)
 elseif f and f.kind=="fall" then
  -- (the wall comes down in the open; the word of it after, in a band)
  local age=B.FALL-z.time-2.0
  -- no banner when no one stands on any wall still ahead: the siege is about to be lost, and that says it (Erik)
  local waiting=false;for _,u in ipairs(s.heroes) do if u.h>0 and u.w>=s.front then waiting=true end end
  if age>0 and waiting then
   L.setColor(1,1,1,1);WA.draw("watch_breach_drop",age,592,298,.90,.90,0,true)
   local a=math.max(0,math.min(1,(age-.22)*7))
   if a>0 then
    local held=false;for _,u in ipairs(s.heroes) do if u.h>0 and u.w==s.front then held=true end end
    L.setFont(face_of(28));col("fff2d9",a);L.printf(s.front>f.info+1 and "The line breaks" or W.walls[f.info].." has fallen",0,262,CW,"center")
    L.setFont(face_of(17));col("ffe5c8",a)
    L.printf(s.front>6 and "The gate gives way" or held and (f.chain and "The host comes on to " or "Fall back to ")..W.walls[s.front] or "No one holds "..W.walls[s.front],0,301,CW,"center")
   end
  end
 else
  buttons={}
  local X=CW/2-474
  local now=love.timer.getTime()
  z.outcomeAt=z.outcomeAt or now
  -- a loss: the gate gives way (in the board, behind) before the word of it covers it
  -- (a win: the sun comes up over the walls first, and the board stays lit under the word of it)
  local wait=(not f and s.outcome) and (s.outcome=="Lost" and B.LOSTWALL+1.6 or 2.6)-(now-z.outcomeAt) or 0
  if not f and s.outcome and s.outcome~="Lost" then -- then the one view with a horizon: the sun over the pass
   local age=now-z.outcomeAt-1.0
   if age>0 then SB.dawn(D,age,s,math.min(1,age/.8)) end
  end
  if wait<=0 then
  local won=not f and s.outcome~="Lost"
  box(0,0,CW,CH,"030711",won and .25 or .67);L.setColor(1,1,1,1);A.panel("outcome_panel",X,249,948,308)
  if f and f.kind=="death" then
   local b=W.book[f.info];ashen(f.info,X+33,285,232,now-(z.frameAt or now));text(b[1],X+303,291,30,gold,600)
   text(b[6],X+303,360,24,white,580)
  else
   text(s.outcome=="The captain fell" and "Black Swerting falls" or s.outcome,X+26,298,31,gold,900,"center")
   text(s.kills.." companies broken      /      "..#s.dead.." fallen      /      "..(7-s.front).." walls standing",X+26,373,20,white,900,"center")
   button("Walk the keep at dawn",CW/2-193,448,386,59,function()play(z)end,true)
  end
  end
 end
 if z.scene then SB.draw(z.scene,D) end
 if z.openAt and not Mu.drawOpen(love.timer.getTime()-z.openAt) then z.openAt=nil end -- (the gates opening on the board)
 L.setScissor()
 L.pop()
end
-- The mouse wheel: scrolls the Muster's company.
function B.warWheel(dx,dy) local z=B.war;if z and z.muster then Mu.wheel(z.muster,dy) end end
-- (a save once the defenders are set, so a reload does not muster again)
function B.hooks_save() local ok,H=pcall(require,"src.bells.host");if ok and H.hooks and H.hooks.save then H.hooks.save() end end
-- (tests) the centre of a button by its label, in the board's space; and the board's space to the window's
function B.buttonAt(label)
 for _,v in ipairs(buttons) do if v.label==label then return v[1]+v[3]/2,v[2]+v[4]/2 end end
end
function B.toWindow(x,y) return ox+x*sc,oy+y*sc end
return B

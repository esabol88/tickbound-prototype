-- Hold Until Dawn (the Three Bells siege, SCYLD-Siege-Handoff.zip demo/src/bellwar.lua). One resolver supplies
-- both the preview and the played sequence. Kept as supplied but for W.new's campaign options, two exports (align,
-- reinforce) used when a saved siege is loaded (src/bells/campaign.lua), and the flood and pipe actions moved
-- here from the board (W.toggleFlood, W.knock).
-- The keep's campaign (src/campaign.lua, from the Winter Market line) sends more in W.new: r.night (which of the
-- ten sieges: its own waves, W.nights), r.dead and r.hp (the fallen stay fallen, wounds carry), r.recovery, the
-- order the waves come in (r.pattern), the tunnel (r.mine: W.canCut), the promise (r.promise), drill (r.drill,
-- r.drill2) and the braced line (r.guard). Those sieges keep the campaign's own tuning (flood 3, the fire heals 1);
-- the siege on its own plays as supplied.
local W=require("data.bells")
local book=W.book
-- A hero's ability, by kind (data/bells.lua): the company's own letter, or a recruit's borrowed one, or one of
-- the recruits' own: "tough", "rally", "plain". The host's units are their own letters.
local function kind(u) local b=book[u.t];return b and b.kind or u.t end
W.kind=kind
local function copy(t)
 if type(t)~="table" then return t end
 local v={};for k,x in pairs(t) do v[k]=copy(x) end;return v
end
W.copy=copy
local function unit(t,w,l)
 return {t=t,w=w,l=l,h=book[t][4],limit=1,wide=book[t].posts==2 or nil}
end
-- (a wide hero, Dunnmaw, fills its post and the one to its right)
local function at(s,w,l)
 for _,u in ipairs(s.heroes) do if u.h>0 and u.w==w and (u.l==l or (u.wide and u.l+1==l)) then return u end end
end
W.at=at
local function valid(w,l) return W.span[w] and l>=W.span[w][1] and l<=W.span[w][2] end
W.valid=valid
-- solid: someone who holds a post (Wyrdwyn does not: the host passes her by, and she cannot hold a wall alone)
local function nearest(s,w,l,solid)
 for i=0,5 do
  for _,j in ipairs({l-i,l+i}) do local a=at(s,w,j);if a and not (solid and kind(a)=="ghost") then return a end end
 end
end
-- How deep the winter is, 1 to 4 (the board's snow, art/siege6): Siege Mode can set it; else by the night.
function W.winterOf(s) return s.winter or ({1,1,2,2,3,3,3,4,4,4})[s.night or 0] or 1 end
local function enemy(s,l)
 for i=0,5 do
  for _,n in ipairs({l-i,l+i}) do local v=s.foes[n];if v and v.h>0 then return v end end
 end
end
local function free(s,l)
 for i=0,5 do for _,j in ipairs({l-i,l+i}) do
  if valid(s.front,j) and not s.foes[j] then return j end
 end end
end
local function align(s)
 local old=s.foes;s.foes={}
 for i=1,6 do local u=old[i]
  if u and u.h>0 then local l=free(s,i)
   if l then s.foes[l]=u;u.l=l;u.w=s.front end
  end
 end
end
local function reinforce(s)
 align(s)
 local spec,n=unpack(W.wavesOf(s)[s.turn])
 if s.turn>1 and math.floor((s.pattern or 0)/2^((s.turn-2)%3))%2==1 then spec=spec:reverse() end
 local count=0;for _ in pairs(s.foes) do count=count+1 end
 for i=1,6 do local t=spec:sub(i,i)
  local boss=t=="H" or t=="B"
  if boss then
   local l=free(s,i) or math.max(W.span[s.front][1],math.min(i,W.span[s.front][2]))
   if not s.foes[l] then count=count+1 end
   s.foes[l]=unit(t,s.front,l)
   if s.toll then s.foes[l].h=s.foes[l].h-4 end -- (the keep's bell tolls for them: src/halls.lua)
  end
 end
 for i=1,6 do local t=spec:sub(i,i);local l=free(s,i)
  if t~="." and t~="H" and t~="B" and l and count<n then
   s.foes[l]=unit(t,s.front,l);count=count+1
   if t=="b" and s.archerbane then s.foes[l].h=math.max(1,s.foes[l].h-3) end -- (the keep's firing step)
  end
 end
end
-- r: the unlocks (sella, bram, stair, flood, firelit, knocked), as in the prototype. For the campaign (src/run.lua
-- Run:bellsState) also r.front, the first wall still standing (walls before it were lost in earlier sieges), and
-- r.form, the formation of the heroes actually present: { archetype, wall, lane, recruit id }. Without them this
-- is the prototype's W.new, unchanged.
-- The keep's ten sieges (Erik, 2026-12-19: a ten-siege winter, every siege seven rounds), each with its own waves.
-- Sixfingers (H) from the fifth; Black Swerting (B) in the last, whose final waves are the old full siege.
-- Tuned with tools/balance: two teaching sieges (at most two foes at once), then the draft (tools/balance/ten.lua)
-- without its first and fourth. A player who never moves holds the first two; a keep with healing 4 and four
-- recruits, well played, holds all ten; no keep at all falls around the sixth to eighth.
W.nights={
 {{"..s...",1},{"..ss..",2},{"..s...",2},{".s..s.",2},{"..ss..",2},{"..ts..",2},{"..ss..",2}},
 {{"..ss..",2},{"..as..",2},{".s.t..",2},{"..ss..",2},{".a..s.",3},{"..st..",3},{"..bs..",3}},
 {{"..as..",2},{".s.t..",3},{"..bs..",3},{".a..s.",3},{"..st..",3},{".sa.t.",3},{"..bsa.",3}},
 {{".s.ta.",3},{"..b.s.",3},{".t..a.",3},{"..srs.",3},{".ab.s.",4},{"..tsa.",4},{".sbt..",4}},
 {{"..sts.",3},{".a.sa.",4},{".sH.s.",4},{".bs.t.",4},{".atbs.",4},{".s.ra.",4},{".tsab.",4}},
 {{".sas..",3},{".b.at.",4},{".ts.s.",4},{"..sbt.",4},{".atsa.",4},{".sbta.",5},{".rsab.",5}},
 {{"..tsa.",4},{".sHb..",4},{".a.ts.",4},{".btsa.",4},{".rsbt.",5},{".asta.",5},{".bras.",5}},
 {{".bsat.",4},{".t.sa.",4},{".tHsb.",5},{".abts.",5},{".srta.",5},{".btas.",5},{".atsr.",5}},
 {{".sbsa.",4},{".aHts.",5},{".btab.",5},{".rsta.",5},{".absr.",5},{".trba.",6},{".sabr.",6}},
 {{"..sts.",4},{".a.sa.",5},{".sH.s.",5},{".bs.t.",5},{".atbs.",6},{".t.Bas",6},{".asbtr",6}}
}
function W.wavesOf(s) return s.night and W.nights[s.night] or W.waves end
function W.new(r)
 local s={front=r.front or 1,turn=1,heroes={},foes={},dead={},stair=r.stair,flood=r.flood,fire=r.firelit,bell=r.knocked,kills=0}
 if r.night then -- the keep's campaign: the formation, moved up past lost walls, without the fallen, wounds carried
  s.night=r.night;s.keep=true;s.cap=#W.form -- (the keep fields its whole company)
  s.fallen=r.dead -- (for the Muster's memorial cards, art/siege5)
  for _,v in ipairs(W.form) do
   local t=v[1]
   if (t~="m" or r.bram) and (t~="f" or r.sella) and not (r.dead and r.dead[t]) then
    local a=unit(unpack(v));local put
    for w=math.min(6,a.w+s.front-1),6 do
     local lo,hi=unpack(W.span[w])
     for i=0,5 do
      local l=lo+(a.l-lo+i)%(hi-lo+1)
      if not at(s,w,l) then a.l=l;a.w=w;a.limit=s.front;put=true;break end
     end
     if put then break end
    end
    a.h=math.min(a.h,(r.hp and r.hp[a.t] or a.h)+(r.recovery or 0))
    if put then table.insert(s.heroes,a) end
   end
  end
  -- recruits who joined during the winter (src/halls.lua join): on free posts from the second wall back
  for _,t in ipairs(r.joined or {}) do
   if book[t] and not (r.dead and r.dead[t]) then
    local a=unit(t,1,1);local put
    for w=math.max(s.front,math.min(6,s.front+1)),6 do
     local lo,hi=unpack(W.span[w])
     for l=lo,hi do if not put and not at(s,w,l) and (not a.wide or (l<hi and not at(s,w,l+1))) then a.w=w;a.l=l;a.limit=s.front;put=true end end
     if put then break end
    end
    if not put then for w=6,s.front,-1 do local lo,hi=unpack(W.span[w]);for l=lo,hi do if not put and not at(s,w,l) and not a.wide then a.w=w;a.l=l;a.limit=s.front;put=true end end end end
    a.h=math.min(a.h,(r.hp and r.hp[t] or a.h)+(r.recovery or 0))
    if put then table.insert(s.heroes,a) end
   end
  end
 else
  for _,v in ipairs(r.form or W.form) do
   local t=v[1]
   if r.form or (t~="m" or r.bram) and (t~="f" or r.sella) then
    local u=unit(v[1],v[2],v[3]);u.rid=v[4];table.insert(s.heroes,u)
   end
  end
 end
 if not r.night and not r.form and not r.noReserve and W.recruits then -- Siege Mode: the test roster waits in reserve
  s.reserve={}
  for _,v in ipairs(W.recruits) do s.reserve[#s.reserve+1]=unit(v[1],1,1) end
  for _,v in ipairs(W.unsung or {}) do s.reserve[#s.reserve+1]=unit(v[1],1,1) end
 end
 s.pattern=r.pattern or 0;s.mine=r.mine;s.promise=r.promise;s.drill=r.drill;s.drill2=r.drill2;s.guard=r.guard
 s.drill3=r.drill3;s.surgeon=r.surgeon;s.toll=r.toll;s.archerbane=r.archerbane
 s.rounds=#W.wavesOf(s)
 reinforce(s)
 -- the keep's hawks and far beacons (src/halls.lua): the first wave is smaller by one company each, never empty
 for _=1,(r.hawks or 0) do
  local n,weak=0,nil
  for l,f in pairs(s.foes) do n=n+1;if f.t~="H" and f.t~="B" and (not weak or f.h<s.foes[weak].h) then weak=l end end
  if n>1 and weak then s.foes[weak]=nil end
 end
 return s
end
W.align=align
W.reinforce=reinforce
-- The flood chain and the pipes, as the board's buttons did them (moved here from src/bells/board.lua unchanged):
-- prime or cancel the one-use flood, and once, shift every enemy one lane right along the front wall's span.
function W.toggleFlood(s) s.release=not s.release end
function W.knock(s)
 local lo,hi=unpack(W.span[s.front]);local old=s.foes;s.foes={}
 for l=lo,hi do local v=old[l];if v then v.l=l==hi and lo or l+1;s.foes[v.l]=v end end
 s.bell=nil
end
function W.power(s,u)
 local a=book[u.t][3]
 if kind(u)=="e" then return a+s.front-1 end
 if u.t=="r" and u.h<7 then return a*2 end
 if s.drill and s.turn<=(s.drill3 and 3 or s.drill2 and 2 or 1) and s.foes[u.l]~=u then a=a+1 end
 if s.foes[u.l]~=u then -- the recruits' own (data/bells_recruits.lua)
  local k=kind(u)
  if k=="toil" then a=a+math.min(3,u.stay or 0) end
  if k=="vengeance" then a=a+(u.bonus or 0) end
  if k=="grit" then a=a+math.floor((book[u.t][4]-u.h)/3) end
  if k=="reckless" then a=a+3 end
  if u.w==s.front then -- a song from the wall behind
   for _,v in ipairs(s.heroes) do if v.h>0 and v.w==s.front+1 and kind(v)=="song" then a=a+1;break end end
  end
  if s.runner==s.turn and u.w==s.front then a=a+2 end -- (Snell: the word carried when a wall falls)
  -- the Unsung's own (data/bells_unsung.lua)
  if k=="unbending" then a=a+math.min(4,u.kills or 0) end
  if k=="headsman" then local n=#s.dead;for _ in pairs(s.fallen or {}) do n=n+1 end;a=a+math.min(4,n) end
  for _,i in ipairs({u.l-1,u.l+1}) do local x=at(s,u.w,i);if x and x~=u and kind(x)=="kinslayer" and not x.trusted then a=a-1 end end
  a=math.max(0,a)
  if k=="gambler" and s.turn%2==0 then a=0 end -- (Goldwine: six in odd rounds, nothing in even)
 end
 if s.foes[u.l]==u then
  for _,i in ipairs({u.l-1,u.l+1}) do local v=s.foes[i];if v and v.t=="H" and v.h>0 then a=a+3 end end
 end
 return a
end
-- The walls shelter their defenders, the inner walls most: a blow from the host against a hero on wall w is
-- W.armour[w] lighter, whichever walls still stand.
W.armour={0,0,1,1,2,2}
local function damage(s,a,b)
 local n=W.power(s,a)
 if s.foes[a.l]==a then n=n-(W.armour[b.w] or 0) end
 if kind(a)=="o" and b.h<book[b.t][4] then n=n*3 end
 if kind(a)=="k" and (b.t=="H" or b.t=="B") then n=n+3 end
 if a.t=="B" and b.h<book[b.t][4] then n=n+2 end
 if a.t=="s" and kind(b)=="g" or kind(a)=="f" and b.t=="t" then n=math.ceil(n/2) end
 if s.foes[a.l]==a then
  for _,l in ipairs({b.l-1,b.l+1}) do local v=at(s,b.w,l);if v and kind(v)=="c" then n=n-1 end end
 end
 if s.guard and s.turn==1 and s.foes[a.l]==a then n=n-1 end
 -- the recruits' own (data/bells_recruits.lua)
 local ka,kb=kind(a),kind(b)
 -- the Unsung's own (data/bells_unsung.lua)
 if kb=="ghost" and s.foes[a.l]==a and not (a.t=="b" or a.t=="H" or a.t=="B") then return 0 end -- (Wyrdwyn)
 if ka=="kinslayer" and (b.t=="H" or b.t=="B") then n=n+3 end -- (Ulfkell)
 if s.foes[a.l]==a then
  for _,x in ipairs(s.heroes) do if x.h>0 and math.abs(x.l-a.l)<=1 then
   if kind(x)=="ghost" then n=n-2 end -- (Wyrdwyn's bell)
   if kind(x)=="swarm" and x.w<=s.front+1 and W.winterOf(s)<4 then n=n-1 end -- (Cuthwulf's bees)
  end end
  if kb=="beast" then n=n-1 end -- (Dunnmaw's hide)
 end
 if ka=="hunter" and b.t=="b" then n=n*2 end
 if ka=="boarspear" and (b.t=="a" or b.t=="r") then n=n*2 end
 if ka=="opportunist" and b.hurt==s.turn then n=n+4 end
 if s.foes[a.l]==a then
  local hd=at(s,s.front,a.l);if hd and kind(hd)=="stagger" then n=math.ceil(n/2) end
  if kb=="helm" and a.t=="b" then n=0 end
  if kb=="rooted" then n=n-2 end
  if kb=="vow" then n=math.ceil(n/2) end
  if kb=="reckless" then n=n+2 end
  if kb=="unshaken" then n=math.min(n,3) end -- (Brother Eormund: no blow past 3)
 end
 return math.max(0,n)
end
-- Hrothmund, drawing the blows of the foes in his lane and the two beside it on his wall
local function guard(s,w,l)
 for _,x in ipairs(s.heroes) do if x.h>0 and x.w==w and kind(x)=="unbending" and math.abs(x.l-l)<=1 then return x end end
end
function W.legal(s,u,w,l)
 if not u or not valid(w,l) or w<s.front or u.h<=0 then return false end
 local v=at(s,w,l)
 local function can(a,b)
  local k=kind(a)
  if k=="rooted" or k=="beast" then return false end -- (Old Rusk will not move; Dunnmaw cannot be ordered)
  if k=="unbending" and b>a.w then return false end -- (Hrothmund never steps back)
  return not a.moved and (s.stair or (b>=a.limit and math.abs(a.w-b)<=1) or (k=="lift" and b>=s.front))
 end
 return v~=u and can(u,w) and (not v or can(v,u.w))
end
function W.move(s,u,w,l)
 if not W.legal(s,u,w,l) then return false end
 local v=at(s,w,l)
 local function put(a,b,c)
  if b>a.w then a.limit=b end
  a.w=b;a.l=c;a.moved=true
 end
 if v then put(v,u.w,u.l) end;put(u,w,l);return true
end
-- The tunnel under the front wall (the keep's campaign, r.mine): give up the wall before the round and fall back,
-- while the walls behind have a post for everyone standing.
function W.canCut(s)
 if not s.mine or s.front>=6 or s.outcome then return false end
 local count=0
 for w=s.front+1,6 do count=count+W.span[w][2]-W.span[w][1]+1 end
 for _,a in ipairs(s.heroes) do if a.h>0 then count=count-1 end end
 return count>=0
end
-- fast: no frames (the keep's tests and the autoplayer's look-ahead).
function W.resolve(input,fast)
 local s=copy(input);local frames={};local spent={}
 local function snap(kind,info,hits)
  if fast then return end
  frames[#frames+1]={state=copy(s),kind=kind,info=info,hits=hits}
 end
 local function advance()
  while s.front<=6 and not nearest(s,s.front,3,true) do
   local w=s.front
   for _,g in ipairs(s.heroes) do if g.h>0 and g.w==w then -- (Wyrdwyn, alone on a wall that falls, goes back)
    local put
    for w2=w+1,6 do local lo,hi=unpack(W.span[w2])
     for i=0,hi-lo do local l=lo+(g.l-lo+i)%(hi-lo+1);if not at(s,w2,l) then g.w=w2;g.l=l;put=true;break end end
     if put then break end
    end
   end end
   s.front=w+1;align(s)
   if frames[#frames] and frames[#frames].kind=="fall" then
    frames[#frames].state=copy(s)
   else snap("fall",w) end
  end
  if s.front>6 then s.outcome="Lost" end
 end
 local function strike(what,hits)
  if #hits==0 then return end
  local dead,delta,who={},{},{}
  local follow,mend={},{} -- (blows and mending that a blow sets off: a riposte, a last blow, a mourner's care)
  for _,h in ipairs(hits) do
   local b=h[1];local before=b.h;local n=h[2];local fx=h[4]
   local isFoe=s.foes[b.l]==b
   local foeHit=h[3] and s.foes[h[3].l]==h[3]
   if n>0 and foeHit and kind(b)=="dodge" and b.dodged~=s.turn then n=0;b.dodged=s.turn end -- (Wynflaed)
   if n<0 and (kind(b)=="headsman" or kind(b)=="ghost") then n=0 end -- (nothing heals Sorhwine or Wyrdwyn)
   b.h=math.min(book[b.t][4],math.max(0,b.h-n))
   if not isFoe and b.h==0 and before>0 and kind(b)=="unbending" and not b.unbent then b.h=1;b.unbent=true;fx="unbending" end
   if s.promise==b.t and b.h==0 and before>0 then b.h=1;s.promise=nil;s.saved=b.t end
   if not isFoe and b.h==0 and before>0 and s.surgeon then b.h=1;s.surgeon=nil;s.mended=b.t end -- (the keep's surgeon: src/halls.lua)
   if not isFoe and b.h==0 and before>0 and not s.oath then -- (Lord Aldhun's oath, while he lives)
    for _,v in ipairs(s.heroes) do if v.h>0 and kind(v)=="oath" then b.h=1;s.oath=true;break end end
   end
   if isFoe and n>0 and b.h>0 then b.hurt=s.turn;if h[3] and kind(h[3])=="firebrand" then b.burn=2 end end
   if not isFoe and b.h>0 and kind(b)=="secondwind" and not b.wind and b.h<book[b.t][4]/2 then
    b.h=math.min(book[b.t][4],b.h+4);b.wind=true
   end
   if not isFoe and n>0 and b.h>0 and foeHit and kind(b)=="riposte" then follow[#follow+1]={h[3],3,b} end
   local key=b.w.."/"..b.l.."/"..b.t
   delta[key]=(delta[key] or 0)+b.h-before
   -- (display only: who struck whom, for the board's targeting arrows; changes nothing above)
   local a=h[3];who[#who+1]={from=a and a.w.."/"..a.l.."/"..a.t,to=key,n=b.h-before,lethal=b.h==0 and before>0,kind=what,fx=fx}
   if b.h==0 and before>0 then
    if isFoe then s.kills=s.kills+1;if b.t=="B" then s.outcome="The captain fell" end
     if a and kind(a)=="unbending" then a.kills=(a.kills or 0)+1 end
     if a and kind(a)=="kinslayer" and (b.t=="H" or b.t=="B") then a.trusted=true end
    else
     table.insert(s.dead,b.t);table.insert(dead,b.t)
     if b.w==s.front then -- (Asta: from the wall behind into the fallen's post, once a round)
      for _,v in ipairs(s.heroes) do
       if v.h>0 and kind(v)=="swift" and v.w==s.front+1 and v.rode~=s.turn and not at(s,b.w,b.l) then v.w=b.w;v.l=b.l;v.rode=s.turn;break end
      end
     end
     if kind(b)=="lastblow" then local v=s.foes[b.l];if v and v.h>0 then follow[#follow+1]={v,6,b} end end
     for _,v in ipairs(s.heroes) do if v.h>0 then
      if kind(v)=="vengeance" and v.w==b.w and math.abs(v.l-b.l)==1 then v.bonus=(v.bonus or 0)+2 end
      if kind(v)=="mourner" then
       for _,x in ipairs(s.heroes) do if x.h>0 and x.w==v.w and x.h<book[x.t][4] then mend[#mend+1]={x,-2,v} end end
      end
     end end
    end
   end
  end
  snap(what,delta,who)
  for _,t in ipairs(dead) do snap("death",t) end
  if not s.outcome and #follow>0 then strike("Clash",follow) end
  if not s.outcome and #mend>0 then strike("Recovery",mend) end
  -- (the captain's fall ends the siege there and then: the host breaks, even if no defender is left standing)
  if not s.outcome then advance() end
 end
 if s.cut and W.canCut(s) then
  local old=s.front
  s.front=old+1;s.mine=nil;s.cut=nil;s.release=nil;s.foes={}
  local units=s.heroes;s.heroes={}
  for _,a in ipairs(units) do
   if a.h>0 then
    for w=s.front,6 do
     local lo,hi=unpack(W.span[w]);local put
     for j=0,hi-lo do
      local l=lo+(a.l-lo+j)%(hi-lo+1)
      if not at(s,w,l) and (not a.wide or (valid(w,l+1) and not at(s,w,l+1))) then a.w=w;a.l=l;a.limit=w;a.moved=nil;put=true;break end
     end
     if put then break end
    end
   end
   table.insert(s.heroes,a)
  end
  snap("fall",old)
  if s.turn==s.rounds then s.outcome="Dawn" else s.turn=s.turn+1;reinforce(s) end
  return s,frames
 end
 local function silenced(v) -- (Leofrun: the foe in her lane holds off in the first round)
  if s.turn~=1 then return false end
  local x=at(s,s.front,v.l);return x and (kind(x)=="silver" or kind(x)=="kinslayer")
 end
 local start=s.front
 advance()
 -- A wall that falls in the fighting spends the host's round: coming up to the next wall is their turn, and
 -- they strike no one there until the next round (Erik, 2026-12-18). The defenders there still strike.
 -- (A wall left empty by the orders, before any fighting, is walked up to as before: held below.)
 local held=s.front
 local function spentHost()
  if s.front<=held then return end
  for l=1,6 do local v=s.foes[l];if v then spent[v]=true end end
  for _,v in ipairs(s.heroes) do if v.h>0 and kind(v)=="runner" then s.runner=s.turn end end
 end
 if not s.outcome then -- (Brynwulf's fire, from the round before)
  local h={}
  for l=1,6 do local v=s.foes[l];if v and v.h>0 and v.burn then table.insert(h,{v,v.burn});v.burn=nil end end
  strike("Fire",h)
 end
 if not s.outcome and s.release then
  local h={};for l=1,6 do local v=s.foes[l];if v then table.insert(h,{v,s.keep and 3 or 5}) end end
  s.release=nil;s.flood=nil;strike("Flood",h)
 end
 if not s.outcome and s.turn<(s.rounds or #W.wavesOf(s)) then -- (Æsc's hawk, from behind the front wall, never in the last round)
  for _,u in ipairs(s.heroes) do if u.h>0 and kind(u)=="hawk" and u.w>s.front then
   for _=1,2 do
    local low;for l=1,6 do local v=s.foes[l];if v and v.h>0 and (not low or v.h<low.h) then low=v end end
    if not low or s.outcome then break end
    strike("Volley",{{low,4,u,"hawk"}})
    if low.h>0 then break end
   end
  end end
 end
 if not s.outcome then
  local h={}
  for _,u in ipairs(s.heroes) do
   if u.h>0 and kind(u)=="swarm" and u.w<=s.front+1 and W.winterOf(s)<4 then -- (Cuthwulf's bees)
    for i=u.l-1,u.l+1 do local v=s.foes[i];if v and v.h>0 then table.insert(h,{v,1,u,"swarm"}) end end
   end
   if u.h>0 and kind(u)=="f" and u.w<=s.front+1 then
    local v=s.foes[u.l];if v and v.h>0 then table.insert(h,{v,damage(s,u,v),u}) end
   end
   if u.h>0 and kind(u)=="longshot" then -- (Eadgyth: from any wall, at a wounded foe)
    local v=s.foes[u.l];if v and v.h>0 and v.h<book[v.t][4] then table.insert(h,{v,damage(s,u,v),u}) end
   end
   if u.h>0 and kind(u)=="stones" and u.w==s.front then -- (Tidwulf)
    for _,i in ipairs({u.l-1,u.l+1}) do local v=s.foes[i];if v and v.h>0 then table.insert(h,{v,2,u}) end end
   end
  end
  for l=1,6 do local v=s.foes[l] -- the bows: the hero opposite, or with none there the nearest on the front wall
   local u=v and v.t=="b" and (at(s,s.front,l) or nearest(s,s.front,l,true))
   if v and v.h>0 and v.t=="b" and u and not silenced(v) then table.insert(h,{u,damage(s,v,u),v}) end
  end
  strike("Volley",h)
 end
 if not s.outcome then -- first strikes (Eadwine): a foe killed here never strikes
  local h={}
  for l=1,6 do local u=at(s,s.front,l)
   if u and kind(u)=="firststrike" and not spent[u] then local v=enemy(s,l);if v then table.insert(h,{v,damage(s,u,v),u});spent[u]=true end end
   if u and kind(u)=="headsman" and not spent[u] then -- (Sorhwine: the wounded foe in his lane, executed)
    local v=s.foes[u.l]
    if v and v.h>0 and v.h<=book[v.t][4]/((v.t=="H" or v.t=="B") and 3 or 2) then table.insert(h,{v,v.h,u,"execute"});spent[u]=true end
   end
  end
  strike("Clash",h)
 end
 while not s.outcome do
  spentHost()
  local w=s.front;local h={}
  for l=1,6 do local u,v=at(s,w,l),s.foes[l]
   if v and silenced(v) then spent[v]=true end
   if u and u.wide and not spent[u] then -- (Dunnmaw: both foes opposite, or the nearest)
    local any
    for _,j in ipairs({u.l,u.l+1}) do local x=s.foes[j];if x and x.h>0 then table.insert(h,{x,damage(s,u,x),u,"maul"});any=true end end
    if not any then local x=enemy(s,l);if x then table.insert(h,{x,damage(s,u,x),u,"maul"}) end end
    spent[u]=true
   end
   if u and not u.wide and kind(u)~="f" and kind(u)~="vow" and kind(u)~="swarm" and not spent[u] then
    local target=enemy(s,l)
    if target then
     table.insert(h,{target,damage(s,u,target),u});spent[u]=true
     if kind(u)=="m" then for _,i in ipairs({target.l-1,target.l+1}) do if s.foes[i] then table.insert(h,{s.foes[i],2,u}) end end end
    end
   end
   if v and v.h>0 and v.t~="b" and u and not spent[v] then
    local tg=guard(s,w,l) or u
    if kind(tg)~="ghost" then table.insert(h,{tg,damage(s,v,tg),v});spent[v]=true end -- (Wyrdwyn: passed by; it flanks)
   end
  end
  strike("Clash",h)
  if s.outcome then break end
  if w==s.front then
   local flanks={}
   local wall -- (Heorstan draws every flank on his wall)
   for _,x in ipairs(s.heroes) do if x.h>0 and x.w==w and (kind(x)=="bulwark" or kind(x)=="beast") then wall=x end end
   for l=1,6 do local v=s.foes[l];local u=guard(s,w,l) or wall or nearest(s,w,l,true)
    local held=false -- (Bram: no flank from the lanes beside him)
    for _,i in ipairs({l-1,l+1}) do local x=at(s,w,i);if x and kind(x)=="barricade" then held=true end end
    if u and v and v.h>0 and v.t~="b" and not spent[v] and not held then table.insert(flanks,{u,damage(s,v,u),v});spent[v]=true end
   end
   strike("Flank",flanks)
  end
  if w==s.front then break end
 end
 if not s.outcome then
  local h={}
  for _,u in ipairs(s.heroes) do if u.h>0 then
   if kind(u)=="d" then local v=at(s,u.w-1,u.l);if v and v.h<book[v.t][4] then table.insert(h,{v,-3,u}) end end
   if s.fire and u.w>s.front and u.h<book[u.t][4] then table.insert(h,{u,s.keep and -1 or -2}) end
   if kind(u)=="kitchen" then -- (Hanna: the wall in front of her)
    for _,v in ipairs(s.heroes) do if v.h>0 and v.w==u.w-1 and v.h<book[v.t][4] then table.insert(h,{v,-1,u}) end end
   end
   if kind(u)=="swarm" then -- (Cuthwulf: his wall and the walls behind)
    for _,v in ipairs(s.heroes) do if v.h>0 and v.w>=u.w and v.h<book[v.t][4] then table.insert(h,{v,-1,u}) end end
   end
   if kind(u)=="blessing" then -- (Father Cynewald: the hero with the least health)
    local low;for _,v in ipairs(s.heroes) do if v.h>0 and v.h<book[v.t][4] and (not low or v.h<low.h) then low=v end end
    if low then table.insert(h,{low,-3,u}) end
   end
  end end
  strike("Recovery",h)
  if s.turn==#W.wavesOf(s) then s.outcome="Dawn" else
   s.turn=s.turn+1
   for _,u in ipairs(s.heroes) do u.stay=u.moved and 0 or (u.stay or 0)+1;u.moved=nil end
   reinforce(s)
  end
 end
 if start~=s.front then s.mine=nil end
 return s,frames
end
return W
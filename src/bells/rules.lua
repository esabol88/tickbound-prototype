-- Hold Until Dawn (the Three Bells siege, SCYLD-Siege-Handoff.zip demo/src/bellwar.lua). One resolver supplies
-- both the preview and the played sequence. Kept as supplied but for W.new's campaign options, two exports (align,
-- reinforce) used when a saved siege is loaded (src/bells/campaign.lua), and the flood and pipe actions moved
-- here from the board (W.toggleFlood, W.knock).
-- The keep's campaign (src/campaign.lua, from the Winter Market line) sends more in W.new: r.night (which of the
-- six sieges: its own waves, W.nights), r.dead and r.hp (the fallen stay fallen, wounds carry), r.recovery, the
-- order the waves come in (r.pattern), the tunnel (r.mine: W.canCut), the promise (r.promise), drill (r.drill,
-- r.drill2) and the braced line (r.guard). Those sieges keep the campaign's own tuning (flood 3, the fire heals 1);
-- the siege on its own plays as supplied.
local W=require("data.bells")
local book=W.book
local function copy(t)
 if type(t)~="table" then return t end
 local v={};for k,x in pairs(t) do v[k]=copy(x) end;return v
end
W.copy=copy
local function unit(t,w,l)
 return {t=t,w=w,l=l,h=book[t][4],limit=1}
end
local function at(s,w,l)
 for _,u in ipairs(s.heroes) do if u.h>0 and u.w==w and u.l==l then return u end end
end
W.at=at
local function valid(w,l) return W.span[w] and l>=W.span[w][1] and l<=W.span[w][2] end
W.valid=valid
local function nearest(s,w,l)
 for i=0,5 do
  local a=at(s,w,l-i) or at(s,w,l+i)
  if a then return a end
 end
end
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
  end
 end
 for i=1,6 do local t=spec:sub(i,i);local l=free(s,i)
  if t~="." and t~="H" and t~="B" and l and count<n then
   s.foes[l]=unit(t,s.front,l);count=count+1
  end
 end
end
-- r: the unlocks (sella, bram, stair, flood, firelit, knocked), as in the prototype. For the campaign (src/run.lua
-- Run:bellsState) also r.front, the first wall still standing (walls before it were lost in earlier sieges), and
-- r.form, the formation of the heroes actually present: { archetype, wall, lane, recruit id }. Without them this
-- is the prototype's W.new, unchanged.
-- The keep's six sieges, each with its own waves (night 6 is the full siege, W.waves as the keep tuned it).
W.nights={
 {{"..ss..",2},{"..tas.",3},{".s.ba.",3}},
 {{"..as..",2},{".s.t..",3},{"..bs..",3},{".a..s.",3}},
 {{".s.ta.",3},{"..b.s.",3},{".t..a.",4},{"..srs.",4}},
 {{"..tss.",3},{".a.ba.",4},{".sb.s.",4},{".t.r..",4},{"..asb.",4}},
 {{"..sts.",3},{".a.sa.",4},{".sH.s.",4},{".bs.t.",4},{".atbs.",4}},
 {{"..sts.",3},{".a.sa.",4},{".sH.s.",4},{".bs.t.",4},{".atbs.",5},{".t.Bas",5},{".asbtr",6}}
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
 else
  for _,v in ipairs(r.form or W.form) do
   local t=v[1]
   if r.form or (t~="m" or r.bram) and (t~="f" or r.sella) then
    local u=unit(v[1],v[2],v[3]);u.rid=v[4];table.insert(s.heroes,u)
   end
  end
 end
 s.pattern=r.pattern or 0;s.mine=r.mine;s.promise=r.promise;s.drill=r.drill;s.drill2=r.drill2;s.guard=r.guard
 s.rounds=#W.wavesOf(s)
 reinforce(s);return s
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
 if u.t=="e" then return a+s.front-1 end
 if u.t=="r" and u.h<7 then return a*2 end
 if s.drill and s.turn<=(s.drill2 and 2 or 1) and s.foes[u.l]~=u then a=a+1 end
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
 if a.t=="o" and b.h<book[b.t][4] then n=n*3 end
 if a.t=="k" and (b.t=="H" or b.t=="B") then n=n+3 end
 if a.t=="B" and b.h<book[b.t][4] then n=n+2 end
 if a.t=="s" and b.t=="g" or a.t=="f" and b.t=="t" then n=math.ceil(n/2) end
 if s.foes[a.l]==a then
  for _,l in ipairs({b.l-1,b.l+1}) do local v=at(s,b.w,l);if v and v.t=="c" then n=n-1 end end
 end
 if s.guard and s.turn==1 and s.foes[a.l]==a then n=n-1 end
 return math.max(0,n)
end
function W.legal(s,u,w,l)
 if not u or not valid(w,l) or w<s.front or u.h<=0 then return false end
 local v=at(s,w,l)
 local function can(a,b)
  return not a.moved and (s.stair or (b>=a.limit and math.abs(a.w-b)<=1))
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
  while s.front<=6 and not nearest(s,s.front,3) do
   local w=s.front;s.front=w+1;align(s)
   if frames[#frames] and frames[#frames].kind=="fall" then
    frames[#frames].state=copy(s)
   else snap("fall",w) end
  end
  if s.front>6 then s.outcome="Lost" end
 end
 local function strike(kind,hits)
  if #hits==0 then return end
  local dead,delta,who={},{},{}
  for _,h in ipairs(hits) do
   local b=h[1];local before=b.h
   b.h=math.min(book[b.t][4],math.max(0,b.h-h[2]))
   if s.promise==b.t and b.h==0 and before>0 then b.h=1;s.promise=nil;s.saved=b.t end
   local key=b.w.."/"..b.l.."/"..b.t
   delta[key]=(delta[key] or 0)+b.h-before
   -- (display only: who struck whom, for the board's targeting arrows; changes nothing above)
   local a=h[3];who[#who+1]={from=a and a.w.."/"..a.l.."/"..a.t,to=key,n=b.h-before,lethal=b.h==0 and before>0,kind=kind}
   if b.h==0 and before>0 then
    if s.foes[b.l]==b then s.kills=s.kills+1;if b.t=="B" then s.outcome="The captain fell" end
    else table.insert(s.dead,b.t);table.insert(dead,b.t) end
   end
  end
  snap(kind,delta,who)
  for _,t in ipairs(dead) do snap("death",t) end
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
      if not at(s,w,l) then a.w=w;a.l=l;a.limit=w;a.moved=nil;put=true;break end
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
 local start=s.front
 advance()
 if not s.outcome and s.release then
  local h={};for l=1,6 do local v=s.foes[l];if v then table.insert(h,{v,s.keep and 3 or 5}) end end
  s.release=nil;s.flood=nil;strike("Flood",h)
 end
 if not s.outcome then
  local h={}
  for _,u in ipairs(s.heroes) do
   if u.h>0 and u.t=="f" and u.w<=s.front+1 then
    local v=s.foes[u.l];if v and v.h>0 then table.insert(h,{v,damage(s,u,v),u}) end
   end
  end
  for l=1,6 do local v=s.foes[l];local u=at(s,s.front,l)
   if v and v.h>0 and v.t=="b" and u then table.insert(h,{u,damage(s,v,u),v}) end
  end
  strike("Volley",h)
 end
 while not s.outcome do
  local w=s.front;local h={}
  for l=1,6 do local u,v=at(s,w,l),s.foes[l]
   if u and u.t~="f" and not spent[u] then
    local target=enemy(s,l)
    if target then
     table.insert(h,{target,damage(s,u,target),u});spent[u]=true
     if u.t=="m" then for _,i in ipairs({target.l-1,target.l+1}) do if s.foes[i] then table.insert(h,{s.foes[i],2,u}) end end end
    end
   end
   if v and v.h>0 and v.t~="b" and u and not spent[v] then table.insert(h,{u,damage(s,v,u),v});spent[v]=true end
  end
  strike("Clash",h)
  if s.outcome then break end
  if w==s.front then
   local flanks={}
   for l=1,6 do local v=s.foes[l];local u=nearest(s,w,l)
    if u and v and v.h>0 and v.t~="b" and not spent[v] then table.insert(flanks,{u,damage(s,v,u),v});spent[v]=true end
   end
   strike("Flank",flanks)
  end
  if w==s.front then break end
 end
 if not s.outcome then
  local h={}
  for _,u in ipairs(s.heroes) do if u.h>0 then
   if u.t=="d" then local v=at(s,u.w-1,u.l);if v and v.h<book[v.t][4] then table.insert(h,{v,-3,u}) end end
   if s.fire and u.w>s.front and u.h<book[u.t][4] then table.insert(h,{u,s.keep and -1 or -2}) end
  end end
  strike("Recovery",h)
  if s.turn==#W.wavesOf(s) then s.outcome="Dawn" else
   s.turn=s.turn+1;for _,u in ipairs(s.heroes) do u.moved=nil end;reinforce(s)
  end
 end
 if start~=s.front then s.mine=nil end
 return s,frames
end
return W
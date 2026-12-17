-- Hold Until Dawn (the Three Bells siege, SCYLD-Siege-Handoff.zip demo/src/bellwar.lua). One resolver supplies
-- both the preview and the played sequence. Kept as supplied but for W.new's campaign options, two exports (align,
-- reinforce) used when a saved siege is loaded (src/bells/campaign.lua), and the flood and pipe actions moved
-- here from the board (W.toggleFlood, W.knock).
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
 local spec,n=unpack(W.waves[s.turn])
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
function W.new(r)
 local s={front=r.front or 1,turn=1,heroes={},foes={},dead={},stair=r.stair,flood=r.flood,fire=r.firelit,bell=r.knocked,kills=0}
 for _,v in ipairs(r.form or W.form) do
  local t=v[1]
  if r.form or (t~="m" or r.bram) and (t~="f" or r.sella) then
   local u=unit(v[1],v[2],v[3]);u.rid=v[4];table.insert(s.heroes,u)
  end
 end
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
 if s.foes[u.l]==u then
  for _,i in ipairs({u.l-1,u.l+1}) do local v=s.foes[i];if v and v.t=="H" and v.h>0 then a=a+3 end end
 end
 return a
end
local function damage(s,a,b)
 local n=W.power(s,a)
 if a.t=="o" and b.h<book[b.t][4] then n=n*3 end
 if a.t=="k" and (b.t=="H" or b.t=="B") then n=n+3 end
 if a.t=="B" and b.h<book[b.t][4] then n=n+2 end
 if a.t=="s" and b.t=="g" or a.t=="f" and b.t=="t" then n=math.ceil(n/2) end
 if s.foes[a.l]==a then
  for _,l in ipairs({b.l-1,b.l+1}) do local v=at(s,b.w,l);if v and v.t=="c" then n=n-1 end end
 end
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
function W.resolve(input)
 local s=copy(input);local frames={};local spent={}
 local function snap(kind,info,hits)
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
  if not nearest(s,s.front,3) or not s.outcome then advance() end
 end
 advance()
 if not s.outcome and s.release then
  local h={};for l=1,6 do local v=s.foes[l];if v then table.insert(h,{v,5}) end end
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
   if s.fire and u.w>s.front and u.h<book[u.t][4] then table.insert(h,{u,-2}) end
  end end
  strike("Recovery",h)
  if s.turn==#W.waves then s.outcome="Dawn" else
   s.turn=s.turn+1;for _,u in ipairs(s.heroes) do u.moved=nil end;reinforce(s)
  end
 end
 return s,frames
end
return W
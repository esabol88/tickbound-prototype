local W=require("src.bells.rules");local S=require("sim")
-- (the winter the game plays: src/bells/rules.lua W.nights)
math.randomseed(7)
local keys={};for t,b in pairs(W.book) do if b[2] and (t:sub(1,2)=="x_" or t:sub(1,2)=="u_" or (#t==1 and ("goefcdkm"):find(t,1,true))) then keys[#keys+1]=t end end
table.sort(keys)
local bad,count,errs={},0,0
local function note(m) if not bad[m] then bad[m]=0 end;bad[m]=bad[m]+1 end
local function check(s,where)
 local seen={}
 for _,u in ipairs(s.heroes) do if u.h>0 then
  local mx=W.book[u.t][4]
  if u.h>mx then note("hp over max: "..u.t) end
  local ls=u.wide and {u.l,u.l+1} or {u.l}
  for _,l in ipairs(ls) do local k=u.w.."/"..l
   if seen[k] then note("two heroes on "..where..": "..seen[k].."+"..u.t) end;seen[k]=u.t
   local sp=W.span[u.w];if sp and (l<sp[1] or l>sp[2]) then note("off the wall's span: "..u.t) end end
  if u.w<s.front and not s.outcome then note("hero before the front wall: "..u.t) end
 end end
 for l,f in pairs(s.foes) do if f.l~=l then note("foe lane mismatch") end end
end
for trial=1,1500 do
 local n=math.random(1,10)
 local form,used={},{}
 local posts={};for w=1,6 do local sp=W.span[w];for l=sp[1],sp[2] do posts[#posts+1]={w,l} end end
 local want=math.random(6,20)
 for i=1,want do local t=keys[math.random(#keys)]
  if not used[t] then local p=table.remove(posts,math.random(#posts))
   if p then local sp=W.span[p[1]]
    if W.book[t].posts==2 then if p[2]<sp[2] then local ok=true;for j,q in ipairs(posts) do if q[1]==p[1] and q[2]==p[2]+1 then table.remove(posts,j);form[#form+1]={t,p[1],p[2]};used[t]=true;ok=false;break end end end
    else form[#form+1]={t,p[1],p[2]};used[t]=true end
   end
  end
 end
 local ok,err=pcall(function()
  local s=W.new({form=form,noReserve=true});local r=W.new({night=n,sella=true,bram=true,pattern=math.random(0,7)})
  s.night=n;s.foes=r.foes;s.rounds=r.rounds;s.pattern=r.pattern;s.winter=math.random(1,4)
  check(s,"start")
  local g=0
  while not s.outcome do g=g+1;if g>12 then note("siege never ended");break end
   if math.random()<.7 then S.plan(s,math.random(0,2)) end
   -- random legal orders too
   for _=1,math.random(0,2) do local u=s.heroes[math.random(math.max(1,#s.heroes))];if u and u.h>0 then local w=math.random(s.front,6);local sp=W.span[w];local l=math.random(sp[1],sp[2]);if W.legal(s,u,w,l) then W.move(s,u,w,l) end end end
   check(s,"orders")
   s=W.resolve(s);check(s,"round "..s.turn)
  end
  count=count+1
 end)
 if not ok then errs=errs+1;note("ERROR "..tostring(err):sub(1,160)) end
end
local out={("%d sieges, %d errors"):format(count,errs)}
for m,c in pairs(bad) do out[#out+1]=c.."x "..m end
return table.concat(out,"\n")

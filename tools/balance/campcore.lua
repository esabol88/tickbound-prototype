local W=require("src.bells.rules");local S=require("sim")
-- (the winter the game plays: src/bells/rules.lua W.nights)
JOIN=JOIN or {"x_hild","x_11","x_27","x_31"}
function campaign(rec,k,p)
 local dead,hp,front={}, {},1
 local per={}
 for n=1,10 do
  local s=W.new({night=n,dead=dead,hp=hp,front=front,recovery=rec,sella=n>=3,bram=n>=5,pattern=p})
  -- recruits who have joined (JOIN): onto free posts from the second wall back, wounds carried
  for i,t in ipairs(JOIN) do if n>2*i and not dead[t] then
   local u={t=t,h=math.min(W.book[t][4],(hp[t] or W.book[t][4])+rec),limit=s.front}
   for w=math.max(s.front,2),6 do local sp=W.span[w];for l=sp[1],sp[2] do if not u.w and not W.at(s,w,l) then u.w=w;u.l=l end end end
   if u.w then table.insert(s.heroes,u) end
  end end
  if #s.heroes==0 then return n-1,dead,front,"wiped",per end
  local f0=s.front;local g=0
  while not s.outcome and g<20 do g=g+1;if k>0 then S.plan(s,k) end;s=W.resolve(s,true) end
  for _,t in ipairs(s.dead) do dead[t]=true end
  hp={};for _,u in ipairs(s.heroes) do if u.h>0 then hp[u.t]=u.h end end
  per[n]=(#s.dead==0 and s.front==f0) and "P" or (s.outcome=="Lost" and "L" or tostring(#s.dead))
  front=math.min(6,s.front)
  if s.outcome=="Lost" then return n,dead,front,"lost",per end
 end
 return 10,dead,front,"won",per
end

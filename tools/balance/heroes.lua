local W=require("src.bells.rules");local S=require("sim")
-- (the winter the game plays: src/bells/rules.lua W.nights)
local NIGHTS={8,9,10};local PAT={0,3,5,6};local K=2
local function run(form)
 local sc,dead,walls,won=0,0,0,0
 for _,n in ipairs(NIGHTS) do for _,p in ipairs(PAT) do
  local s=W.new({form=form,noReserve=true});local r=W.new({night=n,sella=true,bram=true,pattern=p})
  s.night=n;s.foes=r.foes;s.rounds=r.rounds;s.pattern=p
  local base=W.copy(s);local g=0
  while not s.outcome and g<20 do g=g+1;S.plan(s,K);s=W.resolve(s,true) end
  local v=0;if s.outcome=="Lost" then v=-3000 else won=won+1 end
  v=v-400*#s.dead-250*(math.min(7,s.front)-1);for _,u in ipairs(s.heroes) do if u.h>0 then v=v+3*u.h end end
  sc=sc+v;dead=dead+#s.dead;walls=walls+math.min(7,s.front)-1
 end end
 local m=#NIGHTS*#PAT;return sc/m,dead/m,walls/m,won
end
local function swap(slotT,t)
 local f={};for _,v in ipairs(W.form) do f[#f+1]=v[1]==slotT and {t,v[2],v[3]} or {v[1],v[2],v[3]} end;return f
end
local b0=run(W.form)
local list={}
for t,b in pairs(W.book) do if b[2] and (#t==1 and ("goefcdkm"):find(t,1,true) or t:sub(1,2)=="x_" or t:sub(1,2)=="u_") then list[#list+1]=t end end
local rows={}
for _,t in ipairs(list) do
 local a1,d1,w1=run(swap("o",t));local a2,d2,w2=run(swap("k",t))
 rows[#rows+1]={t,(a1+a2)/2-b0,(d1+d2)/2,(w1+w2)/2,a1-b0,a2-b0}
end
table.sort(rows,function(a,b) return a[2]>b[2] end)
local out={("baseline %.0f"):format(b0)}
for _,r in ipairs(rows) do local b=W.book[r[1]]
 out[#out+1]=("%-12s %-18s %-11s %2d/%-2d %+6.0f  d%.1f w%.1f  front%+.0f back%+.0f"):format(r[1],b[1]:sub(1,18),b.kind or r[1],b[3],b[4],r[2],r[3],r[4],r[5],r[6]) end
return table.concat(out,"\n")

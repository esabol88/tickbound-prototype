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

local function swap2(a,b)
 local f={};for _,v in ipairs(W.form) do local t=v[1]=="o" and a or v[1]=="k" and b or v[1];f[#f+1]={t,v[2],v[3]} end;return f end
local b0=run(W.form)
local P={"u_hrothmund","u_cuthwulf","u_wyrdwyn","u_aesc","u_sorhwine","u_ulfkell","x_hanna","x_27","x_67","x_26","x_bram","x_11","x_hild","x_36"}
local single={}
for _,t in ipairs(P) do single[t]=(run(swap2(t,"k"))-b0)+(run(swap2("o",t))-b0) end
local rows={}
for i=1,#P do for j=i+1,#P do local a,b=P[i],P[j]
 local v=math.max(run(swap2(a,b)),run(swap2(b,a)))-b0
 rows[#rows+1]={a.."+"..b,v,v-(single[a]+single[b])/2}
end end
table.sort(rows,function(x,y) return x[3]>y[3] end)
local out={}
for i,r in ipairs(rows) do if i<=8 or i>#rows-4 then out[#out+1]=("%-24s pair %+6.0f  vs parts %+6.0f"):format(r[1],r[2],r[3]) end end
return table.concat(out,"\n")

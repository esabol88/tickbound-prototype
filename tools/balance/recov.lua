JOIN={"x_hild","x_11","x_27","x_31"}
local W=require("src.bells.rules");local S=require("sim")
dofile("tools/balance/campcore.lua")
local out={}
for _,rec in ipairs({2,3,4,5,6}) do for _,k in ipairs({2,3}) do
 local won,deaths,perf=0,0,0;local lines={}
 for p=0,7 do local n,dead,front,res,per=campaign(rec,k,p)
  if res=="won" then won=won+1 end; local d=0;for _ in pairs(dead) do d=d+1 end;deaths=deaths+d;if res=="won" and d==0 then perf=perf+1 end
  lines[#lines+1]=table.concat(per,"") end
 out[#out+1]=("rec=%d k=%d: won %d/8 perfect %d deaths %.1f | %s"):format(rec,k,won,perf,deaths/8,table.concat(lines," "))
end end
return table.concat(out,"\n")

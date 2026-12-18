local W=require("src.bellwar")
local T={}
local function score(z)
 local s=W.resolve(z,true)
 local n=(s.outcome=="The captain fell" and 200 or 0)-s.front*18-#s.dead*35+s.kills*1.8
 for _,v in ipairs(s.heroes) do n=n+v.h end
 for _,v in pairs(s.foes) do n=n-v.h*.35 end
 return n
end
function T.order(s,count)
 if count>0 and s.flood and s.turn==math.max(2,s.rounds-2) then s.release=true end
 for n=1,count do
  local best,q=s,score(s)
  for i,a in ipairs(s.heroes) do
   for w=s.front,math.min(6,s.front+1) do for l=1,6 do
    if W.legal(s,a,w,l) then local t=W.copy(s);W.move(t,t.heroes[i],w,l)
     local x=score(t);if x>q then best=t;q=x end
    end
   end end
  end
  if best==s then break end;s=best
 end
 return s
end
function T.run()
 for pattern=0,7 do
 for _,style in ipairs({"idle","home","archer","delve","full"}) do
  for _,moves in ipairs({0,1,3}) do
   local r={pattern=pattern,dead={},hp={},front=1}
   local line=pattern.." "..style.." "..moves
   for i=1,6 do
    r.night=i;r.recovery=i==1 and 0 or style=="idle" and 1 or style=="delve" and 1 or 6
    r.drill=style~="idle" and style~="delve";r.guard=r.drill and r.front==1
    r.stair=style~="idle";r.sella=style=="archer" or style=="delve" or style=="full";r.bram=style=="full" or style=="delve"
    r.promise=style=="full" and not r.dead.o and "o" or nil
    r.firelit=r.bram;r.flood=r.bram and i==6
    local s=W.new(r)
    repeat s=W.resolve(T.order(s,moves),true) until s.outcome
    for _,h in ipairs(s.heroes) do if h.h<=0 then r.dead[h.t]=true else r.hp[h.t]=h.h end end
    r.front=s.front
    line=line.."  "..s.outcome:sub(1,1)..(s.front-1).."/"..#s.dead
    if s.outcome=="Lost" then break end
   end
   print(line)
  end
 end
 end
 love.event.quit()
end
return T
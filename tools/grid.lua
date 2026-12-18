-- Prints the runtime terrain of the keep with every repair done and every door open (lovec . --grid).
-- One character per tile: . floor  # wall  = cobbles  : gravel  " grass  - roof  ^ rock  other letters: furniture.
return function(H)
 local r=H.r;for _,k in ipairs(H.D.order) do r.done[k]=1 end;r.lit=true;H.refresh()
 local w=H.g.world
 local ch={floor=".",wall="#",cobbles="=",gravel=":",grass='"',weeds=",",rock="^",roof_flags="-",door_open="+",door_closed="+",dais="_",rubble="%",debris="x"}
 local seen={}
 local out={}
 local function block(x0,y0,x1,y1)
  local a,b={"    "},{"    "}
  for x=x0,x1 do a[#a+1]=x%10==0 and tostring(math.floor(x/10)%10) or " ";b[#b+1]=tostring(x%10) end
  out[#out+1]=table.concat(a);out[#out+1]=table.concat(b)
  for y=y0,y1 do
   local s={("%3d "):format(y)}
   for x=x0,x1 do
    local id=w:terrainId(x,y);local c=ch[id]
    if not c then c=seen[id];if not c then local n=0;for _ in pairs(seen) do n=n+1 end;c=string.char(65+n);seen[id]=c end end
    if H.objects[w:idx(x,y)] then c="@" end
    s[#s+1]=c
   end
   out[#out+1]=table.concat(s)
  end
  out[#out+1]=""
 end
 block(9,77,59,111);block(76,83,90,111);block(105,94,175,107);block(9,0,62,76)
 for id,c in pairs(seen) do out[#out+1]=c.." "..id end
 out[#out+1]="@ an object (a job, a person, a stop: avoid)"
 print(table.concat(out,"\n"))
 love.event.quit()
end

local function get(k) return require("data."..k) end
local tl=get("tiles")
local function add(t,k,n,s,p,m)
 print(t,k,n or "",s or "",p or "",m or "")
end
for k,v in pairs(get("bells").book) do add("Bells",k,v[1],v.sheet,v.portrait,v.unsung or v.kind or v[2]) end
for _,k in ipairs({"roster","crowd"}) do for i,v in ipairs(get(k)) do add(k,v.id,v.name or v.id,v.sprite,v.portrait,v.group or "") end end
for _,k in ipairs({"actors","folk","recruits"}) do for i,v in pairs(get(k)) do add(k,i,v.name,tl.rosterNamed[i] or v.sprite,v.portrait,v.title or v.faction) end end
for i,v in pairs(get("champions")) do add("champions",i,v) end
for i,v in pairs(get("home").people) do add("home",v[1],v[2],v[3]) end
for _,k in ipairs({"keepers","company","joiners"}) do for i,v in pairs(get("painted_life")[k]) do add(k,i,v.name,v.sheet or v.crowd,nil,v.trade) end end
for i,v in pairs(tl.speakerFigure) do add("speaker",i,i,v) end
for i,v in pairs(get("war_host")) do for _,m in ipairs(v.members) do add("war_host",i,m[1]) end end
for i,v in pairs(get("underkeep").enemy) do add("underkeep",i,v) end
for i,v in pairs(tl.people) do add("tiles",i,v.note,tl.sheets[v[1]],v.portrait,v.layout) end
local market=get("market")
add("market","dyer","Eadric",market.dyer.sprite)
for _,v in ipairs(market.merchants) do add("market",v.id,v.name,v.sprite,nil,v.job) end
for k,v in pairs(tl.people) do if v.hd32 then add("tiles32",k,v.note,tl.sheets[v.hd32[1]],nil,v.hd32.layout) end end

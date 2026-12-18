return function(H)
local D=require("data.market")
local M={data=D,byID={}}
H.market=M
local r,m,u
local dyer=D.dyer

local function round() return math.ceil(r.day/2) end
local function dealer() return D.merchants[1+(round()-1)%#D.merchants] end
local function opened() local n=0;for k in pairs(m.shops) do n=n+1 end;return n end
local function invited() return #r.history>=1 and opened()>=2 end
local function ready(s) if s.id=="cloth" then return invited() end;return r.done[s.job] and (s.id~="cart" or r.smith) end
local function rate(s)
 return s.rent+((s.id=="cart" and m.route or s.id~="cart" and H.life.complete(s.link)) and D.cooperation or 0)
end
local function committed(s)
 if m.shops[s.id]~="keep" then return false end
 if s.id=="bread" then return not r.fed end
 if s.id=="iron" then return not (r.braced or (r.done.watchtower and r.front==1)) end
 return r.sent~=r.day and not r.wagon
end
local function credit(kind,n)
 m[kind]=(m[kind] or 0)+n;r.silver=r.silver+n
end
M.byID.cloth=dyer
for _,s in ipairs(D.shops) do M.byID[s.id]=s end
function M.init()
 r=H.r;u=H.g.run.under
 r.market=r.market or {shops={},cleared={},profit=0}
 m=r.market
end
function M.decorate(obj)
 local t=dealer()
 if invited() then obj(dyer.x,dyer.y,"trade_cloth","Eadric the dyer") end
 obj(42,92,"trader",t.name.."’s stall")
 for _,s in ipairs(D.shops) do obj(s.x,s.y,"trade_"..s.id,s.name) end
end
local function message(title,body,options,kicker,who,colour)
 H.say(title,body,options)
 H.dialog.market={kicker=kicker,who=who,colour=colour or "f7c67e"}
end
local function paid() return m.deal==round() end
local function locate(t)
 local a=H.life.actors[t.to]
 local name=H.life.members[t.to][2]
 return name..(a and "   /   "..H.place(a.x,a.y) or "")
end
local function alert(text) H.toast=text;H.untilTime=H.time+4 end
function M.hint()
 if m.delivery then return "Deliver to "..locate(dealer()) end
 if m.build then return M.byID[m.build.id].name.."    /    Opens day "..m.build.day end
end
local function visit()
 local t=dealer()
 local limit=math.min(30,round()*2)
 local when=limit==r.day and "Last day" or "Through day "..limit
 local function show(body,opt) message(t.name,body,opt,t.job.."    /    "..when,t.sprite) end
 if paid() then
  return show("“We’ve shaken hands on it. I’ve nothing left to sell.”\n\n"..(limit<30 and D.merchants[1+round()%#D.merchants].name.." arrives on day "..(limit+1).."." or "The road closes at dawn."),{{"Leave"}})
 end
 local function settle(k,n,s)
  if paid() then return end
  if r[k]<n then return show("You need "..n.." "..(D.labels[k] or "silver")..". You have "..r[k]..".",{{"Back",visit}}) end
  r[k]=r[k]-n
  if k=="silver" then r[t.gives]=r[t.gives]+t.qty else credit("sales",t.sell) end
  m.deal=round();m.delivery=nil;H.fx("wood");H.save()
  show(s.."\n\nYou have "..r.silver.." silver, "..r.wood.." timber and "..r.stone.." stone.",{{"Leave"}})
 end
 if m.delivery then
  return show("Take "..t.load.." to "..locate(t)..".\n\nHand it over before dawn on day "..(limit+1)..". You can return the load here for free.",{{"Keep carrying"},{"Give it back",function()m.delivery=nil;H.save();visit()end}})
 end
 show("“"..t.line.."”\n\nOne deal per visit. Only deliveries take time.",{
  {"Deliver to "..H.life.members[t.to][2].."    ·    Earn "..t.pay.." silver    /    1 watch",function()
   show("Carry "..t.load.." to "..locate(t)..".\n\nThey move with the watch. Hand it over by the end of day "..limit.." for "..t.pay.." silver. No penalty for missing it.",{
    {"Take the load",function()m.delivery=round();H.save();alert(M.hint())end},{"Back",visit}})
  end},
  {"Sell "..t.takes.." "..D.labels[t.buys].."    /    Receive "..t.sell.." silver",function()settle(t.buys,t.takes,"The merchant counts out "..t.sell.." silver.")end},
  {"Buy "..t.qty.." "..D.labels[t.gives].."    /    Pay "..t.buy.." silver",function()settle("silver",t.buy,"The merchant helps you load the cart.")end},
  {"Leave"}
 })
end
local function handoff(k)
 local t=dealer()
 if not m.delivery or k~=t.to or not H.dialog then return end
 local opt=H.dialog.options
 table.insert(opt,1,{"Deliver "..t.load.."    /    +"..t.pay.." silver    ·    1 watch",function()
  if m.delivery~=round() then return end
  m.delivery=nil;m.deal=round();credit("labour",t.pay);H.fx("wood")
  H.tick(({hanna="Hanna opens the sack and draws a cross in the flour.",hild="Hild knows what wood it was by the smell.",bram="Bram plucks the new blade with a fingernail. It sings."})[k].."\n\nPaid "..t.pay.." silver.")
 end})
 if #opt==2 and opt[2][1]=="Continue" then opt[2][1]="Keep the load" end
end
local function block(s)
 if not ready(s) then return s.need end
 local b=H.R.busy()
 if b then return "The crew is busy until day "..b.day.."." end
 if r.day+s.nights>30 then return "The thaw will come before the work is done." end
 if r.silver<s.price or r.wood<s.wood or r.stone<s.stone then return "Short of supplies. The cart east of the well pays for work." end
end
local function dye()
 local function panel(body,opts,where)
  message("Eadric the dyer",body,opts,where,dyer.sprite,"9fd5ed")
 end
 if m.cloth then
  local opts={}
  for i,c in ipairs(dyer.colours) do
   local n=i
   table.insert(opts,{c[1]..(i==m.cloth and "     ·     Flying" or ""),function()
    m.cloth=n;H.fx("wood");H.save();alert(c[1].." flies over the standing walls.")
   end})
  end
  table.insert(opts,{"Leave"})
  return panel("“Pick a bolt. The girls have already cut them to size.”\n\nChoose the colours of the market, great hall and surviving walls. Change any decoration you already own for free.",opts,"The cloth hall")
 end
 if m.build and m.build.id=="cloth" then return panel("The first banners go up on day "..m.build.day..".",{{"Leave"}},"At work") end
 local issue=block(dyer)
 local opts={{"Leave"}}
 if not issue then table.insert(opts,1,{"Hire Eadric   /   1 watch    ·    Ready day "..(r.day+dyer.nights),function()
  if block(dyer) then return end
  m.build={id="cloth",day=r.day+dyer.nights};r.silver=r.silver-dyer.price;r.wood=r.wood-dyer.wood;r.stone=r.stone-dyer.stone
  H.fx("wood");H.tick("A bolt of undyed wool unrolls all the way down the steps. The crew starts tonight.")
 end}) end
 panel("“Give me a place to work. By the third morning they’ll know whose walls these are.”\n\nFly your colours in the keep and in battle. Refit owned decorations for free.\n"..dyer.price.." silver   ·   "..dyer.wood.." timber   ·   "..dyer.stone.." stone   /   "..dyer.nights.." nights"..(issue and "\n"..issue or ""),opts,"A permanent place in the keep")
end
local function shop(s,remote)
 if s.id=="cloth" then return dye() end
 local function show(body,opt,tag)
  message(s.name,body,opt,s.where.."    /    "..tag,H.life.members[s.owner][3],"8bddbf")
 end
 if m.shops[s.id] then
  local keep=m.shops[s.id]=="keep"
  local income=rate(s)
  local function toggle()
   m.shops[s.id]=keep and "sell" or "keep";H.save();H.fx("wood");shop(s,remote);H.dialog.sel=2
  end
  local desc=keep and (committed(s) and "Supplying the keep at dawn." or "Already supplied. Selling at dawn.") or "Trading at dawn."
  return show(desc.."\n"..s.effect.." Otherwise the stall pays "..income.." silver.\n\nOrders stand until you change them.",{
   {keep and "Sell every day    /    +"..income.." silver" or s.order.." when needed",toggle},
   {remote and "Back to accounts" or "Leave",remote and M.book or nil}
  },keep and "Keep first" or "Trading")
 end
 if m.build and m.build.id==s.id then return show("The old counter has already gone into the fire. The new one will be in place on day "..m.build.day..".",{{"Leave"}},"Under construction") end
 local issue=block(s)
 local cost=s.price.." silver   ·   "..s.wood.." timber"..(s.stone>0 and "   ·   "..s.stone.." stone" or "")
 local income=rate(s)
 local body="“"..s.line.."”\n\nEarn "..income.." silver each dawn or "..s.order:lower()..".\n"..cost.."    /    "..s.nights..(s.nights==1 and " night" or " nights")
 local opt={{"Leave"}}
 if issue then body=body.."\n\n"..issue
 else
  table.insert(opt,1,{"Restore    /    1 watch    ·    Opens day "..(r.day+s.nights),function()
   if block(s) then return end
   m.build={id=s.id,day=r.day+s.nights};r.silver=r.silver-s.price;r.wood=r.wood-s.wood;r.stone=r.stone-s.stone;H.fx("wood")
   H.tick(s.name.." opens on day "..m.build.day..". The crew will begin by trading.")
  end})
 end
 show(body,opt,"To let")
end
function M.book()
 local t=dealer();local title=paid() and (round()<15 and ("Next trader on day "..(round()*2+1)) or "The last cart has left.") or m.delivery and M.hint() or t.name.."    /    "..t.job.."    ·    Days "..(round()*2-1).."–"..round()*2
 local n=opened();local opts={}
 for _,s in ipairs(D.shops) do
  if m.shops[s.id] then
   local id=s.id
   table.insert(opts,{s.name.."     /     "..(committed(s) and s.order or "+"..rate(s).." silver"),function()shop(M.byID[id],true)end})
  end
 end
 table.insert(opts,{"Close"})
 local s=n==0 and "Two stalls flank the lift. A third is west of the well. Restore one to direct its work here." or "Change standing orders below. Each stall pays 4 extra silver after a successful defence."
 local c=m.build and ("\n"..M.byID[m.build.id].name.." opens day "..m.build.day..".") or ""
 if not m.cloth and not m.build then c=invited() and "\nFind Eadric at the cart southwest of the well." or "\nA dyer will settle here after one siege and two open stalls." end
 local trail=m.route and "Salt wagons available at the war table." or "Clear the salt stores below the cellar to open a trade route."
 message("Winter market",title.."\n"..s..c.."\n\n"..trail.."\nStall earnings to date    "..m.profit.." silver",opts,"Square    /    East of the well",nil,"8bddbf")
end
function M.dawn()
 local changes={}
 if m.delivery and m.delivery~=round() then m.delivery=nil;table.insert(changes,"The undelivered load went back.") end
 if m.build and r.day>=m.build.day then
  local s=M.byID[m.build.id];m.build=nil
  if s.id=="cloth" then
   m.cloth=1;table.insert(changes,"The white stag flies. Visit Eadric southwest of the well.")
  else
   m.shops[s.id]="sell";table.insert(changes,s.name.." opened. Space for orders.")
  end
 end
 local total=0
 for _,s in ipairs(D.shops) do
  if m.shops[s.id] then
   local need=committed(s)
   if s.id=="cart" and m.shops.cart=="keep" then need=r.sent~=r.day-1 and not r.wagon end
   if not need then total=total+rate(s)
   elseif s.id=="bread" then r.fed=true;table.insert(changes,"Hanna fed the watch.")
   elseif s.id=="iron" then r.braced=true;table.insert(changes,"Hild braced the line.")
   elseif r.wood<=r.stone then r.wood=r.wood+2;table.insert(changes,"Asta brought 2 timber.")
   else r.stone=r.stone+1;table.insert(changes,"Asta brought 1 stone.") end
  end
 end
 if invited() and not m.invited then m.invited=true;table.insert(changes,"A dyer waits southwest of the well.") end
 credit("profit",total)
 if total>0 then table.insert(changes,1,"Market rent +"..total..".") end
 return #changes>0 and "\n"..table.concat(changes," ") or ""
end
function M.siege()
 local n=opened()*D.siegeRent;credit("dividend",n)
 return n>0 and " Market bonus +"..n.."." or ""
end
function M.extract(fall)
 local trip=m.expedition or {};m.expedition=nil
 if fall then return "" end
 local a,pay={},0
 for _,k in ipairs({"A","S","G","L"}) do
  local room=u.memory[k]
  if trip[k] and room and #room>0 and not m.cleared[k] then
   local clear=true;for _,v in ipairs(room) do if v[3]>0 then clear=false end end
   if clear then
    m.cleared[k]=true;pay=pay+D.salvage[k].pay;table.insert(a,D.salvage[k].name)
   end
  end
 end
 if pay==0 then return "" end
 credit("salvage",pay)
 local note="\nSalvage   +"..pay.." silver for "..table.concat(a,", ").."."
 if m.cleared.S and not m.route then
  m.route=true;note=note.." Send salt from the war table."
 end
 return note
end
function M.dispatch(opts,send)
 if m.route then table.insert(opts,#opts,{"Trade salt    /    +"..M.saltRate().." silver",function()send("salt")end}) end
end
function M.saltRate() return D.caravan+(r.smith and 3 or 0) end
function M.paySalt() local n=M.saltRate();credit("exports",n);return n end
local prev=H.use
function H.use(o)
 local k=o.key
 if not r.await and not r.finished and (k=="trader" or M.byID[k:sub(7)] and k:sub(1,6)=="trade_") then
  H.queue={};H.held=nil;H.fx("ui_pick")
  if k=="trader" then return visit() end
  return shop(M.byID[k:sub(7)])
 end
 prev(o)
 if not r.await and not r.finished then handoff(k) end
end

local L=love.graphics
local pics={}
function M.portrait(id,x,y,n)
 if not pics[id] then
  local im=L.newImage("art/roster32/"..id..".png");im:setFilter("nearest","nearest")
  pics[id]={im,L.newQuad(0,0,32,32,im:getDimensions())}
 end
 L.setColor(1,1,1);L.draw(pics[id][1],pics[id][2],x,y,0,n,n)
end
local flags=require("src.bunting")
require("src.under").standard=function(x,y,size)
 if m and m.cloth then flags.draw(dyer.colours[m.cloth],x,y,size) end
end
function M.art(w,view,art)
 L.push("all");L.setShader()
 local function pix(x,y,a,b,red,g,blue,alpha) L.setColor(red,g,blue,alpha or 1);L.rectangle("fill",x,y,a,b) end
 local function light(x,y)
  L.setBlendMode("add")
  for i=1,8 do L.setColor(1,.57,.18,.043);L.circle("fill",x,y,i*3) end
  L.setBlendMode("alpha")
 end
 local function sign(x,y)
  pix(x+11,y-6,10,10,.13,.09,.08);pix(x+12,y-5,8,8,.73,.39,.14)
  pix(x+13,y-4,6,6,1,.84,.45);pix(x+15,y-3,2,4,.65,.32,.11)
 end
 for _,s in ipairs(D.shops) do
  if w:isVisible(s.x,s.y) then
   local x,y=view:toScreen(s.x,s.y)
   if m.shops[s.id] then
    light(x+15,y+19)
    L.setColor(1,1,1);art(s.wares[1],x,y+14,.54);art(s.wares[2],x+15,y+14,.54)
    pix(x+1,y+2,4,18,.4,.2,.12);pix(x+1,y+2,4,9,.93,.77,.39)
    if m.shops[s.id]=="keep" then pix(x,y+3,6,7,.09,.4,.37);pix(x+2,y+4,2,5,.8,1,.8) end
   else
    local working=m.build and m.build.id==s.id
    pix(x+1,y+3,30,27,.12,.1,.12,.56)
    for j=0,3 do
     pix(x+3,y+13+j*4,26,4,.17,.10,.08)
     pix(x+3,y+13+j*4,26,3,.4,.26,.19)
     pix(x+5,y+14+j*4,1,1,.9,.63,.35)
    end
    if working then L.setColor(1,1,1);art(55,x+6,y+9,.68)
    elseif ready(s) then sign(x,y) end
   end
  end
 end
 if m.cloth then flags.square(dyer.colours[m.cloth],view,w,r) end
 if invited() and w:isVisible(dyer.x,dyer.y) then
  local x,y=view:toScreen(dyer.x,dyer.y);light(x+12,y+15);M.portrait(dyer.sprite,x-2,y-5,1)
  if not m.cloth then sign(x,y-3) end
 end
 if w:isVisible(42,92) then
  local x,y=view:toScreen(42,92)
  if not paid() then light(x+16,y+17);sign(x,y)
   M.portrait(dealer().sprite,x+5,y+7,.67)
   pix(x+4,y+24,25,3,.43,.21,.12);pix(x+4,y+24,25,1,.94,.68,.36)
  else pix(x+1,y+1,30,29,.1,.11,.15,.53) end
 end
 if m.delivery then
  local a=H.life.actors[dealer().to]
  if a and w:isVisible(a.x,a.y) then local x,y=view:toScreen(a.x,a.y);sign(x,y-4) end
 end
 L.pop()
end
return M
end

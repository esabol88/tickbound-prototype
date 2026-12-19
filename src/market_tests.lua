return function(H,shot,log)
 local M=H.market
 local function choose(...)
  for _,i in ipairs({...}) do assert(H.dialog and H.dialog.options[i],"missing choice "..i);H.choose(i) end
 end
 local function walk(x,y)
  local w=H.g.world
  assert(not H.dialog,H.dialog and H.dialog.title)
  for i=1,w.w*w.h do w.seen[i]=true end
  H.queue=H.path(x,y);assert(#H.queue>0,"no path "..x..","..y)
  for i=1,300 do love.update(.11);if #H.queue==0 then break end end
  assert(#H.queue==0);for i=1,4 do love.update(.11) end
 end
 local function sleep() H.tick("Slept",true);choose(1) end
 local function use(k) H.dialog=nil;H.use({key=k}) end
 local function fresh() H.new(false);choose(1) end
 local function reload() H.save();H.new(true) end
 fresh();walk(129,96);walk(38,90);shot("square");walk(42,92);shot("trader")
 choose(1);shot("rye");choose(1);reload();assert(H.r.market.delivery==1)
 local a=H.life.actors.hanna;walk(a.x,a.y);shot("delivery");choose(1)
 local r=H.r
 assert(r.period==2 and r.silver==67 and not r.market.delivery);choose(1)
 walk(18,105);choose(1,1);walk(40,88);shot("oven");choose(1,1)
 assert(r.silver==27 and r.market.build.day==2 and r.period==4) -- (67, less 6 for the range and 34 for the oven: silver only)
 sleep();shot("opening");assert(r.market.profit==4 and r.market.shops.bread=="sell")
 walk(129,96);walk(42,92);assert(#H.dialog.options==1);choose(1)
 walk(40,88);choose(1,2);reload();r=H.r;assert(r.market.shops.bread=="keep")
 sleep();assert(r.fed and r.market.profit==4 and H.forces().recovery==3)
 walk(129,96);walk(42,92);shot("coal");assert(#H.dialog.options==2);choose(2) -- (silver only: merchants deal in deliveries)
 sleep();assert(r.market.profit==8)
 sleep();use("trader");shot("saw");assert(#H.dialog.options==2);H.dialog=nil
 log("PASS first journey, paid delivery, saving, price rotation, deliveries only, automatic meals and fallback to rent")
 fresh();r=H.r;use("trader");choose(1,1);sleep();sleep();assert(not r.market.delivery and not r.market.labour)
 r.silver=0;use("trader");assert(#H.dialog.options==2);H.dialog=nil;assert(not r.market.deal)
 H.dialog=nil;r.done.range=1;use("trade_bread");assert(#H.dialog.options==1 and not r.market.build)
 r.silver=250;r.wood=9;r.stone=10;r.done.workshop=1;r.done.forge=1;r.smith=true
 use("trade_iron");choose(1,1);use("trade_cart");assert(#H.dialog.options==1 and not r.market.shops.cart)
 H.dialog=nil;sleep();sleep();assert(r.market.shops.iron)
 use("trade_iron");choose(1,2);assert(not r.braced)
 log("PASS expiry, insufficient funds and crew exclusion")
 fresh();r=H.r
 r.smith=true;r.done.workshop=1;r.silver=100
 use("trade_cart");choose(1,1);sleep();sleep();assert(r.market.shops.cart)
 use("trade_cart");choose(1,2)
 local silver=r.silver;sleep()
 assert(r.silver>=silver+10,"Asta's wagon earns silver")
 local profit=r.market.profit;H.report();choose(1,1,1);sleep();assert(r.market.profit==profit+7)
 log("PASS freight orders collect only on idle days")
 fresh();r=H.r
 local u=H.g.run.under
 r.market.expedition={S=true};u.memory.S={{4,4,0},{1,1,0},{5,5,1}};assert(M.extract(false)=="")
 u.memory.S[3][3]=0;r.market.expedition={S=true};assert(M.extract(true)=="" and not r.market.route)
 r.market.expedition={K=true};assert(M.extract(false)=="");r.market.expedition={S=true}
 assert(M.extract(false)~="" and r.silver==65 and r.market.route)
 r.market.expedition={S=true};assert(M.extract(false)=="" and r.silver==65)
 H.report();choose(1);shot("salt");choose(3,1);reload();r=H.r
 assert(r.wagon=="salt");H.tick("Wait");choose(1);assert(r.silver==74 and not r.wagon)
 H.report();choose(1);assert(#H.dialog.options==1);choose(1)
 log("PASS partial room and fall withheld, first clear paid once, salt shares daily wagon, in-transit save")
 r.market.shops={bread="keep",iron="keep",cart="sell"};r.done.range=1;r.done.forge=1;r.done.workshop=1;r.smith=true
 sleep();assert(H.forces().guard and H.forces().recovery==3)
 H.jump(38,90);shot("open");love.keypressed("space");choose(4);shot("accounts")
 choose(2);shot("iron");choose(1,2,4)
 assert(r.market.shops.iron=="sell")
 local before=r.silver
 local battle=require("src.under")
 battle.after({front=1,night=1,kills=12,dead={},outcome="Dawn",heroes={}})
 assert(r.market.dividend==12 and r.silver>=before+32 and #r.history==1)
 assert(H.dialog and H.dialog.dawn and #H.dialog.dawn.rows==5 and H.dialog.dawn.banner=="dawn_banner_ford","the dawn report, a banner earned");shot("dawnReport");choose(1);shot("siegePay")
 log("PASS remote orders, real guard and recovery, three-stall siege dividend")
 choose(1);r.silver=r.silver+120;walk(129,96);walk(30,93);shot("dyer");choose(1,1);assert(r.market.build.id=="cloth" and r.market.build.day==6)
 reload();r=H.r;sleep();sleep();sleep();assert(r.market.cloth==1);walk(129,96);walk(34,91);shot("white");walk(30,93);choose(3)
 r.period=4;H.refresh();walk(34,91);shot("sky");walk(34,101);shot("blues")
 r.halls.hall=1 -- (the great hall's decorations wait for its tier I)
 local cash=r.silver;love.keypressed("r");love.keypressed("return")
 assert(r.design.king and r.silver==cash-18);love.keypressed("r");love.keypressed("right");love.keypressed("return")
 assert(r.design.king==2 and r.silver==cash-18)
 reload();assert(H.r.market.cloth==3)
 battle.launch(require("src.bellwar").new(H.forces()));shot("colours")
 log("PASS dyer arrival, payment, construction with reload, colours, full price first purchase, free second style, siege standard")
 local cost,all,n=0,0,0;for _,p in ipairs(H.R.projects) do all=all+p.cost;if p.origin then cost=cost+p.cost;n=n+1 end end
 assert(n==65);log("Total silver needed for original 65 initial designs "..cost)
 log("Total silver for all "..#H.R.projects.." restorations "..all)
 fresh()
end

return function(H)
local B=require("src.below_view")
local W=require("src.bellwar")
-- The sieges are fought on the Three Bells board (src/bells/board.lua) and open on the Muster. B.war, B.launch and
-- the war's input pass through to it, so the keep (src/keepgame.lua) and its tests use them as before.
local War=require("src.bells.board")
for _,k in ipairs({"launch","warUpdate","warKey","warClick","warDraw","warWheel"}) do B[k]=War[k] end
setmetatable(B,{__index=function(_,k) if k=="war" then return War.war end end,
 __newindex=function(t,k,v) if k=="war" then War.war=v else rawset(t,k,v) end end})
rawset(B,"war",nil)
War.hooks.sfx=function(n) if H.sound then H.sound:play(n) end end
War.hooks.save=function() H.save() end
War.hooks.after=function(s) B.after(s) end
local D=H.D
B.checkpoint=H.save
local r,u,g
local say=H.say
local function living(t)
 return not r.dead[t] and (t~="f" or u.sella) and (t~="m" or u.bram)
end
function H.present(k)
 if k=="asta" then return r.smith end
 local t=D.roster[k]
 if t=="e" and r.wagon then return false end
 return not t or living(t)
end
function H.maxLift()return r.done.extension and (r.front==1 and 7 or r.front<=5 and 6 or 5) or 5 end
function H.init()
 r=H.r;g=H.g;r.pattern=r.pattern or (H.qa and 0 or love.math.random(0,7));r.front=r.front or 1;r.dead=r.dead or {};r.hp=r.hp or {};r.history=r.history or {}
 B.g=nil;B.run=g.run;B.r=B.state(g.run);u=B.r;B.war=nil;B.text=nil;B.level=nil;War.r=u
end
function H.sync()
 if r.below and B.g then B.sync() end
end
function H.resume()
 if u.battle then B.launch(u.battle)
 elseif r.below then
  local a=u.loc;local shaft=u.shaft
  B.enter(a[1],a[2],a[3],true);B.level=shaft
  if u.hp<=0 then B.message("Two sentries find you on the stairs.","The light goes out",{{"Wake upstairs",function() B.finish("fall") end}}) end
 elseif r.await then H.brief()
 elseif r.finished then H.roll() end
end
function H.tonight()return r.day==D.dates[#r.history+1] end
function H.lastDay()return D.dates[#D.dates] end
function H.song()
 local sound=love.sound.newSoundData(66150,22050,16,1)
 for j,hz in ipairs({293.66,440,587.33,659.26,523.25,440,392,293.66}) do
  for i=0,12700 do local t=i/22050;local a=(j-1)*7200+i
   sound:setSample(a,sound:getSample(a)+.12*math.min(t*120,1)*math.exp(-t*9)*(math.sin(6.28318*t*hz)+.32*math.sin(12.56636*t*hz))) end
 end
 H.music=love.audio.newSource(sound);H.music:play()
end
function H.banner()
 if r.finished then return r.finished.."     /     "..(7-r.front).." walls standing" end
 return (H.tonight() and "Siege tonight" or "Siege day "..D.dates[#r.history+1]).."     /     "..(7-r.front).." walls     /     "..(r.wagon and "Wagon at chapel" or "Space   Orders")
end
-- Healing between sieges (data/halls.lua heal): 2, +1 for supper, +1 for each healing hall at tier II, at most 6.
local function recovery() return H.halls.recovery() end
H.recovery=recovery
-- The halls' care before a siege (src/halls.lua): the captain's table, Hanna's hot meal, the bathhouse.
local function tended()
 local hp={};for k,v in pairs(r.hp) do hp[k]=v end
 local Hl=H.halls
 for _,v in ipairs(W.form) do local t=v[1];local max=W.book[t][4];local h=hp[t]
  if h and not r.dead[t] then
   if Hl.has("meal")>0 and h<=3 then h=math.max(h,math.ceil(max/2)) end
   if Hl.has("bathe")>0 and h<max/2 then h=h+2 end
   hp[t]=math.min(max,h)
  end
 end
 if Hl.has("topup")>0 then
  local low,lt
  for _,v in ipairs(W.form) do local t=v[1];local h=hp[t];if h and not r.dead[t] and h<W.book[t][4] and (not low or h/W.book[t][4]<low) then low=h/W.book[t][4];lt=t end end
  if lt then hp[lt]=nil end
 end
 return hp
end
function H.forces()
 local Hl=H.halls
 return {pattern=r.pattern,mine=r.mine,promise=r.promise,dead=r.dead,hp=tended(),front=r.front,night=#r.history+1,recovery=recovery(),sella=u.sella,bram=u.bram,
 stair=r.done.stair or Hl.has("stair")>0,firelit=u.firelit or Hl.has("firelit")>0,knocked=u.knocked or r.done.chapel,
 drill=(r.done.drill_yard and r.front<=5) or Hl.has("drillAlways")>0,
 drill2=H.R.has("ring") and r.done.drill_yard and r.front<=5 or nil,drill3=Hl.has("drill3")>0 or nil,
 guard=r.braced or r.done.watchtower and r.front==1 or H.R.has("bellows"),flood=u.flood or Hl.has("flood")>0,
 surgeon=Hl.has("surgeon")>0 or nil,toll=Hl.has("toll")>0 or nil,hawks=Hl.has("hawks"),archerbane=Hl.has("archerbane")>0 or nil,
 joined=H.joined and H.joined() or nil}
end
local function musterList()
 local a={}
 for _,v in ipairs(W.form) do
  local t=v[1];local b=W.book[t]
  if living(t) then table.insert(a,b[1].." "..math.min(b[4],(r.hp[t] or b[4])+recovery()).."/"..b[4]) end
 end
 -- recruits who joined during the winter (src/joining.lua)
 for _,t in ipairs(r.joined or {}) do local b=W.book[t]
  if b and not r.dead[t] then table.insert(a,b[1].." "..math.min(b[4],(r.hp[t] or b[4])+recovery()).."/"..b[4]) end
 end
 return table.concat(a,"   ·   ")
end
local function perks()
 local f=H.forces();local a={}
 for _,v in ipairs({{"stair","Free retreats"},{"guard","Brace"},{"drill","Drill"},{"drill2","Sparring ring"},{"knocked","Shift"},{"firelit","Heat"},{"flood","Flood"}}) do if f[v[1]] then table.insert(a,v[2]) end end
 if r.mine then table.insert(a,"Cut arch") end
 if r.promise then table.insert(a,"Seat for "..W.book[r.promise][1]) end
 return #a==0 and "No special orders yet." or table.concat(a,"  /  ")
end
local function dispatch()
 if r.wagon or r.sent==r.day then return say("The west road","One wagon a day. Look for it by the chapel before the watch changes.") end
 local function send(kind)
  r.wagon=kind;r.sent=r.day;H.refresh();H.save()
  say("The west road","The wagon will bring "..(kind=="salt" and "silver for salt" or kind).." at the next watch. Behind the chapel, a wheel passes over hollow stone.")
 end
 say("Send the wagon","The crew can fetch supplies while you work. Follow them to the chapel before time advances if you want to go along.",{{r.smith and "Timber for the masons   /   24 silver" or "Timber for the masons   /   18 silver",function()send("timber")end},{r.smith and "Stone for the masons   /   24 silver" or "Stone for the masons   /   16 silver",function()send("stone")end},{"Cancel"}})
 H.market.dispatch(H.dialog.options,send)
end
function H.report()
 if r.finished then return H.roll() end
 local target=not r.done.barracks and "West of the well, the barracks need a roof." or not r.done.drill_yard and "Just north of gate six, the drill yard is full of weeds." or not u.sella and "An archer went missing under the library." or not r.done.infirmary and "The sickroom is still flooded, west of the well." or not r.mine and r.front<6 and "At the first standing gate, a keystone can be loosened to cover a retreat." or "The watch is ready. Save a place at supper."
 say("The watch   /   "..(H.tonight() and "Tonight" or "Day "..D.dates[#r.history+1]),target.."\n\nAt muster   ·   +"..recovery().." HP each, up to full\n"..musterList().."\n\n"..perks(),{{"Send the wagon",dispatch},{"View plan",function()H.map=true end},{"Close"}})
end
function H.decorate(obj,set)
 if not r.finished and r.front<6 then
  local y=g.world.def.walls[r.front]+3
  obj(36,y,"arch",r.mine and "Cut arch" or "Keystone","workbench")
 end
 obj(15,100,"shelf","Scraped shelf")
 obj(86,104,"saltDoor","Salt stair","stairs_down")
 obj(20,109,"oldDoor","Cold draught","stairs_down")
 obj(26,85,"road",r.wagon and "Follow the wagon" or "Wheel ruts",r.wagon and "cart" or "floor")
 obj(33,97,"names","Roll of honour",next(r.dead) and "memorial" or "bookcase")
 if u.flow then obj(34,90,"well","Dry well","stairs_down") end
 if u.flue then obj(117,97,"flue","Flue ladder","stairs_down") end
 if u.home then obj(47,105,"underGate","Buried gate","stairs_down") end
 if r.front>1 then
  for x=33,35 do obj(x,g.world.def.walls[math.min(6,r.front)],"scar","Barred gate","gate") end
 end
 if r.front>1 then set(54,10,"ash") end
 if r.done.bench then set(25,102,"long_table") end
 if r.done.range and r.period==3 then set(26,104,"floor") end
end
local function wagon()
 if not r.wagon then return "" end
 local a=r.wagon
 if a=="salt" then local n=H.market.paySalt();if r.design.atlas then n=n+5;r.silver=r.silver+5 end;r.wagon=nil;return "\nSalt trade   +"..n.." silver." end
 local n=a=="timber" and (r.smith and 24 or 18) or (r.smith and 24 or 16)
 r.silver=r.silver+n
 if r.design.atlas then r.silver=r.silver+5;n=n+5 end;r.wagon=nil;return "\nThe wagon brought "..a.." for the masons   +"..n.." silver."
end
function H.changed(note)
 if r.period~=3 then r.guest=nil end
 if r.period==3 and r.done.range and r.done.bench then note=note.."\n\nSupper. Speak to a defender in the hall to save them a seat." end
 if r.period==1 then
  u.hp=10
 
  if r.done.garden and not r.herbs then r.herbs=true end
 end
 return note..wagon()
end
function H.story(line)
 if r.promise then return W.book[r.promise][1].." carves a mark beside yours in the wood. One killing blow will leave them standing at 1 HP." end
 if r.meals==1 then return "The company eats in silence. Then Hanna produces a second pot. Nobody saw her hide it.\n\nEveryone will recover more before battle." end
 if r.meals==2 then return line end
 if next(r.dead) then
  for _,v in ipairs(W.form) do if r.dead[v[1]] then return "They leave a space for "..W.book[v[1]][1]..". Hanna puts a light there. All through supper a man shields it with his hand." end end
 end
 return line or "Nobody gets up until Hanna has eaten."
end
function H.muster(note)
 r.guest=nil;r.await=note..wagon();H.save();H.brief()
end
-- What the war room's scouts and maps, and the mews' hawks, tell the brief (src/halls.lua).
local NAMES={s="spears",a="axes",t="shields",b="bows",r="berserkers",H="Sixfingers",B="Black Swerting"}
local function scouted(n)
 local Hl=H.halls;local waves=W.nights[n];if not waves then return "" end
 local upto=Hl.has("waves")>0 and #waves or Hl.has("wave1")>0 and 1 or 0
 local lines={}
 for i=1,upto do local spec,count=unpack(waves[i]);local seen={}
  for c in spec:gmatch("[^.]") do seen[#seen+1]=NAMES[c] or c end
  local side=""
  if Hl.has("pattern")>0 and i>1 then side=math.floor((r.pattern or 0)/2^((i-2)%3))%2==1 and "   ·   from the east" or "   ·   from the west" end
  lines[#lines+1]="Wave "..i..": "..count.." of "..table.concat(seen,", ")..side
 end
 if upto==0 and Hl.has("pattern")>0 then
  for i=2,math.min(4,#waves) do lines[#lines+1]="Wave "..i..(math.floor((r.pattern or 0)/2^((i-2)%3))%2==1 and " comes from the east" or " comes from the west") end
 end
 return #lines>0 and ("\n"..table.concat(lines,"\n").."\n") or ""
end
function H.brief()
 local n=#r.history+1
 local card=({"ford","ice","bows","red","six","wolf","stair","return","brokenice","swerting"})[n] -- (6-9: art round 8)
 say("Siege "..n.."   /   "..D.assaults[n],r.await.."\n\n"..musterList().."\n"..perks().."\n"..scouted(n).."\n"..(n==#D.dates and "Hold seven rounds or kill Black Swerting." or "Hold "..(#W.nights[n]).." rounds.").." Click a hero, then a post to move or swap. Tab previews. Z undoes. Space fights.",{{"Take the walls",function()
  r.await=nil;local s=W.new(H.forces());s.muster=not H.noMuster or nil;B.launch(s);H.save()
 end}})
 if card then H.dialog.picture="card_"..card end -- the siege's painted card (art/siege5)
end
local function fallen()
 local list={}
 for _,v in ipairs(W.form) do local t=v[1];if r.dead[t] then table.insert(list,W.book[t][1]) end end
 return #list>0 and "In memory of   "..table.concat(list,", ") or "Every name answered."
end
function H.roll()
 say(r.finished or "Roll of honour",table.concat(r.history,"\n").."\n\n"..fallen().."\n"..H.total().." repairs   /   "..r.meals..(r.meals==1 and " shared supper" or " shared suppers").."\n\n"..(r.finished=="The keep fell" and "The men carry the door of the great hall down the mountain. On it, the wounded." or r.finished and "From the roof you can see the tracks. Every one of them leads south. Even the tracks of those who turned and ran." or "The watch will be called again."),{{"Continue"},{"Start a new campaign",H.restart}})
 if r.finished then H.dialog.picture=r.finished=="The keep fell" and "end_fell" or "end_thaw" end
end
function B.after(s)
 B.war=nil;u.battle=nil;r.await=nil;r.braced=nil;r.fed=nil;r.promise=nil;u.flood=s.flood
 love.filesystem.write("heirloom.txt",tostring(u.arm))
 local old=r.front;r.front=s.front;if r.front>old then r.mine=nil end
 for _,a in ipairs(s.heroes) do if a.h<=0 then r.dead[a.t]=true else r.hp[a.t]=a.h end end
 g.run.lost=math.min(5,r.front-1);g.run.siege=s.night
 local result="Siege "..s.night.."    /    "..s.kills.." companies broken    ·    "..(s.front-old)..(s.front-old==1 and " wall lost    ·    " or " walls lost    ·    ")..#s.dead.." dead"
 table.insert(r.history,result)
 if s.outcome~="Lost" then r.held=(r.held or 0)+1 end
 if s.outcome~="Lost" then local more=H.halls.siegeSilver();r.silver=r.silver+20+more;result=result.."\nThe watch brings "..(20+more).." silver."..H.market.siege() end
 if s.saved then result=result.."\n"..W.book[s.saved][1].." kept the promise." end
 if s.mended then result=result.."\nThe surgeon kept "..W.book[s.mended][1].." alive." end
 if s.outcome=="Lost" or s.night==#D.dates then
  r.finished=s.outcome=="Lost" and "The keep fell" or "The thaw";r.day=r.day+1;r.period=1;g.run.day=r.day;g.run.watch=0
  H.jump(111,99);H.refresh();H.save();H.roll()
 else
  r.returning=true
  H.tick(result.."\n"..fallen(),true)
  -- the dawn report first (art/siege5): what the night cost and earned; then the morning as before
  local day=H.dialog
  if day then
   local lost=s.front-old;local rows={}
   rows[#rows+1]={0,s.kills..(s.kills==1 and " company broken" or " companies broken")}
   rows[#rows+1]={1,lost==0 and "No wall lost" or lost..(lost==1 and " wall lost" or " walls lost")}
   local names={};for _,t in ipairs(s.dead) do names[#names+1]=W.book[t][1] end
   rows[#rows+1]={2,#names==0 and "Every name answered" or table.concat(names,", ")..(#names==1 and " fell" or " fell")}
   if s.outcome~="Lost" then rows[#rows+1]={3,"The watch brings "..(20+H.halls.siegeSilver()).." silver"} end
   if s.saved then rows[#rows+1]={4,W.book[s.saved][1].." kept the promise"} end
   local banner=s.outcome~="Lost" and ({"ford","ice","bows","red","six","wolf","stair","return","brokenice"})[r.held or 0]
   if banner then rows[#rows+1]={5,"A banner for the hall"} end
   local lines={};for _,v in ipairs(rows) do lines[#lines+1]=v[2] end
   say("Dawn after siege "..s.night,table.concat(lines,"\n"),{{"Continue",function() H.dialog=day end}})
   H.dialog.dawn={rows=rows,banner=banner and "dawn_banner_"..banner}
  end
 end
end
local entries={shelf={"A",8,2},oldDoor={"K",8,8},saltDoor={"S",8,2},well={"C",8,2},flue={"F",13,5},underGate={"G",14,5},road={"X",8,8}}
function H.descend(k)
 local a=entries[k]
 say("Beyond the keep","A watch passes when you return. Bring one find or one person home. If you fall, you lose your find. Health returns at dawn. Merchants pay for the first safe return after you clear a hostile room.\n\n"..u.hp.." / 10 HP     ·     "..require("data.underkeep").weapons[u.arm].."     ·     H to return from a safe room.",{{"Go alone",function()
  r.below=k;u.prize=nil;B.g=nil;B.text=nil;B.enter(unpack(a));H.save()
 end},{"Stay"}})
end
function H.handle(o)
 local k=o.key
 if r.await then H.brief();return true end
 local t=D.roster[k]
 if t and not r.finished and r.period==3 and r.done.bench and r.done.range then
  local b=W.book[t]
  say(b[1],"“"..({g="I had supper with my wife the night before we marched. I wish I could remember what we ate.",o="I used to count the stairs on night duty. Never came out the same twice.",e="I laid the stone under this bench. It was snowing inside.",f="If you give me that end I can watch the door.",m="You’ll have to read me the names cut in this board.",c="Sit here. Wind comes through that side.",k="If I’m late, don’t let them take my bowl.",d="I’d forgotten how good it feels to take the weight off my feet."})[t].."”\n\nSave a seat for one defender. Share supper at the table tonight and they’ll survive one killing blow in the next siege.",{{"Save this seat",function()r.guest=t;H.save();say(b[1],"I’ll come back. You can hold me to it.\n\nSit at the long table before night.")end},{"Leave"}})
  return true
 end
 if k=="arch" then
  if r.mine then say("The keystone","Pull the rope during battle to surrender this wall and bury one wave.")
  else say("The keystone","Loosen the arch in one watch. In battle you can give up this wall to bury the wave. Everyone falls back alive. The wall and everything outside the next gate are lost forever.",{{"Prepare the arch",function()r.mine=true;H.tick("The rope runs from the keystone to the watch. Cut the arch only if you must.") end},{"Leave"}}) end
  return true
 end
 if k=="report" then H.report();return true end
 if k=="meal" and r.period==3 and r.done.range then
  local t=({[25]={"e","o","g","d","k"},[43]={"c","f","m"}})[o.x][o.y-98]
  if t and r.dead[t] then say(W.book[t][1],"“"..W.book[t][6].."”");return true end
 end
 if k=="names" or k=="scar" then H.roll();return true end
 if k=="garm" then say("Garmund",r.front==1 and "The beacon’s east of the first gate. Take the long road north. We’ll have time to set our shields if the fire is lit." or "They’ve barred the gate. You can hear them breathing on the other side.");return true end
 if r.finished and (k=="wait" or k=="bed" or entries[k] or k=="yard" or k=="meal") then H.roll();return true end
 if k=="road" and not r.wagon and not r.road then say("Two deep grooves","Carters come through here. The west road’s on the other side of the mountain. Send a wagon from the war table and follow it here.");return true end
 if entries[k] and (k~="well" or u.flow) then H.descend(k);return true end
 if k=="hild" and r.done.forge and not r.finished then
  if H.R.has("bellows") and not r.braced then say("Hild","The great bellows keep the wedges coming. The line is braced before every siege, and it costs you nothing.")
  elseif r.braced or r.done.watchtower and r.front==1 then say("Hild","We have cover for their first blows. The workbench east of my forge holds the second lift drum.")
  elseif r.silver<8 then say("Hild","Eight silver for wedges would buy us cover for the opening round.")
  else say("Hild","Spend eight silver and one watch. The men take one less damage per hit in the first round of the coming siege.",{{"Brace the line   /   8 silver",function()r.braced=true;r.silver=r.silver-8;H.tick("Hild sets her wedges.")end},{"Later"}}) end
  return true
 end
 if (k=="garden" or k=="rusk") and r.herbs and not r.finished then
  say("Rosemary","Carry a bundle to the sickroom. Everyone wounded recovers 3 HP now. The beds will be cut again tomorrow.",{{"Tend the wounded",function()
   r.herbs=nil;for t,h in pairs(r.hp) do r.hp[t]=math.min(W.book[t][4],h+3) end
   H.tick("The whole west side of the square smells of the roof.")
  end},{"Later"}});return true
 end
 if k=="wenna" and r.done.infirmary then say("Wenna","Even if they don’t sleep I make them lie still. Three extra HP before we muster.");return true end
 return false
end
function B.finish(kind)
 B.sync();B.g=nil;B.level=nil;B.text=nil;r.below=nil
 local note=u.prize or "You come back empty-handed."
 if kind=="fall" then
  note="They pull you out by your belt. The sentries leave you on the floor of your room."
  u.hp=4;H.jump(111,99)
 end
 local salvage=H.market.extract(kind=="fall")
 if salvage~="" and not u.prize then note="The merchants meet you on the stairs." end
 u.prize=nil;H.tick(note..salvage)
end
function B.returnHome()
 if B.alive(B.g) then return B.message("Get to a safe room or use a stair out.") end
 B.message("Go back to the keep? One watch will pass.","The way home",{{"Return",B.finish},{"Stay"}})
end
function B.help()
 B.message("Bump to attack. Red tiles show where the next blow lands. Space waits. Hit a pipe to lure enemies. Tab changes threat hints. H returns from a safe room. Taking a prize ends this watch.","Below the keep")
end
local base=B.use
local doors={hearth={18,106},library={16,99},well={34,89},chimney={117,98},cellar={85,104},back={29,84}}
local function prize(label,line,act)
 B.message(line.."\n\nThis ends your expedition.",label,{{"Bring home",function()act();u.prize=label.."   /   "..line;B.finish()end},{"Later"}})
end
function B.use(o)
 local k=o.key
 if k=="well" and not u.flow then return B.message("The rungs are underwater.") end
 if doors[k] then return B.message("Take this stair back up? A watch passes.","Daylight",{{"Climb",function()
  local x,y=unpack(doors[k]);if g.world:isFree(g.player,x,y) then H.jump(x,y) end;B.finish()
 end},{"Stay"}}) end
 if k=="cache" then
  local old=tonumber(love.filesystem.read("heirloom.txt"))
  if not old or u.relic then return B.message("The captain’s cloak has been mended a hundred times. There’s an empty loop for a weapon.") end
  return B.message("Under a red cloak, the "..require("data.underkeep").weapons[old].." you left in another winter.","The last captain",{{"Take it",function()u.arm=old;B.g.arm=old;u.relic=true end},{"Leave it"}})
 end
 if k=="shut" then r.road=true;return B.message("The bolt slips free. You can take the chapel road without a wagon now.") end
 if k=="stranger" then
  if r.smith then return B.message("A dark stain on the stone. Two parallel wheel tracks lead home.") end
  return prize("A cartwright","Asta joins the yard. Her wagon will bring an extra load each day.",function()r.smith=true end)
 end
 if k=="rest" or k=="pot" and u.firelit then u.hp=10;B.g.player.health=10;return B.message("The heat returns to your hands.") end
 if k=="bram" or k=="sella" then
  if B.alive(B.g) then return B.message("Get these men off me first!") end
  if k=="bram" and not u.gate then return B.message("Raise the grille first. The chain is west of here.","Beorn") end
  return prize(k=="bram" and "Beorn" or "Hrefna",k=="bram" and "His axe will strike three lanes at once." or "She can fire from the wall behind the line.",function()u[k]=true end)
 end
 if k=="iron" then
  if not u.flow then return B.message("The chain disappears under the water. Try the wheel.") end
  if u.flood then return B.message("The spillway is ready.") end
  return prize("Flood chain","Release once in battle to hit all enemies for 3.",function()u.flood=true end)
 end
 if k=="salt" or k=="wood" then
  if u.took[k] then return B.message("Only dust.") end
  return prize("Stores",k=="salt" and "Three sacks of salt: 32 silver at the cart." or "Five dry beams: 30 silver from the masons.",function()
   u.took[k]=true;r.silver=r.silver+(k=="salt" and 32 or 30)
  end)
 end
 if k=="fire" then
  if u.firelit then return B.message("Warm air pours into the walls.") end
  return prize("The hot walls","Reserves heal 1 HP each round.",function()u.firelit=true end)
 end
 return base(o)
end
return B
end
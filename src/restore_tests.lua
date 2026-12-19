-- The Great Restoration (RESTORATION.md): placement, discovery, clues, lost ground, great works, the second
-- crew, the ledger and saves. Run with lovec . --restore, or as part of lovec . --survey.
return function(H,shot,log)
 local R=H.R;local P=R.projects;local D=H.D
 local function key(k) love.keypressed(k) end
 local function tap(x,y,b) local v=H.render;love.mousepressed(v.ox+x*v.scale/2,v.oy+y*v.scale/2,b or 1) end
 local function count(f) local n=0;for _,p in ipairs(P) do if f(p) then n=n+1 end end;return n end
 -- (decorations wait for their hall's tier I: these checks stand every hall at tier I, src/halls_tests.lua checks the gate)
 local function fresh() H.new(false);H.choose(1);H.toast=nil;for _,h in ipairs(H.halls.D) do H.r.halls[h.id]=math.max(H.r.halls[h.id] or 0,1) end;R.scan(true) end
 local function allDone() for _,k in ipairs(D.order) do H.r.done[k]=H.r.done[k] or 1 end;H.r.lit=true;H.refresh() end

 -- 1. The list: about two hundred projects in twenty regions, the 65 originals untouched.
 assert(#P>=190 and #P.regions>=20,#P.." projects")
 assert(count(function(p)return p.origin end)==65)
 for _,g in ipairs(P.regions) do assert(#g.projects>=4,g.id) end
 for _,p in ipairs(P) do assert(p.region and P.regions[p.region],p.id);if p.great then assert(p.effect and p.nights>=1 and p.cost>=45,p.id) end end
 log(#P.." restorations in "..#P.regions.." regions, "..count(function(p)return p.great end).." new great works")

 -- 2. Placement, with every room repaired: wall work on walls, floor work on open ground, never on a job or a stop,
 --    and nothing that changes where anyone can walk.
 fresh();allDone()
 local w=H.g.world;local pl=H.g.player
 local open={floor=true,cobbles=true,gravel=true,grass=true,weeds=true,roof_flags=true,dais=true}
 local people={};for _,t in ipairs(D.people) do people[t[1]]=true end
 local before={}
 for _,p in ipairs(P) do if not p.origin then
  for y=p.y,p.y+p.h-1 do for x=p.x,p.x+p.w-1 do
   local id=w:terrainId(x,y)
   if R.wall[p.kind] then assert(id=="wall",p.id.." at "..x..","..y.." is "..id)
   else assert(open[id] or p.kind=="shelf" and id=="bookcase",p.id.." at "..x..","..y.." is "..id) end
   local o=H.objects[w:idx(x,y)]
   assert(not o or people[o.key] or o.key=="clue",p.id.." covers "..(o and o.key or ""))
   before[w:idx(x,y)]={id,w:canEnter(pl,x,y)}
  end end
  if p.clue then
   local c=p.clue;local o=H.objects[w:idx(c[1],c[2])]
   assert(o and o.key=="clue" and o.project==p.id,p.id.." clue")
   local ok=false;for _,d in ipairs(require("src.util").DIRS) do if w:canEnter(pl,c[1]+d[1],c[2]+d[2]) then ok=true end end
   assert(ok,p.id.." clue cannot be reached")
  end
 end end
 for i,p in ipairs(P) do H.r.design[p.id]=i%3+1;H.r.placed[p.id]=1;H.r.found[p.id]=1 end;H.refresh()
 for i,v in pairs(before) do local x,y=(i-1)%w.w,math.floor((i-1)/w.w);assert(w:terrainId(x,y)==v[1] and w:canEnter(pl,x,y)==v[2],"blocked "..x..","..y) end
 log("placement: every new tile on a wall or open ground, clues reachable, nothing blocks a step")
 -- A look at every region, restored.
 for _,v in ipairs({{"r_hall",34,102},{"r_entrance",34,107},{"r_library",19,100},{"r_kitchen",18,107},{"r_tower",50,100},{"r_cellarStair",49,107},
  {"r_quarters",113,101},{"r_warRoom",125,99},{"r_loft",143,100},{"r_roof",164,100},{"r_square",34,91},{"r_barracks",16,82},
  {"r_infirmary",16,91},{"r_chapel",27,82},{"r_workshop",52,83},{"r_forge",51,91},{"r_cellar",83,100},{"r_cellarMid",83,92},{"r_drill",34,69},
  {"r_walls",31,9},{"r_beacon",53,11},{"r_tower4",30,57}}) do
  H.jump(v[2],v[3]);H.toast=nil;shot(v[1])
 end

 -- 3. Discovery by sight. A new captain has found only what can be seen from the bed.
 fresh();local r=H.r
 assert(r.found.home and r.found.quilt and not r.found.king and not r.found.westStacks,"start")
 local start=count(function(p)return r.found[p.id] end)
 H.jump(34,102);R.scan();assert(r.found.king and r.found.tree and not r.found.fordBanner,"hall by sight");shot("found")
 assert(H.toast and H.toast:find("Found"),"toast")
 -- unfound work is not offered
 H.jump(19,100);R.scan();assert(r.found.westStacks and r.found.libLamp and not r.found.oldPlans)
 key("r");assert(H.edit);for _,v in ipairs(H.edit.list) do assert(r.found[v.id]) end;key("escape")
 -- a ruined room hides its work, even in plain sight
 H.jump(16,82);R.scan();assert(not r.found.bunkCurtains and R.hint(P.bunkCurtains):find("Repair"),"ruin")
 assert(not H.objects[w:idx(13,83)] or H.objects[w:idx(13,83)].key~="clue","no clue in a ruin")
 log("sight: "..start.." found from the bed, the hall on entering, the library, nothing in a ruin")

 -- 4. Clues: repairing the barracks shows its work and the clue to its great work.
 r.done.barracks=1;H.refresh();R.scan();assert(r.found.bunkCurtains and r.found.barracksRug and not r.found.stove)
 local o=H.objects[w:idx(13,83)];assert(o and o.key=="clue" and o.project=="stove")
 H.jump(13,82);shot("clue");H.use(o);assert(r.found.stove and H.dialog);shot("clueRead")
 H.choose(1);assert(H.edit and H.edit.p.id=="stove");shot("greatPreview");key("escape")
 assert(not H.objects[w:idx(13,83)] or H.objects[w:idx(13,83)].key~="clue","clue taken")
 -- banners come with sieges held
 r.held=2;R.scan();assert(r.found.fordBanner and r.found.iceBanner and not r.found.bowBanner)
 log("clue opens the stove; banners arrive with sieges held")

 -- 5. Great works, by their effects.
 r.silver=5000;r.wood=200;r.stone=200
 r.design.apothecary=1;assert(not R.has("apothecary"),"apothecary needs the infirmary");r.done.infirmary=1;r.design.apothecary=nil
 local base=H.forces().recovery;assert(not H.forces().guard and not H.forces().drill2)
 -- (healing halls, data/halls.lua: +1 each at tier II, over the hall's first tier; at most 6)
 r.halls={};r.done.barracks=1;r.fed=nil;base=H.forces().recovery
 r.design.stove=1;assert(H.forces().recovery==base+1)
 r.design.apothecary=1;assert(H.forces().recovery==base+2)
 r.design.cistern=1;assert(H.forces().recovery==base+2,"the cistern needs the cellar cleared")
 r.halls.cellar=1;assert(H.forces().recovery==base+3)
 r.halls.kitchen=2;r.done.range=1;r.halls.bathhouse=2;r.fed=true;assert(H.forces().recovery==6,"healing stops at 6")
 r.halls.kitchen=nil;r.halls.bathhouse=nil;r.fed=nil
 r.design.bellows=1;assert(not H.forces().guard,"bellows need the forge");r.done.forge=1;assert(H.forces().guard and not r.braced)
 r.done.drill_yard=1;r.design.ring=1;local f=H.forces();assert(f.drill and f.drill2)
 local W=require("src.bellwar");local s=W.new(f);local u=s.heroes[1];s.turn=2
 local two=W.power(s,u);s.drill2=nil;local one=W.power(s,u);assert(two==one+1,"ring adds the second round")
 r.front=6;assert(not R.has("ring") and R.lost(P.ring) and not H.forces().drill2 and R.hint(P.colours2)=="Lost with wall 2");r.front=1
 log("great works: stove +1, apothecary +2, cistern +1 recovery; bellows brace; ring drills two rounds and is lost with wall five")

 -- 6. Two crews with the masons' lodge.
 r.done.workshop=1;r.found.sixWalls=1;r.found.oldPlans=1;r.found.northPaving=1
 H.jump(127,101);R.open(P.sixWalls);assert(H.edit.p.id=="sixWalls");R.buy();assert(r.build and r.build.key=="sixWalls");H.dialog=nil
 R.open(P.oldPlans);R.buy();assert(not r.build2 and H.edit and H.edit.message:find("Crew busy"),"one crew");H.edit=nil
 r.design.lodge=1
 R.open(P.oldPlans);R.buy();assert(r.build2 and r.build2.key=="oldPlans","second crew");H.dialog=nil
 shot("twoCrews")
 r.halls.square=1;H.jump(34,91);R.open(P.northPaving);R.buy();assert(H.edit and H.edit.message:find("Crew busy"),"two crews busy");H.edit=nil
 H.tick("Test",true);H.choose(1);assert(r.design.sixWalls and r.design.oldPlans and not r.build and not r.build2)
 -- the old plans say where to look
 assert(R.has("oldPlans") and R.hint(P.cellarLampN):find("^On the"),R.hint(P.cellarLampN))
 log("lodge: two commissions at once, a third refused; the old plans give directions")

 -- 7. The ledger.
 H.jump(34,102);key("l");assert(H.ledger and P.regions[H.ledger.sel].id=="hall");shot("ledger")
 key("down");assert(P.regions[H.ledger.sel].id=="entrance")
 for i,g in ipairs(P.regions) do if g.id=="barracks" then
  -- click the region's line in the list (rows from y = 120, 24 apart, with a wing heading every few)
  for y=100,640,2 do H.paint();tap(200,y);if H.ledger.sel==i then break end end
  assert(H.ledger.sel==i,"click a region")
 end end
 shot("ledgerBarracks");key("l");assert(not H.ledger)
 key("l");key("escape");assert(not H.ledger)
 log("ledger: opens on the region you stand in, keys and clicks, closes")

 -- 8. Saves: what was found stays found; a save from the Winter Market finds what it had seen.
 R.scan();for k in pairs(r.design) do r.found[k]=r.found[k] or r.day end;local n=count(function(p)return r.found[p.id] end)
 H.save();H.new(true);r=H.r;assert(count(function(p)return r.found[p.id] end)==n and r.held==2)
 r.found=nil;r.design.king=2;r.halls.quarters=1;H.save();H.new(true);r=H.r;assert(r.found and r.found.king and r.found.home,"old save")
 log("saves: "..n.." found kept; a Winter Market save converts quietly")

 -- 9. The bill: what late winter can be spent on.
 local all,great,goods=0,0,0
 for _,p in ipairs(P) do all=all+p.cost;if p.great then great=great+p.cost end;goods=goods+p.wood+p.stone end
 log("bill: "..all.." silver for everything ("..great.." in the "..count(function(p)return p.great end).." great works), "..goods.." timber and stone")

 -- 10. Art round 5: the pieces each project has, its ruin until fitted, and the fallen remembered
 fresh();r=H.r
 local K=R.pieces
 assert(K.stove and K.stove.base=="gw_stove" and K.stove.ruin=="gw_stove_ruin" and K.stove.clue=="clue_grate","great work pieces")
 assert(K.oldPlans.base=="gw_plans" and K.fordBanner.space=="hall_banner_space" and K.capDesk.base=="kind_desk","pieces by project")
 local n=0;for _ in pairs(K) do n=n+1 end;assert(n==49,"49 projects with pieces, not "..n)
 r.done.barracks=true;r.done.chapel=true;r.done.range=true;r.done.bench=true;r.dead.g=true;r.dead.d=true;r.dead.f=true;H.refresh()
 H.jump(16,82);H.toast=nil;shot("memorialBarracks");H.jump(27,82);H.toast=nil;shot("memorialChapel")
 r.period=3;H.refresh();H.jump(27,101);H.toast=nil;shot("memorialSupper")
 -- the painted rooms: a room keeps its ruined tiles until it is repaired, then shows the painting
 local v=H.render;local W=H.g.world
 assert(v.paintedRooms and #v.paintedRooms==6,"six painted views")
 r.done.barracks=nil;H.g.run.rooms.barracks=nil;H.refresh();H.jump(16,86);H.toast=nil;shot("paintBefore")
 assert(v:paintedCell(34,90) and v:paintedCell(30,100),"the square and the hall are painted")
 assert(not v:paintedCell(16,82),"an unrepaired barracks keeps its ruin")
 r.done.barracks=r.day;H.refresh();assert(v:paintedCell(16,82),"repaired, it is painted");shot("paintAfter")
 assert(not v:paintedCell(30,52) and not v:paintedCell(34,7),"the walls keep their own look")
 log("art round 5: 49 projects with their own pieces; ruins, clues, crews; the fallen in the barracks, chapel and hall; painted rooms once repaired")
 -- the siege screens (art/siege5): the fall behind the roll, the siege's card behind its brief, the fallen in the Muster
 r.finished="The keep fell";H.roll();assert(H.dialog.picture=="end_fell");shot("endFell");H.dialog=nil;r.finished=nil
 r.history={"one","two"};r.await="They come tonight.";H.brief();assert(H.dialog.picture=="card_bows");shot("siegeCard")
 H.choose(1);local B=require("src.under");assert(B.war and B.war.muster,"the Muster opens")
 local z=B.war.muster;local f=0;for _,c in ipairs(z.roster or {}) do if c.fallen then f=f+1 end end
 shot("musterFallen")
 assert(f==3,"three memorial cards, "..f)
 B.war=nil;B.r.battle=nil
 log("siege screens: the painted card, the fall, three memorial cards in the Muster")
 fresh()
end

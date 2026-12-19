return function(H,shot,log)
 local R=H.R
 local L=love.graphics
 local function click(x,y,b)
  local v=H.render;local u,a=v:toScreen(x,y)
  love.mousepressed((u+16)*v.scale+v.ox,(a+16)*v.scale+v.oy,b or 1)
 end
 local function walk(x,y)
  click(x,y)
  for i=1,60 do love.update(.12) end
  local p=H.g.player;assert(not H.edit and not H.dialog and p.x==x and p.y==y,"path "..p.x..","..p.y.." to "..x..","..y)
 end
 local function start()
  H.new(false);H.choose(1);for _,h in ipairs(H.halls.D) do H.r.halls[h.id]=1 end;H.jump(34,101) -- (decorations wait for tier I)
 end
 start();shot("before");walk(34,105) -- (106 sits under the HUD buttons of art round 8);shot("walk")
 local v=H.g.world;local state={}
 for j=100,109 do for i=33,35 do state[v:idx(i,j)]=v:terrainId(i,j) end end
 local silver=H.r.silver;local route=#H.path(34,101)
 love.keypressed("r");assert(H.edit.p.id=="king");love.keypressed("right");shot("preview")
 love.keypressed("escape");assert(H.r.silver==silver and not H.r.design.king)
 click(34,104,2);assert(H.edit.p.id=="king");love.keypressed("right");shot("weave");love.keypressed("return")
 assert(H.r.silver==silver-18 and H.r.design.king==2 and H.r.period==1 and H.r.day==1);assert(#H.path(34,101)==route)
 for j=100,109 do for i=33,35 do assert(state[v:idx(i,j)]==v:terrainId(i,j)) end end
 walk(34,101);shot("after");H.new(true);assert(H.r.design.king==2)
 H.jump(34,101);shot("saved");love.keypressed("s");love.update(.2);assert(H.g.player.y==102 and not H.edit and not H.dialog)
 log("runner + 30 original terrain IDs + walking both ways + keyboard + right click + cancel + reload passed")
 local price=R.projects.hearth.cost -- (silver only: its old timber and stone are folded into the price)
 H.jump(26,98);shot("western");R.open(R.projects.hearth);assert(H.edit.p.id=="hearth");H.r.silver=price-1;R.buy();assert(not H.r.build and H.r.silver==price-1);H.r.silver=price+2;R.buy()
 assert(H.r.build and H.r.day==1 and H.r.period==2 and H.r.silver==2);H.choose(1);H.new(true)
 for i=2,3 do H.tick("Test",true);H.choose(1);assert(H.r.day==i) end
 assert(H.r.design.hearth and not H.r.build);log("multi-night crew and insufficient funds passed")
 H.r.wood=200;H.r.stone=200;H.r.silver=10000
 -- (the Great Restoration: every room repaired and every project found, so each one can be fitted here)
 for _,k in ipairs(H.D.order) do H.r.done[k]=H.r.done[k] or 1 end;for _,p in ipairs(R.projects) do H.r.found[p.id]=1 end;H.refresh()
 local w=H.g.world;local clock={H.r.day,H.r.period}
 for j,p in ipairs(R.projects) do
  local found=false
  for d=0,5 do
   for x=p.x-d,p.x+d do for y=p.y-d,p.y+d do
    if not found and w:isFree(H.g.player,x,y) and not H.objects[w:idx(x,y)] then
     H.jump(x,y);R.open(p)
     if H.edit and H.edit.p==p then found=true end
    end
   end end
   if found then break end
  end
  assert(found,p.id.." hidden")
  if not H.r.design[p.id] then
   H.edit.i=j%3+1;R.buy()
   if p.nights>0 then
    -- (a one-night work commissioned at night is finished by the dawn that watch brings)
    assert(H.r.build or H.r.design[p.id],p.id);H.dialog=nil;if H.r.build then H.r.build.day=H.r.day;R.dawn() end
    H.r.day,H.r.period,H.r.await=clock[1],clock[2],nil -- (fixture time: the watches spent here do not bring the siege)
   end
  else H.edit=nil end
  assert(H.r.design[p.id],p.id)
 end
 log(#R.projects.." restoration records exercised with fixture funds")
 H.toast=nil;H.r.design.king=2;H.r.design.west=3;H.r.design.east=3;H.r.design.tree=3
 H.jump(34,101);shot("restored");H.jump(111,99);shot("quarters");H.jump(26,98);shot("warm");H.jump(163,98);shot("sky")
 H.jump(34,102);H.r.period=3;H.r.done.bench=1;H.r.done.range=1;H.refresh();local cash=H.r.silver
 H.use({key="meal",x=25,y=101});H.choose(1);assert(H.r.silver==cash+8);H.choose(1);shot("music")
 log("gallery and supper passed")
 H.new(false);H.choose(1);H.r.halls.quarters=1;H.jump(114,101);shot("newroom");love.keypressed("r");shot("roomPreview")
 local v=H.render;local function tap(x,y)love.mousepressed(v.ox+x*v.scale/2,v.oy+y*v.scale/2,1) end
 tap(1110,602);assert(H.edit.i==3);shot("pine");tap(1050,661);assert(not H.edit and H.r.design.home==3 and H.r.silver==36)
 love.keypressed("r");love.keypressed("right");love.keypressed("return");assert(H.r.design.home==1 and H.r.silver==36 and H.r.period==1);log("mouse fitting and free restyling passed")
 H.new(false)
end
-- The Great Restoration (docs: RESTORATION.md). Every project belongs to a region, a place in the fortress.
-- A project owns art, never collision. Position is the top-left tile.
-- add(id, name, x, y, kind, w, h, silver, timber, stone, nights, note, extra)
-- extra (all optional):
--   find   "sight" (default): found the first time one of its tiles is seen.
--          "clue": found by walking into the clue at clue = { x, y, label, title, text }.
--          "held": found once the walls have held through `held` sieges.
--   need   a repair (data/home.lua jobs) that must be done first: the room is a ruin until then.
--   zone   lost when wall `zone` falls (the ground behind it is the enemy's).
--   great  a great work: its effect is in src/renew.lua (R.has) and named in `effect`.
--   hint   where to look, shown in the ledger once the old plans are restored.
-- The 65 projects of the Winter Market keep their ids, positions and prices (saves depend on them). They are
-- marked origin = true.
local P={regions={}}
local current
local function region(id,name,wing,extra)
 current={id=id,name=name,wing=wing,projects={}}
 for k,v in pairs(extra or {}) do current[k]=v end
 P.regions[#P.regions+1]=current;P.regions[id]=current
end
local origin=false
local function add(id,name,x,y,kind,w,h,silver,wood,stone,nights,note,extra)
 local p={id=id,name=name,x=x,y=y,kind=kind,w=w or 1,h=h or 1,cost=silver or 7,wood=wood or 0,stone=stone or 0,nights=nights or 0,note=note,
  region=current.id,need=current.need,zone=current.zone,find="sight",origin=origin or nil}
 for k,v in pairs(extra or {}) do p[k]=v end
 if p.clue then p.find="clue" end
 if p.held then p.find="held" end
 assert(not P[id],id);P[id]=p;P[#P+1]=p;current.projects[#current.projects+1]=p
end
local function old(...) origin=true;add(...);origin=false end

-- THE KEEP
region("hall","The great hall","The keep")
old("king","The king’s road",33,100,"rug",3,10,18,0,0,0,"Reweave the entire runner from the dais to the south doors.")
old("tree","Tree of six branches",33,96,"hanging",3,1,12)
old("west","Western colours",29,96,"flag",1,1,5)
old("east","Eastern colours",39,96,"flag",1,1,5)
old("old","The old standard",31,96,"flag",1,1,5)
old("rose","The rose window",37,96,"glass",1,1,14,0,1)
old("glassW","West clerestory",27,96,"glass",1,1,12)
old("glassE","East clerestory",41,96,"glass",1,1,12)
old("hearth","The western hearth",26,96,"hearth",1,1,25,3,4,2,"The night watch gathers here. They help collect one extra timber at dawn.")
old("choir","The musicians’ gallery",42,96,"music",3,1,48,6,2,3,"Restore the gallery. Supper brings a tune and 8 silver in gifts.")
old("westWing","West aisle",29,100,"rug",2,4,10)
old("eastWing","East aisle",38,100,"rug",2,4,10)
old("stars","The star pavement",36,100,"inlay",2,5,10)
old("knots","The weaver’s path",31,100,"inlay",2,5,10)
old("throne","High seat",34,98,"seat",1,1,24,2,1)
old("hallLamp","The left lamp",30,98,"lamp")
old("lampE","The right lamp",38,98,"lamp")
old("dais","Golden steps",30,99,"strip",9,1,16)
-- One banner for each siege the walls have held. They hang between the old colours.
add("fordBanner","Banner of the ford",28,96,"flag",1,1,28,0,0,0,"The company held the ford. Hang its banner where the hall can see it.",{held=1,hint="Hold the walls through the first siege."})
add("iceBanner","Banner of the ice",30,96,"flag",1,1,28,0,0,0,"The company held on the ice. Hang its banner beside the first.",{held=2,hint="Hold the walls through the second siege."})
add("bowBanner","Banner of the long bows",32,96,"flag",1,1,30,0,0,0,"The company held against the long bows.",{held=3,hint="Hold the walls through the third siege."})
add("redBanner","Banner of the red morning",36,96,"flag",1,1,30,0,0,0,"The company held through the red morning.",{held=4,hint="Hold the walls through the fourth siege."})
add("sixBanner","Banner of the six fingers",38,96,"flag",1,1,34,0,0,0,"Sixfingers turned back from the walls. Hang his torn standard upside down.",{held=5,hint="Hold the walls through the fifth siege."})

region("entrance","The entrance hall","The keep")
old("tapW","West lintel",31,105,"flag")
old("tapE","East lintel",37,105,"flag")
old("threshold","The south threshold",33,110,"strip",3,1,10)
old("hallPorch","West vestibule",29,106,"inlay",3,4,11)
old("vest","East vestibule",38,106,"inlay",3,4,11)
old("roseW","West rosette",26,107,"rosette",1,1,4)
old("roseE","East rosette",42,107,"rosette",1,1,4)
add("doorHangW","The road home",25,105,"hanging",3,1,14,0,0,0,"A hanging of the south road, for the men who look at the door.")
add("doorHangE","The road north",39,105,"hanging",3,1,14,0,0,0,"A hanging of the pass, wall by wall, up to the beacon.")
add("porterShields","The porter’s shields",28,105,"trophy",1,1,10)
add("gateShields","Shields over the east door",43,105,"trophy",1,1,10)
add("doorLampW","West door lamp",27,108,"lamp",1,1,7)
add("doorLampE","East door lamp",41,108,"lamp",1,1,7)
add("porterRose","The porter’s mark",25,108,"rosette",1,1,5)
add("doorSeat","The waiting stool",43,108,"stool",1,1,14,1,0,0,"Somewhere to sit and take your boots off.")

region("library","The library","The keep")
old("folio","Reading carpet",17,101,"rug",3,3,8)
old("bindings","The red volumes",16,97,"shelf",2,1,10)
old("herbal","The herbal",18,97,"shelf",2,1,10)
old("atlas","The great atlas",20,97,"shelf",3,1,26,4,1,2,"A cartographer moves in. The west road pays 5 silver per wagon.")
old("reading","Light for the reader",18,96,"glass")
old("leaf","The leaf in stone",21,100,"rosette")
add("westStacks","The west stacks",15,98,"shelf",1,2,12,1,0,0,"Rebind what the damp has left of the chronicles.")
add("lowStacks","The low stacks",15,101,"shelf",1,2,12,1,0,0)
add("lancetW","West lancet",16,96,"glass",1,1,11)
add("lancetE","East lancet",21,96,"glass",1,1,11)
add("libLamp","The scholar’s lamp",22,99,"lamp",1,1,7)
add("libBorder","The east border",20,103,"strip",3,1,8)
add("libRose","The scribe’s knot",22,101,"rosette",1,1,5)
add("readingStand","The reading stand",16,99,"lectern",1,1,13,1,0,0,"A stand for the household register, so it stops living on the floor.")

region("kitchen","The kitchen","The keep")
old("hearthrug","Kitchen mat",16,107,"rug",2,2,6)
old("tilework","The scullery",20,107,"inlay",3,3,7)
old("herbs","Hanna’s drying rack",16,104,"herbs",3,1,6)
old("crocks","Pantry",21,105,"store",2,1,8)
old("pans","By the stove",18,106,"rosette",1,1,4)
add("breadShelf","The bread shelf",16,105,"shelf",1,1,8,1,0,0)
add("kitchenLamp","Lamp over the board",22,106,"lamp",1,1,6)
add("sculleryGlass","The scullery light",19,104,"glass",1,1,10)
add("larder","The cold larder",15,107,"store",1,2,9,1,0,0)
add("hearthstones","Hearthstones",16,109,"inlay",3,1,8,0,1,0)
add("stockpot","The stockpot",21,106,"cauldron",1,1,12,0,0,0,"Hanna has wanted a pot big enough to bathe in.")

region("tower","The stair tower","The keep")
old("racks","Weapon stands",47,97,"rack",3,1,10)
old("arms","Armourer’s colours",48,96,"flag")
old("forgeglass","The smith’s light",50,96,"glass")
old("eastRug","Armoury runner",48,100,"rug",2,3,9)
add("towerGlass","The tower window",46,96,"glass",1,1,11)
add("towerFlag","The stair colours",47,96,"flag",1,1,6)
add("towerPainting","The first captain",49,96,"painting",1,1,18,0,0,0,"Nobody remembers his name. Somebody remembers his nose.")
add("spearRack","The spear rack",52,97,"rack",2,1,11,1,0,0)
add("towerLamp","The stair lamp",53,100,"lamp",1,1,7)
add("landing","The landing stones",50,101,"inlay",3,2,12,0,1,0)

region("cellarStair","The cellar stair","The keep")
add("stairRug","The worn runner",47,106,"rug",2,2,9)
add("coalStore","The coal store",46,108,"store",1,2,8,1,0,0)
add("cellarLamp","Lamp at the cellar door",52,107,"lamp",1,1,6)
add("slitGlass","The lantern slit",48,104,"glass",1,1,9)

-- THE UPPER FLOORS
region("quarters","Your quarters","The upper floors")
old("home","The captain’s carpet",113,100,"rug",3,3,9)
old("quilt","The winter quilt",111,97,"bed",1,2,7)
old("sleep","A story over the bed",110,96,"hanging",3,1,8)
old("chapelglass","Frosted window",116,96,"glass",1,1,6)
old("homeflag","House colours",109,96,"flag",1,1,4)
old("books","Bedside shelves",114,97,"shelf",2,1,10)
old("door","Doorstep",116,101,"rosette",1,1,3)
old("coffer","Travelling chest",109,101,"coffer",1,1,5)
old("foot","The bedside runner",110,99,"inlay",3,1,5)
old("tiles","Tiles by the fire",116,98,"inlay",2,2,6)
old("braid","A woven border",110,104,"strip",4,1,6)
add("lastCaptain","Portrait of the last captain",114,96,"painting",1,1,20,0,0,0,"He left the keys and a note: ‘Mind the third stair.’")
add("capDesk","The captain’s desk",110,100,"desk",1,1,16,2,0,0)
add("capLamp","The night lamp",117,103,"lamp",1,1,7)
add("mapCase","The map case",117,105,"coffer",1,1,8)
add("windowSeat","The window stool",110,102,"stool",1,1,14,1,0,0)
add("hearthKerb","The hearth kerb",112,105,"strip",4,1,7)

region("warRoom","The war room","The upper floors")
old("maproom","A council carpet",122,102,"rug",5,3,14)
old("council","Oath of the six",122,96,"hanging",3,1,11)
old("writ","The surveyors’ shelves",121,97,"shelf",2,1,9)
old("moon","The moon window",125,96,"glass")
old("iron","The gate standard",131,96,"flag")
old("plans","The council seal",124,100,"rosette")
old("road","The war room border",119,101,"inlay",2,3,5)
add("musterRoll","The muster roll",119,96,"hanging",3,1,13,0,0,0,"Every name that ever stood the walls, in red thread.")
add("beaconGlass","The beacon window",128,96,"glass",1,1,13,0,1,0,"On a clear night you can see the first wall’s fire from here.")
add("campChests","Campaign chests",129,98,"coffer",1,1,8)
add("warRack","The officers’ rack",121,105,"rack",3,1,12,1,0,0)
add("warLamp","The council lamp",127,103,"lamp",1,1,7)
add("sixWalls","The floor of the six walls",127,99,"inlay",3,2,24,0,3,1,"Six walls cut in brass into the floor, so the council can stand on the one it is losing.")
add("oldPlans","The keep’s old plans",130,102,"desk",1,1,45,2,0,1,"Copy the old builders’ plans onto a new table.",
 {great=true,effect="The ledger shows where to look for every restoration not yet found.",
  clue={19,99,"A loose sheet","A loose sheet","Bound into the back of the red volumes: a builder’s plan of the keep, every room numbered. Most of the numbers mean nothing to anyone now. The war room has space for a table to copy it onto."},
  hint="A loose sheet in the library, near the reading carpet."})

region("loft","The drying loft","The upper floors")
add("dryingLines","The drying lines",142,96,"herbs",3,1,8)
add("sailcloth","Sailcloth on the wall",138,96,"hanging",3,1,11)
add("loftLamp","The loft lamp",145,100,"lamp",1,1,6)
add("linenPress","The linen press",147,102,"store",1,2,9,1,0,0)
add("loftBoards","New loft boards",141,102,"inlay",3,2,10,2,0,0)
add("chuteRose","The chute cover",141,98,"rosette",1,1,4)

region("roof","The battlements","The upper floors")
old("sun","The sundial",161,98,"inlay",3,3,14)
old("cedar","West greens",157,101,"flowers",3,1,7)
old("snow","East greens",169,101,"flowers",3,1,7)
old("sky","The old observatory",160,95,"gallery",7,1,72,8,10,4,"Rebuild the roof arcade. The watch moves up and earns 4 silver each dawn.")
old("crow","Western lanterns",157,97,"lamp")
old("owl","Eastern lanterns",170,97,"lamp")
old("rosewalk","The rosemary path",160,102,"strip",8,1,12)
add("cedarBanner","Banner over the greens",157,94,"flag",1,1,7)
add("dialBanner","Banner over the dial",161,94,"flag",1,1,7)
add("arcadeBanner","Banner over the arcade",165,94,"flag",1,1,7)
add("snowBanner","Banner over the snows",169,94,"flag",1,1,7)
add("roofStairLamp","Lantern at the stair head",173,96,"lamp",1,1,7)
add("southWalk","The south walk",157,105,"strip",5,1,9)
add("eastWalk","The east walk",165,105,"strip",5,1,9)
add("rainBarrels","Rain barrels",172,102,"store",1,2,9,1,0,0)

-- THE TOWN
region("square","The town square","The town")
add("northPaving","The north paving",30,87,"strip",9,1,20,0,2,1,"Relay the stones in front of the stalls.")
add("southPaving","The south paving",30,94,"strip",9,1,20,0,2,1,"Relay the stones by the dyer’s door.")
add("wellStep","The well step",32,92,"strip",5,1,10,0,1,0)
add("squareLampW","West lantern post",29,90,"lamp",1,1,8)
add("squareLampE","East lantern post",39,90,"lamp",1,1,8)
add("sixRose","The rose of the six walls",34,88,"rosette",1,1,9,0,1,0)
add("laneFlowersW","The barracks lane",15,86,"flowers",3,1,7)
add("laneFlowersE","The forge lane",49,86,"flowers",3,1,7)

region("barracks","The barracks","The town",{need="barracks"})
add("bunkCurtains","Bunk curtains",12,79,"hanging",3,1,12)
add("barracksGlass","The barracks window",17,79,"glass",1,1,10)
add("watchFlag","The watch’s flag",20,79,"flag",1,1,6)
add("lockersW","West footlockers",11,82,"coffer",1,1,7)
add("lockersE","East footlockers",21,83,"coffer",1,1,7)
add("barracksRug","The barracks rug",17,82,"rug",4,2,13)
add("stove","Stoves in the barracks",15,79,"hearth",1,1,55,2,5,2,"Build the stove back into the wall.",
 {great=true,effect="Everyone recovers 1 more HP before each siege.",
  clue={13,83,"A rusted grate","A rusted grate","Under the bunks, a stove door with the hinges rusted solid. There was a chimney in the north wall once. The soot is still there."},
  hint="Under the west bunks."})

region("infirmary","The infirmary","The town",{need="infirmary"})
add("sickGlassW","West sickroom light",12,87,"glass",1,1,10)
add("sickGlassE","East sickroom light",20,87,"glass",1,1,10)
add("sickLamp","The night lamp",21,93,"lamp",1,1,6)
add("quietRug","The quiet rug",15,92,"rug",3,2,11)
add("eastCots","Cots by the window",20,89,"bed",1,2,10,1,0,0)
add("southCots","Cots by the door",19,91,"bed",1,2,10,1,0,0)
add("apothecary","Wenna’s apothecary",17,88,"shelf",3,1,70,4,1,2,"Shelves, jars and a still for Wenna.",
 {great=true,effect="Everyone recovers 2 more HP before each siege.",
  clue={20,92,"Empty jars","Empty jars","A row of jars, each with Wenna’s writing on it. Feverfew. Comfrey. Yarrow. Every one of them is empty, and the shelf they stood on is firewood."},
  hint="By the cots near the door."})

region("chapel","The chapel","The town",{need="chapel"})
add("saintPainting","The saint of the pass",25,79,"painting",1,1,18)
add("bellWindow","The bell window",27,79,"glass",1,1,16,0,1,0)
add("fallenHangings","Hangings of the fallen",28,79,"hanging",3,1,14)
add("votiveW","West votive lamp",25,83,"lamp",1,1,6)
add("votiveE","East votive lamp",30,83,"lamp",1,1,6)
add("chapelRug","The kneeling rug",27,82,"rug",2,2,9)

region("workshop","The joinery","The town",{need="workshop"})
add("toolRack","Bram’s tool rack",53,80,"rack",3,1,11,1,0,0)
add("timberStack","The timber stack",57,82,"store",1,2,8,1,0,0)
add("workGlass","The joinery window",50,79,"glass",1,1,10)
add("shavings","The shaving floor",48,83,"inlay",3,2,9,1,0,0)
add("bramLamp","Bram’s lamp",56,84,"lamp",1,1,6)
add("lodge","The masons’ lodge",54,82,"desk",1,1,120,6,6,3,"A drawing board and a second set of tools.",
 {great=true,effect="A second crew: two commissions can be under way at once.",
  clue={52,84,"A mason’s mark","A mason’s mark","Cut into the lintel: a mason’s mark, the same one you have seen on every gate. Bram says the masons had a lodge here, and their own crew. He could train one."},
  hint="Under the joinery’s south lintel."})

region("forge","The forge","The town",{need="forge"})
add("trough","The quench trough",48,88,"store",2,1,9,0,1,0)
add("anvilRack","The anvil rack",53,88,"rack",3,1,11,1,0,0)
add("forgeHigh","The smith’s high window",50,87,"glass",1,1,10)
add("forgeFloor","The forge floor",48,92,"inlay",3,2,11,0,1,0)
add("hildLamp","Hild’s lamp",56,93,"lamp",1,1,6)
add("bellows","The great bellows",52,87,"hearth",1,1,95,2,7,3,"Hang new bellows over the forge.",
 {great=true,effect="Hild braces the line before every siege, at no cost: one less damage per hit in the opening round.",
  clue={56,91,"A split bellows","A split bellows","A bellows as tall as a man, split from end to end, hangs from a hook in the corner. With it, Hild says, she could work iron for every gate at once."},
  hint="In the forge’s east corner."})

-- BELOW
region("cellar","The cellar","Below")
add("saltRacks","The salt racks",78,107,"store",1,2,9,1,0,0)
add("cellarLampN","Lamp by the stair",80,99,"lamp",1,1,6)
add("cellarLampS","Lamp by the casks",86,107,"lamp",1,1,6)
add("wineRacks","The wine racks",83,109,"store",3,1,12,1,0,0)
add("pellRug","Pell’s rug",83,105,"rug",3,2,10)
add("cellarShelf","The root shelves",79,90,"shelf",2,1,10,1,0,0)
add("cistern","The cistern",82,93,"inlay",3,2,85,1,8,3,"Clear the old cistern and line it with new stone.",
 {great=true,effect="Clean water: everyone recovers 1 more HP before each siege.",
  clue={85,93,"A cracked basin","A cracked basin","Water drips into a stone basin the size of a cart. It has cracked through. Under the mud you can feel steps going down."},
  hint="In the middle cellar, east of the door."})

-- THE WALLS
region("drill","The drill yard","The walls",{need="drill_yard",zone=5})
add("yardLampW","West yard lantern",27,66,"lamp",1,1,7)
add("yardLampE","East yard lantern",41,66,"lamp",1,1,7)
add("strawMen","The straw men",33,66,"dummy",3,1,12,2,0,0)
add("yardRack","The yard rack",38,66,"rack",2,1,10,1,0,0)
add("westHut","West hut bunks",22,67,"bunk",1,1,11,2,0,0)
add("eastHut","East hut bunks",46,67,"bunk",1,1,11,2,0,0)
add("ring","The sparring ring",33,70,"inlay",3,2,65,6,2,2,"Rake the sand and fence the ring.",
 {great=true,effect="Drill lasts two rounds: every defender hits for 1 more in the first two rounds while wall five stands.",
  clue={36,70,"Old sand","Old sand","Under the weeds, old sand raked in a circle. Garmund remembers fighting here as a boy. He lost."},
  hint="In the yard, east of the posts."})

region("walls","The six walls","The walls")
add("colours1","Colours of the first wall",31,7,"flag",1,1,18,1,0,0,"Lost if the first wall falls.",{zone=1})
add("colours2","Colours of the second wall",31,23,"flag",1,1,18,1,0,0,"Lost if the second wall falls.",{zone=2})
add("colours3","Colours of the third wall",31,37,"flag",1,1,18,1,0,0,"Lost if the third wall falls.",{zone=3})
add("colours4","Colours of the fourth wall",31,51,"flag",1,1,18,1,0,0,"Lost if the fourth wall falls.",{zone=4})
add("colours5","Colours of the fifth wall",31,63,"flag",1,1,18,1,0,0,"Lost if the fifth wall falls.",{zone=5})
add("colours6","Colours of the sixth wall",31,77,"flag",1,1,18,1,0,0,"The last wall before the town.",{zone=6})
add("bunks4a","Bunks in the far west tower",25,54,"bunk",1,1,12,2,0,0,"Lost if the fourth wall falls.",{zone=4})
add("bunks4b","Bunks in the near west tower",31,54,"bunk",1,1,12,2,0,0,"Lost if the fourth wall falls.",{zone=4})
add("bunks4c","Bunks in the near east tower",39,54,"bunk",1,1,12,2,0,0,"Lost if the fourth wall falls.",{zone=4})
add("bunks4d","Bunks in the far east tower",44,54,"bunk",1,1,12,2,0,0,"Lost if the fourth wall falls.",{zone=4})

region("beacon","The north beacon","The walls",{zone=1})
add("beaconLamp","The watch lamp",51,12,"lamp",1,1,7)
add("signalFlags","Signal flags",53,8,"flag",1,1,9)
add("watchRug","The sentry’s rug",51,10,"rug",2,2,10)
add("watchBench","The sentry’s stool",56,12,"stool",1,1,14,1,0,0,"Somewhere to sit while you watch the road.")

return P

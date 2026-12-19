-- The halls (docs: Desktop/SCYLD-Keep-Design-Draft.md, "The hall roster"). Twenty halls, each with three tiers
-- above its ruin: I cleared, II restored, III master. The keep's silver goes here first (src/halls.lua).
--
-- A hall:
--   id, name, keeper (a resident's key in data/home.lua, or nil), region (data/renew.lua: its decorations),
--   heart = {x, y}: the tile to bump, searched outward for a free floor tile; or job = the repair whose object is
--   the heart (bumping it once repaired opens the hall), zone = the wall whose fall loses the hall.
-- A tier (tiers[1..3]):
--   cost (silver) and nights (the crew's work); or job (an existing repair, data/home.lua D.jobs) or great (an
--   existing great work, data/renew.lua) that IS the tier, so saves from before the halls keep their progress.
--   fx: the effect key (src/halls.lua E), n: its amount, text: what the player reads.
--   needs: a recruit (bells_recruits key) or a resident who must have joined first.
local H = {}
local function hall(t) H[#H + 1] = t; H[t.id] = t end

-- THE KEEP
hall { id = "hall", name = "The great hall", keeper = "osric", region = "hall", heart = { 34, 98 },
  tiers = {
    { cost = 25, nights = 1, fx = "standing", text = "The hall is swept and lit. The company eats under a roof." },
    { cost = 70, nights = 2, fx = "silverSiege", n = 5, text = "The siege banners hang here. Each siege held brings 5 more silver." },
    { cost = 150, nights = 3, fx = "topup", text = "The captain's table. Before each siege, the most wounded hero is at full health." } } }
hall { id = "kitchen", name = "The kitchen", keeper = "hanna", region = "kitchen", job = "range",
  tiers = {
    { job = "range", fx = "supper", text = "Hanna serves supper in the great hall each evening." },
    { cost = 60, nights = 2, fx = "heal", text = "Healing between sieges +1." },
    { cost = 130, nights = 3, fx = "meal", text = "A hot meal. Before each siege, heroes at 3 health or less recover to half." } } }
hall { id = "infirmary", name = "The infirmary", keeper = "wenna", region = "infirmary", job = "infirmary",
  tiers = {
    { job = "infirmary", fx = "ward", text = "Wenna takes patients and returns them to duty." },
    { great = "apothecary", fx = "heal", text = "Wenna's apothecary. Healing between sieges +1." },
    { cost = 160, nights = 3, fx = "surgeon", text = "The surgeon. In each siege, the first hero who would fall lives at 1 health." } } }
hall { id = "library", name = "The library", keeper = "osric", region = "library", heart = { 19, 97 },
  tiers = {
    { cost = 25, nights = 1, fx = "standing", text = "The shelves are righted. Osric reads by the window." },
    { great = "oldPlans", fx = "plans", text = "The keep's old plans. The ledger says where to look for everything not yet found." },
    { cost = 120, nights = 3, fx = "silverSiege", n = 10, text = "The chronicle. Each siege held brings 10 more silver from the families of the pass." } } }
hall { id = "cellar", name = "The cellar and cistern", keeper = "pell", region = "cellar", heart = { 83, 96 },
  tiers = {
    { cost = 20, nights = 1, fx = "standing", text = "The cellar is cleared to the old cistern." },
    { great = "cistern", fx = "heal", text = "The cistern. Clean water: healing between sieges +1." },
    { cost = 140, nights = 3, fx = "flood", text = "The sluice. The cistern can flood a lane of the walls." } } }
hall { id = "tower", name = "The stair tower and lift", keeper = "pell", region = "tower", heart = { 85, 100 },
  tiers = {
    { job = "lift", fx = "lift", text = "The great lift serves the roof, quarters, hall, square and cellar." },
    { job = "extension", fx = "lift2", text = "The outer cable. The lift reaches the drill yard and the first wall." },
    { cost = 110, nights = 2, fx = "stair", text = "The wall stairs. Heroes may move between any two walls." } } }
hall { id = "warroom", name = "The war room", keeper = "old", region = "warRoom", heart = { 121, 99 },
  tiers = {
    { cost = 20, nights = 1, fx = "standing", text = "The war table is cleared and the maps unrolled." },
    { cost = 60, nights = 2, fx = "wave1", text = "Scouts. The brief shows the host's first wave." },
    { cost = 120, nights = 2, fx = "waves", text = "The war maps. The brief shows every wave of the next siege." } } }
hall { id = "quarters", name = "Your quarters", keeper = nil, region = "quarters", heart = { 113, 100 },
  tiers = {
    { cost = 15, nights = 1, fx = "standing", text = "A dry room and a door that shuts." },
    { cost = 50, nights = 1, fx = "trophies", text = "The trophies of every siege held hang on your wall." },
    { cost = 110, nights = 2, fx = "silverSiege", n = 5, text = "Your banner over the door. Each siege held brings 5 more silver." } } }

-- THE TOWN
hall { id = "barracks", name = "The barracks", keeper = "garm", region = "barracks", job = "barracks",
  tiers = {
    { job = "barracks", fx = "bunks", n = 2, text = "A dry roof. Bunks for 2 new recruits." },
    { great = "stove", fx = "heal", text = "Stoves in the barracks. Healing between sieges +1." },
    { cost = 120, nights = 3, fx = "bunks", n = 3, text = "The long room. Bunks for 3 more recruits." } } }
hall { id = "bathhouse", name = "The bathhouse", keeper = "rusk", region = "cellar", heart = { 81, 106 },
  tiers = {
    { cost = 30, nights = 1, fx = "standing", text = "The old spring under the square runs warm again." },
    { cost = 70, nights = 2, fx = "heal", text = "Healing between sieges +1." },
    { cost = 130, nights = 3, fx = "bathe", text = "Before each siege, heroes below half health recover 2 more." } } }
hall { id = "chapel", name = "The chapel and bell", keeper = "old", region = "chapel", job = "chapel",
  tiers = {
    { job = "chapel", fx = "knocked", text = "The bell is reset. The watch comes in by sound in the fog." },
    { cost = 80, nights = 2, fx = "toll", text = "The bell tolls for the host's captains: Sixfingers and Swerting come to the walls 4 health weaker." },
    { cost = 140, nights = 3, fx = "bunks", n = 1, text = "The bell tower. A bunk for a pilgrim, and a recruit arrives." } } }
hall { id = "forge", name = "The forge", keeper = "hild", region = "forge", job = "forge",
  tiers = {
    { job = "forge", fx = "standing", text = "Hild can fit a new clutch to the great lift." },
    { great = "bellows", fx = "guard", text = "The great bellows. The line is braced before every siege." },
    { cost = 150, nights = 3, fx = "drillAlways", text = "The master smith. Every defender strikes for 1 more in round one, on every wall." } } }
hall { id = "joinery", name = "The joinery and masons' lodge", keeper = "bram", region = "workshop", job = "workshop",
  tiers = {
    { job = "workshop", fx = "bram", text = "Bram can take on a repair while you work elsewhere." },
    { great = "lodge", fx = "lodge", text = "The masons' lodge. A second crew: two commissions at once." },
    { cost = 130, nights = 3, fx = "crewFast", text = "Master masons. Every commission takes one night less (never less than one)." } } }
hall { id = "square", name = "The market square", keeper = "asta", region = "square", heart = { 37, 92 },
  tiers = {
    { cost = 20, nights = 1, fx = "standing", text = "The snow is cleared and the stalls stand again." },
    { cost = 60, nights = 2, fx = "silverDawn", n = 4, text = "The square trades. 4 more silver every dawn." },
    { cost = 130, nights = 3, fx = "fair", text = "The merchants' fair. A recruit arrives with the carts." } } }
hall { id = "garden", name = "The roof garden and apiary", keeper = "rusk", region = "roof", job = "garden",
  tiers = {
    { job = "garden", fx = "standing", text = "A windbreak, and the rosemary transplanted." },
    { cost = 50, nights = 2, fx = "silverDawn", n = 3, text = "Honey and wax sell at the cart. 3 more silver every dawn." },
    { cost = 110, nights = 2, fx = "silverDawn", n = 4, text = "The hives. 4 more silver every dawn." } } }
hall { id = "mews", name = "The mews", keeper = "archer", region = "roof", heart = { 158, 98 },
  tiers = {
    { cost = 30, nights = 1, fx = "standing", text = "A timber loft on the roof, perches and straw." },
    { cost = 70, nights = 2, fx = "pattern", text = "The hawks scout. The brief shows which side each wave comes from." },
    { cost = 130, nights = 3, fx = "hawks", text = "The hawks harry the host: the first wave of every siege is one company smaller." } } }

-- THE WALLS (lost when their wall falls)
hall { id = "drill", name = "The drill yard", keeper = "cuth", region = "drill", job = "drill_yard", zone = 5,
  tiers = {
    { job = "drill_yard", fx = "drill", text = "Drill. Every defender strikes for 1 more in round one." },
    { great = "ring", fx = "drill2", text = "The sparring ring. The drill lasts two rounds." },
    { cost = 130, nights = 3, fx = "drill3", text = "The veterans' ring. The drill lasts three rounds." } } }
hall { id = "battlements", name = "The battlements and towers", keeper = "archer", region = "walls", heart = { 34, 54 }, zone = 4,
  tiers = {
    { cost = 30, nights = 1, fx = "standing", text = "The towers on the fourth wall are manned again." },
    { cost = 80, nights = 2, fx = "firelit", text = "The fire. Braziers on the walls burn the host's ladders." },
    { cost = 130, nights = 3, fx = "archerbane", text = "The firing step. The host's bows come to the walls 3 health weaker." } } }
hall { id = "gatehouse", name = "The gatehouse and old gaol", keeper = "hal", region = "walls", heart = { 34, 9 }, zone = 1,
  tiers = {
    { cost = 30, nights = 1, fx = "standing", text = "The gate's winch turns again." },
    { cost = 70, nights = 2, fx = "silverSiege", n = 5, text = "The toll of the pass. Each siege held brings 5 more silver." },
    { cost = 120, nights = 2, fx = "fair", text = "The old gaol. A prisoner offers to fight for the keep." } } }
hall { id = "beacon", name = "The north beacon", keeper = "axe", region = "beacon", job = "watchtower", zone = 1,
  tiers = {
    { job = "watchtower", fx = "beacon", text = "The signal fire. The line is braced in the first round while the first wall stands." },
    { cost = 60, nights = 2, fx = "fair", text = "The beacon calls the valley. A recruit comes up the road." },
    { cost = 110, nights = 2, fx = "hawks", text = "The far beacons. The first wave of every siege is one company smaller." } } }

-- The keep's standing: one point per tier built (sixty in all). Ranks rise at these totals. Each new rank brings
-- one of the keep's people to the walls (src/joining.lua), one lasting gift (src/halls.lua rankGift) and a scene
-- in the great hall (in the dawn report until art round 8 paints it).
H.ranks = {
  { 0, "Ruin" },
  { 12, "Holdfast", gift = "purse",
    scene = "At supper Garmund stands on the bench and counts the lit windows out loud. He runs out of fingers twice.",
    benefit = "The watch's purse grows: 10 more silver for every siege held." },
  { 26, "Stronghold", gift = "crew",
    scene = "A mason's family arrives with a cart of tools and asks where to sleep. Bram gives them his own bed.",
    benefit = "A crew of masons stays: one more building crew." },
  { 42, "Seat of the North", gift = "heal",
    scene = "Riders from the valley farms bring the old banner of the keep. The hall is quiet while Osric hangs it.",
    benefit = "The valley sends what it can spare: healing between sieges +1." },
}
-- Healing between sieges: a base, +1 for supper, +1 for each healing hall at tier II, never more than the cap.
H.heal = { base = 2, cap = 6 }
return H

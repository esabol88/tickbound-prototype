-- The fortress's people, for the painted fortress (src/painted.lua). Erik, 2026-12-20: restoring must not feel
-- like a checklist; the six ideas he approved are built from this table:
--   1. Someone asks first: a hall is restored only when its keeper lives in the fortress and has asked. Keepers
--      arrive over the winter and wait in the great hall until their hall is cleared (the bible: The fortress
--      grows). They ask for the second and third tiers after they have lived in the hall through a siege.
--   2. Every hall has one thing to do in it (action), once it is cleared.
--   3. People keep a day: work in the morning, the square at midday, supper in the great hall, bed at night.
--   4. A restoration is a moment: people gather, the hammers sound, the room is lit, the keeper speaks.
--   5. Sieges cost: walls fall and the ground behind them is lost, soldiers are wounded or die, and the dead
--      are remembered (cold bunks, names in the chapel, a candle at their place at supper).
--   6. Order matters: a tier can need another hall first (needs), and the square grows with its people.
-- Board effects are never printed (Erik, 2026-12-19); only recovery between sieges is stated.
local D = {}

-- Who keeps each hall. sheet = art/keep5/people/<sheet>; arrives = when they come to the fortress:
--   day = n (in the morning of day n), after = { hall = tier }, residents = n, sieges = n (held).
-- asks[t] = what they say when asking for tier t; thanks[t] = their first words in the room at tier t;
-- wait = what they say while waiting in the great hall; later = what they say when nothing is asked yet.
D.keepers = {
  osric = { sheet = "osric", name = "Osric", trade = "the steward", arrives = { day = 1 },
    halls = { "hall", "library" },
    come = "Osric, the old steward's boy, has kept the great hall swept for a year with no one to sweep it for.",
    wait = "Every hall in this keep has a person waiting for it, captain. Some of them don't know it yet.",
    later = "Give the room a winter. Let it learn who we are." },
  hanna = { sheet = "hanna", name = "Hanna", trade = "the cook", arrives = { day = 1 }, halls = { "kitchen" },
    come = "Hanna came up with the last carts. She has been cooking on a brazier in the great hall.",
    wait = "A brazier is no way to feed a company. Give me my range back.",
    later = "They eat. That's enough for now. Ask me again after the next fight." },
  garmund = { sheet = "garm", name = "Garmund", trade = "the sergeant", arrives = { day = 1 }, halls = { "barracks" },
    come = "Garmund, the sergeant, has the men sleeping on the great hall's floor.",
    wait = "The lads sleep on stone. A soldier who sleeps on stone fights like stone: badly.",
    later = "Bunks are bunks. Hold a siege and I'll tell you what we're short of." },
  pell = { sheet = "pell", name = "Pell", trade = "the lift-wright", arrives = { day = 1 }, halls = { "tower" },
    come = "Pell built the keep's lift as a girl. She wants to see it turn again.",
    wait = "The winch is seized, the stair is half rubble. Everything in this keep goes up and down through my tower.",
    later = "She turns. Let her settle in her gears first." },
  ealhstan = { sheet = "old", name = "Ealhstan", trade = "the old bell-ringer", arrives = { day = 2 },
    halls = { "warroom", "chapel" },
    come = "An old man came up from the town in the night: Ealhstan, who rang the chapel bell before the fire.",
    wait = "I have sat through three sieges in this pass. Give me a table and I'll show you how the last one went.",
    later = "Patience. The old stones answer slowly." },
  halvar = { sheet = "hal", name = "Halvar", trade = "the gatekeeper", arrives = { day = 3 }, halls = { "gatehouse" },
    come = "Halvar, who kept the first gate for twenty years, walked in from the north road with a split lip.",
    wait = "The first gate is the one they hit hardest. It should have someone who loves it.",
    later = "The winch holds. Ask me after it's been tested." },
  bram = { sheet = "bram", name = "Bram", trade = "the joiner", arrives = { after = { hall = 1 } }, halls = { "joinery" },
    come = "Word that the great hall is lit again reached the lower town. Bram, a joiner, came up with his tools.",
    wait = "Every beam in this fortress is mine to mend, if you'll give me a bench to mend them on.",
    later = "The lodge is busy enough. When the walls have been tested, we'll talk." },
  rusk = { sheet = "rusk", name = "Rusk", trade = "the gardener", arrives = { after = { kitchen = 1 } }, halls = { "garden" },
    come = "Hanna sent for her brother Rusk, who kept bees on the keep's roof before the war.",
    wait = "The hives are up there still. Cold, but not dead. Bees remember.",
    later = "Things grow at their own pace. Even here." },
  asta = { sheet = "asta", name = "Asta", trade = "the market-mistress", arrives = { residents = 5 }, halls = { "square" },
    come = "Enough people live here now that Asta, a carter, thinks there's trade in it.",
    wait = "A square with no stalls is just a place to be cold in. People make a market.",
    later = "More people, more stalls. Bring me people." },
  wenna = { sheet = "wenna", name = "Wenna", trade = "the herbwoman", arrives = { sieges = 1 }, halls = { "infirmary" },
    come = "After the first siege, Wenna came from the hill farms. She heard there were wounded.",
    wait = "Your wounded lie on the great hall's floor. I need clean walls and a fire.",
    later = "Let me learn your soldiers before I ask for more." },
  hild = { sheet = "hild", name = "Hild", trade = "the smith", arrives = { after = { joinery = 1 } }, halls = { "forge" },
    come = "Bram fetched Hild from the old mine. She hasn't stood at an anvil since the forge went cold.",
    wait = "The forge is full of snow. Clear it and I'll put an edge on every blade you have.",
    later = "The fire is good. Let me see what the next fight breaks." },
  hrefna = { sheet = "archer", name = "Hrefna", trade = "the bow-captain", arrives = { after = { barracks = 1 } },
    halls = { "mews", "battlements" },
    come = "Hrefna and her archers heard there were bunks. They came down from the north towers.",
    wait = "My archers want two things: a tower to shoot from, and hawks to see with.",
    later = "The towers will tell us what they need. After the next siege." },
  cuthred = { sheet = "cuth", name = "Cuthred", trade = "the drill-master", arrives = { after = { barracks = 1 }, sieges = 1 },
    halls = { "drill" },
    come = "Cuthred watched the first siege from the walls and didn't like what he saw. He wants the drill yard.",
    wait = "Your men are brave. Brave isn't drilled. Give me the yard.",
    later = "The ring is good. They're not ready for more yet." },
  beorn = { sheet = "axe", name = "Beorn", trade = "the beacon-keeper", arrives = { after = { gatehouse = 1 } },
    halls = { "beacon" },
    come = "With the first gate kept again, Beorn came back to the beacon he abandoned in the autumn.",
    wait = "Light the basket and the whole valley sees it. Some of them will come.",
    later = "She burns. Let her burn a while." },
}

-- Each hall: its keeper, asks per tier, what a tier needs, its action, and its people's words after.
-- needs[t] = { hall = tier, ... } and/or residents = n. action = the key of what can be done there.
D.halls = {
  quarters = { keeper = nil, action = "rest",
    asks = { "The room is a ruin. Clear it, and sleep warm.", "A captain's room should look like one.",
      "Make it a room worth defending." },
    needs = { [2] = { joinery = 1 }, [3] = { forge = 2 } } },
  hall = { keeper = "osric", action = "feast",
    asks = { "Sweep it, light it, and the company eats under a roof.",
      "Banners, captain. Let the company see what they've held.",
      "A table for everyone who stands with you. Every one of them." },
    thanks = { "Listen to it. A hall sounds different when it's lit.", "They looked up at the banners and stood straighter.",
      "There's a place at this table for everyone. Even the ones who are gone." },
    needs = { [2] = { joinery = 1 }, [3] = { kitchen = 2 } } },
  library = { keeper = "osric", action = "read",
    asks = { "The shelves are on the floor. Right them, and I'll read what's left.",
      "There are plans of this keep in here somewhere. Give me the old cases mended.",
      "A chronicle. Someone should write down what happens here." },
    thanks = { "Half these books are ash. Half is more than none.", "Captain! The old plans. Every passage in the keep.",
      "I've started the chronicle. You're in it." },
    needs = { [2] = { joinery = 1 }, [3] = { joinery = 2 } } },
  kitchen = { keeper = "hanna", action = "supper",
    asks = { "Clear my kitchen and light the range. That's all I ask.",
      "An iron range, captain. Hild could make one.", "A cold store and a garden to fill it. Then I can really cook." },
    thanks = { "There. Smell that? That's a kitchen.", "Hot food every night now. Watch their faces.",
      "Honey from the roof, salt pork in the cellar. We'll feast before every fight." },
    needs = { [2] = { forge = 1 }, [3] = { garden = 2 } } },
  tower = { keeper = "pell", action = "lift",
    asks = { "Free the winch and clear the stair.", "New chains, captain. Iron ones.",
      "Take the lift all the way down to the town." },
    thanks = { "Hear her? She turns.", "Iron chains. She'll carry a cart now.", "Keep to town in one ride. Get in." },
    needs = { [2] = { forge = 1 }, [3] = { joinery = 2 } } },
  warroom = { keeper = "ealhstan", action = "map",
    asks = { "Clear the table. A map of the keep should lie on it.", "Scouts' boards on the walls, so we can track the host.",
      "Every pass and every wall on one table. Then we plan, not guess." },
    thanks = { "There's the keep, captain. All of it, and what's left to do.", "Now we can mark where they camp.",
      "Every wall on one table. That's how sieges are won." },
    needs = { [2] = { library = 1 }, [3] = { library = 2 } } },
  barracks = { keeper = "garmund", action = "muster",
    asks = { "Bunks for the lads. Off the stone.", "A stove. Men heal faster warm.", "Room for more. The company will grow." },
    thanks = { "Off the floor at last. Listen to them, all asleep before dark.", "Warm through the night. They'll mend faster.",
      "Bunks for twice what we are. We'll need them." },
    needs = { [2] = { forge = 1 }, [3] = { joinery = 2 } } },
  infirmary = { keeper = "wenna", action = "visit",
    asks = { "Clean walls, a fire, cots for the wounded.", "An apothecary: shelves, jars, herbs from the roof.",
      "A surgeon's table. Some of them I could save, if I had one." },
    thanks = { "Bring them in. I'll see to every one.", "Herbs for every wound now.", "Fewer graves this winter. I promise you that." },
    needs = { [2] = { garden = 1 }, [3] = { library = 2 } } },
  chapel = { keeper = "ealhstan", action = "bell",
    asks = { "Clear the nave so we can bury our dead properly.", "Raise the bell. When it rings, the company remembers.",
      "Recast the bell. The old one cracked when the town burned." },
    thanks = { "The names will go here, on the east wall.", "Ring it at dusk, captain. They'll stop and listen.",
      "She has a voice again. Listen." },
    needs = { [2] = { joinery = 2 }, [3] = { forge = 2 } } },
  forge = { keeper = "hild", action = "arms",
    asks = { "Dig out the forge and give me a fire.", "Bellows, so it burns hot enough for steel.",
      "A second anvil. Then every man gets steel." },
    thanks = { "Bring me your blades. All of them.", "Hot enough for steel now.", "Two anvils ringing. Hear that?" },
    needs = { [2] = { joinery = 1 }, [3] = { joinery = 2 } } },
  joinery = { keeper = "bram", action = "fittings",
    asks = { "A roof over the bench and I'll start on the walls.", "A masons' lodge, for the stonework.",
      "Cranes and a crew. Then nothing breaks for long." },
    thanks = { "Timber, glue, a dry roof. Bring me broken things.", "Masons can mend a wall now, not just patch it.",
      "Crews ready. Whatever they break, we raise again." },
    needs = { [2] = { residents = 7 }, [3] = { forge = 2 } } },
  square = { keeper = "asta", action = "trade",
    asks = { "Clear the snow and the carts will come.", "Stalls along the wall. There are enough of us now.",
      "A fair day. Let the whole fortress come out." },
    thanks = { "Here they come. Every cart in the valley.", "Listen to it. A market.", "A fair, in the middle of a siege. Who'd believe it?" },
    needs = { [1] = { residents = 4 }, [2] = { residents = 8 }, [3] = { residents = 12 } } },
  garden = { keeper = "rusk", action = "harvest",
    asks = { "Clear the snow off the beds and wake the hives.", "Glass frames, so things grow in the cold.",
      "Every bed planted. Honey enough for everyone." },
    thanks = { "They're alive. All three hives.", "Green, in midwinter.", "Honey for the kitchen, herbs for Wenna, flowers for the chapel." },
    needs = { [2] = { joinery = 1 }, [3] = { mews = 1 } } },
  mews = { keeper = "hrefna", action = "hawk",
    asks = { "Clean perches. The hawks will come back.", "A trainer's bench. Then they'll fly to a mark.",
      "A full mews. One hawk for every road." },
    thanks = { "There. First one's back already.", "They fly to the mark now. Ask them anything.", "Every road watched from the sky." },
    needs = { [2] = { joinery = 1 }, [3] = { garden = 2 } } },
  drill = { keeper = "cuthred", action = "spar",
    asks = { "Clear the yard. Bring the men out.", "A proper ring, with posts.", "Every man drilled, every day." },
    thanks = { "Right. Line up.", "Now they'll learn to hold a line.", "Look at them. That's a company." },
    needs = { [2] = { forge = 1 }, [3] = { forge = 2 } } },
  battlements = { keeper = "hrefna", action = "nightwatch",
    asks = { "Clear the tower room so my archers can stand a watch.", "Fire baskets on the towers, for night shooting.",
      "Hoardings over the wall. They'll never get a ladder up." },
    thanks = { "A dry room and a view of the road.", "Now we see them at night, too.", "Let them try a ladder." },
    needs = { [2] = { joinery = 2 }, [3] = { forge = 2 } } },
  gatehouse = { keeper = "halvar", action = "gatedrill",
    asks = { "Free the gate winch. A gate that won't close is a door.", "Iron on the gate.",
      "Murder holes, and men who know how to use them." },
    thanks = { "She closes. Listen.", "Iron-bound. They'll need a ram now.", "Let them come to the gate." },
    needs = { [2] = { forge = 1 }, [3] = { joinery = 2 } } },
  beacon = { keeper = "beorn", action = "beacon",
    asks = { "Clear the basket and stack the wood.", "A roof over the woodpile, so it lights in snow.",
      "A signal fire the whole valley can read." },
    thanks = { "Ready to light. Say the word.", "Dry wood all winter.", "The valley can read us now." },
    needs = { [2] = { joinery = 1 }, [3] = { mews = 2 } } },
}

-- The company: the soldiers who eat in the hall, sleep in the bunks and stand on the walls. crowd = art/crowd sheet.
-- Joiners come with the condition given. Lines: what they say, by how things stand.
D.company = {
  { name = "Eadric", crowd = "Spear-Watch" }, { name = "Wulfstan", crowd = "Shield-Sentry" },
  { name = "Leofwine", crowd = "Spear-Veteran" }, { name = "Sigeburh", crowd = "Bow-Scout" },
  { name = "Godwine", crowd = "Shield-Guard" }, { name = "Aelfric", crowd = "Sword-Recruit" },
  { name = "Brihtwyn", crowd = "Bow-Warden" }, { name = "Oswy", crowd = "Axe-Forester" },
}
D.joiners = {
  { name = "Dunstan", crowd = "Axe-Sergeant", when = { barracks = 2 },
    come = "Dunstan heard the barracks had a stove. He came with his axe and his appetite." },
  { name = "Tondbert", crowd = "Sword-Captain", when = { beacon_lit = true },
    come = "The beacon brought Tondbert down from the high farms, sword on his back." },
  { name = "Cyneburh", crowd = "Spear-Watch", when = { square = 2 },
    come = "Cyneburh came with the market carts and stayed for the company." },
  { name = "Wigmund", crowd = "Shield-Sentry", when = { sieges = 3 },
    come = "Wigmund saw three sieges held from the valley. He came to make it four." },
  { name = "Heardred", crowd = "Spear-Veteran", when = { hall = 3 },
    come = "Heardred heard there's a place at your table for everyone. He came to take one." },
  { name = "Eanflæd", crowd = "Bow-Warden", when = { battlements = 2 },
    come = "Eanflæd came to shoot from towers that have fire baskets." },
}
D.soldierLines = {
  fresh = { "Captain.", "Cold one today.", "We'll hold.", "Is it true about the host? How many?" },
  fed = { "Hanna's stew. I'd fight for that alone.", "Full belly, captain. Bring them on." },
  hall = { "Good to eat under a roof again.", "The banners, captain. Ours." },
  wounded = { "Wenna says a few more days.", "I'll be on the wall again. Soon." },
  grief = { "I keep looking for %s at supper.", "%s should be here.", "We cut %s's name in the chapel." },
}

-- The days between sieges (the bible: ten sieges, about five days apart).
D.sieges = 10
-- Tuned 2026-12-20 by simulation: margin = strength - ferocity + d13 (-6..+6); +4 strength per wall lost
-- (deeper walls are shorter). Over ten sieges: a captain who restores nothing always falls (around siege 8);
-- a casual one survives 9 times in 10 but loses four or five walls and most of the company; a keen one
-- (every hall to tier I, most to tier II, the forge's arms, drills and watches before each siege) loses about
-- one soldier and rarely a wall. Silver over a winter (about 2,250) buys tier I and most of tier II, not all
-- of tier III, so the "everything at tier III" captain cannot exist.
D.ferocity = function(i) return 14 + 4 * (i - 1) end

return D

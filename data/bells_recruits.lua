-- The test roster (Erik, 2026-12-18: forty heroes for testing): thirty-two recruits beside the company's eight,
-- each with an ability of their own (src/bells/rules.lua reads `kind`). Six are the keep's people, in their
-- art round 5 faces and figures; twenty-six are from Erik's roster (art/roster). Names, stats and abilities are
-- drafts, to be tuned by playing. The roster's twenty-six carry Old English names (Erik, 2026-12-18); the keep's
-- six keep the names the keep gives them. Each entry: key, name, attack, health, ability, last words, kind, {portrait,
-- figure sheet}, weapon (a Round 4 icon index or a Round 6 icon name), role (Round 4 badge index).
-- Weapons: 0 sword 1 spear 2 pike 3 handaxe 4 greataxe 5 twinaxe 6 bow 7 shield 8 surgeon 9 seax 11 fists;
-- Round 6: sling javelin net torch drum hammer staff horn.
-- Roles: 0 spear 1 pike 2 bow 3 axe 4 shield 5 healer 6 leader 7 old guard 8 scout 9 lone fighter.
local K = "art/keep5/people/"
local R = "art/roster/"
local function keep(id) return { K .. id .. "/portrait.png", K .. id .. "/sheet.png" } end
local function roster(id) return { R .. "portraits/" .. id .. ".png", R .. id .. ".png" } end

local list = {
  -- the keep's people
  { "x_bram", "Bram", 3, 12, "Foes in the lanes beside him cannot flank.",
    "Leave the joints. I'll come back for the joints.", "barricade", keep("bram"), 3, 3 },
  { "x_hanna", "Hanna", 1, 9, "After combat, every hero on the wall in front of her recovers 1.",
    "There's a pot on. Somebody watch the pot.", "kitchen", keep("hanna"), 11, 5 },
  { "x_hild", "Hild", 4, 13, "Her hammer staggers the foe in her lane: it deals half damage.",
    "Quench it. Don't let it cool in the air.", "stagger", keep("hild"), "hammer", 3 },
  { "x_asta", "Asta", 3, 10, "When a hero falls on the front wall and Asta stands on the wall behind, she takes their post at once. Once a round.",
    "Turn the wagon. It'll turn. I filed the axle.", "swift", keep("asta"), 0, 8 },
  { "x_rusk", "Old Rusk", 3, 12, "Will not move. Takes 2 less damage from every blow.",
    "Plant the rosemary by the door. It likes the cold.", "rooted", keep("rusk"), "staff", 7 },
  { "x_pell", "Pell", 2, 12, "Can move to any wall still standing.",
    "Pull the rope twice. They'll know it's me.", "lift", keep("pell"), 1, 8 },
  -- the roster
  { "x_05", "Lord Aldhun", 3, 12, "While he lives, the first ally who would fall each siege holds on at 1 HP.",
    "My father held this pass. Tell them I held it longer.", "oath", roster("05"), "horn", 6 },
  { "x_08", "Sigeric", 3, 10, "Strikes back for 3 at any foe whose blow he survives.",
    "Again. Come on. Again.", "riposte", roster("08"), 9, 9 },
  { "x_09", "Leofwine", 3, 14, "Gains 1 attack for each round he has not moved, up to 3.",
    "Forty years I dug ditches. I can dig one more.", "toil", roster("09"), 3, 7 },
  { "x_10", "Aelfwyn", 4, 9, "Deals double damage to Bows.",
    "I counted every one of them. Six left. Tell Eadgyth six.", "hunter", roster("10"), 6, 2 },
  { "x_11", "Heorstan", 2, 16, "Every foe that flanks on his wall must strike him.",
    "Behind me. All of you, behind me.", "bulwark", roster("11"), 7, 4 },
  { "x_12", "Ordgar", 3, 12, "The first time each siege he falls below half health, he recovers 4.",
    "I've been dead before. It didn't take.", "secondwind", roster("12"), 1, 0 },
  { "x_14", "Wighard", 3, 11, "Gains 2 attack for the siege each time an ally beside him falls.",
    "Write their names first. Mine can wait.", "vengeance", roster("14"), 0, 6 },
  { "x_16", "Eadwine", 3, 8, "Strikes first: a foe his blow kills never strikes.",
    "I was first up the ladder. I was first.", "firststrike", roster("16"), 1, 0 },
  { "x_17", "Helmstan", 2, 14, "Arrows do him no harm.",
    "Tell the smith the helmet held. It was the rest of me.", "helm", roster("17"), 7, 4 },
  { "x_18", "Grimbald", 3, 13, "Gains 1 attack for every 3 health he has lost.",
    "Grind it fine. They'll want bread when this is over.", "grit", roster("18"), 4, 3 },
  { "x_21", "Ceolric", 2, 10, "Deals 4 more to a foe already hurt this round.",
    "I only ever finished what others started.", "opportunist", roster("21"), 9, 9 },
  { "x_23", "Saeward", 1, 8, "When any ally falls, every hero on his wall recovers 2.",
    "I've sung over a hundred. Somebody sing over me.", "mourner", roster("23"), "staff", 5 },
  { "x_25", "Tidwulf", 2, 8, "Before the clash, throws stones at the foes in the lanes beside him for 2.",
    "I've still got stones. My pockets are full of stones.", "stones", roster("25"), "sling", 8 },
  { "x_26", "Wynflaed", 3, 9, "The first blow against her each round misses.",
    "So slow. They were all so slow. Until one wasn't.", "dodge", roster("26"), 0, 9 },
  { "x_27", "Father Cynewald", 1, 10, "After combat, the hero with the least health recovers 3.",
    "Go on without me. I'll keep the candles.", "blessing", roster("27"), "staff", 5 },
  { "x_28", "Brother Cenhelm", 2, 16, "Will not strike. Takes half damage from every blow.",
    "I never raised my hand. Let that be counted.", "vow", roster("28"), 11, 4 },
  { "x_30", "Brother Eormund", 3, 13, "No single blow deals him more than 3 damage.",
    "I have seen worse men than these. Not many.", "unshaken", roster("30"), 7, 4 },
  { "x_31", "Brynwulf", 4, 10, "Foes he strikes and does not kill burn for 2 at the start of the next round.",
    "Light it. Light all of it.", "firebrand", roster("31"), "torch", 3 },
  { "x_32", "Eadgyth", 3, 8, "Shoots first down her lane from any wall, but only at a wounded foe.",
    "Aelfwyn, you owe me six.", "longshot", roster("32"), 6, 2 },
  { "x_36", "Goldwine", 6, 11, "Deals six damage in odd rounds and none in even rounds.",
    "Six or nothing. It was always six or nothing.", "gambler", roster("36"), 0, 9 },
  { "x_38", "Snell", 3, 10, "When a wall falls, every hero on the new front wall strikes for 2 more that round.",
    "Run. Don't wait for me. Run.", "runner", roster("38"), 9, 8 },
  { "x_43", "Eoforhild", 3, 11, "Deals double damage to Axes and Berserkers.",
    "Set the butt in the ground. Let them come onto it.", "boarspear", roster("43"), 1, 0 },
  { "x_49", "Leofrun", 2, 9, "The foe in her lane does not strike in the first round.",
    "I offered them everything I had. They wanted the pass.", "silver", roster("49"), 0, 6 },
  { "x_55", "Heahmund", 3, 13, "When he falls, he strikes the foe in his lane for 6.",
    "Last round's on me.", "lastblow", roster("55"), 11, 9 },
  { "x_65", "Wodric", 5, 9, "Gains 3 attack. Takes 2 more damage from every blow.",
    "Worth it. Tell them it was worth it.", "reckless", roster("65"), 2, 1 },
  { "x_67", "Leodwyn", 1, 8, "From the wall behind the front, she gives every hero on the front wall 1 attack.",
    "Keep singing. Don't you dare stop singing.", "song", roster("67"), "drum", 6 },
}
return list

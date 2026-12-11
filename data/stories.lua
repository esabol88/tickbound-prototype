-- Recruits' stories (bible: Recruits and companies > Stories). Each story is a few short scenes (beats) over
-- several days, and ends in a hard choice. src/story.lua runs them; modes/fortress.lua and modes/expedition.lua
-- show them as popups.
--
-- recruit: who the story can bring. found: the kind of place it is buried (bible: Where recruits are buried).
-- start: when the first beat comes: { on = "morning", day = { from, to } } (a random morning in that range),
--   { on = "task", task = id } (the morning a crew comes home from that task), or { on = "delve", depth = n }
--   (on reaching that level of the delve or deeper).
-- witness: recruits who may play a part, first one with you wins; {w} in a text is their short name, and
--   "$witness" in an effect is their id.
-- beats: by id. Each has a title, a text, who (the face in the popup: a recruit or folk id), and choices:
--   { label, detail (what it costs, said plainly), effects }.
--
-- Effects:
--   { "next", beat, when }  the story goes on: when is a number of days (0: at once), "after_siege" (the first
--                           morning after the next siege), or a start table as above
--   { "end", line }         the story is over; line goes into the chronicle
--   { "recruit", id }       they join (the choice is refused while no bed is free)
--   { "leave", id, text }   a recruit leaves the fortress for good ("$witness" for the witness)
--   { "threat", mult, note } the next siege's waves x mult; note is told on the war board
--   { "siege_note", text }  told on the war board at the next siege
--   { "close_task", id } / { "open_task", id }  nobody will do that task / they will again
--   { "lose_task", id, why } the task is gone for the rest of the run
--   { "upkeep", res, n } / { "upkeep_end" }     while the story runs, it costs n of res each day
--   { "beds", n }           the fortress has n more beds (n < 0: fewer) for the rest of the run
--   { "flag", name }        remember something (src/run.lua reads "children")
--   { "msg", text }         a line in the log
return {
  -- The stranger at the gate: a man the host sent to count the walls, while it holds his daughter.
  stranger = {
    recruit = "dell", found = "gate", first = "gate",
    start = { on = "morning", day = { 2, 4 } },
    witness = { "sella", "mirel", "hesk", "aldo", "bram", "tam" },
    beats = {
      gate = {
        title = "A man at the gate",
        text = "A man stands outside the barred gate. His coat is burned at the hem and his hands are black with soot. "
          .. "\"The host burned my village,\" he says. \"I want water, and a wall between me and them.\" He will not "
          .. "give his name. Once, while he waits, he looks back north toward the host's country.",
        choices = {
          { label = "Let him in", effects = {
            { "msg", "The stranger sleeps in the stable. He eats like a man who has not eaten in days." },
            { "next", "stores", 2 } } },
          { label = "Turn him away", effects = {
            { "threat", 1.15, "A man in a burned coat walks beside the host's chief. He points at your walls, one by one." },
            { "end", "A stranger came to the gate. He was turned away, and went north." } } },
        },
      },
      stores = {
        title = "Missing bread",
        text = "Two loaves and a sack of oats are gone from the stores. The stranger was seen near the storeroom in the "
          .. "night. When you ask him, he says nothing and looks at the floor.",
        choices = {
          { label = "Let it go", effects = { { "next", "counting", 2 } } },
          { label = "Search his bedding", effects = {
            { "msg", "Under his blanket: the loaves, uneaten, wrapped in a cloth. He is keeping them for someone." },
            { "next", "counting", 2 } } },
        },
      },
      counting = {
        title = "Counting",
        who = "$witness",
        text = "{w} comes to you before dawn. \"Your stranger was on the walls last night, going from tower to tower. "
          .. "He was counting. I have seen the host's scouts do the same.\" {w} wants him hanged before the sun is up.",
        choices = {
          { label = "Bring him to me", effects = { { "next", "confession", 0 } } },
          { label = "Hang him", effects = {
            { "msg", "They hang the stranger from the first wall at sunrise. He does not say a word." },
            { "end", "A stranger was caught counting the walls, and hanged." } } },
        },
      },
      confession = {
        title = "His name is Dell",
        who = "dell",
        text = "His name is Dell Fenner. The host holds his daughter, Tilde, in its camp. They let him go to count your "
          .. "walls and your men, and they want the count by the new moon. \"If I don't go back, they kill her. If I "
          .. "do, they kill you.\" {w} stands at the door, waiting to hear what you decide.",
        choices = {
          { label = "Send him back with a false count",
            detail = "He goes back to his daughter and does not return. The host plans its next attack on a false count: its waves are weaker.",
            effects = {
              { "threat", 0.85, "The host comes at walls that are not as it was told. Its first rush goes wrong." },
              { "next", "gone", "after_siege" } } },
          { label = "Keep him",
            detail = "Dell joins you with two dozen men from burned villages. {w} will not share the walls with the host's eyes, and leaves tonight.",
            effects = {
              { "recruit", "dell" },
              { "leave", "$witness", "{w} packs before dark and goes out of the south gate without a word to anyone." },
              { "next", "kept", "after_siege" } } },
        },
      },
      gone = {
        title = "A deserter's story",
        text = "A deserter from the host comes to the gate. He says a man named Dell Fenner gave the chief a count that "
          .. "turned out wrong. The chief gave him back his daughter, then had them both driven out into the snow. "
          .. "He does not know if they lived.",
        choices = { { label = "Go on", effects = { { "end", "Dell Fenner went back to the host with a false count, for his daughter." } } } },
      },
      kept = {
        title = "Looking north",
        who = "dell",
        text = "Every evening Dell stands at the first wall and looks north. A deserter tells him what the host did "
          .. "when he did not come back. He does not say what it was. He is on the wall again the next morning.",
        choices = { { label = "Go on", effects = { { "end", "Dell Fenner stayed and fought. His daughter did not come home." } } } },
      },
    },
  },

  -- The thing in the mine: a creature pinned deep in the delve, who will hold a wall alone, for a price.
  deep_knocking = {
    recruit = "ruk", found = "delve", first = "found",
    start = { on = "delve", depth = 3 },
    beats = {
      found = {
        title = "Under the beam",
        text = "Something knocks in the deep workings, slow and steady, like a fist on a door. You follow the sound to "
          .. "a fallen roof beam. Under it, pinned at the waist, lies something the size of two men: grey hide, small "
          .. "blind eyes, hands like shovels. It stops knocking and turns its head toward you. \"Ruk,\" it says, and "
          .. "touches its own chest.",
        choices = {
          { label = "Lever the beam off him", effects = {
            { "msg", "It takes all your strength and a broken bar. Ruk crawls free and follows you up toward the light, at a distance." },
            { "next", "hungry", 1 } } },
          { label = "Leave him there", effects = {
            { "end", "Something was pinned under a beam deep in the mine. It was left there." } } },
        },
      },
      hungry = {
        title = "Ruk eats stone",
        who = "ruk",
        text = "Ruk has made a nest of rubble in the cellar. He is starving, and what he eats is stone: he cracks it in "
          .. "his hands and chews it like bread. He needs 2 stone a day.",
        choices = {
          { label = "Feed him", detail = "2 stone a day from the stores, for as long as he stays.",
            effects = { { "upkeep", "stone", 2 }, { "next", "idle", 2 } } },
          { label = "Send him back down", effects = {
            { "end", "Ruk came up out of the deep, and was sent back down." } } },
        },
      },
      idle = {
        title = "The mine stands idle",
        text = "Your crews will not go into the old mine. They have heard the knocking from below, and now they have "
          .. "seen what made it. Nobody will work the mine until this is settled.",
        choices = { { label = "Go on", effects = { { "close_task", "mine" }, { "next", "seal", 2 } } } },
      },
      seal = {
        title = "The seal",
        who = "ruk",
        text = "Ruk takes you to the bottom of the mine and puts his hands on a wall of cut stone, black with age. The "
          .. "knocking comes from behind it. \"Kin,\" he says. The first miners walled his people in and dug the mine "
          .. "over them. Break the seal, and Ruk will stand on your walls. But water and the dark will come up through it.",
        choices = {
          { label = "Break the seal",
            detail = "Ruk joins you and fights alone, worth a company. The mine floods and is lost for the rest of the run.",
            effects = {
              { "upkeep_end" }, { "recruit", "ruk" },
              { "lose_task", "mine", "the mine is flooded" },
              { "next", "flooded", 1 } } },
          { label = "Keep the seal",
            detail = "The mine works again. Ruk goes back down to sit by the stone.",
            effects = { { "upkeep_end" }, { "open_task", "mine" }, { "next", "beam", 2 } } },
        },
      },
      flooded = {
        title = "The flooded mine",
        who = "ruk",
        text = "Black water stands in the mine up to the second level. Something moves in it, sometimes. The miners are "
          .. "afraid of Ruk, and say so to his face. He does not seem to hear them.",
        choices = { { label = "Go on", effects = { { "end", "Ruk broke the seal under the mine and came up to fight." } } } },
      },
      beam = {
        title = "The beam",
        text = "The knocking has stopped. Deep in the workings, the beam that pinned Ruk has been lifted back into "
          .. "place, carefully, as if someone wanted it to look the way it did before.",
        choices = { { label = "Go on", effects = { { "end", "Ruk went back down to sit by the seal." } } } },
      },
    },
  },

  -- Hanna Barley: a baker with nine children who are not hers. She can feed the fortress, but not without them.
  hanna = {
    recruit = "hanna", found = "tasks", first = "arrive",
    start = { on = "task", task = "farms" },
    witness = { "hesk", "aldo", "tam", "mirel", "bram" },
    beats = {
      arrive = {
        title = "Nine children and a baker",
        who = "hanna",
        text = "The crew from the farms comes home with a hay cart, and in it nine children, the youngest asleep on a "
          .. "sack of flour. A broad woman with floury arms climbs down after them. \"Hanna Barley. I baked for three "
          .. "villages. Their parents are dead or gone to fight. Give me an oven and I'll feed every soul in here.\"",
        choices = {
          { label = "Take them all in", effects = {
            { "recruit", "hanna" },
            { "msg", "Hanna knows the empty house in the inner town: its oven only wants mending." },
            { "next", "underfoot", 2 } } },
          { label = "Send them on south", effects = {
            { "end", "Hanna Barley and nine children were sent on down the road." } } },
        },
      },
      underfoot = {
        title = "Underfoot",
        who = "hanna",
        text = "The children are everywhere: in the stores, in the stable, up the ladders. Hanna counts them morning and "
          .. "night, and is always one short until she finds the last.",
        choices = { { label = "Go on", effects = { { "next", "wall", 2 } } } },
      },
      wall = {
        title = "On the wall",
        who = "$witness",
        text = "At the morning drill a boy is found on the first wall, waving a stick at the north. {w} carries him down "
          .. "and shouts at Hanna in the yard. Hanna shouts back louder. Half the fortress stops to watch.",
        choices = { { label = "Go on", effects = { { "next", "cart", 1 } } } },
      },
      cart = {
        title = "The last cart south",
        who = "hanna",
        text = "A carter stops at the gate on his way south: the last cart before the host closes the roads. He will "
          .. "take the children to the lowlands, where they will be safe. Hanna will not be parted from them. "
          .. "\"Where they go, I go.\"",
        choices = {
          { label = "Send the children south",
            detail = "They will be safe. Hanna goes with them, and the bakehouse goes cold.",
            effects = {
              { "leave", "hanna", "Hanna Barley climbs into the cart with the children and does not look back." },
              { "next", "letter", "after_siege" } } },
          { label = "Keep the children here",
            detail = "Hanna stays. The children take beds: one recruit fewer can join you. If a wall falls, children will die.",
            effects = {
              { "beds", -1 }, { "flag", "children" },
              { "siege_note", "Children run along the walls with buckets of water. Hanna's voice carries over the noise." },
              { "end", "Hanna Barley stayed, and the nine children with her." } } },
        },
      },
      letter = {
        title = "A letter",
        text = "A rider from the south brings a letter in a big, careful hand. The children are with the sisters at a "
          .. "convent in the lowlands, and the sisters are learning to bake properly. All nine. Hanna does not say if "
          .. "she will come back.",
        choices = { { label = "Go on", effects = { { "end", "Hanna Barley took the children south, to safety." } } } },
      },
    },
  },
}

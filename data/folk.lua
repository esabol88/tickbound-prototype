-- People with a trade (bible: Run structure > The fortress grows). They do not lead companies; they make a
-- room work. Found on a task (data/tasks.lua, folk) and waiting in the great hall until their room exists.
-- sprite, ramp: how they look on the map. waiting: what they say before their room is restored.
return {
  hild   = { name = "Hild Ambry", title = "a smith without a forge", sprite = "axeman", ramp = "ember",
             portrait = "portrait_hild", room = "forge",
             waiting = "There's a cracked hearth in the north-east corner. Give me stone and iron and it will burn again.",
             working = "Bring me iron and wood, and I'll make you something worth carrying." },
  wenna  = { name = "Wenna Sorrel", title = "herbwoman of the pine wood", sprite = "bearer", ramp = "moss",
             portrait = "portrait_wenna", room = "infirmary",
             waiting = "The cellar by the south wall is half under water. Dry it out and I can keep your wounded alive.",
             working = "Most of the men they carry in here walk out again. Not all." },
  corran = { name = "Corran Dask", title = "an old sergeant", sprite = "soldier", ramp = "stone",
             portrait = "portrait_corran", room = "drill_yard",
             waiting = "That yard is all weeds. Clear it, and I'll make soldiers out of your farmers.",
             working = "Again! Shields up, and again!" },
}

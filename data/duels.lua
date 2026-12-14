-- Duels (bible: Defense mode > Duels). When a champion leads a wave, he offers to fight one of your captains
-- alone, for an end to the wave. Each exchange both choose a move: guard beats strike, feint beats guard, strike
-- beats feint; the loser of an exchange loses a wound, and two strikes trade one each. Before each exchange the
-- champion says something that gives his next move away, most of the time (duel_tell in data/globals.lua).
-- Original lines, written for Scyld.
return {
  moves = {
    strike = { name = "Strike", beats = "feint", text = "Strike hard" },
    guard  = { name = "Guard", beats = "strike", text = "Guard, and strike back" },
    feint  = { name = "Feint", beats = "guard", text = "Feint, then cut" },
  },
  order = { "strike", "guard", "feint" },
  -- What he says before he does it.
  tells = {
    strike = { "\"Stand still, little man!\" He lifts his blade high over his head.",
               "He roars and comes forward, all his weight behind the blade.",
               "\"I will split you to the belt!\"" },
    guard  = { "He sets his feet wide and raises his shield.",
               "\"Come, then. Come and try me.\" He does not move.",
               "He watches your blade, and waits." },
    feint  = { "He grins, and shifts his weight from foot to foot.",
               "His eyes flick to your left side.",
               "\"Which way, little man? Which way?\" His point dances." },
  },
  -- The challenge, and what he says when it is refused. {c} is the champion, {b} his band, {u} the captain he calls out.
  challenge = "{c} walks out alone in front of the {b} and plants his blade in the ground. He points it up at the "
    .. "walls. \"{u}! Come down and face me. If you kill me, my people go home today. If I kill you, we come on.\"",
  refused = "{c} laughs at {u}, and pulls his blade out of the ground. Behind him, more of the host comes up the pass.",
}

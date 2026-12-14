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
  -- Garmund's duel in the prologue's camp (modes/prologue.lua): the same moves and the same rule. He is an honest
  -- fighter: what he says gives his move away. Except when he speaks of the ford. Then he is lying to himself,
  -- and his spear does the opposite: the line looks like `looks`, and he does the move that beats its answer.
  garmund = {
    tells = {
      strike = { "He draws the spear back to his ear.", '"Here it comes." He means it.', "His weight goes onto his front foot." },
      guard  = { "He sets the spear's butt in the snow and waits.", '"Your turn." He doesn\'t move.', "He turns side on, and watches your hands." },
      feint  = { "The spear point drops, and dances.", "He looks at your left foot, too long.", '"Left or right?" He smiles for the first time.' },
    },
    ford = {
      { looks = "strike", text = '"You ran at the ford," he says, and the spear comes up high.' },
      { looks = "guard",  text = '"I held at the ford," he says, and plants his feet.' },
      { looks = "feint",  text = '"Nobody knows what happened at the ford," he says, and the point weaves.' },
    },
    hit    = { "You get past the spear and the flat of your blade rings off his helmet.", "Your edge opens his sleeve. He steps back.", "You drive your shoulder into him and he goes down on one knee, and gets up." },
    hurt   = { "The spear shaft cracks across your ribs.", "The point finds your arm. Not deep.", "He sweeps your feet and you land hard in the snow." },
    both   = { "You both strike. You both bleed.", "Steel on bone, both ways. The sellswords shout." },
    lost   = 'The spear stops at your throat. He holds it there a long moment, then lifts it. "Like the ford," he says, not unkindly. "I\'ll walk north with you anyway. Somebody has to." Half his men shrug and come too. The rest are already gone.',
  },
  -- The challenge, and what he says when it is refused. {c} is the champion, {b} his band, {u} the captain he calls out.
  challenge = "{c} walks out alone in front of the {b} and plants his blade in the ground. He points it up at the "
    .. "walls. \"{u}! Come down and face me. If you kill me, my people go home today. If I kill you, we come on.\"",
  refused = "{c} laughs at {u}, and pulls his blade out of the ground. Behind him, more of the host comes up the pass.",
}

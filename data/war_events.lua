-- War events: scenes between waves on the war board (bible: Defense mode > War events).
-- Effects: { "msg", text }, { "chance", p, then_effects, else_effects },
-- { "weaken_next_wave", fraction }, { "unit_loss", recruit, fraction of its men }.
return {
  night_sortie = {
    after_wave = 1,
    title = "A request at the gate",
    text = "Tam Brennick wants to take his militia out tonight and burn the enemy's ladders before the next assault.",
    choices = {
      { label = "Let them go", effects = {
        { "chance", 0.6,
          { { "weaken_next_wave", 0.3 }, { "msg", "The ladders burn. The next wave comes up short." } },
          { { "unit_loss", "tam", 0.3 }, { "msg", "The sortie is caught in the open. Brennick comes back with fewer men." } } } } },
      { label = "Keep them on the wall", effects = {
        { "msg", "The militia stays on the wall. Brennick says nothing, loudly." } } },
    },
  },
}

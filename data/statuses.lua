-- Status meters (0..1). Effects are coded in src/status.lua; decay and display live here.
-- A new status needs all five parts: effect, decay, interactions, icon and at least one source.
return {
  bleeding   = { name = "Bleeding",   decay = 0.004,  icon = "Bl", ramp = "blood"  },
  poisoned   = { name = "Poisoned",   decay = 0.006,  icon = "Po", ramp = "moss"   },
  aflame     = { name = "Aflame",     decay = 0.012,  icon = "Fl", ramp = "ember"  },
  wet        = { name = "Wet",        decay = 0.002,  icon = "We", ramp = "sea"    },
  oily       = { name = "Oily",       decay = 0.0012, icon = "Oi", ramp = "gold"   },
  stunned    = { name = "Stunned",    decay = 0.02,   icon = "St", ramp = "bone"   },
  torpid     = { name = "Torpid",     decay = 0.004,  icon = "To", ramp = "slate"  },
  grappled   = { name = "Grappled",   decay = 0.005,  icon = "Gr", ramp = "stone"  },
  blind      = { name = "Blind",      decay = 0.002,  icon = "Bd", ramp = "stone"  },
  deaf       = { name = "Deaf",       decay = 0.0015, icon = "De", ramp = "stone"  },
  vulnerable = { name = "Vulnerable", decay = 0.01,   icon = "Vu", ramp = "blood"  },
  negated    = { name = "Negated",    decay = 0.01,   icon = "Ne", ramp = "arcane" },
  rot        = { name = "Rot",        decay = 0.002,  icon = "Ro", ramp = "moss"   },
  madness    = { name = "Madness",    decay = 0.002,  icon = "Ma", ramp = "arcane" },
}

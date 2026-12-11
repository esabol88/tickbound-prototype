-- The game's own palette. Every colour on screen comes from here, except pure black and white.
-- Each ramp is { dark, mid, light }. See the design bible, "Art direction > Palette".
return {
  black = "#000000",
  white = "#ffffff",
  ramps = {
    stone  = { "#2a2a36", "#5c5e72", "#a3a6b8" }, -- walls, rock, undead, remembered tiles
    slate  = { "#1d1b2c", "#34374f", "#59607e" }, -- floors, UI panels
    bone   = { "#4a4236", "#a89c80", "#e9e2cf" }, -- the player, villagers, light text
    ember  = { "#5a1e14", "#c4502c", "#f29a52" }, -- fire, hostile beasts, warnings
    blood  = { "#3e0c14", "#8c2030", "#d8584a" }, -- danger, wounds, the most hostile creatures
    moss   = { "#1e3a26", "#4f8a4a", "#a6d17a" }, -- plants, wildlife, poison
    gold   = { "#5a3e12", "#c08a2a", "#f2d06a" }, -- treasure, prices, highlighted names
    sea    = { "#12304a", "#2f7aa6", "#7cc6e0" }, -- water, cold, allies, the player's accent
    arcane = { "#2e1a4a", "#7a4ac0", "#c09af0" }, -- magic, spells, enchanted items
  },
  -- Fixed-colour detail pixels in sprites (letters in data/sprites.lua): { ramp, tone }.
  fixed = { a = { "sea", 3 }, r = { "blood", 3 }, g = { "gold", 3 } },
  -- Text colours: two, plain and quiet, and one accent, gold, for names and headings; red only for danger.
  -- {c2} (numbers, once sea blue) is plain text now, to keep the screen calm.
  ui = { c1 = { "gold", 3 }, c2 = { "bone", 3 }, white = { "bone", 3 }, quiet = { "stone", 3 }, warn = { "blood", 3 } },
}

-- sfxr-style parameter sets, rendered to sound at load (src/sound.lua).
-- wave: square | saw | sine | noise. freq in Hz, slide in Hz per second, dur in seconds.
return {
  step        = { wave = "noise",  freq = 900,  slide = -600,  dur = 0.05, attack = 0.005, vol = 0.15 },
  hit         = { wave = "noise",  freq = 400,  slide = -300,  dur = 0.12, attack = 0.002, vol = 0.45 },
  miss        = { wave = "sine",   freq = 900,  slide = 1200,  dur = 0.10, attack = 0.005, vol = 0.25 },
  hurt        = { wave = "square", freq = 220,  slide = -400,  dur = 0.15, attack = 0.002, vol = 0.30, duty = 0.3 },
  death       = { wave = "saw",    freq = 300,  slide = -500,  dur = 0.40, attack = 0.005, vol = 0.35 },
  poise_break = { wave = "square", freq = 660,  slide = -1400, dur = 0.30, attack = 0.002, vol = 0.35, duty = 0.5 },
  cast        = { wave = "sine",   freq = 500,  slide = 900,   dur = 0.25, attack = 0.02,  vol = 0.30 },
  fire        = { wave = "noise",  freq = 200,  slide = 100,   dur = 0.30, attack = 0.03,  vol = 0.30 },
  door        = { wave = "square", freq = 140,  slide = 40,    dur = 0.12, attack = 0.005, vol = 0.25, duty = 0.2 },
  bump        = { wave = "noise",  freq = 250,  slide = 0,     dur = 0.06, attack = 0.002, vol = 0.20 },
  pickup      = { wave = "square", freq = 880,  slide = 600,   dur = 0.10, attack = 0.005, vol = 0.20, duty = 0.5 },
  heal        = { wave = "sine",   freq = 440,  slide = 440,   dur = 0.35, attack = 0.05,  vol = 0.30 },
  wake        = { wave = "square", freq = 330,  slide = 330,   dur = 0.12, attack = 0.005, vol = 0.20, duty = 0.25 },
  low_health  = { wave = "square", freq = 180,  slide = 0,     dur = 0.25, attack = 0.01,  vol = 0.30, duty = 0.5 },
  level_up    = { wave = "square", freq = 523,  slide = 523,   dur = 0.40, attack = 0.01,  vol = 0.30, duty = 0.5 },
  status_end  = { wave = "sine",   freq = 700,  slide = -200,  dur = 0.10, attack = 0.005, vol = 0.15 },
}

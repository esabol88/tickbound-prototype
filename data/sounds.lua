-- sfxr-style parameter sets, rendered to sound at load (src/sound.lua).
-- wave: square | saw | sine | noise. freq in Hz, slide in Hz per second, dur in seconds.
-- Recordings and rendered sounds (tools/audio.py): files = n("audio/sfx/holler", 14) lists holler1.ogg to
-- holler14.ogg. A file that is missing is skipped, and an entry with none falls back to its synth voice.
local function n(prefix, count, from, step)
  local out = {}
  for k = from or 1, count, step or 1 do out[#out + 1] = ("%s%d.ogg"):format(prefix, k) end
  return out
end

return {
  -- A boot on stone: a soft scuff, a little different each time.
  step        = { variants = 3, max = 4, pitch = { 0.85, 1.15 }, layers = {
    { wave = "noise", freq = 0, lp = 1400, hp = 180, dur = 0.07, attack = 0.004, decay = 45, vol = 0.22 },
    { wave = "noise", freq = 0, lp = 320, dur = 0.05, attack = 0.002, decay = 60, vol = 0.18 } } },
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

  -- The war board (src/render/board.lua, boardCues). Each can take file = "audio/<name>.ogg" (or files = {...})
  -- to use a recording instead; see the README's credits for any recordings used.
  -- The cutaway: a crowd is one sound played several times a few frames apart.
  clash = { variants = 4, max = 8, pitch = { 0.85, 1.15 }, layers = {
    { wave = "noise", freq = 0, lp = 7000, hp = 900, dur = 0.06, attack = 0.001, decay = 60, vol = 0.55 },
    { wave = "sine",  freq = 1870, slide = -40, dur = 0.30, attack = 0.001, decay = 14, vol = 0.10 },
    { wave = "sine",  freq = 2630, slide = -60, dur = 0.22, attack = 0.001, decay = 18, vol = 0.07 },
    { wave = "noise", freq = 0, lp = 260, dur = 0.09, attack = 0.002, decay = 30, vol = 0.45 } } },
  shield = { variants = 3, max = 8, pitch = { 0.85, 1.15 }, layers = { -- a blow on wood and hide
    { wave = "noise", freq = 0, lp = 900, dur = 0.10, attack = 0.001, decay = 35, vol = 0.65 },
    { wave = "sine",  freq = 140, slide = -60, dur = 0.10, attack = 0.001, decay = 30, vol = 0.40 } } },
  edge = { variants = 2, layers = { -- a blow with an edge: louder, with a crack
    { wave = "noise", freq = 0, lp = 9000, hp = 1500, dur = 0.05, attack = 0.001, decay = 70, vol = 0.70 },
    { wave = "noise", freq = 0, lp = 400, dur = 0.16, attack = 0.001, decay = 18, vol = 0.60 },
    { wave = "sine",  freq = 95, slide = -50, dur = 0.20, attack = 0.001, decay = 14, vol = 0.45 } } },
  heavy = { variants = 2, pitch = { 0.9, 1.0 }, layers = { -- a champion's blow
    { wave = "sine",  freq = 70, slide = -30, dur = 0.40, attack = 0.002, decay = 8, vol = 0.65 },
    { wave = "noise", freq = 0, lp = 300, dur = 0.30, attack = 0.002, decay = 12, vol = 0.55 },
    { wave = "sine",  freq = 1250, slide = -30, dur = 0.35, attack = 0.001, decay = 10, vol = 0.08 } } },
  fall = { variants = 3, max = 8, pitch = { 0.8, 1.1 }, layers = { -- a man goes down
    { wave = "noise", freq = 0, lp = 220, dur = 0.20, attack = 0.004, decay = 16, vol = 0.70 },
    { wave = "sine",  freq = 75, slide = -40, dur = 0.16, attack = 0.003, decay = 18, vol = 0.45 },
    { wave = "noise", freq = 0, lp = 1400, hp = 300, dur = 0.08, attack = 0.002, decay = 40, vol = 0.12, delay = 0.05 } } },
  grunt = { variants = 4, max = 4, pitch = { 0.85, 1.15 }, files = n("audio/sfx/grunt", 8), layers = {
    { wave = "saw", freq = 150, slide = -120, dur = 0.20, attack = 0.015, decay = 9, vol = 0.30, lp = 700, vib = { 30, 8 } },
    { wave = "noise", freq = 0, lp = 1200, hp = 400, dur = 0.18, attack = 0.02, decay = 12, vol = 0.10 } } },
  shout = { variants = 2, max = 2, pitch = { 0.92, 1.05 }, files = n("audio/sfx/shout", 3), layers = { -- the charge's cry
    { wave = "saw", freq = 190, slide = 25, dur = 0.70, attack = 0.08, decay = 3, vol = 0.18, lp = 900, vib = { 6, 9 } },
    { wave = "saw", freq = 236, slide = 15, dur = 0.65, attack = 0.10, decay = 3, vol = 0.14, lp = 900, vib = { 5, 11 } },
    { wave = "saw", freq = 151, slide = 30, dur = 0.70, attack = 0.06, decay = 3, vol = 0.14, lp = 800, vib = { 7, 7 } },
    { wave = "noise", freq = 0, lp = 1500, hp = 300, dur = 0.70, attack = 0.10, decay = 3, vol = 0.12 } } },
  tramp = { variants = 3, max = 10, pitch = { 0.8, 1.2 }, -- feet on the ground
    wave = "noise", freq = 0, lp = 180, dur = 0.07, attack = 0.003, decay = 40, vol = 1.6 },
  -- Archers.
  bow = { variants = 3, max = 6, pitch = { 0.9, 1.1 }, layers = {
    { wave = "sine",  freq = 260, slide = -160, dur = 0.09, attack = 0.001, decay = 30, vol = 0.30 },
    { wave = "noise", freq = 0, lp = 2500, hp = 600, dur = 0.05, attack = 0.001, decay = 60, vol = 0.30 } } },
  flight = { variants = 2, max = 2, -- the arrows in the air
    wave = "noise", freq = 0, lp = 2400, hp = 700, dur = 0.38, attack = 0.15, vol = 0.40 },
  arrow_hit = { variants = 4, max = 10, pitch = { 0.8, 1.3 }, layers = {
    { wave = "noise", freq = 0, lp = 3500, hp = 800, dur = 0.03, attack = 0.001, decay = 90, vol = 0.40 },
    { wave = "sine",  freq = 520, slide = -200, dur = 0.04, attack = 0.001, decay = 60, vol = 0.12 } } },
  -- The wall.
  wood = { variants = 3, max = 4, pitch = { 0.85, 1.1 }, layers = { -- a ladder against stone
    { wave = "sine",  freq = 210, slide = -40, dur = 0.12, attack = 0.001, decay = 28, vol = 0.45 },
    { wave = "noise", freq = 0, lp = 1600, hp = 200, dur = 0.05, attack = 0.001, decay = 60, vol = 0.30 } } },
  creak = { variants = 2, max = 2, pitch = { 0.85, 1.15 },
    wave = "saw", freq = 85, slide = 40, dur = 0.45, attack = 0.05, vol = 0.26, lp = 500, vib = { 14, 12 } },
  hack = { variants = 3, max = 4, pitch = { 0.9, 1.1 }, layers = { -- an axe on stone
    { wave = "noise", freq = 0, lp = 5000, hp = 900, dur = 0.05, attack = 0.001, decay = 70, vol = 0.50 },
    { wave = "sine",  freq = 165, slide = -60, dur = 0.07, attack = 0.001, decay = 40, vol = 0.30 } } },
  stone = { variants = 2, max = 2, -- stone gives way
    wave = "noise", freq = 0, lp = 800, dur = 0.35, attack = 0.002, decay = 9, vol = 0.95 },
  keep_hit = { variants = 2, max = 2, layers = {
    { wave = "sine",  freq = 58, slide = -18, dur = 0.50, attack = 0.002, decay = 6, vol = 0.70 },
    { wave = "noise", freq = 0, lp = 220, dur = 0.35, attack = 0.002, decay = 10, vol = 0.50 } } },
  slosh = { wave = "noise", freq = 0, lp = 600, hp = 80, dur = 0.45, attack = 0.06, decay = 5, vol = 0.95 },
  hiss = { wave = "noise", freq = 0, hp = 2500, dur = 1.10, attack = 0.08, decay = 2.5, vol = 0.40 },
  scream = { variants = 2, max = 2, pitch = { 0.9, 1.15 }, layers = {
    { wave = "saw", freq = 620, slide = -260, dur = 0.60, attack = 0.03, decay = 3, vol = 0.20, lp = 2200, vib = { 9, 25 } },
    { wave = "saw", freq = 480, slide = -180, dur = 0.55, attack = 0.05, decay = 3, vol = 0.15, lp = 2000, vib = { 7, 20 }, delay = 0.08 } } },
  -- A company breaks: a falling call, then its standard hits the ground.
  broken = { layers = {
    { wave = "square", freq = 392, slide = -170, dur = 0.55, attack = 0.01, decay = 3, vol = 0.14, duty = 0.25, lp = 2500 },
    { wave = "sine",   freq = 180, slide = -90, dur = 0.14, attack = 0.002, decay = 25, vol = 0.40, delay = 0.45 },
    { wave = "noise",  freq = 0, lp = 600, dur = 0.20, attack = 0.002, decay = 18, vol = 0.40, delay = 0.45 } } },
  -- Horns and drums.
  horn_start = { pitch = { 1, 1 }, layers = { -- a wave begins
    { wave = "saw", freq = 196, slide = 4, dur = 1.4, attack = 0.18, vol = 0.22, lp = 1100, vib = { 5, 1.5 } },
    { wave = "saw", freq = 294, slide = 6, dur = 1.3, attack = 0.22, vol = 0.12, lp = 1100, vib = { 5, 2 } } } },
  horn_won = { pitch = { 1, 1 }, layers = { -- a wave is beaten
    { wave = "saw", freq = 220, dur = 0.45, attack = 0.06, vol = 0.20, lp = 1300 },
    { wave = "saw", freq = 330, dur = 1.2, attack = 0.08, vol = 0.20, lp = 1300, vib = { 5, 2 }, delay = 0.40 } } },
  horn_victory = { pitch = { 1, 1 }, layers = {
    { wave = "saw", freq = 220, dur = 0.40, attack = 0.05, vol = 0.20, lp = 1400 },
    { wave = "saw", freq = 277, dur = 0.40, attack = 0.05, vol = 0.20, lp = 1400, delay = 0.38 },
    { wave = "saw", freq = 330, dur = 1.6, attack = 0.06, vol = 0.22, lp = 1400, vib = { 5, 2.5 }, delay = 0.76 },
    { wave = "saw", freq = 220, dur = 1.6, attack = 0.10, vol = 0.11, lp = 900, delay = 0.76 } } },
  horn_lost = { pitch = { 1, 1 }, layers = {
    { wave = "saw", freq = 196, slide = -30, dur = 2.0, attack = 0.20, vol = 0.22, lp = 900, vib = { 4, 2 } },
    { wave = "saw", freq = 233, slide = -35, dur = 1.9, attack = 0.25, vol = 0.14, lp = 900, vib = { 4, 2 } } } },
  drum = { variants = 2, max = 3, pitch = { 0.95, 1.05 }, files = n("audio/sfx/drum", 3), layers = { -- the host's war drums
    { wave = "sine",  freq = 72, slide = -38, dur = 0.40, attack = 0.003, decay = 9, vol = 0.55 },
    { wave = "noise", freq = 0, lp = 160, dur = 0.15, attack = 0.003, decay = 25, vol = 0.30 } } },
  drum_hi = { max = 3, pitch = { 0.95, 1.05 }, files = n("audio/sfx/drum_hi", 2), layers = { -- the smaller drum
    { wave = "sine", freq = 110, slide = -50, dur = 0.30, attack = 0.003, decay = 12, vol = 0.45 } } },
  -- The fortress on foot (main.lua placeAmbience): a still room's hum indoors, water dripping below ground.
  room = { bus = "amb", loop = true, layers = {
    { wave = "noise", freq = 0, lp = 220, hp = 40, dur = 8.0, attack = 0.5, vol = 0.55, trem = { 0.125, 0.25 } } } },
  drip = { variants = 3, max = 3, pitch = { 0.8, 1.25 }, layers = {
    { wave = "sine", freq = 1500, slide = -1100, dur = 0.09, attack = 0.002, decay = 30, vol = 0.22 },
    { wave = "sine", freq = 2400, slide = -1800, dur = 0.05, attack = 0.002, decay = 50, vol = 0.08 } } },
  wind = { bus = "amb", loop = true, layers = { -- under everything on the war board: kept far down (boardAmbience)
    { wave = "noise", freq = 0, lp = 380, hp = 60, dur = 8.0, attack = 0.5, vol = 0.85, trem = { 0.25, 0.55 } },
    { wave = "noise", freq = 0, lp = 900, hp = 500, dur = 8.0, attack = 1.0, vol = 0.22, trem = { 0.375, 0.85 } } } },
  -- The men behind the fighting, under everything while a siege is on: a murmur that loops, and single shouts
  -- over it at random (boardAmbience). Kept low.
  crowd = { bus = "amb", loop = true, files = { "audio/sfx/crowd.ogg" }, layers = {
    { wave = "noise", freq = 0, lp = 900, hp = 250, dur = 8.0, attack = 0.5, vol = 0.30, trem = { 0.5, 0.5 } },
    { wave = "saw", freq = 132, dur = 8.0, attack = 0.5, vol = 0.035, lp = 650, vib = { 0.7, 14 }, trem = { 0.625, 0.9 } },
    { wave = "saw", freq = 171, dur = 8.0, attack = 0.5, vol = 0.030, lp = 700, vib = { 1.1, 18 }, trem = { 0.875, 0.95 } },
    { wave = "saw", freq = 205, dur = 8.0, attack = 0.5, vol = 0.025, lp = 750, vib = { 0.9, 22 }, trem = { 0.375, 0.95 } },
    { wave = "saw", freq = 117, dur = 8.0, attack = 0.5, vol = 0.030, lp = 600, vib = { 1.3, 10 }, trem = { 1.125, 0.9 } } } },
  holler = { variants = 3, max = 3, pitch = { 0.9, 1.1 }, files = n("audio/sfx/holler", 14, 1, 2), layers = { -- a cry
    { wave = "saw", freq = 210, slide = 160, dur = 0.55, attack = 0.08, decay = 3.5, vol = 0.20, lp = 1000, vib = { 7, 10 } },
    { wave = "noise", freq = 0, lp = 1600, hp = 400, dur = 0.50, attack = 0.08, decay = 4, vol = 0.10 } } },
  holler_down = { variants = 3, max = 3, pitch = { 0.9, 1.1 }, files = n("audio/sfx/holler", 14, 2, 2), layers = {
    { wave = "saw", freq = 290, slide = -170, dur = 0.80, attack = 0.06, decay = 2.5, vol = 0.18, lp = 950, vib = { 5, 12 } },
    { wave = "noise", freq = 0, lp = 1500, hp = 400, dur = 0.70, attack = 0.06, decay = 3, vol = 0.09 } } },
  hey = { variants = 3, max = 3, pitch = { 0.9, 1.1 }, files = n("audio/sfx/hey", 10), layers = { -- a short bark
    { wave = "saw", freq = 240, slide = -120, dur = 0.22, attack = 0.02, decay = 8, vol = 0.22, lp = 1100, vib = { 12, 8 } },
    { wave = "noise", freq = 0, lp = 1800, hp = 500, dur = 0.18, attack = 0.02, decay = 10, vol = 0.10 } } },
  -- The board's controls: quiet.
  ui_tick = { pitch = { 0.98, 1.02 }, wave = "sine", freq = 1250, slide = -300, dur = 0.03, attack = 0.001, decay = 80, vol = 0.10 },
  ui_pick = { pitch = { 1, 1 }, wave = "square", freq = 660, slide = 300, dur = 0.05, attack = 0.002, vol = 0.07, duty = 0.3 },
  ui_place = { pitch = { 1, 1 }, layers = {
    { wave = "square", freq = 440, slide = -200, dur = 0.06, attack = 0.002, vol = 0.07, duty = 0.3 },
    { wave = "noise", freq = 0, lp = 300, dur = 0.06, attack = 0.002, decay = 40, vol = 0.25 } } },
  ui_refuse = { pitch = { 1, 1 }, wave = "square", freq = 110, slide = -20, dur = 0.14, attack = 0.002, vol = 0.10, duty = 0.3 },
  -- The inn in the prologue (modes/prologue.lua): a low fire, its crackle, dice on a table, a cough. Synthesised
  -- stand-ins until there are recordings.
  hearth = { bus = "amb", loop = true, layers = {
    { wave = "noise", freq = 0, lp = 260, hp = 30, dur = 8.0, attack = 0.5, vol = 0.55, trem = { 0.375, 0.35 } },
    { wave = "noise", freq = 0, lp = 1200, hp = 600, dur = 8.0, attack = 0.5, vol = 0.05, trem = { 1.75, 0.8 } } } },
  crackle = { variants = 4, max = 3, pitch = { 0.8, 1.3 }, layers = {
    { wave = "noise", freq = 0, lp = 4000, hp = 900, dur = 0.03, attack = 0.001, decay = 160, vol = 0.30 },
    { wave = "noise", freq = 0, lp = 3000, hp = 700, dur = 0.03, attack = 0.001, decay = 180, vol = 0.18, delay = 0.07 } } },
  dice = { variants = 3, max = 2, pitch = { 0.9, 1.1 }, layers = {
    { wave = "sine", freq = 1900, slide = -200, dur = 0.03, attack = 0.001, decay = 120, vol = 0.18 },
    { wave = "sine", freq = 2300, slide = -300, dur = 0.03, attack = 0.001, decay = 120, vol = 0.14, delay = 0.09 },
    { wave = "sine", freq = 1700, slide = -200, dur = 0.03, attack = 0.001, decay = 140, vol = 0.10, delay = 0.16 },
    { wave = "noise", freq = 0, lp = 2500, hp = 900, dur = 0.04, attack = 0.001, decay = 90, vol = 0.10, delay = 0.21 } } },
  cough = { variants = 3, max = 2, pitch = { 0.85, 1.1 }, layers = {
    { wave = "noise", freq = 0, lp = 1400, hp = 250, dur = 0.16, attack = 0.01, decay = 16, vol = 0.30 },
    { wave = "saw", freq = 130, slide = -60, dur = 0.12, attack = 0.01, decay = 18, vol = 0.10, lp = 600 },
    { wave = "noise", freq = 0, lp = 1200, hp = 250, dur = 0.14, attack = 0.01, decay = 18, vol = 0.22, delay = 0.24 } } },
  -- The quarters (src/quarters.lua): a chest lid, the pay inside it, the restorer's hammer, the map unrolled.
  chest_open = { pitch = { 0.92, 1.05 }, layers = {
    { wave = "saw", freq = 180, slide = 140, dur = 0.28, attack = 0.03, decay = 7, vol = 0.07, lp = 900, vib = { 23, 14 } },
    { wave = "noise", freq = 0, lp = 420, dur = 0.10, attack = 0.002, decay = 30, vol = 0.30, delay = 0.26 } } },
  coins = { variants = 3, max = 2, pitch = { 0.95, 1.08 }, layers = {
    { wave = "sine", freq = 2350, slide = -120, dur = 0.12, attack = 0.001, decay = 30, vol = 0.10 },
    { wave = "sine", freq = 2900, slide = -150, dur = 0.12, attack = 0.001, decay = 30, vol = 0.08, delay = 0.07 },
    { wave = "sine", freq = 2600, slide = -100, dur = 0.14, attack = 0.001, decay = 26, vol = 0.07, delay = 0.15 } } },
  hammer = { variants = 3, max = 3, pitch = { 0.9, 1.1 }, layers = {
    { wave = "noise", freq = 0, lp = 2600, hp = 400, dur = 0.05, attack = 0.001, decay = 90, vol = 0.30 },
    { wave = "sine", freq = 620, slide = -200, dur = 0.08, attack = 0.001, decay = 45, vol = 0.10 } } },
  restored = { pitch = { 1, 1 }, layers = {
    { wave = "sine", freq = 523, dur = 0.5, attack = 0.01, decay = 5, vol = 0.10 },
    { wave = "sine", freq = 784, dur = 0.6, attack = 0.01, decay = 4, vol = 0.08, delay = 0.09 },
    { wave = "sine", freq = 1047, dur = 0.7, attack = 0.01, decay = 3.5, vol = 0.06, delay = 0.18 } } },
  parchment = { pitch = { 0.9, 1.1 }, layers = {
    { wave = "noise", freq = 0, lp = 5000, hp = 1500, dur = 0.42, attack = 0.08, decay = 5, vol = 0.12, trem = { 9, 0.6 } } } },
}

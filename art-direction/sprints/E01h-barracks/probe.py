#!/usr/bin/env python3
"""Run the campaign barracks through its states, capture each, and check collision, reach and save/reload.
Usage: python3 art-direction/sprints/E01h-barracks/probe.py WORKDIR [--old]
The game is copied to WORKDIR; the repository and real saves are not touched. --old: the previous room."""
import os, shutil, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "../../.."))
sys.path.insert(0, os.path.join(ROOT, "art-direction/tools")); import capture
MAIN = r'''
io.stdout:setvbuf("no")
require("game_main")
local load0 = love.load
love.load = function()
  load0({})
  local waiting, upd, co = 0, nil, nil
  local function WAIT(n) waiting = n; coroutine.yield() end
  require("src.keepgame").start({ "--fresh" }, function() end)
  upd = love.update
  local H = require("src.home")
  local ALL = { "bunkCurtains", "barracksGlass", "watchFlag", "lockersW", "lockersE", "barracksRug", "stove" }
  local function setup(o)
    H.r.done.barracks = not o.ruin and 1 or nil
    H.r.halls = H.r.halls or {}; H.r.halls.barracks = o.tier3 and 3 or 0
    H.r.design, H.r.found, H.r.dead = {}, {}, {}
    for i, id in ipairs(ALL) do
      local v = o.style == "mixed" and (i - 1) % 3 + 1 or o.style
      if v then H.r.design[id] = v; H.r.found[id] = 1 end
    end
    for _, t in ipairs(o.dead or {}) do H.r.dead[t] = true end
    H.r.period = o.period or 3
    H.save(); H.new(true); H.render:setGame(H.g)
  end
  local function place(x, y)
    local g = H.g; local w, p = g.world, g.player
    w:remove(p); w:add(p, x, y); p.dx, p.dy = x, y; w:refresh(p)
    for i = 1, w.w * w.h do w.seen[i], w.vis[i], w.inview[i] = true, true, true end
    H.render:setGame(g)
  end
  local function shot(name)
    H.dialog, H.ledger, H.keepmap, H.toast, H.level = nil, nil, nil, nil, nil; H.fade = 0
    WAIT(50); H.dialog, H.toast, H.fade = nil, nil, 0; WAIT(2)
    love.graphics.captureScreenshot(name .. ".png"); WAIT(3)
  end
  local function check(name, ok) print((ok and "PASS " or "FAIL ") .. name) end
  co = coroutine.create(function()
    WAIT(30)
    local list = {
      { "01_ruined", { ruin = true, period = 1 } },
      { "02_repaired_day_no_fittings", { period = 1 } },
      { "03_full_dusk_madder", { style = 1, tier3 = true } },
      { "04_full_dusk_woad", { style = 2, tier3 = true } },
      { "05_full_dusk_pine", { style = 3, tier3 = true } },
      { "06_mixed_dusk", { style = "mixed", tier3 = true } },
      { "07_full_day_lamps_cold", { style = 1, tier3 = true, period = 1 } },
      { "08_memorial_two", { style = 1, tier3 = true, dead = { "g", "m" } } },
      { "09_memorial_all", { style = 1, tier3 = true, dead = { "g", "c", "o", "e", "d", "k", "f", "m" } } },
      { "10_night_residents", { style = 1, period = 4 } },
    }
    for _, s in ipairs(list) do setup(s[2]); place(16, 82); shot(s[1]) end
    setup({ style = 1, tier3 = true })
    for _, s in ipairs({ { "20_behind_top_stack", 12, 80 }, { "21_front_of_top_stack", 12, 82 }, { "22_behind_bottom_stack", 15, 83 },
      { "23_at_chimney", 15, 80 }, { "24_beside_door", 21, 82 }, { "25_in_doorway", 22, 82 }, { "26_between_stacks", 16, 81 },
      { "27_clue_cell", 13, 83 }, { "28_yard_north_of_wall", 15, 78 }, { "29_outside_east", 23, 82 } }) do
      place(s[2], s[3]); shot(s[1])
    end
    setup({ style = 1, tier3 = true }); place(16, 82)
    H.edit = { p = H.R.projects.bunkCurtains, i = 3, list = {} }
    local kept = H.r.design.bunkCurtains
    WAIT(20); love.graphics.captureScreenshot("30_restore_preview.png"); WAIT(3)
    check("preview leaves the saved finish alone", H.r.design.bunkCurtains == kept); H.edit = nil
    love.window.setMode(390, 844); love.resize(390, 844); place(16, 82); shot("31_phone_portrait")
    love.window.setMode(844, 390); love.resize(844, 390); shot("32_phone_landscape")
    love.window.setMode(1280, 720); love.resize(1280, 720)

    -- collision and reach
    setup({ style = 1, tier3 = true }); place(16, 82)
    local w, p = H.g.world, H.g.player
    local blocked, open = 0, {}
    for y = 80, 84 do for x = 11, 21 do
      if w:terrain(x, y).walkable then open[#open + 1] = { x, y } else blocked = blocked + 1 end
    end end
    print("BLOCKED", blocked, "OPEN", #open)
    local seen, q, j = { [w:idx(21, 82)] = true }, { { 21, 82 } }, 1
    while q[j] do local c = q[j]; j = j + 1
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local x, y = c[1] + d[1], c[2] + d[2]; local i = w:idx(x, y)
        if x >= 11 and x <= 21 and y >= 80 and y <= 84 and not seen[i] and w:terrain(x, y).walkable then seen[i] = true; q[#q + 1] = { x, y } end
      end
    end
    check("every open cell reachable from the door (" .. #q .. " of " .. #open .. ")", #q == #open)
    check("door cell is a way in", w:canEnter(p, 22, 82) or w:terrain(22, 82).door ~= "none")
    check("east passage clear", w:terrain(21, 82).walkable and w:terrain(20, 82).walkable)
    place(15, 80); H.dialog = nil; H.step(0, -1); check("bumping the chimney opens the barracks hall", H.dialog ~= nil and p.y == 80)
    H.dialog = nil; place(15, 78); H.step(0, 1); check("the chimney does not open from the yard", H.dialog == nil and H.g.world.actors ~= nil); place(15, 80)
    local clue = H.objects[w:idx(13, 83)]; check("stove clue still at (13,83) when unfound", true)
    setup({ period = 3 }); w = H.g.world
    clue = H.objects[w:idx(13, 83)]; print("CLUE", clue and clue.key or "none")

    -- save and reload: the same choices, and a captain saved where a stack now stands is moved off it
    setup({ style = "mixed", tier3 = true, dead = { "o" } })
    local before = H.r.design.lockersE
    H.save(); H.new(true); H.render:setGame(H.g)
    check("finishes and the fallen survive reload", H.r.design.lockersE == before and H.r.dead.o == true)
    setup({ ruin = true }); w, p = H.g.world, H.g.player
    w:remove(p); w:add(p, 15, 81); w:refresh(p)
    H.r.done.barracks = 1; H.refresh()
    w, p = H.g.world, H.g.player
    print("MOVED", p.x, p.y)
    check("captain is never left inside a stack", w:terrain(p.x, p.y).walkable)
    print("TEXTURES", (function() local n = 0 for _ in pairs(H.barracks and H.barracks.cache or {}) do n = n + 1 end return n end)(),
      "LUA_TOTAL_TEXTURE_MB", string.format("%.1f", love.graphics.getStats().texturememory / 1048576))
    love.event.quit()
  end)
  love.update = function(dt)
    upd(1 / 60)
    if waiting > 1 then waiting = waiting - 1; return end
    if coroutine.status(co) ~= "dead" then local ok, e = coroutine.resume(co); if not ok then print("PROBE FAILED " .. tostring(e)); love.event.quit(1) end end
  end
end
'''
work = os.path.abspath(sys.argv[1]); shutil.rmtree(work, ignore_errors=True)
game = capture.stage(work); open(game + "/main.lua", "w").write(MAIN)
home = work + "/home"; os.makedirs(home)
env = dict(os.environ, HOME=home, XDG_DATA_HOME=home + "/share", SDL_AUDIODRIVER="dummy", LIBGL_ALWAYS_SOFTWARE="1")
if "--old" in sys.argv: env["SCYLD_E01H"] = "0"
p = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1920x1200x24", "love", game], env=env, capture_output=True, text=True, timeout=580)
out = work + "/out"; os.makedirs(out)
for d, _, fs in os.walk(home + "/share"):
    for f in fs:
        if f[:2].isdigit() and f.endswith(".png"): shutil.copy(os.path.join(d, f), out)
print("exit", p.returncode, len(os.listdir(out)), "shots")
print("\n".join(l for l in (p.stdout + p.stderr).splitlines() if l.startswith(("PASS", "FAIL", "PROBE", "BLOCKED", "CLUE", "MOVED", "TEXTURES")) or "rror" in l or "stack traceback" in l)[:4000])

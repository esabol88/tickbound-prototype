#!/usr/bin/env python3
"""Capture the campaign barracks in four restoration states and dump its cells.
Usage: python3 probe.py WORKDIR   (the game is copied there; the repository and saves are not touched)"""
import os, shutil, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "../../../.."))
sys.path.insert(0, os.path.join(ROOT, "art-direction/tools")); import capture
MAIN = r'''
io.stdout:setvbuf("no")
require("game_main")
local load0 = love.load
love.load = function(args)
  load0(args)
  local waiting, upd, co = 0, nil, nil
  local function WAIT(n) waiting = n; coroutine.yield() end
  require("src.keepgame").start({ "--fresh" }, function() end)
  upd = love.update
  local H = require("src.home")
  local ALL = { "bunkCurtains", "barracksGlass", "watchFlag", "lockersW", "lockersE", "barracksRug", "stove" }
  local STATES = {
    { "1_ruined", false, 0, {} },
    { "2_repaired_tier1", true, 0, {} },
    { "3_stove_tier2", true, 0, { "stove", "barracksRug", "watchFlag" } },
    { "4_full_tier3", true, 3, ALL },
  }
  co = coroutine.create(function()
    WAIT(30)
    local rows = { "state\tx\ty\tterrain\tcan_enter\tfree\tobject\tdoor" }
    for _, s in ipairs(STATES) do
      H.r.done.barracks = s[2] and 1 or nil
      H.r.halls = H.r.halls or {}; H.r.halls.barracks = s[3]
      H.r.design, H.r.found = {}, {}
      for _, id in ipairs(s[4]) do H.r.design[id] = 1; H.r.found[id] = 1 end
      H.save(); H.new(true); H.render:setGame(H.g); WAIT(5)
      local g = H.g; local w, p = g.world, g.player
      w:remove(p); w:add(p, 16, 83); w:refresh(p)
      for i = 1, w.w * w.h do w.seen[i], w.vis[i], w.inview[i] = true, true, true end
      H.dialog, H.ledger, H.keepmap, H.toast, H.fade, H.level = nil, nil, nil, nil, 0, nil
      H.render:setGame(g); WAIT(60); H.dialog, H.toast, H.fade = nil, nil, 0; WAIT(2)
      love.graphics.captureScreenshot("state_" .. s[1] .. ".png"); WAIT(3)
      for y = 79, 85 do for x = 10, 22 do
        local t = w:terrain(x, y); local o = H.objects[w:idx(x, y)]
        rows[#rows + 1] = table.concat({ s[1], x, y, t.id, tostring(w:canEnter(p, x, y) and true or false),
          tostring(w:isFree(p, x, y) and true or false), o and o.key or "", t.door or "none" }, "\t")
      end end
      print("STATE", s[1], H.halls.tier("barracks"))
    end
    love.filesystem.write("cells.tsv", table.concat(rows, "\n"))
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
p = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1920x1200x24", "love", game], env=env, capture_output=True, text=True, timeout=500)
out = work + "/out"; os.makedirs(out)
for d, _, fs in os.walk(home + "/share"):
    for f in fs:
        if f.startswith("state_") or f == "cells.tsv": shutil.copy(os.path.join(d, f), out)
print(p.returncode, sorted(os.listdir(out)), [l for l in (p.stdout + p.stderr).splitlines() if l.startswith(("STATE", "PROBE")) or "rror:" in l][:8])

# Balance tools: the siege's own rules (src/bells/rules.lua) run outside the game, with a greedy player.
# Needs Python and lupa (pip install lupa). From the repo root:  py -3 tools/balance/run.py tools/balance/heroes.lua
#   heroes.lua  each hero in turn in place of Osric, then of Halvar, against sieges 8 to 10 of the draft winter
#   pairs.lua   pairs of heroes together, against what the two add apart (synergy)
#   recov.lua   whole ten-siege winters at each level of recovery between sieges
#   fuzz.lua    1,500 random sieges, checking the rules never break (posts, health, spans, endings)
#   ten.lua     the draft ten-siege winter, seven rounds each (not yet in the game)
import os, sys, time
sys.path.insert(0, os.environ.get("LUPA_PATH", ""))
from lupa import luajit21 as L
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))).replace("\\", "/")
os.chdir(root)
rt = L.LuaRuntime()
rt.execute(f'package.path="{root}/?.lua;{root}/tools/balance/?.lua;"..package.path')
t = time.time()
print(rt.execute(open(sys.argv[1], encoding="utf8").read()))
print(f"({time.time()-t:.1f}s)")

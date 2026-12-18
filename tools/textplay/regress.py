# Regression for the text version (tools/textplay): whole campaign on autopilot, below the keep, the lift,
# Siege Mode isolation, save and reload. It starts new campaigns, so it replaces the save in <folder>/save.
# Usage: py -3.13 -I tools/textplay/regress.py <built SCYLD-Text folder>
import sys, io, re, time
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
sys.path.insert(0, sys.argv[1])
from play import Game

fails = []
def check(ok, what):
    print(("PASS " if ok else "FAIL ") + what)
    if not ok: fails.append(what)

# 1. the whole campaign
g = Game(fresh=True)
out = g.opening
PREF = ["Take the walls", "Go to battle", "Continue", "Get up", "Sleep", "Next period", "Close", "Stay", "Leave"]
results, errors, t0 = [], [], time.time()
for i in range(800):
    if "raised an error" in out: errors.append(out[:600]); break
    if "must stand on the front wall" in out:
        fw = int(re.search(r"front wall, wall (\d+)", out).group(1))
        who = [h for h, st in re.findall(r"^  (\w+) \d+/\d+ HP: (.*)$", out, re.M) if "not available" not in st]
        c = "place %s %d %d" % (who[0], fw, {1: 1, 2: 2, 3: 2, 4: 2, 5: 3, 6: 3}[fw])
    elif "The Muster" in out: c = "muster"
    elif ": round " in out or "walk out at dawn" in out: c = "fight"
    elif "Choose:" in out:
        if "The keep fell" in out or "The thaw" in out.split("Choose:")[0][-400:] and "== The thaw" in out: break
        opts = re.findall(r"^\s+(\d+)\. (.*)$", out, re.M)
        c = next((n for p in PREF for n, o in opts if o.startswith(p)), opts[-1][0])
    else: c = "wait"
    out = g(c)
    for r in re.findall(r"^== (Dawn|Lost|Black Swerting falls) ==$", out, re.M): results.append(r)
print("campaign: %d steps, %.1fs, sieges %s" % (i, time.time() - t0, results))
check(not errors, "campaign runs without a Lua error" + ("" if not errors else ": " + errors[0]))
check(len(results) >= 3, "campaign reaches at least three sieges")
check("The keep fell" in out or "thaw" in out.lower(), "campaign reaches an ending")

# 2. below the keep
g = Game(fresh=True); g("1")
g.lua.execute('package.loaded["src.home"].descend("shelf")')
out = g("1")
check("== Below the keep ==" in out and "Turncoat" in out, "below the keep shows the room and enemies")
for c in ["s 3", "e 2", "n", "n", "w", "w", "w 5"]: out = g(c)
check("raised an error" not in out, "below the keep: moving and fighting")
out = g("1"); out = g("look")
check(out.startswith("Day 1 of 30, Afternoon"), "climbing home passes a watch")

# 3. the lift
g = Game(fresh=True); g("1")
g.lua.execute('local H=package.loaded["src.home"]; H.r.done.lift=true; H.jump(81,102); H.refresh()')
out = g("use great lift")
check("great lift, at level 5, Cellar" in out, "the lift names its landing")
g("ride up"); g("ride up"); out = g("ride off")
check("The inner town" in out, "riding the lift to the square")

# 4. Siege Mode leaves the campaign alone; save and reload
g("siege"); g("muster")
for _ in range(10): out = g("fight")
check(g.lua.eval('package.loaded["src.home"].r.battle') is None, "Siege Mode leaves no battle in the campaign")
before = g("look").split("\n")[0]; g("save")
after = Game().opening.split("\n")[0]
check(before == after, "reload continues the save (%s)" % after)

print("\n%d failed" % len(fails)); sys.exit(1 if fails else 0)

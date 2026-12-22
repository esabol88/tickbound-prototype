#!/usr/bin/env python3
"""Drive the game through its screens with the tracer attached.
Usage (from the repository root): python3 art-direction/tools/capture.py WORKDIR [run ...]
Needs LOVE 11.x, Xvfb. The game is copied into WORKDIR; the repository and the player's saves are not touched."""
import glob, os, shutil, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
ITEMS = ["conf.lua", "src", "data", "modes", "maps", "art", "audio", "tests", "tools"]
# name: (game arguments, environment, folder argument?)
RUNS = {
    "front":          ([], {"ART_TOUR": "front"}, False),
    "size_1920x1080": ([], {"ART_TOUR": "front", "ART_SIZE": "1920x1080"}, False),
    "size_1024x768":  ([], {"ART_TOUR": "front", "ART_SIZE": "1024x768"}, False),
    "screens_tour":   (["--playtest-dir", "{out}"], {"ART_TOUR": "screens"}, False),
    "painted":        (["--painted-check"], {}, False),
    "quarters":       (["--quarters-check"], {}, False),
    "keep_survey":    (["--survey"], {}, False),
    "prologue_route": (["--route", "tests/prologue_route.txt", "--chapter", "1"], {"ART_AUTOSHOT": "20"}, False),
    "board_play":     (["--boardshots", "{out}"], {}, True),
    "siege_muster":   (["--bells-muster", "{out}"], {}, True),
    "siege_winter":   (["--bells-winter", "{out}"], {}, True),
    "siege_closeup":  (["--bells-closeup", "{out}"], {}, True),
    "siege_fall":     (["--bells-fall", "{out}"], {}, True),
    "siege_arrows":   (["--bells-arrows", "{out}"], {}, True),
}

def stage(work):
    game = os.path.join(work, "game")
    if not os.path.isdir(game):
        os.makedirs(game)
        for item in ITEMS:
            s = os.path.join(ROOT, item)
            (shutil.copytree if os.path.isdir(s) else shutil.copy)(s, os.path.join(game, item))
        shutil.copy(os.path.join(ROOT, "main.lua"), os.path.join(game, "game_main.lua"))
    for f, t in (("art_boot.lua", "main.lua"), ("art_trace.lua", "art_trace.lua"), ("art_tour.lua", "art_tour.lua")):
        shutil.copy(os.path.join(HERE, f), os.path.join(game, t))
    return game

def run(work, name):
    args, env, _ = RUNS[name]
    game = stage(work)
    out = os.path.join(work, "shots", name); home = os.path.join(work, "home", name)
    shutil.rmtree(out, ignore_errors=True); shutil.rmtree(home, ignore_errors=True)
    gen = os.path.join(work, "generated", name); shutil.rmtree(gen, ignore_errors=True)
    os.makedirs(gen); os.makedirs(out); os.makedirs(home); os.makedirs(os.path.join(work, "trace"), exist_ok=True)
    e = dict(os.environ, HOME=home, XDG_DATA_HOME=os.path.join(home, "share"), SDL_AUDIODRIVER="dummy",
             LIBGL_ALWAYS_SOFTWARE="1", ART_TRACE_OUT=os.path.join(work, "trace", name + ".json"), ART_GEN_DIR=gen, **env)
    cmd = ["xvfb-run", "-a", "-s", "-screen 0 2560x1440x24", "love", game] + [a.replace("{out}", out) for a in args]
    t = time.time()
    with open(os.path.join(work, "trace", name + ".log"), "w") as log:
        try:
            code = subprocess.run(cmd, env=e, stdout=log, stderr=subprocess.STDOUT, timeout=900).returncode
        except subprocess.TimeoutExpired:
            code = "timeout"
    for png in glob.glob(os.path.join(home, "share", "love", "*", "*.png")):
        shutil.move(png, os.path.join(out, os.path.basename(png)))
    for rep in glob.glob(os.path.join(home, "share", "love", "*", "report.txt")):
        shutil.copy(rep, os.path.join(work, "trace", name + ".report.txt"))
    n = len(glob.glob(os.path.join(out, "*.png")))
    print(f"{name}: exit {code}, {n} screenshots, {time.time()-t:.0f}s", flush=True)

if __name__ == "__main__":
    work = os.path.abspath(sys.argv[1])
    for name in sys.argv[2:] or RUNS:
        run(work, name)

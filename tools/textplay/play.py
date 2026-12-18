#!/usr/bin/env python3
"""Scyld, the text version: the real game (its Lua code), run with no window and played by typed commands.

Two ways to play:
  python play.py                 an interactive prompt (type commands, 'quit' to stop)
  from play import Game          in a notebook or Python sandbox:
      g = Game()                 continues the saved campaign, or starts one
      print(g("look"))           every command returns the text of the screen
      print(g("help"))

Needs the 'lupa' package (LuaJIT inside Python). If it is not installed, play.py unpacks it from the wheels/ folder
next to it, with no internet and no pip. Saves go to the save/ folder next to this file.
"""
import glob
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "game")
SAVE = os.path.join(HERE, "save")


def _lupa():
    """Import lupa; if it is not installed, unpack the matching wheel from wheels/ beside this file and use that
    (no internet and no pip needed)."""
    try:
        import lupa  # noqa: F401
    except ImportError:
        import platform
        import zipfile
        tag = "cp%d%d" % sys.version_info[:2]
        plat = "win_amd64" if sys.platform == "win32" else "manylinux*_%s" % platform.machine()
        wheels = sorted(glob.glob(os.path.join(HERE, "wheels", "lupa-*-%s-%s*.whl" % (tag, plat))))
        if not wheels:
            raise SystemExit("lupa is not installed and wheels/ has none for Python %d.%d on %s. "
                             "Install it with: pip install lupa" % (sys.version_info[0], sys.version_info[1], plat))
        target = os.path.join(HERE, "_lupa", tag)
        if not os.path.isdir(os.path.join(target, "lupa")):
            with zipfile.ZipFile(wheels[0]) as z:
                z.extractall(target)
        sys.path.insert(0, target)
    try:
        from lupa import luajit21 as runtime
    except ImportError:
        try:
            from lupa import luajit20 as runtime
        except ImportError:
            from lupa import lua51 as runtime
    return runtime


class Game:
    """One running game. Call it with a command; it returns what the screen says."""

    def __init__(self, fresh=False):
        runtime = _lupa()
        os.makedirs(SAVE, exist_ok=True)
        self.lua = runtime.LuaRuntime(unpack_returned_tuples=True)
        g = self.lua.globals()
        g.ROOT = GAME.replace("\\", "/")
        g.SAVE_DIR = SAVE.replace("\\", "/")
        g.PLAY_ISDIR = lambda p: os.path.isdir(p)
        g.PLAY_LISTDIR = lambda p: self.lua.table_from(sorted(os.listdir(p))) if os.path.isdir(p) else self.lua.table()
        here = HERE.replace("\\", "/")
        self.lua.execute('dofile("%s/love_stub.lua")' % here)
        self.lua.execute('package.path = "%s/?.lua;" .. package.path' % here)
        self.T = self.lua.eval('require("text")')
        self.opening = self.T.boot(bool(fresh))

    def __call__(self, command="look"):
        try:
            return str(self.T.command(command))
        except Exception as e:  # a Lua error: report it, keep the game running
            return "The game raised an error: %s" % e


def main():
    fresh = "--new" in sys.argv
    game = Game(fresh=fresh)
    print(game.opening)
    while True:
        try:
            line = input("\n> ")
        except EOFError:
            break
        if line.strip().lower() in ("quit", "exit", "q"):
            game("save")
            break
        print(game(line))


if __name__ == "__main__":
    main()

"""The hero (the captain) at 16x16, in Mini Medieval's colours: dark hair in locks, fair skin, a vest and linen
sleeves under a red cloak. Drawn with everyone else in tools/drawpeople16.py (its big-headed plan), so the hero
stands at the same scale as the people of the fortress.
Rows: 0 facing down, 1 facing up, 2 facing right (left mirrored). Columns: 0 idle, 1-4 walk, 5 lunge, 6 hurt.
Run: python tools/drawhero16.py [out.png]"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # drawpeople16, beside this file
from drawpeople16 import sheet

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/hero/captain16.png"
    sheet("hero").save(out)
    print("wrote", out)

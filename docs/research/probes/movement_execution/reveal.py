"""Summarise probe_planner_reveal: what a planner on the soldier's spot changes for an enemy, per case and arm.

python3 docs/research/probes/movement_execution/reveal.py <out dir> [<out dir> ...]
"""
import csv
import statistics as st
import sys
from pathlib import Path

rows = [r for d in sys.argv[1:] for r in csv.DictReader(open(Path(d) / "rows.csv"))]
num = lambda r, k: float(r[k])
print("fps", sorted({int(num(r, "fps")) for r in rows}), "| scene invalid (soldier known before, seen past the fence, or not prone):",
      sum(num(r, "ka0") > 0 or num(r, "visU") > 0 or r["stance"] != "PRONE" for r in rows), "of", len(rows))
print("case arm n | soldier known | planner: frames, unhidden, seen past the fence, knowsAbout first/most, inN | entry after he is gone, longest s"
      " | weapon within 10 deg of the spot, came >=5 deg nearer | eyes within 10 deg, nearest median | target frames, shots, COMBAT")
for case in dict.fromkeys(r["case"] for r in rows):
    for arm in dict.fromkeys(("none", *(r["arm"] for r in rows))):
        s = [r for r in rows if r["case"] == case and r["arm"] == arm]
        if not s:
            continue
        on = [r for r in s if num(r, "seen") > 0]
        c = lambda f, among=s: f"{sum(map(f, among))}/{len(among)}"
        print(f"{case:7}{arm:9}{len(s):3} | {c(lambda r: num(r, 'kaMax') > 0 or r['known1'] == 'True')}"
              f" | {st.median(num(r, 'seen') for r in on) if on else 0:g} {sum(num(r, 'unhidden') for r in on):g}/{sum(num(r, 'seen') for r in on):g}"
              f" {c(lambda r: num(r, 'visA') > 0.5, on)} {c(lambda r: num(r, 'kaA0') > 0, on)} {c(lambda r: num(r, 'kaA') > 0, on)} {c(lambda r: num(r, 'inN') > 0, on)}"
              f" | {c(lambda r: num(r, 'after') > 0)} {max(num(r, 'lastT') for r in s):.2f}"
              f" | {c(lambda r: num(r, 'offMin') < 10)} {c(lambda r: num(r, 'off0') - num(r, 'offMin') >= 5)}"
              f" | {c(lambda r: num(r, 'eyeMin') < 10)} {st.median(num(r, 'eyeMin') for r in s):.1f}"
              f" | {c(lambda r: num(r, 'attack') > 0)} {sum(num(r, 'shots') for r in s):g} {c(lambda r: r['beh'] == 'COMBAT')}")

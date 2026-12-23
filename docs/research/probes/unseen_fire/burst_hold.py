"""How long bursts into the soldier's own cover could hold him back, and what they did hold, from burst_watch.sqf rows.

burst_hold.py MEN SECONDS LOG...   MEN bCombat soldiers and SECONDS a mission. The dead are not taken off, so a line
repeats the figure for the soldiers who laid such a burst. While a burst's record lives, other choices wait for it,
so the held seconds are the most that can have been held back while it ran. The gate rows are the choices it did hold.
"""
import sys
from collections import defaultdict

men, length, logs = int(sys.argv[1]), float(sys.argv[2]), sys.argv[3:]
rows, gates, asked = [], [], defaultdict(lambda: [0, 0])
for m, log in enumerate(logs):
    last = ""
    for line in open(log, errors="replace"):
        if "[BW] asked" in line:
            last = line.split("[BW] asked")[1]
        if "[BW] gate" in line:
            gates.append(dict(p.split("=", 1) for p in line.split("[BW] gate ")[1].split() if "=" in p) | {"m": m})
        if "[BW] burst id=" in line:
            r = dict(p.split("=", 1) for p in line.split("[BW] burst ")[1].split() if "=" in p)
            r["m"] = m
            rows.append(r)
    for k, v in (p.split("=") for p in last.split()):
        for i, n in enumerate(v.split("/")):
            asked[k][i] += int(n)


def own(r):
    return float(r["view"]) <= 0.5 and r["hard"] != "open" and float(r["hard"].split(":")[0]) <= 3


mins = men * length / 60 * len(logs)
print(f"{len(logs)} missions, {mins:.0f} soldier-minutes, sides {sorted({r['side'] for r in rows})}")
for name, sel in (("all bursts", lambda r: True), ("unseen", lambda r: float(r["view"]) <= 0.5), ("into his own cover", own)):
    g = [r for r in rows if sel(r)]
    held = sum(float(r["held"]) for r in g)
    print(f"{name:20s} {len(g):4d} bursts, {held:6.1f} s held, {held / mins:.2f} s a soldier a minute")
for side in sorted({r["side"] for r in rows}):
    held = sum(float(r["held"]) for r in rows if own(r) and r["side"] == side)
    print(f"  into his own cover, {side}: {sum(own(r) for r in rows if r['side'] == side)} bursts, {held:.1f} s")

seq = defaultdict(list)
for r in rows:
    seq[r["m"], r["who"]].append(r)
laid = {k: [r for r in v if own(r)] for k, v in seq.items()}
laid = {k: v for k, v in laid.items() if v}
per = sorted(sum(float(r["held"]) for r in v) / (length / 60) for v in laid.values())
print(f"soldiers who laid one: {len(laid)} of {men * len(logs)}; held s a minute, median {per[len(per) // 2]:.2f}, largest {per[-1]:.2f}")
again = nxt = close = 0
for v in seq.values():
    v.sort(key=lambda r: float(r["t"]))
    for a, b in zip(v, v[1:]):
        if own(a):
            nxt += 1
            again += own(b)
            close += own(b) and float(b["t"]) - float(a["t"]) - float(a["held"]) < 3
print(f"after one, another burst by the same soldier {nxt} times: again into his own cover {again}, within 3 s of the last one's end {close}")

if any("over" in r for r in rows):
    for name, sel in (("unseen", lambda r: float(r["view"]) <= 0.5), ("into his own cover", own)):
        g = [r for r in rows if sel(r)]
        over = [float(r["over"]) for r in g]
        # A soldier removed before the row was written has no position.
        after = [float(r["movedAfter"]) for r in g if float(r["movedAfter"]) < 100]
        print(f"{name}: own fire task kept going {sum(o > 0 for o in over)} times, {sum(over) / mins:.2f} s a soldier a minute;"
              f" metres moved a second while it ran {sum(max(float(r['moved']), 0) for r in g) / sum(float(r['held']) for r in g):.2f},"
              f" in the 3 s after {sum(after) / 3 / max(len(after), 1):.2f}")
    kind = {(r["m"], r["id"]): "own cover" if own(r) else "unseen" if float(r["view"]) <= 0.5 else "seen" for r in rows}
    table = defaultdict(list)
    for g in gates:
        table[g["gate"], kind.get((g["m"], g["id"]), "?"), g["then"]].append(float(g["wait"]))
    print("refused by the burst alone: gate, burst, answer once it was over, times, median seconds to that answer")
    for k, v in sorted(table.items()):
        print(f"  {k[0]:20s} {k[1]:10s} {k[2]:10s} {len(v):4d} {sorted(v)[len(v) // 2]:6.2f}")
    lost = [sum(w) for k, w in table.items() if k[1] == "own cover" and not k[0].endswith("_return")]
    count = sum(len(w) for k, w in table.items() if k[1] == "own cover" and not k[0].endswith("_return"))
    print(f"into his own cover, choices other than a further burst: {count} held back, {sum(lost) / mins:.2f} s a soldier a minute")
    print("asked while a burst ran / refused for any reason:", ", ".join(f"{k} {a}/{b}" for k, (a, b) in sorted(asked.items())))

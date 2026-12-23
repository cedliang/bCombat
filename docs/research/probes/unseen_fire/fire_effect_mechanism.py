"""Where the lost rate goes: posture, exposure, time since the last pass and dose (cases A1, B1, F1).
Usage: fire_effect_mechanism.py FOLDER, the folder with the fire-effect study's logs."""
import sys, statistics as st, random
from collections import defaultdict
from fire_effect_recount import load, rate
random.seed(2)
B = load(sys.argv[1] + "/B1-bcombat.rpt"); A = load(sys.argv[1] + "/A1-bcombat.rpt"); F = load(sys.argv[1] + "/F1-bcombat.rpt")
def ctrlbin(L):
    # control rounds per 5 s bin, per range & suffix
    c = defaultdict(list)
    for d in L.values():
        r = d["cell"].split("/")
        if r[1] == "none":
            for b in range(4, 8): c[(r[0], "/".join(r[3:]))].append(float(d["bins"][b]["shots"]))
    return {k: st.mean(v) for k, v in c.items()}
print("(a) rounds per 5 s bin under fire / control bin, by exposure and posture in that bin (barrier cells only, default settings)")
for name, L in (("A1", A), ("B1", B), ("F1", F)):
    C = ctrlbin(L); g = defaultdict(list)
    for d in L.values():
        r = d["cell"].split("/")
        if r[1] in ("none", "cover") or len(r) > 3: continue
        for b in range(4, 8):
            x = d["bins"][b]; n = float(x["n"])
            e = float(x["expHead"])/n; p = float(x["prone"])/n
            k = ("exposed>=.9" if e >= .9 else "hidden<=.1" if e <= .1 else "mixed", "prone" if p >= .9 else "up" if p <= .1 else "mix")
            g[k].append(float(x["shots"])/C[(r[0], "")])
    print(name); [print("  ", k, "bins", len(v), "share of control %.2f" % st.mean(v)) for k, v in sorted(g.items())]
print("(a2) share by lane displacement and range")
for name, L in (("A1", A), ("B1", B)):
    C = ctrlbin(L); g = defaultdict(list)
    for d in L.values():
        r = d["cell"].split("/")
        if r[1] in ("none", "cover") or len(r) > 3: continue
        m = float(d["lane"]["disp"]) > 3
        g[(int(r[0]), m)].append(rate(d["t"], 20, 40)/2/C[(r[0], "")])
    print(name, {k: (len(v), round(st.mean(v), 2)) for k, v in sorted(g.items())})
print("(b) his rounds per 10 s by time since the last close pass, 20-60 s, barrier, default settings")
edges = [0, .5, 1, 2, 3, 4, 6, 8, 12, 20, 40]
for name, L, sel in (("B1 real", B, "real"), ("B1 scripted", B, "s"), ("A1", A, "s")):
    C = ctrlbin(L); T = defaultdict(float); N = defaultdict(float)
    for d in L.values():
        r = d["cell"].split("/")
        if r[1] in ("none", "cover") or len(r) > 3: continue
        if (r[1].startswith("real")) != (sel == "real"): continue
        ps = sorted(float(x["t"]) for x in d["r"] if float(x["supD"]) >= 0)
        if not ps: continue
        c = C[(r[0], "")]/5
        t = max(20, ps[0]); step = .1; ts = sorted(d["t"]); 
        i = 0
        while t < 60:
            last = max([p for p in ps if p <= t], default=None)
            if last is not None:
                a = t-last
                for lo, hi in zip(edges, edges[1:]):
                    if lo <= a < hi: T[(lo, hi)] += step*c; N[(lo, hi)] += sum(t <= x < t+step-1e-9 for x in ts)
            t += step
    print(name, {f"{k[0]}-{k[1]}": f"{N[k]/T[k]:.2f} ({T[k]:.0f})" for k in sorted(T)})
print("(c) lanes: passes received in 20-40 s against share, barrier default")
P = []
for L in (B, F):
    C = ctrlbin(L)
    for d in L.values():
        r = d["cell"].split("/")
        if r[0] != "175" or r[1] == "none" or len(r) > 3: continue
        n = sum(20 <= float(x["t"]) < 40 and float(x["supD"]) >= 0 for x in d["r"])/2
        P.append((n, rate(d["t"], 20, 40)/2/C[(r[0], "")], r[1].startswith("real")))
for lo, hi in ((0, 2), (2, 4), (4, 7), (7, 10), (10, 20), (20, 50)):
    s = [x[1] for x in P if lo <= x[0] < hi]; q = [x[1] for x in P if lo <= x[0] < hi and x[2]]
    if s: print(f"  passes/10 s {lo}-{hi}: lanes {len(s)} share {st.mean(s):.2f} (sd {st.pstdev(s):.2f}); real shooters only {len(q)}: {st.mean(q) if q else float('nan'):.2f}")

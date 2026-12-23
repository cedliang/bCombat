"""Rate of fire against accuracy: what a soldier under close passes loses his hits through (case F1, 20-40 s).
Usage: fire_effect_channel.py FOLDER, the folder with the fire-effect study's F1-bcombat.rpt and F1-native.rpt."""
import math, random, sys, statistics as st
from collections import defaultdict
from fire_effect_recount import load
random.seed(3)
def cells(path):
    G = defaultdict(list)
    for d in load(path).values():
        s = sum(float(d["bins"][b]["shots"]) for b in range(4, 8)); h = sum(float(d["bins"][b]["hits"]) for b in range(4, 8))
        lv = st.mean(float(d["bins"][b].get("lv", d["bins"][b].get("level", 0))) for b in range(4, 8))
        G[d["cell"]].append((s, h, lv))
    return G
def split(u, c):
    S, H = sum(x[0] for x in u)/len(u), sum(x[1] for x in u)/len(u); Sc, Hc = sum(x[0] for x in c)/len(c), sum(x[1] for x in c)/len(c)
    return S/Sc, H/Hc, (H/S)/(Hc/Sc) if S else float("nan")
for arm in ("bcombat", "native"):
    G = cells(f"{sys.argv[1]}/F1-{arm}.rpt"); pool = []
    print("##", arm)
    ctrl = {(k.split("/")[0], "/".join(k.split("/")[3:])): v for k, v in G.items() if k.split("/")[1] == "none"}
    for k, v in sorted(G.items(), key=lambda q: (int(q[0].split("/")[0]), q[0])):
        r = k.split("/"); c = ctrl.get((r[0], "/".join(r[3:])))
        if r[1] in ("none", "cover") or not c or int(r[0]) > 200: continue
        a, h, p = split(v, c); pool.append((v, c))
        print(f"{k:26s} n={len(v)} level {st.mean(x[2] for x in v):4.0f} rounds {a:.2f} hits/round {p:.2f} hits {h:.2f}")
    def pooled(P):
        # expected rounds and hits of the same lanes without fire
        S = sum(x[0] for v, _ in P for x in v); H = sum(x[1] for v, _ in P for x in v)
        Sc = sum(len(v)*sum(x[0] for x in c)/len(c) for v, c in P); Hc = sum(len(v)*sum(x[1] for x in c)/len(c) for v, c in P)
        rate, hits = S/Sc, H/Hc; acc = hits/rate
        return rate, acc, hits, math.log(rate)/math.log(hits)
    est = pooled(pool); B = []
    for _ in range(3000):
        q = [(random.choices(v, k=len(v)), random.choices(c, k=len(c))) for v, c in pool]
        try: B.append(pooled(q))
        except (ValueError, ZeroDivisionError): pass
    ci = [(sorted(b[i] for b in B)[int(.025*len(B))], sorted(b[i] for b in B)[int(.975*len(B))]) for i in range(4)]
    for n, e, (lo, hi) in zip(("rounds", "hits per round", "hits", "share of the loss (log) through rounds"), est, ci): print(f"  pooled {n}: {e:.2f} ({lo:.2f}-{hi:.2f})")

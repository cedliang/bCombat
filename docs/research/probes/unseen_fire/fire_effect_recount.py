"""Independent recount of the receiving-end study from raw shot times and rounds (not from its bins)."""
import re, sys, statistics as st, random
from collections import defaultdict
KV = re.compile(r"(\w+)=(\S*)")
def load(path):
    L = {}
    for line in open(path, errors="replace"):
        m = re.search(r"\[FE\] (shots|lane|round|bin) (.*)$", line)
        if not m: continue
        k, v = m.group(1), dict(KV.findall(m.group(2)))
        cell = v.get("cell", "")
        if not cell.split("/")[0].isdigit(): continue
        d = L.setdefault((path, v["lane"]), dict(cell=cell, t=[], r=[], bins={}, lane=None))
        if k == "shots": d["t"] += [int(x)/10 for x in v["t"].split(",") if x]
        elif k == "round": d["r"].append(v)
        elif k == "bin": d["bins"][int(v["bin"])] = v
        else: d["lane"] = v
    return L
def rate(ts, a, b): return 10*sum(a <= t < b for t in ts)/(b-a)
def boot(x, c, n=2000):
    rs = []
    for _ in range(n):
        a = st.mean(random.choices(x, k=len(x))); b = st.mean(random.choices(c, k=len(c)))
        if b: rs.append(a/b)
    rs.sort(); return rs[int(.025*len(rs))], rs[int(.975*len(rs))]
if __name__ == "__main__":
    random.seed(1)
    for p in sys.argv[1:]:
        L = load(p); G = defaultdict(list)
        for d in L.values(): G[d["cell"]].append(d)
        ctrl = {}
        for c, ds in G.items():
            r = c.split("/")
            if r[1] == "none": ctrl[(r[0], "/".join(r[3:]))] = [rate(d["t"], 20, 40) for d in ds]
        print("##", p.split("/")[-1])
        for c, ds in sorted(G.items(), key=lambda kv: (int(kv[0].split("/")[0]), kv[0])):
            r = c.split("/"); cc = ctrl.get((r[0], "/".join(r[3:])))
            u = [rate(d["t"], 20, 40) for d in ds]; b = [rate(d["t"], 5, 20) for d in ds]; a2 = [rate(d["t"], 50, 65) for d in ds]
            near = [sum(20 <= float(x["t"]) < 40 and float(x["supD"]) >= 0 for x in d["r"])/2 for d in ds]
            lo, hi = boot(u, cc) if cc else (0, 0)
            mv = sum(float(d["lane"]["disp"]) > 3 for d in ds)
            print(f"{c:28s} n={len(ds):2d} before {st.mean(b):5.1f} under {st.mean(u):5.1f} [{min(u):.1f}-{max(u):.1f}] share {st.mean(u)/st.mean(cc) if cc else 0:.2f} ({lo:.2f}-{hi:.2f}) after {st.mean(a2):5.1f} near/10 {st.mean(near):4.1f} moved {mv}")

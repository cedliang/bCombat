"""Per-role means of bench_lean rows: python3 analysis/lanes.py <ab dir> [scenario] [metrics...]"""
import csv, sys, collections
d = sys.argv[1]
scen = sys.argv[2] if len(sys.argv) > 2 else None
mets = sys.argv[3:] or ["leans","restores","edgeSteps","shots","leanShots","links","protectedLinks","fullLinks","first","incoming","opposition","exposed","leaned","shiftX","obey"]
rows = [r for r in csv.DictReader(open(f"{d}/rows.csv")) if r["bench"] == "bench_lean" and (not scen or r["scenario"] == scen)]
agg = collections.defaultdict(list)
for r in rows:
    agg[(r["scenario"], r["role"], r["build"])].append(r)
def val(v):
    try: return float(v)
    except ValueError: return None
print("scenario role build n " + " ".join(mets))
for k in sorted(agg):
    rs = agg[k]
    out = []
    for m in mets:
        xs = [val(r[m]) for r in rs]
        xs2 = [x for x in xs if x is not None]
        out.append(("%.2f" % (sum(xs2)/len(xs2)) if xs2 else "na") + ("" if len(xs2) == len(xs) else "(%d)" % len(xs2)))
    print(*k, len(rs), *out)

"""Summarise probe_shorten_walk: the same runs with the shortening bounded as built and without a bound.

python3 docs/research/probes/movement_execution/shorten.py <out dir> [<out dir> ...]
"""
import collections
import csv
import statistics as st
import sys
from pathlib import Path

pairs = collections.OrderedDict()
for d in sys.argv[1:]:
    for r in csv.DictReader(open(Path(d) / "rows.csv")):
        pairs.setdefault((d, r["place"], r["run"]), {})[r["arm"]] = r
f = lambda r, k: float(r[k])
for f_dir in sys.argv[1:]:
    for t in sorted(Path(f_dir).glob("*.rpt")):
        for line in t.read_text(errors="replace").splitlines():
            if '["site",' in line:
                print(line.split("[TRACE] ")[1])
# Only runs whose first route needed the bound in the walk itself: the way there can come out another one than asked.
over = {k: p for k, p in pairs.items() if len(p) == 2 and f(p["free"], "checks") > 32}
print(len(pairs), "pairs,", len(over), "whose unbounded walk took over 32 checks")
for name, group in (("all pairs", pairs), ("over the bound", over)):
    print("==", name)
    for arm in ("bound", "free"):
        s = [p[arm] for p in group.values() if arm in p]
        if not s:
            continue
        hops = collections.Counter(r["hops"] or "no route hop" for r in s)
        print(f"{arm:6} n={len(s)} arrived {sum(f(r, 'arrived') for r in s):.0f} | took median {st.median(f(r, 'took') for r in s):.1f} mean {st.mean(f(r, 'took') for r in s):.2f}"
              f" | walked {st.mean(f(r, 'walked') for r in s):.1f} | route {st.mean(f(r, 'len') for r in s):.1f} m, points median {st.median(f(r, 'points') for r in s):g}"
              f" | longest call median {st.median(f(r, 'ms') for r in s):.1f} worst {max(f(r, 'ms') for r in s):.1f} ms | checks worst {max(f(r, 'checks') for r in s):.0f}"
              f" | in a footprint {sum(f(r, 'wall') > 0 for r in s)} | still {st.mean(f(r, 'still') for r in s):.2f} longest {max(f(r, 'longest') for r in s):.1f} s | {dict(hops.most_common(5))}")
    both = [p for p in group.values() if len(p) == 2]
    if both:
        d = [f(p["bound"], "took") - f(p["free"], "took") for p in both]
        print("bounded minus free, seconds: mean", round(st.mean(d), 2), "s.e.", round(st.stdev(d) / len(d) ** 0.5, 2) if len(d) > 1 else "-",
              "| arrived only bounded", sum(f(p["bound"], "arrived") > f(p["free"], "arrived") for p in both),
              "only free", sum(f(p["bound"], "arrived") < f(p["free"], "arrived") for p in both))

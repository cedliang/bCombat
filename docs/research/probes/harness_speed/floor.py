"""How large a difference does the 24 against 24 panel show between two copies of one build?

usage: python3 -I floor.py 30=RUN[,RUN...] 60=RUN[,RUN...]     (same-build runs)
Per measure of capcmp.py: mean paired difference, standard deviation over mission pairs, and the half-width of the 95%
interval a panel of ten and of twenty pairs has when nothing differs. A build difference inside it is not evidence.
"""
import statistics as st
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import capcmp

T10, T20 = 2.262, 2.093
groups = {a.split("=")[0]: [p for r in a.split("=")[1].split(",") for p in capcmp.load(Path(r))] for a in sys.argv[1:]}
print("measure            " + "".join(f"| {g}: mean (se), sd, pairs, 10-pair floor   " for g in groups) + "| both: sd, floor 10, 20")
for k in capcmp.SHOW:
    cells, every = [], []
    for pairs in groups.values():
        d = capcmp.diffs(pairs, k)
        every += d
        sd = st.stdev(d)
        cells.append(f"{st.mean(d):+8.3f} ({sd / len(d) ** .5:.3f}) {sd:7.3f} {len(d):3} {T10 * sd / 10 ** .5:7.3f}")
    sd = st.stdev(every)
    print(f"{k:19}" + "".join(f"| {c}   " for c in cells) + f"| {sd:7.3f} {T10 * sd / 10 ** .5:7.3f} {T20 * sd / 20 ** .5:7.3f}")

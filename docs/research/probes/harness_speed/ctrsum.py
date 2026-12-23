"""Per-container CPU from ctr_cpu.py output: boot (first 20 s), mission mean, 10 s peak; and host busy while they ran.
usage: python3 -I ctrsum.py TSV NAME_SUBSTRING..."""
import csv, statistics as st, sys
from collections import defaultdict
rows = list(csv.DictReader(open(sys.argv[1]), delimiter="\t"))
for sub in sys.argv[2:]:
    by = defaultdict(list)
    host = {}
    for r in rows:
        if sub in r["name"]:
            by[r["name"]].append(float(r["cpus"]))
            host[r["uptime_s"]] = float(r["host_busy_cpus"])
    means, peaks, boots, total = [], [], [], defaultdict(float)
    for name, v in sorted(by.items()):
        boots.append(sum(v[:20])); mission = v[20:]
        if not mission: continue
        means.append(st.mean(mission))
        peaks.append(max(st.mean(mission[i:i+10]) for i in range(max(1, len(mission) - 9))))
    # Sum over containers per sample time for the run's total.
    tot = defaultdict(float)
    for r in rows:
        if sub in r["name"]:
            tot[r["uptime_s"]] += float(r["cpus"])
    tv = list(tot.values())
    hv = list(host.values())
    print(f"{sub}: containers {len(by)}; boot cpu-s (first 20 s) med {st.median(boots):.1f}; mission mean/ctr "
          f"med {st.median(means):.2f} [{min(means):.2f}-{max(means):.2f}]; 10 s peak/ctr med {st.median(peaks):.2f} max {max(peaks):.2f}; "
          f"all containers med {st.median(tv):.1f} max {max(tv):.1f}; host busy med {st.median(hv):.1f} max {max(hv):.1f} cpus")

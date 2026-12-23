"""Boot wall time and CPU per run from a checkout's history.jsonl, one line per run (first record per shard/repeat).

usage: python3 -I boots.py HISTORY [RUN_SUBSTRING...]
"""
import json
import statistics as st
import sys
from collections import defaultdict

runs = defaultdict(dict)
order = []
for line in open(sys.argv[1]):
    try:
        r = json.loads(line)
    except ValueError:
        continue
    if r.get("run") not in runs:
        order.append(r.get("run"))
    key = (r.get("shard"), r.get("repeat"))
    runs[r["run"]].setdefault(key, r)
wanted = sys.argv[2:]
for run in order:
    if wanted and not any(w in run for w in wanted):
        continue
    shards = list(runs[run].values())
    b = [s["boot_seconds"] for s in shards if s.get("boot_seconds") is not None]
    c = [s["boot_cpu_s"] for s in shards if s.get("boot_cpu_s") is not None]
    first = shards[0]
    def fmt(v):
        return f"{st.median(v):.2f} [{min(v):.2f}-{max(v):.2f}]" if v else "-"
    print(f"{run} filter={first.get('filter','')[:40]} n={len(shards)} plan={first.get('plan')} jobs={first.get('jobs')} "
          f"boot_s {fmt(b)} boot_cpu_s {fmt(c)} started {first.get('started_utc')}")

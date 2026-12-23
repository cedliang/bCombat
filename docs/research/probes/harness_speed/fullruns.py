"""One line per full suite run from history.jsonl files, then failures and wall time per plan, worker count and frame cap.

usage: python3 -I fullruns.py HISTORY... [--since UTC_ISO] [--min-tests N]
Makespan runs from the first server's start to the last test's end: a run that waits for memory before its first server
is not charged for the wait. Client shards are those that hold a Headless Client. Only runs of at least N distinct
tests (default 85) count as full.
"""
import argparse
import json
import statistics as st
from collections import defaultdict
from datetime import datetime

ap = argparse.ArgumentParser()
ap.add_argument("history", nargs="+")
ap.add_argument("--since", default="")
ap.add_argument("--min-tests", type=int, default=85)
args = ap.parse_args()
runs = defaultdict(list)
for path in args.history:
    for line in open(path):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if r.get("started_utc") and r["started_utc"] >= args.since:
            runs[r["run"]].append(r)
start = lambda r: datetime.fromisoformat(r["started_utc"].replace("Z", "+00:00")).timestamp()
groups = defaultdict(list)
for run, rs in sorted(runs.items(), key=lambda kv: min(start(r) for r in kv[1])):
    if len({r["test"] for r in rs}) < args.min_tests:
        continue
    t0 = min(start(r) for r in rs)
    ends = defaultdict(float)
    for r in rs:
        ends[r["shard"]] = max(ends[r["shard"]], r["time"] + (r.get("seconds") or 0))  # time is the test's start
    starts = {r["shard"]: start(r) for r in rs}
    client = {r["shard"] for r in rs if r.get("shard_hc")}
    long = sorted((round(ends[s] - starts[s]) for s in client), reverse=True)
    rest = max((ends[s] - starts[s] for s in ends if s not in client), default=0)
    failed = sorted(r["test"].replace("test_", "") for r in rs if r["verdict"] not in ("pass", "skip"))
    first = rs[0]
    cap = f"{first.get('idle_fps') or 'stock'}/{first.get('limit_fps') or 'stock'}"
    plan = "written" if str(first.get("plan")).startswith("fixed") else "default"
    makespan = max(ends.values()) - t0
    groups[(plan, str(first.get("jobs")), cap)].append((makespan, failed, long, rest))
    print(f"{run} {first['started_utc'][:19]} {first.get('rev','')[:7]} {plan:7} -j {first.get('jobs')} cap {cap} shards {first.get('shards')} "
          f"tests {len(rs)} makespan {makespan:.0f} s  client shards {long}  longest other {rest:.0f} s  failed: {', '.join(failed) or 'none'}")
print()
for (plan, jobs, cap), rows in sorted(groups.items()):
    spans = [r[0] for r in rows]
    count = defaultdict(int)
    for _, failed, _, _ in rows:
        for t in failed:
            count[t] += 1
    print(f"{plan:7} -j {jobs:4} cap {cap}: {len(rows)} runs, makespan median {st.median(spans):.0f} s [{min(spans):.0f} to {max(spans):.0f}], "
          f"{sum(not r[1] for r in rows)} clean, failures {dict(sorted(count.items(), key=lambda kv: -kv[1])) or 'none'}")

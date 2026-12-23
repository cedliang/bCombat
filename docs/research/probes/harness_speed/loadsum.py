"""Per-run summary of load_sampler.py output: CPU and memory per server, and the host while the run was up.

usage: python3 -I loadsum.py LOAD_TSV [RUN_SUBSTRING...]
The first 12 s of a container count as its boot. Peak is the highest 10 s mean. cpu_wait is the share of a second in
which some task of the server (or the host) waited for a CPU.
"""
import csv
import statistics as st
import sys
from collections import defaultdict

rows = list(csv.DictReader(open(sys.argv[1]), delimiter="\t"))
by = defaultdict(lambda: defaultdict(list))
for r in rows:
    if r["name"] == "-" or r["n"] is None:
        continue
    name = r["name"].replace("bcombat-test-", "")
    run = "-".join(name.split("-")[:2]) if name.startswith("ab1-") else name.split("-")[0]
    by[run][name].append(r)


def peak(v):
    return max(st.mean(v[i:i + 10]) for i in range(max(1, len(v) - 9)))


for run, ctrs in by.items():
    if sys.argv[2:] and not any(s in run for s in sys.argv[2:]):
        continue
    mission = {n: v[12:] for n, v in ctrs.items() if len(v) > 24}
    if not mission:
        continue
    cpu = {n: [float(r["cpus"]) for r in v] for n, v in mission.items()}
    wait = [float(r["cpu_wait"]) for v in mission.values() for r in v]
    host = {r["uptime_s"]: r for v in mission.values() for r in v}
    busy = [float(r["host_busy_cpus"]) for r in host.values()]
    hwait = [float(r["host_cpu_wait"]) for r in host.values()]
    n = [int(r["n"]) for r in host.values()]
    means, peaks = [st.mean(v) for v in cpu.values()], [peak(v) for v in cpu.values()]
    anon = [max(float(r["anon_mb"]) for r in v) for v in mission.values()]
    mem = [max(float(r["mem_mb"]) for r in v) for v in mission.values()]
    print(f"{run}: servers {len(mission)}  cpu/server mean {st.median(means):.2f} [{min(means):.2f}-{max(means):.2f}] "
          f"10 s peak {st.median(peaks):.2f} max {max(peaks):.2f}  anon MiB med {st.median(anon):.0f} max {max(anon):.0f}  "
          f"total MiB max {max(mem):.0f}  server cpu_wait mean {st.mean(wait):.3f}  | host busy med {st.median(busy):.1f} max {max(busy):.1f}  "
          f"host cpu_wait med {st.median(hwait):.2f}  avail min {min(float(r['mem_avail_mb']) for r in host.values()) / 1024:.1f} GiB  "
          f"test containers med {st.median(n):.0f} max {max(n)}")

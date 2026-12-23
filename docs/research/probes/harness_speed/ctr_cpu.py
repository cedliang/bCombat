"""Sample CPU use of every running bcombat-test container once a second, from its cgroup v2 cpu.stat.

usage: python3 -I ctr_cpu.py SECONDS > out.tsv
Columns: utc, uptime_s, container name, logical CPUs used over the last interval, host busy CPUs.
"""
import datetime
import subprocess
import sys
import time
from pathlib import Path


def containers():
    out = subprocess.run(["docker", "ps", "--no-trunc", "--filter", "name=bcombat-test-",
                          "--format", "{{.ID}} {{.Names}}"], capture_output=True, text=True).stdout
    return dict(line.split(" ", 1) for line in out.splitlines() if " " in line)


def usage(cid):
    for path in (Path(f"/sys/fs/cgroup/system.slice/docker-{cid}.scope/cpu.stat"), Path(f"/sys/fs/cgroup/docker/{cid}/cpu.stat")):
        try:
            for line in path.read_text().splitlines():
                key, value = line.split()
                if key == "usage_usec":
                    return int(value)
        except OSError:
            continue
    return None


def host():
    label, *j = open("/proc/stat").readline().split()
    j = list(map(int, j[:8]))
    return sum(j[:3]) + sum(j[5:7]), sum(j)


def main():
    end = time.monotonic() + float(sys.argv[1])
    print("utc\tuptime_s\tname\tcpus\thost_busy_cpus", flush=True)
    prev, prev_t, prev_h = {}, time.monotonic(), host()
    ncpu = len([l for l in open("/proc/cpuinfo") if l.startswith("processor")])
    names = {}
    tick = 0
    while time.monotonic() < end:
        time.sleep(1.0)
        if tick % 5 == 0:
            names = containers()
        tick += 1
        now = time.monotonic()
        h = host()
        busy = (h[0] - prev_h[0]) / max(1, h[1] - prev_h[1]) * ncpu
        stamp = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
        up = open("/proc/uptime").read().split()[0]
        cur = {}
        for cid, name in names.items():
            u = usage(cid)
            if u is None:
                continue
            cur[cid] = u
            if cid in prev:
                print(stamp, up, name, f"{(u - prev[cid]) / 1e6 / (now - prev_t):.3f}", f"{busy:.2f}", sep="\t", flush=True)
        prev, prev_t, prev_h = cur, now, h


if __name__ == "__main__":
    main()
